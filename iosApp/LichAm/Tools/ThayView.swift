import SwiftUI
import UIKit
import LichAmCore

// MARK: - Thầy Lão Đại (Android ui/laodai: LaoDaiApi, LaoDaiSession, LaoDaiScreen)

/// Một thẻ nhắc Thầy đề xuất (công cụ de_xuat_nhac); chỉ lưu thành sự kiện khi người dùng bấm "Lưu nhắc".
struct ThayReminder: Codable, Hashable {
    var title: String
    var jd: Int32
    var lunar: Bool
    var yearly: Bool
    var note: String
    var key: String { "\(title)|\(jd)" }
}

struct ThayMsg: Codable, Identifiable {
    var id = UUID()
    var user: Bool
    var text: String
    var pending = false
    var status: String? = nil
    var error: String? = nil
    var code: String? = nil
    var reminders: [ThayReminder] = []
}

/// Trò chuyện với Thầy: gọi Worker licham-laodai (SSE), chạy công cụ trên máy bằng lõi ThayCore, lưu cuộc trò chuyện trên máy.
/// Worker giữ khóa Claude và đếm lượt (20 câu một máy một ngày); app chỉ gửi mã máy ngẫu nhiên.
/// Đổi trạng thái chỉ trên luồng chính: giao diện gọi ask, retry; phần gọi mạng chạy trong hàm @MainActor.
final class ThayChat: ObservableObject {
    static let shared = ThayChat()
    static let base = "https://licham-laodai.igramtop-com.workers.dev"
    /// Worker có một mã app chung (không phải bí mật, chỉ để lọc gọi lạc); iOS dùng chung với Android.
    private static let appToken = "licham-android-1"
    static let defaultAsk = ["Hôm nay có phải ngày tốt không?", "Giờ nào tốt để xuất hành hôm nay?", "Năm nay tuổi tôi cần lưu ý gì?", "Bàn thờ nên đặt hướng nào?"]

    @Published private(set) var msgs: [ThayMsg] = []
    /// Vị trí tin đầu của cuộc trò chuyện đang có: tin trước đó là cuộc cũ, không gửi lại cho Thầy.
    @Published private(set) var fence = 0
    @Published private(set) var busy = false
    /// Màn người hỏi đang xem (Android ThaySlot): tên màn, gợi ý câu hỏi, đoạn bối cảnh gửi kèm. Mở từ Tiện ích thì là "Tiện ích".
    var screen = "Tiện ích"
    var extra = ""
    @Published var suggestions: [String] = []
    @Published var enabled = true
    @Published var left: Int? = nil
    @Published var limit = 20
    @Published var notice: String? = nil
    @Published var saved: Set<String> = []

    private let d = UserDefaults.standard
    private var demo: String? { d.string(forKey: "qa_thay_demo") }

    private init() {
        if let data = d.data(forKey: "thay.messages"), let m = try? JSONDecoder().decode([ThayMsg].self, from: data) {
            msgs = m.map { x in
                var x = x
                if x.pending {
                    x.pending = false; x.status = nil
                    if x.text.isEmpty { x.error = "Cuộc trò chuyện bị ngắt."; x.code = "cut" }
                }
                return x
            }
        }
        fence = min(d.integer(forKey: "thay.fence"), msgs.count)
        saved = Set(d.stringArray(forKey: "thay.saved") ?? [])
        // TH5: quay lại sau 30 phút thì bắt đầu cuộc mới; cuộc cũ vẫn ở trên để xem lại.
        let last = d.double(forKey: "thay.lastAt")
        if !msgs.isEmpty, last > 0, Date().timeIntervalSince1970 - last > 1800 { fence = msgs.count }
        if let v = demo { loadDemo(v) }
    }

    var installId: String { Self.hexId("thay.install") }
    private var accountId: String { Self.hexId("thay.account") }
    private static func hexId(_ key: String) -> String {
        let d = UserDefaults.standard
        if let v = d.string(forKey: key), v.count == 32 { return v }
        let v = UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
        d.set(v, forKey: key)
        return v
    }

    private func persist() {
        if demo != nil { return }
        let keep = Array(msgs.suffix(60))
        let cut = msgs.count - keep.count
        if cut > 0 { msgs = keep; fence = max(0, fence - cut) }
        d.set(try? JSONEncoder().encode(msgs), forKey: "thay.messages")
        d.set(fence, forKey: "thay.fence")
        d.set(Date().timeIntervalSince1970, forKey: "thay.lastAt")
    }

    func newChat() { fence = msgs.count; persist() }

    func markSaved(_ r: ThayReminder) {
        saved.insert(r.key)
        d.set(Array(saved), forKey: "thay.saved")
    }

    var subtitle: String {
        if !enabled { return "Thầy đang tạm nghỉ" }
        guard let l = left else { return "Mỗi ngày \(limit) câu hỏi" }
        return l == 0 ? "Hôm nay đã hỏi đủ \(limit) câu" : "Còn \(l) câu hỏi hôm nay"
    }
    var canAsk: Bool { enabled && left != 0 && !busy }

    private func request(_ path: String) -> URLRequest {
        var r = URLRequest(url: URL(string: Self.base + path)!)
        r.setValue(Self.appToken, forHTTPHeaderField: "x-licham-app")
        r.setValue(installId, forHTTPHeaderField: "x-licham-install")
        r.setValue(accountId, forHTTPHeaderField: "x-licham-account")
        r.timeoutInterval = 60
        return r
    }

