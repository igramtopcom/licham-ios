import SwiftUI
import LichAmCore

/// Một lời Thầy đã lưu (cùng khóa JSON với ThayBook Android: id, at, q, a, p, t, s).
struct ThayBookEntry: Codable, Identifiable, Hashable {
    let id: String
    let at: Int64
    let q: String
    let a: String
    var p: String?
    let t: String
    var s: String? = nil
}

/// Sổ lời Thầy (TH1, miễn phí): lời người dùng bấm Lưu, giữ trên máy (xem lại không cần mạng), không mất khi bắt đầu cuộc mới.
final class ThayBookStore: ObservableObject {
    static let shared = ThayBookStore()
    private let key = "thaybook.items"
    @Published private(set) var entries: [ThayBookEntry] = []

    private init() {
        if let data = UserDefaults.standard.string(forKey: key)?.data(using: .utf8),
           let list = try? JSONDecoder().decode([ThayBookEntry].self, from: data) {
            entries = list.sorted { $0.at > $1.at }
        }
        if UserDefaults.standard.string(forKey: "qa_thay_book") == "demo" && entries.isEmpty { entries = Self.demo }
    }

    func isSaved(_ q: String, _ a: String) -> Bool { let id = ThayBookText.shared.idOf(question: q, answer: a); return entries.contains { $0.id == id } }

    /// Lưu một lời; trả về false nếu sổ đã đầy.
    @discardableResult func save(question: String, answer: String, screen: String) -> Bool {
        let tb = ThayBookText.shared
        let id = tb.idOf(question: question, answer: answer)
        if entries.contains(where: { $0.id == id }) { return true }
        if entries.count >= Int(tb.MAX) { return false }
        let e = ThayBookEntry(id: id, at: Int64(Date().timeIntervalSince1970 * 1000), q: question.trimmingCharacters(in: .whitespacesAndNewlines),
                              a: answer.trimmingCharacters(in: .whitespacesAndNewlines),
                              p: tb.personOf(question: question, screen: screen, family: FamilyStore.shared.members),
                              t: tb.topicOf(question: question, screen: screen).code, s: screen)
        entries.insert(e, at: 0)
        write()
        return true
    }

    func remove(_ id: String) { entries.removeAll { $0.id == id }; write() }

    /// Gộp sổ từ tệp sao lưu: chỉ thêm lời chưa có, giữ tối đa 500 lời mới nhất.
    func merge(json: String) {
        guard let data = json.data(using: .utf8), let list = try? JSONDecoder().decode([ThayBookEntry].self, from: data) else { return }
        let have = Set(entries.map { $0.id })
        let add = list.filter { !have.contains($0.id) && !$0.a.isEmpty }
        guard !add.isEmpty else { return }
        entries = Array((entries + add).sorted { $0.at > $1.at }.prefix(Int(ThayBookText.shared.MAX)))
        write()
    }

    private func write() {
        if let d = try? JSONEncoder().encode(entries), let s = String(data: d, encoding: .utf8) { UserDefaults.standard.set(s, forKey: key) }
    }

    private static let demo: [ThayBookEntry] = [
        ThayBookEntry(id: "demo1", at: 1_765_300_000_000, q: "Tháng sau cưới cho con gái, nên chọn ngày nào?", a: "Con xem ngày **Thứ Bảy 16/1/2027** (mùng 8 tháng Chạp), ngày Hoàng đạo, hợp tuổi cả hai. Giờ đón dâu đẹp: 7h–9h (giờ Thìn).", p: "Lan", t: "cuoi"),
        ThayBookEntry(id: "demo2", at: 1_765_200_000_000, q: "Rằm tháng Chạp cúng gì?", a: "Mâm cúng rằm gồm hương, hoa, quả, trầu cau, xôi chè. Thắp hương trước 12h trưa.", p: nil, t: "cung"),
    ]
}

/// Sổ lời Thầy: các lời đã lưu, xem không cần mạng. Lọc theo người hoặc việc, tìm theo chữ, xóa một mục (hỏi trước), gửi chữ một mục.
struct ThayBookView: View {
    @ObservedObject private var store = ThayBookStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var sel = "all"
    @State private var confirm: ThayBookEntry?