    @MainActor func refresh() async {
        if demo != nil { return }
        guard let (data, resp) = try? await URLSession.shared.data(for: request("/v1/status")),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return }
        enabled = o["enabled"] as? Bool ?? true
        left = o["left"] as? Int
        limit = o["limit"] as? Int ?? 20
        let n = (o["notice"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        notice = n.isEmpty ? nil : n
    }

    func ask(_ raw: String) {
        let q = String(raw.trimmingCharacters(in: .whitespacesAndNewlines).prefix(500))
        guard !q.isEmpty, !busy else { return }
        msgs.append(ThayMsg(user: true, text: q))
        msgs.append(ThayMsg(user: false, text: "", pending: true))
        busy = true
        persist()
        if demo != nil {
            busy = false
            setLast { $0.pending = false; $0.text = "Thầy đang ở chế độ thử, chưa hỏi được." }
            return
        }
        Task { await run(q) }
    }

    /// Hỏi lại câu ngay trước tin lỗi cuối.
    func retry() {
        guard !busy, msgs.count >= 2, msgs[msgs.count - 1].error != nil, msgs[msgs.count - 2].user else { return }
        let q = msgs[msgs.count - 2].text
        msgs.removeLast(2)
        ask(q)
    }

    private func setLast(_ f: (inout ThayMsg) -> Void) {
        guard !msgs.isEmpty else { return }
        f(&msgs[msgs.count - 1])
    }

    private func fail(_ text: String, _ msg: String, code: String) {
        setLast { $0.pending = false; $0.status = nil; $0.text = text; $0.error = msg; $0.code = code }
    }

    private static func statusOf(_ calls: [[String: Any]]) -> String {
        let c = calls.first
        switch c?["name"] as? String {
        case "xem_ngay":
            let n = ((c?["input"] as? [String: Any])?["ngay"] as? String ?? "").split(separator: "-").reversed().joined(separator: "/")
            return "Thầy đang tra ngày \(n)…"
        case "tim_ngay_tot": return "Thầy đang dò ngày tốt…"
        case "de_xuat_nhac": return "Thầy đang soạn lời nhắc…"
        default: return "Thầy đang tra cứu…"
        }
    }

    private func clean(_ s: String) -> String { ThayCore.shared.splitMemo(text: s)[0] }

    @MainActor private func run(_ q: String) async {
        defer { busy = false; persist() }
        let p = ProfileStore.shared
        let today = AppZone.todayJd()
        let by = Int32(p.birthYear ?? -1)
        let g = Int32(p.genderCode)
        let off = AppZone.zone.secondsFromGMT()
        let offLabel = "UTC" + (off >= 0 ? "+" : "-")
            + (off % 3600 == 0 ? "\(abs(off) / 3600)" : String(format: "%d:%02d", abs(off) / 3600, abs(off) % 3600 / 60))
        let mem = ThayMemoryStore.shared
        let personal = ThayMemory.shared.block(name: p.name, memory: mem.on, family: FamilyStore.shared.members, events: EventStore.shared.events,
                                               today: today, lastPurpose: nil, notes: mem.notes)
        let context = ThayCore.shared.context(today: today, birthYear: by, female: g, name: p.name, vietnam: off == 25200,
                                              offsetLabel: offLabel, screen: extra.isEmpty ? screen : screen + "\n" + extra, personal: personal)
        let cal = Calendar.current
        let now = String(format: "%d:%02d", cal.component(.hour, from: Date()), cal.component(.minute, from: Date()))
        let upto = max(0, msgs.count - 2)
        let history: [[String: Any]] = msgs[min(fence, upto)..<upto]
            .filter { !$0.pending && $0.error == nil && !$0.text.isEmpty }
            .suffix(24).map { ["role": $0.user ? "user" : "assistant", "text": $0.text] }
        var steps: [[String: Any]] = []
        var cont: [String: Any]? = nil
        var text = ""
        while true {
            var body: [String: Any] = ["question": q, "context": context, "screen": screen, "now": now, "history": history]
            if let c = cont { body["cont"] = c }
            var r = request("/v1/ask")
            r.httpMethod = "POST"
            r.setValue("application/json; charset=utf-8", forHTTPHeaderField: "content-type")
            r.setValue("text/event-stream", forHTTPHeaderField: "accept")
            r.httpBody = try? JSONSerialization.data(withJSONObject: body)
            var tool: [String: Any]? = nil
            var ended = false
            do {
                let (bytes, resp) = try await URLSession.shared.bytes(for: r)
                let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
                if code != 200 {
                    var data = Data()
                    for try await b in bytes { data.append(b); if data.count > 8000 { break } }
                    let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
                    let c = o?["code"] as? String ?? "http\(code)"
                    if c == "limit" { left = 0 }
                    if c == "off" { enabled = false }
                    fail(clean(text), o?["error"] as? String ?? "Thầy chưa trả lời được, bạn thử lại sau nhé.", code: c)
                    return
                }
                for try await line in bytes.lines {
                    guard line.hasPrefix("data:"),
                          let o = (try? JSONSerialization.jsonObject(with: Data(line.dropFirst(5).utf8))) as? [String: Any] else { continue }
                    if let t = o["t"] as? String {
                        text += t
                        let shown = clean(text)
                        setLast { $0.text = shown; $0.status = nil }
                    } else if o["done"] as? Bool == true {
                        ended = true
                        if let l = o["left"] as? Int { left = l }
                    } else if let e = o["error"] as? String {
                        let c = o["code"] as? String ?? "error"
                        if c == "limit" { left = 0 }
                        fail(o["discard"] as? Bool == true ? "" : clean(text), e, code: c)
                        return
                    } else if let t = o["tool"] as? [String: Any] {
                        tool = t
                    }
                }
            } catch {
                fail(clean(text), "Mạng chập chờn, Thầy chưa trả lời xong. Bạn thử hỏi lại nhé.", code: "net")
                return
            }
            guard let t = tool, let calls = t["calls"] as? [[String: Any]], let token = t["token"] as? String else {
                let shown = clean(text)
                if !ended && shown.isEmpty { fail("", "Thầy chưa trả lời được, bạn thử lại sau nhé.", code: "empty"); return }
                setLast { $0.pending = false; $0.status = nil; $0.text = shown }
                mem.learn(text, question: q)
                return
            }
            if !text.isEmpty && !text.hasSuffix("\n") { text += "\n\n" }
            let st = Self.statusOf(calls)
            setLast { $0.status = st }
            var results: [[String: Any]] = []
            for c in calls {
                let input = (c["input"] as? [String: Any]) ?? [:]
                let json = (try? JSONSerialization.data(withJSONObject: input)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
                let res = ThayCore.shared.run(name: c["name"] as? String ?? "", inputJson: json, today: today, birthYear: by, female: g)
                var out = res.text
                if let title = res.title {
                    let rem = ThayReminder(title: title, jd: res.jd, lunar: res.lunar, yearly: res.yearly, note: res.note)
                    // TH7: cùng ngày, cùng việc với thẻ đã hiện trong cuộc này: không hiện thẻ thứ hai.
                    let shown = msgs[min(fence, msgs.count)...].flatMap(\.reminders)
                    if shown.contains(where: { $0.jd == rem.jd && ThayDup.shared.sameJob(a: $0.title, b: rem.title) }) {
                        out = "Thẻ nhắc \"\(title)\" ngày \(ThayCore.shared.dateText(jd: rem.jd)) đã hiện ở trên; đừng tạo thêm."
                    } else {
                        setLast { $0.reminders.append(rem) }
                    }
                }
                results.append(["id": c["id"] as? String ?? "", "text": out, "error": res.error])
            }
            steps.append(["assistant": t["assistant"] ?? [Any](), "results": results])
            cont = ["token": token, "steps": steps]
            if steps.count > 3 {
                fail(clean(text), "Thầy tra cứu lâu quá, bạn hỏi gọn lại nhé.", code: "steps")
                return
            }
        }
    }

    /// CI chụp màn: cuộc trò chuyện mẫu, không gọi mạng.
    private func loadDemo(_ v: String) {
        left = 17; limit = 20
        if v == "off" { enabled = false; left = nil; return }
        if v == "empty" { msgs = []; fence = 0; return }
        let today = AppZone.todayJd()
        let day = ThayCore.shared.dayLine(jd: today)
        msgs = [
            ThayMsg(user: true, text: "Hôm nay có phải ngày tốt không?"),
            ThayMsg(user: false, text: "Hôm nay là \(day).\n\nNgày này ở mức **dùng được** cho việc thường ngày: đi lại, gặp gỡ, mua bán nhỏ đều ổn. Việc lớn như cưới hỏi, động thổ thì nên chọn ngày tốt hơn.\n\nNếu cần ra khỏi nhà, bạn chọn **giờ hoàng đạo** buổi sáng cho thuận."),
            ThayMsg(user: true, text: "Nhắc tôi cúng rằm tháng này nhé"),
            ThayMsg(user: false, text: "Thầy đã soạn thẻ nhắc cúng rằm cho bạn ở dưới. Bạn bấm **Lưu nhắc** để app nhắc trước một ngày và đúng ngày nhé.",
                    reminders: [ThayReminder(title: "Cúng rằm", jd: today + 5, lunar: true, yearly: false, note: "Thầy Lão Đại gợi ý.")]),
        ]
        fence = 0
        if v == "thinking" {
            msgs.append(ThayMsg(user: true, text: "Tuần sau ngày nào tốt để khai trương?"))
            msgs.append(ThayMsg(user: false, text: "", pending: true, status: "Thầy đang dò ngày tốt…"))
        }
        if v == "error" {
            msgs.append(ThayMsg(user: true, text: "Tháng sau có ngày nào tốt để chuyển nhà?"))
            msgs.append(ThayMsg(user: false, text: "", error: "Mạng chập chờn, Thầy chưa trả lời xong. Bạn thử hỏi lại nhé.", code: "net"))
        }
    }
}

// MARK: - Màn hình

struct ThayView: View {
    var initial: String? = nil
    /// Màn mở Thầy (nút Thầy nổi): tên màn, gợi ý, bối cảnh. nil là mở từ Tiện ích.
    var screen: String? = nil
    var suggestions: [String] = []
    var extra: () -> String = { "" }
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @ObservedObject private var chat = ThayChat.shared
    @ObservedObject private var profile = ProfileStore.shared
    @State private var input = ""
    @State private var confirmNew = false
    @ObservedObject private var book = ThayBookStore.shared
    @State private var bookOpen = false
    @ObservedObject private var memory = ThayMemoryStore.shared
    @State private var memoryOpen = UserDefaults.standard.string(forKey: "qa_thay_memory") == "1"
    @State private var bookFull = false
    @State private var sentInitial = false
    @FocusState private var typing: Bool

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        if let n = chat.notice { noticeBox(n) }
                        if chat.msgs.isEmpty { intro }
                        ForEach(Array(chat.msgs.enumerated()), id: \.element.id) { i, m in
                            if i == chat.fence && i > 0 { fenceLine }
                            if m.user { userBubble(m.text) } else { thayBubble(m, index: i) }
                        }
                        if !chat.msgs.isEmpty && chat.fence >= chat.msgs.count {
                            fenceLine
                            intro
                        }
                        Button { memoryOpen = true } label: {
                            Text(ThayMemory.shared.linkLabel(memory: memory.on, count: Int32(memory.notes.count)))
                                .font(LAType.secondaryMedium).foregroundColor(LAColor.acc).frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.plain)
                        Color.clear.frame(height: 4).id("end")
                    }
                    .padding(.horizontal, 16).padding(.vertical, 8)
                }
                .scrollDismissesKeyboard(.interactively)
                .onAppear { proxy.scrollTo("end", anchor: .bottom) }
                .onChange(of: chat.msgs.count) { _ in withAnimation { proxy.scrollTo("end", anchor: .bottom) } }
                .onChange(of: chat.msgs.last?.text.count ?? 0) { _ in proxy.scrollTo("end", anchor: .bottom) }
            }
            inputBar
        }
        .background(LAColor.bg.ignoresSafeArea())
        .navigationBarHidden(true)
        .task {
            chat.screen = screen ?? "Tiện ích"
            if UserDefaults.standard.string(forKey: "qa_thay_book") == "demo" { bookOpen = true }
            chat.extra = screen == nil ? "" : extra()
            chat.suggestions = suggestions
            await chat.refresh()
            if let q = initial, !q.isEmpty, !sentInitial { sentInitial = true; chat.newChat(); chat.ask(q) }
        }
        .sheet(isPresented: $bookOpen) { ThayBookView() }
        .sheet(isPresented: $memoryOpen) { ThayMemorySheet().presentationDetents([.medium, .large]) }
        .alert("Sổ đã đủ \(ThayBookText.shared.MAX) lời", isPresented: $bookFull) {
            Button("Đóng", role: .cancel) {}
        } message: { Text("Xóa bớt lời cũ để lưu thêm.") }
        .alert("Bắt đầu cuộc trò chuyện mới?", isPresented: $confirmNew) {
            Button("Bắt đầu") { chat.newChat() }
            Button("Hủy", role: .cancel) {}
        } message: {
            Text("Cuộc cũ vẫn ở phía trên để xem lại, Thầy không nhắc lại chuyện cũ.")
        }
    }

    private var header: some View {
        HStack(spacing: 4) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left").font(.system(size: 18, weight: .semibold)).foregroundColor(LAColor.ink)
                    .frame(width: 44, height: 44).background(Circle().fill(LAColor.paper))
            }
            .buttonStyle(.plain).accessibilityLabel("Quay lại")
            VStack(spacing: 1) {
                Text("Thầy Lão Đại").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Text(chat.subtitle).font(LAType.label).foregroundColor(chat.left == 0 || !chat.enabled ? LAColor.ink3 : LAColor.ink2)
            }
            .frame(maxWidth: .infinity)
            Button { bookOpen = true } label: {
                Image(systemName: "book.closed").font(.system(size: 17, weight: .semibold)).foregroundColor(LAColor.ink)
                    .frame(width: 44, height: 44).background(Circle().fill(LAColor.paper))
            }
            .buttonStyle(.plain).accessibilityLabel("Sổ lời Thầy")
            if !chat.msgs.isEmpty && !chat.busy && chat.fence < chat.msgs.count {
                Button { confirmNew = true } label: {
                    Image(systemName: "plus").font(.system(size: 18, weight: .semibold)).foregroundColor(LAColor.ink)
                        .frame(width: 44, height: 44).background(Circle().fill(LAColor.paper))
                }
                .buttonStyle(.plain).accessibilityLabel("Cuộc trò chuyện mới")
            } else {
                Color.clear.frame(width: 44, height: 44)
            }
        }
        .padding(.horizontal, 8).padding(.vertical, 4).frame(minHeight: 60)
    }

    private var intro: some View {
        VStack(spacing: 10) {
            ThayAvatar(size: 72)
            Text("Thầy xem ngày giờ, tuổi tác, phong tục cho bạn. Thầy dựa vào lịch hôm nay\(profile.birthYear != nil ? " và tuổi của bạn" : "") để trả lời, mỗi câu ngắn gọn, dễ làm theo.")
                .font(LAType.secondary).foregroundColor(LAColor.ink).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            if profile.birthYear == nil {
                Text("Nhập năm sinh ở tab Cá nhân để Thầy xem theo tuổi").font(LAType.label).foregroundColor(LAColor.ink2).multilineTextAlignment(.center)
            }
            FlowLayout(hSpacing: 8, vSpacing: 8, center: true) {
                ForEach(chat.suggestions.isEmpty ? ThayChat.defaultAsk : chat.suggestions, id: \.self) { q in
                    Button { chat.ask(q) } label: {
                        Text(q).font(LAType.secondaryMedium).foregroundColor(LAColor.acc)
                            .padding(.horizontal, 14).padding(.vertical, 12).frame(minHeight: 48)
                            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(LAColor.accContainer))
                    }
                    .buttonStyle(.plain).disabled(!chat.canAsk)
                }
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity).padding(.top, 16)
    }

    private var fenceLine: some View {
        HStack(spacing: 10) {
            Rectangle().fill(LAColor.line).frame(height: 1)
            Text("Cuộc trò chuyện mới").font(LAType.meta).foregroundColor(LAColor.ink3).fixedSize()
            Rectangle().fill(LAColor.line).frame(height: 1)
        }
        .padding(.vertical, 6)
    }

    private func noticeBox(_ n: String) -> some View {
        Text(n).font(LAType.label).foregroundColor(LAColor.ink2).frame(maxWidth: .infinity, alignment: .leading)
            .padding(12).background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.paper2))
    }

    private func userBubble(_ t: String) -> some View {
        HStack {
            Spacer(minLength: 48)
            Text(t).font(LAType.secondary).foregroundColor(LAColor.ink)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(BubbleShape(mine: true).fill(LAColor.accContainer))
                .textSelection(.enabled)
        }
    }

    @ViewBuilder private func thayBubble(_ m: ThayMsg, index i: Int) -> some View {
        let isLast = i == chat.msgs.count - 1
        HStack(alignment: .top, spacing: 8) {
            ThayAvatar(size: 32).padding(.top, 2)
            VStack(alignment: .leading, spacing: 6) {
                VStack(alignment: .leading, spacing: 6) {
                    if !m.text.isEmpty { ThayRichText(text: m.text) }
                    if m.pending { ThayThinking(label: m.status ?? "Thầy đang suy nghĩ…") }
                    if let e = m.error {
                        Text(e).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(BubbleShape(mine: false).fill(LAColor.paper))
                ForEach(m.reminders, id: \.self) { r in reminderCard(r) }
                HStack(spacing: 4) {
                    if m.error != nil && isLast && !["limit", "off", "refusal", "cap"].contains(m.code ?? "") {
                        smallAction("Hỏi lại") { chat.retry() }
                    }
                    if !m.pending && m.error == nil && !m.text.isEmpty {
                        // Sổ lời Thầy (TH1): lưu lời này kèm câu hỏi ngay trên.
                        let q = i > 0 && chat.msgs[i - 1].user ? chat.msgs[i - 1].text : ""
                        let inBook = book.isSaved(q, m.text)
                        smallAction(inBook ? "Đã lưu vào sổ" : "Lưu") {
                            if !inBook && !book.save(question: q, answer: m.text, screen: chat.screen) { bookFull = true }
                        }
                        .disabled(inBook)
                        ThayCopyAction(text: m.text.replacingOccurrences(of: "**", with: ""))
                        smallAction("Báo sai") { report(i) }
                    }
                }
            }
            Spacer(minLength: 0)
        }
    }

    private func reminderCard(_ r: ThayReminder) -> some View {
        let done = chat.saved.contains(r.key)
        // TH7: trùng sự kiện đã có (cùng ngày, cùng việc) thì không lưu thêm.
        let existing = !done && ThayDup.shared.existsIn(events: EventStore.shared.events, title: r.title, jd: r.jd)
        let s = LunarCalendar.shared.jdToDate(jd: r.jd)
        let l = LunarCalendar.shared.jdToLunar(dayNumber: r.jd, timeZone: 7.0)
        let when = r.lunar ? "Ngày \(l.day)/\(l.month) âm lịch (\(s.day)/\(s.month)/\(s.year))" : "Ngày \(s.day)/\(s.month)/\(s.year) (âm \(l.day)/\(l.month))"
        return HStack(spacing: 12) {
            Image(systemName: "bell").font(.system(size: 18, weight: .semibold)).foregroundColor(r.lunar ? LAColor.lunar : LAColor.acc)
                .frame(width: 40, height: 40).background(Circle().fill(LAColor.paper2))
            VStack(alignment: .leading, spacing: 2) {
                Text(r.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                Text(when + (r.yearly ? ", hằng năm" : "")).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            if existing {
                Text("Đã có trong Sự kiện").font(LAType.labelStrong).foregroundColor(LAColor.ink2).multilineTextAlignment(.trailing)
                    .frame(maxWidth: 120, alignment: .trailing).padding(.horizontal, 6)
            } else {
            Button {
                EventStore.shared.save(ThayCore.shared.reminderEvent(title: r.title, jd: r.jd, lunar: r.lunar, yearly: r.yearly, note: r.note))
                chat.markSaved(r)
            } label: {
                Text(done ? "Đã lưu" : "Lưu nhắc").font(LAType.labelStrong).foregroundColor(done ? LAColor.ink3 : .white)
                    .padding(.horizontal, 14).frame(minHeight: 40)
                    .background(Capsule().fill(done ? LAColor.paper2 : LAColor.acc))
            }
            .buttonStyle(.plain).disabled(done)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.paper))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(LAColor.line, lineWidth: 1))
    }

    private func smallAction(_ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label).font(LAType.label).foregroundColor(LAColor.ink2).padding(.horizontal, 10).frame(minHeight: 36)
        }
        .buttonStyle(.plain)
    }

    private func report(_ i: Int) {
        let a = chat.msgs[i].text.replacingOccurrences(of: "**", with: "")
        let q = i > 0 && chat.msgs[i - 1].user ? "Câu hỏi: \(chat.msgs[i - 1].text)\n\n" : ""
        let body = q + "Thầy trả lời: \(a)\n\nĐiều chưa đúng hoặc chưa phù hợp: "
        var c = URLComponents()
        c.scheme = "mailto"
        c.path = PersonalView.feedback
        c.queryItems = [URLQueryItem(name: "subject", value: "Báo sai lời Thầy Lão Đại"), URLQueryItem(name: "body", value: body)]
        if let u = c.url { openURL(u) }
    }

    private var inputBar: some View {
        let hint = !chat.enabled ? "Thầy đang tạm nghỉ, bạn quay lại sau nhé" : chat.left == 0 ? "Mai bạn hỏi tiếp nhé" : "Hỏi Thầy về ngày giờ, tuổi, phong tục…"
        return HStack(alignment: .bottom, spacing: 8) {
            TextField(hint, text: $input, axis: .vertical)
                .font(LAType.secondary).foregroundColor(LAColor.ink).lineLimit(1...5)
                .focused($typing)
                .padding(.horizontal, 16).padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LAColor.paper))
                .disabled(!chat.enabled || chat.left == 0)
                .onChange(of: input) { v in if v.count > 500 { input = String(v.prefix(500)) } }
            Button {
                let q = input
                input = ""
                chat.ask(q)
            } label: {
                Image(systemName: "arrow.up").font(.system(size: 18, weight: .bold)).foregroundColor(.white)
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(sendable ? LAColor.acc : LAColor.ink3.opacity(0.5)))
            }
            .buttonStyle(.plain).disabled(!sendable).accessibilityLabel("Gửi")
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(LAColor.bg)
    }

    private var sendable: Bool { chat.canAsk && !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}

/// Ảnh Thầy (cùng tệp laodai_avatar.webp với Android).
struct ThayAvatar: View {
    let size: CGFloat
    private static let image: UIImage? = Bundle.main.path(forResource: "laodai_avatar", ofType: "webp").flatMap { UIImage(contentsOfFile: $0) }
    var body: some View {
        Group {
            if let img = Self.image {
                Image(uiImage: img).resizable().scaledToFill()
            } else {
                Circle().fill(LAColor.accContainer).overlay(Text("Thầy").font(LAType.chip).foregroundColor(LAColor.acc))
            }
        }
        .frame(width: size, height: size).clipShape(Circle())
        .shadow(color: Color(red: 0.07, green: 0.27, blue: 0.16).opacity(0.25), radius: 3, y: 2)
        .accessibilityHidden(true)
    }
}

/// Bong bóng: góc phía người nói nhọn hơn.
struct BubbleShape: Shape {
    let mine: Bool
    func path(in r: CGRect) -> Path {
        let big: CGFloat = 18, small: CGFloat = 4
        let tl = mine ? big : small, tr = big, br = mine ? small : big, bl = big
        var p = Path()
        p.move(to: CGPoint(x: r.minX + tl, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - tr, y: r.minY))
        p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.minY), tangent2End: CGPoint(x: r.maxX, y: r.minY + tr), radius: tr)
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - br))
        p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.maxY), tangent2End: CGPoint(x: r.maxX - br, y: r.maxY), radius: br)
        p.addLine(to: CGPoint(x: r.minX + bl, y: r.maxY))
        p.addArc(tangent1End: CGPoint(x: r.minX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.maxY - bl), radius: bl)
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + tl))
        p.addArc(tangent1End: CGPoint(x: r.minX, y: r.minY), tangent2End: CGPoint(x: r.minX + tl, y: r.minY), radius: tl)
        p.closeSubpath()
        return p
    }
}