    var body: some View {
        let tb = ThayBookText.shared
        let shown = store.entries.filter { e in
            (sel == "all" || (sel.hasPrefix("p:") ? e.p == String(sel.dropFirst(2)) : e.t == String(sel.dropFirst(2))))
                && tb.matches(question: e.q, answer: e.a, person: e.p, query: query)
        }
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if store.entries.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "book.closed").font(.system(size: 36)).foregroundColor(LAColor.ink3)
                            Text("Sổ còn trống").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                            Text("Bấm Lưu dưới lời Thầy để giữ lại, xem lại khi không có mạng.").font(LAType.secondary).foregroundColor(LAColor.ink2).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity).padding(.top, 60)
                    } else {
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass").foregroundColor(LAColor.ink3)
                            TextField("Tìm trong sổ", text: $query).font(LAType.secondary).accessibilityLabel("Tìm trong Sổ lời Thầy")
                            if !query.isEmpty {
                                Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundColor(LAColor.ink3) }.accessibilityLabel("Xóa chữ tìm")
                            }
                        }
                        .padding(.horizontal, 14).frame(minHeight: 48).background(Capsule().fill(LAColor.paper2))
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) { ForEach(filters, id: \.0) { f in chip(f.0, f.1) } }
                        }
                        if shown.isEmpty {
                            Text("Không có lời nào khớp.").font(LAType.secondary).foregroundColor(LAColor.ink2).frame(maxWidth: .infinity).padding(.top, 24)
                        }
                        ForEach(shown) { e in ThayBookCard(e: e) { confirm = e } }
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
            }
            .background(LAColor.bg.ignoresSafeArea())
            .navigationTitle("Sổ lời Thầy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Đóng") { dismiss() } } }
            .alert("Xóa lời này khỏi sổ?", isPresented: Binding(get: { confirm != nil }, set: { if !$0 { confirm = nil } })) {
                Button("Xóa", role: .destructive) { if let e = confirm { store.remove(e.id) }; confirm = nil }
                Button("Hủy", role: .cancel) { confirm = nil }
            } message: { Text("Xóa rồi thì không lấy lại được.") }
        }
    }

    /// Nút lọc có trong sổ: người (nhiều lời trước), rồi việc (theo thứ tự).
    private var filters: [(String, String)] {
        var counts: [String: Int] = [:]
        store.entries.compactMap { $0.p }.forEach { counts[$0, default: 0] += 1 }
        let people = counts.sorted { $0.value > $1.value }.map { ("p:" + $0.key, $0.key) }
        let topics = ThayBookText.shared.topics().filter { t in store.entries.contains { $0.t == t.code } }.map { ("t:" + $0.code, $0.label) }
        return [("all", "Tất cả")] + people + topics
    }

    private func chip(_ id: String, _ label: String) -> some View {
        let on = id == sel
        return Button { sel = id } label: {
            Text(label).font(on ? LAType.secondaryStrong : LAType.secondary).foregroundColor(on ? .white : LAColor.ink2)
                .padding(.horizontal, 14).frame(minHeight: 44)
                .background(Capsule().fill(on ? LAColor.accFill : LAColor.paper))
                .overlay(Capsule().stroke(on ? Color.clear : LAColor.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

private struct ThayBookCard: View {
    let e: ThayBookEntry
    let onDelete: () -> Void
    @State private var open = false

    var body: some View {
        let short = Self.short(e.a)
        VStack(alignment: .leading, spacing: 6) {
            Text(meta).font(LAType.label).foregroundColor(LAColor.ink3)
            Text(e.q.isEmpty ? "Lời Thầy" : e.q).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
            ThayRichText(text: open || short == nil ? e.a : short!)
            HStack(spacing: 4) {
                if short != nil { action(open ? "Thu gọn" : "Xem hết") { open.toggle() } }
                ThayBookShareButton(e: e, date: date)
                action("Xóa", onDelete)
            }
        }
        .padding(.horizontal, 14).padding(.top, 12).padding(.bottom, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.paper))
    }

    private var date: String {
        let d = Date(timeIntervalSince1970: TimeInterval(e.at) / 1000)
        let c = Calendar(identifier: .gregorian).dateComponents(in: TimeZone.current, from: d)
        return "\(c.day ?? 1)/\(c.month ?? 1)/\(String(c.year ?? 2026))"
    }

    private var meta: String {
        let topic = ThayBookText.shared.topic(code: e.t)
        return [date, topic == .khac ? nil : topic.label, e.p].compactMap { $0 }.joined(separator: " · ")
    }

    private func action(_ t: String, _ f: @escaping () -> Void) -> some View {
        Button(action: f) { Text(t).font(LAType.label).foregroundColor(LAColor.ink2).padding(.horizontal, 10).frame(minHeight: 40) }.buttonStyle(.plain)
    }

    /// Lời dài: giữ các đoạn đầu (tới khoảng 320 chữ), còn lại bấm "Xem hết". Ngắn thì nil.
    static func short(_ a: String) -> String? {
        let t = a.trimmingCharacters(in: .whitespacesAndNewlines)
        guard t.count > 420 else { return nil }
        var out = ""
        for p in t.components(separatedBy: "\n\n") {
            if !out.isEmpty && out.count + p.count > 320 { break }
            if !out.isEmpty { out += "\n\n" }
            out += p
        }
        if out.count > 420 { out = String(out.prefix(320)) }
        return out.count >= t.count ? nil : out.trimmingCharacters(in: .whitespaces) + " …"
    }
}

// MARK: - Thẻ ảnh một lời Thầy (renderCard Android)

/// Thẻ dọc 9:16 cùng nền sơn mài với thẻ Bản đồ sao: câu hỏi, lời Thầy (căn trái, gạch đầu dòng), ngày trả lời.
struct ThayBookShareCard: View {
    let q: String
    let answer: String
    let date: String
    var body: some View {
        ShareCardFrame(eyebrow: "Lời Thầy Lão Đại", footer: "Lịch Âm · Thầy Lão Đại") {
            if !q.isEmpty {
                Text("“\(q)”").font(ShareInk.font(15.3, .bold)).foregroundColor(ShareInk.cream).lineSpacing(3)
                    .lineLimit(4).minimumScaleFactor(0.7).fixedSize(horizontal: false, vertical: true)
            }
            ShareDivider()
            Text(ThayBookText.shared.cardAnswer(a: answer, max: 700)).font(ShareInk.font(12.7)).foregroundColor(ShareInk.cream).lineSpacing(3.5)
                .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading).minimumScaleFactor(0.6)
            Text("Thầy trả lời ngày \(date) · để tham khảo").font(ShareInk.font(10, .medium)).foregroundColor(ShareInk.gold).padding(.top, 14)
        }
    }
}

/// Nút "Gửi ảnh" trong Sổ: dựng ảnh khi bấm, gửi kèm chữ ngắn.
struct ThayBookShareButton: View {
    let e: ThayBookEntry
    let date: String
    @State private var item: SlipShare?
    var body: some View {
        Button {
            if let img = ShareRender.image(ThayBookShareCard(q: e.q.trimmingCharacters(in: .whitespacesAndNewlines), answer: e.a, date: date)) {
                item = SlipShare(image: img, text: "Lời Thầy Lão Đại, app Lịch Âm", title: "Lời Thầy")
            }
        } label: {
            Text("Gửi ảnh").font(LAType.label).foregroundColor(LAColor.ink2).padding(.horizontal, 10).frame(minHeight: 40)
        }
        .buttonStyle(.plain)
        .sheet(item: $item) { it in SlipShareSheet(share: it) }
        // CI: qa_share_card "thay" mở thẻ của lời đầu sổ.
        .fullScreenCover(isPresented: .constant(UserDefaults.standard.string(forKey: "qa_share_card") == "thay" && ThayBookStore.shared.entries.first?.id == e.id)) {
            GeometryReader { g in
                ThayBookShareCard(q: e.q, answer: e.a, date: date).scaleEffect(min(g.size.width / 360, g.size.height / 640)).frame(width: g.size.width, height: g.size.height)
            }
            .background(Color.black.ignoresSafeArea())
        }
    }
}