/// Lời Thầy: đoạn cách nhau một dòng trống, **đậm** theo dấu hai sao, dòng "- " thành gạch đầu dòng.
struct ThayRichText: View {
    let text: String
    var body: some View {
        let paras = text.components(separatedBy: "\n\n").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(paras.enumerated()), id: \.offset) { _, p in
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(p.components(separatedBy: "\n").enumerated()), id: \.offset) { _, line in
                        row(line)
                    }
                }
            }
        }
        .textSelection(.enabled)
    }

    private func row(_ line: String) -> some View {
        let bullet = line.hasPrefix("- ") || line.hasPrefix("• ")
        return HStack(alignment: .firstTextBaseline, spacing: 6) {
            if bullet { Text("•").font(LAType.secondary).foregroundColor(LAColor.ink2) }
            Self.styled(bullet ? String(line.dropFirst(2)) : line)
                .font(LAType.secondary).foregroundColor(LAColor.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    static func styled(_ s: String) -> Text {
        let parts = s.components(separatedBy: "**")
        var t = Text("")
        for (i, part) in parts.enumerated() where !part.isEmpty {
            t = t + (i % 2 == 1 ? Text(part).font(LAType.secondaryStrong) : Text(part))
        }
        return t
    }
}

struct ThayThinking: View {
    let label: String
    @State private var on = false
    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { k in
                    Circle().fill(LAColor.acc).frame(width: 6, height: 6)
                        .opacity(on ? 1 : 0.3)
                        .animation(.easeInOut(duration: 0.6).repeatForever().delay(Double(k) * 0.2), value: on)
                }
            }
            Text(label).font(LAType.label).foregroundColor(LAColor.ink2)
        }
        .onAppear { on = true }
        .accessibilityElement(children: .ignore).accessibilityLabel(label)
    }
}

private struct ThayCopyAction: View {
    let text: String
    @State private var copied = false
    var body: some View {
        Button {
            UIPasteboard.general.string = text
            copied = true
        } label: {
            Text(copied ? "Đã chép" : "Sao chép").font(LAType.label).foregroundColor(LAColor.ink2).padding(.horizontal, 10).frame(minHeight: 36)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Thẻ Hỏi Thầy ở Trang chủ (Android AskCard)

/// Avatar, lời mời theo ngày, gợi ý một hàng vuốt ngang (chữ lớn: xuống dòng), ô gõ câu hỏi luôn có.
struct HomeAskCard: View {
    let sheet: HomeSheet
    /// Trang chủ: lời Thầy về giờ xuất hành, hướng (askQuote Android). Chi tiết ngày đã có giờ, hướng ở thẻ trên nên chỉ mời hỏi.
    var showQuote = true
    let onAsk: (String) -> Void
    @ObservedObject private var profile = ProfileStore.shared
    @Environment(\.dynamicTypeSize) private var dts
    @State private var text = ""

    private var quote: Text {
        let parts = HomeAsk.shared.quote(jd: sheet.jd, todayJd: AppZone.todayJd(), hour: Int32(AppZone.hour()),
                                         birthYear: profile.birthYear.map { KotlinInt(int: Int32($0)) })
        return parts.reduce(Text("")) { acc, p in
            switch p.tone {
            case 1: return acc + Text(p.text).bold().foregroundColor(LAColor.lunar)
            case 2: return acc + Text(p.text).bold().foregroundColor(LAColor.red)
            default: return acc + Text(p.text).foregroundColor(LAColor.ink)
            }
        }
    }

    private var asks: [String] {
        if sheet.isToday { return ThayChat.defaultAsk }
        let s = LunarCalendar.shared.jdToDate(jd: sheet.jd)
        return ["Ngày \(s.day)/\(s.month) có hợp làm việc lớn không?", "Ngày \(s.day)/\(s.month) giờ nào tốt để xuất hành?", "Năm nay tuổi tôi cần lưu ý gì?"]
    }

    var body: some View {
        let large = dts >= .xxxLarge
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                ThayAvatar(size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("Thầy Lão Đại").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        Text("bàn theo ngày\(profile.birthYear != nil ? " và tuổi" : "") của bạn").font(LAType.meta).foregroundColor(LAColor.ink3)
                    }
                    if showQuote {
                        quote.font(LAType.secondary).fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text("Còn điều gì băn khoăn về ngày này, cứ hỏi Thầy.").font(LAType.secondary).foregroundColor(LAColor.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            if large {
                FlowLayout(hSpacing: 8, vSpacing: 8) { ForEach(asks, id: \.self) { q in chip(q) } }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) { ForEach(asks, id: \.self) { q in chip(q) } }.padding(.horizontal, 16)
                }
                .padding(.horizontal, -16)
            }
            HStack(spacing: 4) {
                TextField("Hỏi Thầy điều khác…", text: $text)
                    .font(LAType.secondary).foregroundColor(LAColor.ink)
                    .submitLabel(.send)
                    .onSubmit(send)
                    .accessibilityLabel("Câu hỏi cho Thầy Lão Đại")
                Button(action: send) {
                    Image(systemName: "paperplane.fill").font(.system(size: 16)).foregroundColor(.white)
                        .frame(width: 40, height: 40).background(Circle().fill(LAColor.accFill))
                }
                .buttonStyle(.plain).frame(width: 48, height: 48).accessibilityLabel("Gửi câu hỏi")
            }
            .padding(.leading, 16).padding(.trailing, 4).padding(.vertical, 4)
            .background(Capsule().fill(LAColor.paper2))
        }
        .card()
    }

    private func send() {
        let q = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        text = ""
        onAsk(q)
    }

    private func chip(_ q: String) -> some View {
        Button { onAsk(q) } label: {
            Text(q).font(LAType.secondaryMedium).foregroundColor(LAColor.acc)
                .padding(.horizontal, 14).padding(.vertical, 12).frame(minHeight: 48)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(LAColor.accContainer))
                .fixedSize(horizontal: !(dts >= .xxxLarge), vertical: true)
        }
        .buttonStyle(.plain)
    }
}


// MARK: - Nút Thầy nổi (Android ThayFloat, PublishThay)

/// Nút Thầy nổi góc dưới phải trên các màn tra cứu: chạm mở Thầy kèm bối cảnh của màn (tên màn, gợi ý, đoạn bối cảnh).
/// Nhấn giữ: ẩn hôm nay.
private struct ThayFloat: ViewModifier {
    let screen: String
    let suggestions: [String]
    let extra: () -> String
    @State private var open = false
    @AppStorage("thay.hideDay") private var hideDay = -1
    @AppStorage("settings.showThay") private var showThay = true

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottomTrailing) {
                if showThay && hideDay != Int(AppZone.todayJd()) && UserDefaults.standard.string(forKey: "qa_thay_float") != "off" {
                    Button { open = true } label: {
                        ThayAvatar(size: 52)
                            .padding(3)
                            .background(Circle().fill(LAColor.paper))
                            .overlay(Circle().stroke(LAColor.lunar.opacity(0.45), lineWidth: 1.5))
                            .shadow(color: Color.black.opacity(0.18), radius: 8, y: 3)
                    }
                    .buttonStyle(.plain)
                    .padding(.trailing, 16).padding(.bottom, 20)
                    .accessibilityLabel("Hỏi Thầy Lão Đại về màn này")
                    .contextMenu {
                        Button("Ẩn hôm nay") { hideDay = Int(AppZone.todayJd()) }
                    }
                }
            }
            .fullScreenCover(isPresented: $open) {
                NavigationStack { ThayView(screen: screen, suggestions: suggestions, extra: extra) }
            }
    }
}

extension View {
    /// Gắn nút Thầy nổi cho màn [screen]; [extra] dựng bối cảnh lúc mở (đọc trạng thái mới nhất của màn).
    func thayFloat(_ screen: String, suggestions: [String] = [], extra: @escaping () -> String = { "" }) -> some View {
        modifier(ThayFloat(screen: screen, suggestions: suggestions, extra: extra))
    }
}

// MARK: - Thầy ghi nhớ (Android LaoDaiMemory, ThayMemoryDialog)

/// Ghi nhớ Thầy rút ra từ cuộc trò chuyện (dòng "§nhớ:"), lưu trên máy; tắt thì Thầy chỉ biết hồ sơ.
final class ThayMemoryStore: ObservableObject {
    static let shared = ThayMemoryStore()
    private let d = UserDefaults.standard
    private let key = "laodai.notes"
    private let onKey = "laodai.memory"
    @Published private(set) var notes: [ThayMemory.Note] = []
    @Published var on: Bool { didSet { d.set(on, forKey: onKey) } }

    private init() {
        on = d.object(forKey: onKey) as? Bool ?? true
        notes = ThayMemory.shared.decode(raw: d.string(forKey: key) ?? "[]")
        if d.string(forKey: "qa_thay_memory") == "1" && notes.isEmpty {
            notes = [ThayMemory.Note(day: "2026-12-08", text: "Đang tính chuyển nhà đầu năm 2027"),
                     ThayMemory.Note(day: "2026-12-05", text: "Mẹ sắp mổ mắt, muốn chọn ngày")]
        }
    }

    var raw: String { ThayMemory.shared.encode(list: notes) }

    private func save(_ list: [ThayMemory.Note]) {
        notes = list
        d.set(ThayMemory.shared.encode(list: list), forKey: key)
    }

    /// Lấy các dòng "§nhớ:" trong lời Thầy (chỉ khi đang bật ghi nhớ).
    func learn(_ text: String, question: String) {
        guard on else { return }
        let found = ThayMemory.shared.notesOf(text: text)
        if found.isEmpty { return }
        let s = LunarCalendar.shared.jdToDate(jd: AppZone.todayJd())
        let day = String(format: "%04d-%02d-%02d", Int(s.year), Int(s.month), Int(s.day))
        save(ThayMemory.shared.add(existing: notes, texts: found, question: question, today: day))
    }

    func remove(at i: Int) { save(ThayMemory.shared.remove(existing: notes, index: Int32(i))) }
    func clear() { save([]) }

    /// Gộp từ tệp sao lưu: thêm điều chưa có, giữ tối đa 10.
    func merge(raw: String) {
        let incoming = ThayMemory.shared.decode(raw: raw)
        let have = Set(notes.map { $0.text.lowercased() })
        let add = incoming.filter { !have.contains($0.text.lowercased()) }
        if add.isEmpty { return }
        save(Array((notes + add).sorted { $0.day > $1.day }.prefix(Int(ThayMemory.shared.MAX_NOTES))))
    }
}

struct ThayMemorySheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = ThayMemoryStore.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Thầy ghi nhớ").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Đóng") { dismiss() }.font(LAType.secondaryStrong).foregroundColor(LAColor.ink2).frame(minHeight: 44)
            }
            Text(ThayMemory.shared.intro(memory: store.on)).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if store.on && store.notes.isEmpty {
                        Text(ThayMemory.shared.EMPTY).font(LAType.secondary).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
                    }
                    if store.on {
                        ForEach(Array(store.notes.enumerated()), id: \.offset) { i, n in
                            HStack(alignment: .center, spacing: 8) {
                                Text(n.text).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                                Button("Xóa") { store.remove(at: i) }.font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(minWidth: 44, minHeight: 44)
                                    .accessibilityLabel("Xóa ghi nhớ: \(n.text)")
                            }
                            if i < store.notes.count - 1 { Rectangle().fill(LAColor.line).frame(height: 1) }
                        }
                    }
                }
            }
            HStack(spacing: 16) {
                if store.on && !store.notes.isEmpty {
                    Button("Xóa hết") { store.clear() }.font(LAType.secondaryStrong).foregroundColor(LAColor.ink2).frame(minHeight: 44)
                }
                Spacer()
                Button(store.on ? "Tắt ghi nhớ" : "Bật ghi nhớ") { store.on.toggle() }.font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(minHeight: 44)
            }
        }
        .padding(20)
        .background(LAColor.paper.ignoresSafeArea())
    }
}
