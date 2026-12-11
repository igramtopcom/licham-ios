import SwiftUI
import LichAmCore

// Lá số tử vi (Android ui/laso, docs/design/la-so-v1): danh sách lá → nhập ngày giờ sinh → lá số (Luận giải | Lá số 12 cung) → chương, cung.
// Bản miễn phí (SPEC-033 §2): phần mở đầu, chương 1, đại vận hiện tại, tiểu vận năm nay, một câu cho mỗi cung, lưới 12 cung đủ sao.
// Bản đầy đủ (Plus hoặc mua lá): mọi chương, mức từng cung, dải đại vận, tiểu vận năm nay và năm tới. Nhóm Tử vi dùng nâu đồng.
// Lời, chọn sao trong ô, dòng thiên bàn ở core laso/LaSoUi. Chưa có ở iOS: sinh ở nước ngoài, câu hỏi riêng.

private let lsFill = LAColor.dyn(0x945700, 0xF0BE5C)
private let lsOnFill = LAColor.dyn(0xFFFFFF, 0x2A1C05)
private let tb = LAColor.dyn(0xEFE4CC, 0x2A2419)
private let tbInk = LAColor.dyn(0x3A2A12, 0xEDE0C2)
private let tbInk2 = LAColor.dyn(0x6E5A3A, 0xBFAE8A)
private let tbTitle = LAColor.dyn(0x7A5812, 0xE6C27A)
private let gridLine = LAColor.dyn(0xCDBB94, 0x4A4334)
private let cellSel = LAColor.dyn(0xF1E6CC, 0x3A3222)
private let cellTp = LAColor.dyn(0xF8F1E1, 0x2A261F)

/// "**đậm**" → Text (bài luận đánh dấu chữ đậm bằng hai dấu sao).
func lsMd(_ s: String, bold: Color? = nil) -> Text {
    var out = Text("")
    for (i, part) in s.components(separatedBy: "**").enumerated() {
        if i % 2 == 1 {
            var t = Text(part).bold()
            if let bold { t = t.foregroundColor(bold) }
            out = out + t
        } else {
            out = out + Text(part)
        }
    }
    return out
}

/// Mức thuận lợi (0 thuận, 1 bình thường, 2 cần lưu tâm, 3 nhiều thử thách): xanh, xám, hổ phách, đất nung.
func lsLevelColor(_ l: Int32) -> Color {
    switch l {
    case 0: return LAColor.acc
    case 1: return LAColor.ink2.opacity(0.55)
    case 2: return LAColor.dyn(0xC08A3E, 0xE0B060)
    default: return LAColor.dyn(0xB0603A, 0xE39A72)
    }
}

private func hoaColor(_ k: Int32) -> Color {
    switch k {
    case 0: return LAColor.acc
    case 1: return LAColor.lunar
    case 2: return LAColor.dyn(0x2F5F8F, 0x8DB4E2)
    default: return LAColor.ink
    }
}

// MARK: - Lưu trên máy

struct LSRecord: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var rel: String
    var male: Bool
    var y: Int
    var m: Int
    var d: Int
    /// Giờ đồng hồ 0..23; -1 là chưa rõ giờ.
    var hour: Int
    var minute: Int
    /// "vn" (miền Bắc, miền Trung), "vn_s" (miền Nam: giờ chuẩn trước 1975 khác), "abroad:<múi giờ>" (sinh ở nước ngoài).
    var place: String
    /// Sinh ở nước ngoài: quy giờ sinh về giờ Việt Nam (mặc định giữ giờ đồng hồ nơi sinh, như Android).
    var toVn: Bool? = nil
    /// Cách xưng hô trong bài (mã LaSoStory.Address); nil là tự động theo tuổi.
    var addr: String? = nil

    var dateText: String { "\(d)/\(m)/\(y)" }
    var hourText: String { hour < 0 ? "chưa rõ giờ" : "giờ \(LaSoUi.shared.CHI[Int(LaSoUi.shared.chiOfHour(h: Int32(hour)))])" }
    var line: String { "\(male ? "Nam" : "Nữ") · \(dateText) · \(hourText)" }
    var relLabel: String { lsRelations.first { $0.0 == rel }?.1 ?? "" }

    func input(_ viewYear: Int32) -> LaSoInput {
        if place.hasPrefix("abroad:") {
            var off: Int32 = 420
            if toVn == true, hour >= 0, let tz = TimeZone(identifier: String(place.dropFirst(7))) {
                var cal = Calendar(identifier: .gregorian)
                cal.timeZone = tz
                if let dt = cal.date(from: DateComponents(year: y, month: m, day: d, hour: hour, minute: minute)) { off = Int32(tz.secondsFromGMT(for: dt) / 60) }
            }
            return LaSoUi.shared.inputAbroad(name: name, male: male, year: Int32(y), month: Int32(m), day: Int32(d), hour: Int32(hour), minute: Int32(minute),
                                             offsetMinutes: off, viewYear: viewYear)
        }
        return LaSoUi.shared.input(name: name, male: male, year: Int32(y), month: Int32(m), day: Int32(d), hour: Int32(hour), minute: Int32(minute), place: place, viewYear: viewYear)
    }
    func chart(_ viewYear: Int32 = lsViewYear()) -> Chart { LaSoUi.shared.chart(input: input(viewYear)) }
    /// Khóa quyền: theo ngày sinh dương và giới tính như Android (sửa tên, giờ sinh không mất lá đã mua).
    var item: String { PItem.laso(y, m, d, male: male) }
}

let lsRelations: [(String, String)] = [("self", "Bản thân"), ("bo", "Bố"), ("me", "Mẹ"), ("vo", "Vợ"), ("chong", "Chồng"), ("con", "Con"), ("khac", "Người khác")]

func lsViewYear() -> Int32 { LaSoUi.shared.viewYear(todayJd: AppZone.todayJd()) }

final class LSStore: ObservableObject {
    static let shared = LSStore()
    private let d = UserDefaults.standard
    @Published var list: [LSRecord] { didSet { if let data = try? JSONEncoder().encode(list) { d.set(data, forKey: "laso.list") } } }
    @Published var read: [String: [Int]] { didSet { d.set(read, forKey: "laso.read") } }
    @Published var introSeen: Bool { didSet { d.set(introSeen, forKey: "laso.introSeen") } }

    private init() {
        let d = UserDefaults.standard
        // CI: qa_laso seed có một lá mẫu (Nguyễn Văn An, 15/4/1990, giờ Thìn); empty là chưa có lá nào.
        switch d.string(forKey: "qa_laso") {
        case "seed", "family":
            var r = [LSRecord(id: "seed", name: "Nguyễn Văn An", rel: "self", male: true, y: 1990, m: 4, d: 15, hour: 8, minute: 0, place: "vn"),
                     LSRecord(id: "seed2", name: "Trần Thị Lan", rel: "me", male: false, y: 1962, m: 9, d: 2, hour: -1, minute: 0, place: "vn_s")]
            // family: thêm lá vợ có giờ sinh, để thẻ Đặt cạnh lá số người nhà có phần đặt cạnh.
            if d.string(forKey: "qa_laso") == "family" { r.append(LSRecord(id: "seed3", name: "Phạm Thị Hoa", rel: "vo", male: false, y: 1992, m: 7, d: 21, hour: 10, minute: 0, place: "vn")) }
            d.set(try? JSONEncoder().encode(r), forKey: "laso.list")
            d.set(d.string(forKey: "qa_ls_read") == "1" ? ["seed": [0, 1]] : [String: [Int]](), forKey: "laso.read")
            d.set(d.string(forKey: "qa_ls_intro") != "1", forKey: "laso.introSeen")
        case "empty":
            d.removeObject(forKey: "laso.list"); d.removeObject(forKey: "laso.read"); d.set(false, forKey: "laso.introSeen")
        default: break
        }
        list = d.data(forKey: "laso.list").flatMap { try? JSONDecoder().decode([LSRecord].self, from: $0) } ?? []
        read = d.dictionary(forKey: "laso.read") as? [String: [Int]] ?? [:]
        introSeen = d.bool(forKey: "laso.introSeen")
    }

    func record(_ id: String) -> LSRecord? { list.first { $0.id == id } }
    func save(_ r: LSRecord) {
        // Lá số đã mua mà sửa ngày sinh, giới tính: chuyển quyền sang khóa mới (tối đa Premium.lasoRebinds lần mỗi lá).
        if let old = record(r.id), old.item != r.item { Premium.shared.rebindLaso(old.item, r.item) }
        if let i = list.firstIndex(where: { $0.id == r.id }) { list[i] = r } else { list.append(r) }
    }
    func remove(_ id: String) { list.removeAll { $0.id == id }; read[id] = nil }
    /// Lá số của app cũ (laso_list, Android LaSoStore.importLegacy): mã "legacy" + vị trí, lá đầu là Bản thân nếu chưa có lá nào. Trả số lá thêm.
    func importLegacy(_ old: [LegacyIos.LegacyLaso]) -> Int {
        var out = list
        var n = 0
        for o in old where !out.contains(where: { $0.id == "legacy\(o.index)" }) {
            out.append(LSRecord(id: "legacy\(o.index)", name: o.name, rel: out.isEmpty ? "self" : "khac", male: o.male, y: Int(o.year), m: Int(o.month), d: Int(o.day),
                                hour: Int(o.hour), minute: Int(o.minute), place: "vn"))
            n += 1
        }
        if n > 0 { list = out }
        return n
    }
    func markRead(_ id: String, _ n: Int) {
        var s = read[id] ?? []
        if !s.contains(n) { s.append(n); read[id] = s }
    }
}

/// Lời luận (laso_text.json): nạp ở luồng nền một lần; bài luận từng lá soạn ở luồng nền rồi giữ lại.
final class LSText: ObservableObject {
    static let shared = LSText()
    @Published private(set) var text: LaSoText?
    @Published private(set) var failed = false
    @Published private var stories: [String: LaSoStory.Story] = [:]
    private var loading = false
    private var pending = Set<String>()

    func load() {
        guard text == nil, !loading else { return }
        loading = true
        DispatchQueue.global(qos: .userInitiated).async {
            let t = Bundle.main.url(forResource: "laso_text", withExtension: "json")
                .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
                .map { LaSoUi.shared.loadText(json: $0) }
            DispatchQueue.main.async { self.text = t; self.failed = t == nil; self.loading = false }
        }
    }

    private func key(_ r: LSRecord) -> String { "\(r.id)|\(r.name)|\(r.male)|\(r.y)|\(r.m)|\(r.d)|\(r.hour)|\(r.minute)|\(r.place)|\(r.toVn ?? false)|\(r.addr ?? "")" }

    func story(_ r: LSRecord) -> LaSoStory.Story? {
        let k = key(r)
        if let s = stories[k] { return s }
        guard let text, !pending.contains(k) else { return nil }
        pending.insert(k)
        DispatchQueue.global(qos: .userInitiated).async {
            let s = LaSoUi.shared.storyAs(text: text, c: r.chart(), todayJd: AppZone.todayJd(), addr: r.addr ?? "AUTO")
            DispatchQueue.main.async { self.stories[k] = s; self.pending.remove(k) }
        }
        return nil
    }
}

// MARK: - Màn chính

struct LaSoView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = LSStore.shared
    @ObservedObject private var text = LSText.shared
    @State private var stack: [String] = {
        let s = UserDefaults.standard.string(forKey: "qa_ls_screen")
        return ["list"] + (s.map { $0.components(separatedBy: ">") } ?? [])
    }()
    @State private var forward = true

    /// Đi tới, lùi trang con có hiệu ứng trượt: đặt hướng trước, đổi chồng ở nhịp sau để trang cũ kịp nhận hướng rời đi.
    private func push(_ k: String) { move(true) { $0.append(k) } }
    private func pop() { guard stack.count > 1 else { return }; move(false) { $0.removeLast() } }
    private func move(_ f: Bool, _ change: @escaping (inout [String]) -> Void) {
        forward = f
        DispatchQueue.main.async { withAnimation(.easeInOut(duration: 0.28)) { change(&stack) } }
    }

    private var title: String {
        let top = stack.last ?? "list"
        if top == "new" { return "Lập lá số" }
        if top.hasPrefix("edit:") { return "Sửa lá số" }
        if top.hasPrefix("story:") { return "Bài luận" }
        if top.hasPrefix("palace:") { return "Cung" }
        if top.hasPrefix("year:") { return "Tiểu vận" }
        if top.hasPrefix("export:") { return "Tải lá số" }
        if top.hasPrefix("legacy:") { return "Bản luận cũ, để tham khảo" }
        return "Lá số tử vi"
    }

    var body: some View {
        VStack(spacing: 0) {
            TVHeader(title: title) { if stack.count > 1 { pop() } else { dismiss() } }
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Color.clear.frame(height: 0).id("top")
                        LSPage(top: stack.last ?? "list", go: { push($0) }, replaceTop: { stack[stack.count - 1] = $0 },
                               back: { pop() })
                            .slidePage(String(stack.count), forward: forward)
                    }
                    .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 32)
                }
                .onChange(of: stack) { _ in proxy.scrollTo("top") }
                .onAppear {
                    if let k = UserDefaults.standard.string(forKey: "qa_ls_scroll") { DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { proxy.scrollTo(k, anchor: .top) } }
                }
            }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .innerStackNav(depth: stack.count) { pop() }
        .thayFloat("Lá số tử vi", suggestions: ["Lá số tử vi xem được những gì?", "Không nhớ giờ sinh thì lập lá số thế nào?"],
                   extra: { "Đang ở trang Lá số tử vi." })
        .onAppear { text.load() }
    }
}

private struct LSPage: View {
    let top: String
    let go: (String) -> Void
    let replaceTop: (String) -> Void
    let back: () -> Void
    @ObservedObject private var store = LSStore.shared

    var body: some View {
        let p = top.components(separatedBy: ":")
        if top == "new" {
            LSInput(rec: nil) { r in store.save(r); replaceTop("chart:\(r.id)") }
        } else if p.count == 2, p[0] == "edit", let r = store.record(p[1]) {
            LSInput(rec: r) { r in store.save(r); back() }
        } else if p.count >= 2, p[0] == "chart", let r = store.record(p[1]) {
            LSChartScreen(rec: r, startTab: p.count > 2 && p[2] == "grid" ? 1 : (UserDefaults.standard.string(forKey: "qa_ls_tab") == "grid" ? 1 : 0), go: go)
        } else if p.count == 3, p[0] == "story", let r = store.record(p[1]), let n = Int(p[2]) {
            LSStoryScreen(rec: r, index: n, go: go, replaceTop: replaceTop)
        } else if p.count == 3, p[0] == "palace", let r = store.record(p[1]), let k = Int(p[2]) {
            LSPalaceScreen(rec: r, start: k, go: go)
        } else if p.count == 2, p[0] == "export", let r = store.record(p[1]) {
            LSExportScreen(rec: r)
        } else if p.count == 2, p[0] == "legacy", let r = store.record(p[1]) {
            LSLegacyScreen(rec: r)
        } else if p.count == 3, p[0] == "year", let r = store.record(p[1]), let y = Int(p[2]) {
            LSYearScreen(rec: r, year: y, replaceTop: replaceTop)
        } else {
            LSList(go: go)
        }
    }
}

// MARK: - Mảnh dùng chung

private struct LSCard<C: View>: View {
    var gap: CGFloat = 10
    @ViewBuilder let content: () -> C
    var body: some View {
        VStack(alignment: .leading, spacing: gap, content: content)
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(LAColor.paper))
    }
}

private struct LSPrimary: View {
    let text: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text).font(LAType.bodyStrong).foregroundColor(lsOnFill).multilineTextAlignment(.center)
                .padding(.horizontal, 16).frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(lsFill))
        }
        .buttonStyle(.plain)
    }
}

private struct LSLink: View {
    let text: String
    var chevron = true
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(text).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar).multilineTextAlignment(.leading)
                if chevron { Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(LAColor.lunar) }
            }
            .frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct LSExpand: View {
    let text: String
    let open: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack {
                Text(text).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                Spacer()
                Image(systemName: open ? "chevron.up" : "chevron.down").font(.system(size: 13, weight: .semibold)).foregroundColor(LAColor.lunar)
            }
            .frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct LSChip: View {
    let text: String
    let on: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text).font(LAType.secondaryStrong).foregroundColor(on ? lsOnFill : LAColor.ink).lineLimit(1).minimumScaleFactor(0.85)
                .padding(.horizontal, 14).frame(minHeight: 44)
                .background(Capsule().fill(on ? lsFill : .clear))
                .overlay(Capsule().stroke(on ? .clear : LAColor.line, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }
}

private struct LSRow<C: View>: View {
    let action: () -> Void
    @ViewBuilder let content: () -> C
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                content()
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink2)
            }
            .padding(.vertical, 8).frame(minHeight: 52).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct LSDot: View {
    let level: Int32
    var body: some View { Circle().fill(lsLevelColor(level)).frame(width: 10, height: 10) }
}

private struct LSLevelTag: View {
    let t: Thuan
    var body: some View {
        HStack(spacing: 5) {
            LSDot(level: LaSoUi.shared.level(t: t))
            Text(LaSoUi.shared.levelLabel(t: t)).font(LAType.label).foregroundColor(LAColor.ink2)
        }
        .fixedSize()
    }
}

private struct LSRule: View {
    var body: some View { Rectangle().fill(LAColor.line).frame(height: 1).padding(.vertical, 4) }
}

/// Ô chữ Hán sơn mài nâu đồng của chính tinh.
private struct LSBronzeTile: View {
    let han: String
    var size: CGFloat = 40
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.29, style: .continuous).fill(HubTone.dong.fill)
            RoundedRectangle(cornerRadius: size * 0.29 - 3, style: .continuous).stroke(HubGold.opacity(0.5), lineWidth: 1).padding(3)
            Text(han).font(.system(size: size * 0.45, weight: .bold, design: .serif)).foregroundColor(HubCream)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

private struct LSHoaBadge: View {
    let label: String
    let kind: Int32
    var body: some View {
        Text(label).font(LAType.chip).foregroundColor(hoaColor(kind))
            .padding(.horizontal, 4).padding(.vertical, 1)
            .overlay(RoundedRectangle(cornerRadius: 5).stroke(hoaColor(kind), lineWidth: 1.2))
            .fixedSize()
    }
}

// MARK: - Danh sách lá số

private struct LSList: View {
    let go: (String) -> Void
    @ObservedObject private var store = LSStore.shared
    @State private var forget: LSRecord?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            LSCard(gap: 8) {
                HStack(spacing: 12) {
                    LSBronzeTile(han: "紫", size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Lá số tử vi").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        Text("Tử Vi Đẩu Số phái Việt").font(LAType.label).foregroundColor(LAColor.ink2)
                    }
                }
                Text("Mười hai cung ứng với các mặt đời sống, các sao an theo năm, tháng, ngày, giờ sinh âm lịch. Bài luận kể tính cách, gốc rễ, công việc, tình cảm và các mùa đại vận mười năm.")
                    .font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                Text("Cần ngày sinh và giờ sinh; giờ lệch một canh, lá số có thể khác hẳn.").font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
            if !store.list.isEmpty {
                LSCard(gap: 0) {
                    Text("Lá số đã lập").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader).padding(.bottom, 4)
                    ForEach(Array(store.list.enumerated()), id: \.element.id) { i, r in
                        if i > 0 { Rectangle().fill(LAColor.line).frame(height: 1) }
                        LSRow(action: { go("chart:\(r.id)") }) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(r.name.isEmpty ? "Lá số" : r.name).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                                Text((r.relLabel.isEmpty ? "" : r.relLabel + " · ") + r.line).font(LAType.label).foregroundColor(LAColor.ink2)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .contextMenu {
                            Button { go("edit:\(r.id)") } label: { Label("Sửa ngày giờ sinh", systemImage: "pencil") }
                            Button(role: .destructive) { forget = r } label: { Label("Xóa lá số", systemImage: "trash") }
                        }
                    }
                }
                Text("Nhấn giữ một lá để sửa hoặc xóa.").font(LAType.label).foregroundColor(LAColor.ink2).padding(.horizontal, 4)
            }
            LSPrimary(text: store.list.isEmpty ? "Lập lá số đầu tiên" : "Lập lá số mới") { go("new") }
            Text("Lá số để tham khảo và chiêm nghiệm, không quyết định thay bạn.").font(LAType.label).foregroundColor(LAColor.ink2).padding(.horizontal, 4)
        }
        .alert("Xóa lá số này?", isPresented: Binding(get: { forget != nil }, set: { if !$0 { forget = nil } }), presenting: forget) { r in
            Button("Để sau", role: .cancel) {}
            Button("Xóa", role: .destructive) { store.remove(r.id) }
        } message: { r in
            Text("Lá số của \(r.name.isEmpty ? "người này" : r.name) sẽ bị xóa khỏi máy. Lập lại được bất cứ lúc nào.")
        }
    }
}

// MARK: - Nhập ngày giờ sinh

private struct LSInput: View {
    let rec: LSRecord?
    let onSave: (LSRecord) -> Void
    @State private var name: String
    @State private var rel: String
    @State private var male: Bool
    @State private var d: Int
    @State private var m: Int
    @State private var y: Int
    @State private var chi: Int
    @State private var place: String
    @State private var toVn: Bool
    @State private var addr: String
    @State private var pickDate = false
    @State private var pickCity = false

    init(rec: LSRecord?, onSave: @escaping (LSRecord) -> Void) {
        self.rec = rec
        self.onSave = onSave
        let first = LSStore.shared.list.isEmpty
        let prof = ProfileStore.shared
        _name = State(initialValue: rec?.name ?? (first ? prof.name : ""))
        _rel = State(initialValue: rec?.rel ?? (first ? "self" : "khac"))
        _male = State(initialValue: rec?.male ?? (first ? prof.female != true : true))
        _d = State(initialValue: rec?.d ?? 1)
        _m = State(initialValue: rec?.m ?? 1)
        _y = State(initialValue: rec?.y ?? (first ? (prof.birthYear ?? 1990) : 1990))
        _chi = State(initialValue: rec.map { $0.hour < 0 ? -1 : Int(LaSoUi.shared.chiOfHour(h: Int32($0.hour))) } ?? -2)
        _place = State(initialValue: rec?.place ?? "vn")
        _toVn = State(initialValue: rec?.toVn ?? false)
        _addr = State(initialValue: rec?.addr ?? "AUTO")
    }

    private var ready: Bool { chi != -2 && !name.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            LSCard(gap: 10) {
                Text("Họ tên").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                TextField("Ví dụ: Nguyễn Văn An", text: $name)
                    .font(LAType.body).foregroundColor(LAColor.ink).textInputAutocapitalization(.words).autocorrectionDisabled()
                    .padding(.horizontal, 14).frame(minHeight: 52)
                    .background(RoundedRectangle(cornerRadius: 14).fill(LAColor.paper2))
                Text("Là ai với bạn").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 4)
                FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                    ForEach(lsRelations, id: \.0) { r in LSChip(text: r.1, on: rel == r.0) { rel = r.0 } }
                }
                Text("Giới tính").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 4)
                HStack(spacing: 8) {
                    LSChip(text: "Nam", on: male) { male = true }
                    LSChip(text: "Nữ", on: !male) { male = false }
                }
            }
            LSCard(gap: 10) {
                Text("Ngày sinh dương lịch").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                Button { pickDate = true } label: {
                    HStack {
                        Text("\(d)/\(m)/\(String(y))").font(LAType.dateField).foregroundColor(LAColor.ink)
                        Spacer()
                        Text("Đổi").font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                    }
                    .padding(.horizontal, 14).frame(minHeight: 56)
                    .background(RoundedRectangle(cornerRadius: 14).fill(LAColor.paper2))
                }
                .buttonStyle(.plain)
                Text(LaSoUi.shared.yearLabel(input: LSRecord(id: "", name: name, rel: rel, male: male, y: y, m: m, d: d, hour: 12, minute: 0, place: place).input(lsViewYear())).capitalizedFirst + " âm lịch")
                    .font(LAType.label).foregroundColor(LAColor.ink2)
                Text("Sinh ở").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 4)
                FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                    LSChip(text: "Miền Bắc, miền Trung", on: place == "vn") { place = "vn" }
                    LSChip(text: "Miền Nam", on: place == "vn_s") { place = "vn_s" }
                    LSChip(text: place.hasPrefix("abroad:") ? LaSoUi.shared.abroadLabel(place: place) : "Nước ngoài", on: place.hasPrefix("abroad:")) { pickCity = true }
                }
                if place.hasPrefix("abroad:") {
                    Toggle(isOn: $toVn) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Đổi sang giờ Việt Nam").font(LAType.secondary).foregroundColor(LAColor.ink)
                            Text("Mặc định app tính theo giờ đồng hồ nơi sinh; có thầy quy về giờ Việt Nam.").font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .tint(LAColor.lunar)
                } else {
                    Text("Miền Nam trước năm 1975 dùng giờ chuẩn khác; app tự quy đổi giờ sinh.").font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
            }
            LSCard(gap: 10) {
                Text("Cách xưng hô trong bài").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                    ForEach(LaSoUi.shared.addressOptions(male: male), id: \.self) { o in
                        let k = String(o.split(separator: "|")[0]), t = String(o.split(separator: "|")[1])
                        LSChip(text: t, on: addr == k) { addr = k }
                    }
                }
                Text(LaSoUi.shared.addressNote(male: male)).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
            LSCard(gap: 10) {
                Text("Giờ sinh").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                Text("Giờ sinh quyết định cung Mệnh và vị trí 12 cung. Chưa rõ thì vẫn lập được, bổ sung sau.").font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(0..<12, id: \.self) { h in
                        LSChip(text: LaSoUi.shared.HOURS[h], on: chi == h) { chi = h }
                    }
                }
                LSChip(text: "Chưa rõ giờ sinh", on: chi == -1) { chi = -1 }
            }
            LSPrimary(text: rec == nil ? "Lập lá số" : "Lưu thay đổi") {
                guard ready else { return }
                onSave(LSRecord(id: rec?.id ?? UUID().uuidString, name: name.trimmingCharacters(in: .whitespaces), rel: rel, male: male, y: y, m: m, d: d,
                                hour: chi < 0 ? -1 : Int(LaSoUi.shared.hourOfChi(chi: Int32(chi))), minute: 0, place: place,
                                toVn: place.hasPrefix("abroad:") && toVn ? true : nil, addr: addr == "AUTO" ? nil : addr))
            }
            .opacity(ready ? 1 : 0.45)
            // Lá số đã mua mà sửa ngày sinh, giới tính: quyền chuyển theo (tối đa 2 lần); hết lượt thì báo trước khi lưu (LaSoFlow Android).
            if let old = rec?.item, Premium.shared.owns(old), PItem.laso(y, m, d, male: male) != old, Premium.shared.rebindsLeft(old) <= 0 {
                Text("Lá số đã mua được đổi ngày sinh tối đa \(Premium.lasoRebinds) lần. Lần này cần mở lại.")
                    .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            }
            if !ready {
                Text(name.trimmingCharacters(in: .whitespaces).isEmpty ? "Nhập họ tên để lập lá số." : "Chọn giờ sinh, hoặc Chưa rõ giờ sinh.")
                    .font(LAType.label).foregroundColor(LAColor.ink2).padding(.horizontal, 4)
            }
        }
        .sheet(isPresented: $pickCity) { LSCitySheet { place = "abroad:" + $0 } }
        .sheet(isPresented: $pickDate) {
            ZBirthSheet(start: LunarCalendar.shared.jdFromDate(day: Int32(d), month: Int32(m), year: Int32(y)), showSign: false, action: "Chọn ngày này") { jd in
                let s = LunarCalendar.shared.jdToDate(jd: jd)
                d = Int(s.day); m = Int(s.month); y = Int(s.year)
            }
        }
    }
}


// MARK: - Lá số

private struct LSChartScreen: View {
    let rec: LSRecord
    let go: (String) -> Void
    @State private var tab: Int
    @ObservedObject private var text = LSText.shared
    @ObservedObject private var store = LSStore.shared
    @ObservedObject private var premium = Premium.shared

    init(rec: LSRecord, startTab: Int, go: @escaping (String) -> Void) {
        self.rec = rec
        self.go = go
        _tab = State(initialValue: startTab)
    }

    var body: some View {
        let c = rec.chart()
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(rec.name.isEmpty ? "Lá số" : rec.name).font(.custom("PlayfairDisplay-Bold", size: 26, relativeTo: .title)).foregroundColor(LAColor.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text("\(rec.male ? "Nam" : "Nữ") · \(LaSoUi.shared.yearLabel(input: c.input)) · \(rec.hourText)").font(LAType.secondary).foregroundColor(LAColor.ink2)
                }
                Spacer()
                if rec.hour >= 0 {
                    Button { go("export:\(rec.id)") } label: {
                        Image(systemName: "square.and.arrow.down").font(.system(size: 17, weight: .semibold)).foregroundColor(LAColor.lunar).frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Tải lá số")
                }
                LSLink(text: "Sửa", chevron: false) { go("edit:\(rec.id)") }
            }
            .padding(.horizontal, 4)
            HStack(spacing: 0) {
                ForEach(Array(["Luận giải", "Lá số 12 cung"].enumerated()), id: \.offset) { i, t in
                    Button { tab = i } label: {
                        Text(t).font(LAType.secondaryStrong).foregroundColor(tab == i ? lsOnFill : LAColor.ink)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Capsule().fill(tab == i ? lsFill : .clear))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(tab == i ? .isSelected : [])
                }
            }
            .padding(4).background(Capsule().fill(LAColor.paper2))
            if rec.hour < 0 {
                LSNoHour(rec: rec) { go("edit:\(rec.id)") }
            } else if tab == 1 {
                LSGridTab(rec: rec, go: go)
            } else if text.failed {
                Text("Chưa tải được lời luận. Lưới 12 cung vẫn xem được ở tab bên cạnh.").font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.horizontal, 4)
            } else if let t = text.text, let st = text.story(rec) {
                if premium.open(rec.item) {
                    LSHubFull(rec: rec, c: c, st: st, text: t, go: go).keepPlus(rec.item, true)
                } else {
                    LSHubFree(rec: rec, c: c, st: st, text: t, go: go)
                }
                // Lá chuyển từ app cũ: lối vào bản luận cũ, tách khỏi bài luận mới (Android LegacyEntryRow).
                LSLegacyRow(rec: rec) { go("legacy:\(rec.id)") }
            } else {
                HStack(spacing: 10) {
                    ProgressView().tint(LAColor.lunar)
                    Text("Đang soạn bài luận cho lá số này…").font(LAType.secondary).foregroundColor(LAColor.ink2)
                }
                .padding(.horizontal, 4).padding(.top, 8)
            }
        }
    }
}

private struct LSNoHour: View {
    let rec: LSRecord
    let onEdit: () -> Void
    var body: some View {
        LSCard(gap: 10) {
            Text("Cần giờ sinh để luận").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text("Giờ sinh quyết định cung Mệnh và vị trí 12 cung, nên bài luận và lưới 12 cung cần có giờ. Hỏi người nhà hoặc xem giấy tờ cũ rồi bổ sung.")
                .font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            Text("Nếu chỉ nhớ buổi (sáng, trưa, chiều, tối), chọn canh giờ gần nhất rồi đọc phần mở đầu xem có giống không.").font(LAType.label).foregroundColor(LAColor.ink2)
                .fixedSize(horizontal: false, vertical: true)
            LSPrimary(text: "Nhập giờ sinh", action: onEdit)
        }
    }
}

/// "Lá số tử vi là gì?": hiện ở đầu trang luận giải đến khi bấm Đã hiểu.
private struct LSWhatIs: View {
    @ObservedObject private var store = LSStore.shared
    var folded = false
    @State private var open = false
    var body: some View {
        if !store.introSeen {
            if folded && !open {
                Button { open = true } label: {
                    HStack {
                        Text("Lá số tử vi là gì?").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                        Spacer()
                        Image(systemName: "chevron.down").foregroundColor(LAColor.ink2)
                    }
                    .padding(.horizontal, 16).frame(minHeight: 56).background(RoundedRectangle(cornerRadius: 20).fill(LAColor.paper))
                }
                .buttonStyle(.plain)
            } else {
                LSCard(gap: 8) {
                    Text("Lá số tử vi là gì?").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    Text("Lá số tử vi là một bản đồ dựng từ năm, tháng, ngày, giờ sinh âm lịch và giới tính của bạn. Mười hai cung ứng với các mặt đời sống như bản thân, gia đạo, công việc, tiền bạc; các sao được an vào từng cung theo phép tính cố định. Đại hạn mười năm và tiểu hạn từng năm cho biết giai đoạn đáng lưu tâm. Lá số để tham khảo và suy ngẫm, không quyết định thay bạn.")
                        .font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    Text("Giờ sinh lệch một canh giờ, lá số có thể khác hẳn.").font(LAType.label).foregroundColor(LAColor.ink2)
                    HStack {
                        Spacer()
                        LSLink(text: "Đã hiểu", chevron: false) { store.introSeen = true }
                    }
                }
            }
        }
    }
}

/// Lá số trong 30 giây: chân dung, ba điều chính, sợi chỉ xuyên suốt.
private struct LSIntro: View {
    let st: LaSoStory.Story
    var body: some View {
        let i = st.intro
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Lá số trong 30 giây").font(LAType.labelStrong).foregroundColor(tbTitle)
                Text("\(i.name) là\n\(i.portraitTitle)").font(.custom("PlayfairDisplay-Bold", size: 26, relativeTo: .title)).foregroundColor(tbInk)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                if !i.portraitLine.isEmpty { Text(i.portraitLine).font(LAType.body).foregroundColor(tbInk2).fixedSize(horizontal: false, vertical: true) }
                if !i.portraitBasis.isEmpty { Text(i.portraitBasis).font(LAType.label).foregroundColor(tbInk2).fixedSize(horizontal: false, vertical: true) }
            }
            .padding(.horizontal, 18).padding(.vertical, 20).frame(maxWidth: .infinity, alignment: .leading)
            .background(tb)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(i.takeaways.enumerated()), id: \.offset) { k, tk in
                    if k > 0 { Rectangle().fill(LAColor.line).frame(height: 1) }
                    HStack(alignment: .top, spacing: 12) {
                        Text("\(k + 1)").font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                            .frame(width: 28, height: 28).background(Circle().fill(LAColor.lunar.opacity(0.12)))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tk.label).font(LAType.label).foregroundColor(LAColor.ink2)
                            lsMd(tk.text).font(LAType.bodyStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.vertical, 10)
                }
                if let th = i.thread {
                    Rectangle().fill(LAColor.line).frame(height: 1).padding(.vertical, 6)
                    lsMd(th).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                }
                if let te = i.teaser {
                    lsMd(te).font(LAType.body).foregroundColor(LAColor.lunar).fixedSize(horizontal: false, vertical: true).padding(.top, 8)
                }
            }
            .padding(.horizontal, 18).padding(.top, 8).padding(.bottom, 14)
        }
        .background(LAColor.paper)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct LSGuideSheet: View {
    let lines: [String]
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Đọc lá số thế nào").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Text("Bảy điều đủ để hiểu bài luận").font(LAType.secondary).foregroundColor(LAColor.ink2)
                ForEach(Array(lines.enumerated()), id: \.offset) { _, l in
                    HStack(alignment: .top, spacing: 10) {
                        Circle().fill(LAColor.lunar).frame(width: 6, height: 6).padding(.top, 8)
                        lsMd(l, bold: LAColor.lunar).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    }
                }
                LSPrimary(text: "Đã hiểu") { dismiss() }.padding(.top, 6)
            }
            .padding(20)
        }
        .background(LAColor.paper.ignoresSafeArea())
        .presentationDetents([.large])
    }
}

private struct LSGuideRow: View {
    let lines: [String]
    @State private var show = false
    var body: some View {
        LSLink(text: "Đọc lá số thế nào") { show = true }
            .padding(.horizontal, 4)
            .sheet(isPresented: $show) { LSGuideSheet(lines: lines) }
    }
}

private struct LSFootnote: View {
    var body: some View {
        Text("Lá số theo Tử Vi Đẩu Số phái Việt (Thái Thứ Lang), để tham khảo và chiêm nghiệm.").font(LAType.label).foregroundColor(LAColor.ink2)
            .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
    }
}

/// Thẻ mời bản đầy đủ (LaSoInvite Android): mua lẻ lá số này hoặc Plus; còn lượt mở đã mua thì dùng lượt.
private struct LSInvite: View {
    let rec: LSRecord
    let st: LaSoStory.Story?
    var title: String? = nil
    var text = "Đọc trọn bài luận: chiều sâu từng mặt đời sống và vận từng năm."
    @ObservedObject private var pm = Premium.shared
    @State private var offer: PaywallOffer?
    @State private var ask = false

    var body: some View {
        let head = LaSoUi.shared.inviteTitle(st: st)
        let who = head.components(separatedBy: "lá số của ").dropFirst().first
        let items = LaSoUi.shared.inviteItems(st: st, year: lsViewYear())
        let credit = pm.credit(StoreID.laso)
        let o = PaywallOffer(title: head, body: "Phần cơ bản vẫn xem được mãi.", includes: items, single: StoreID.laso, singleLabel: "Mở lá số này",
                             singleNote: "Trả một lần, xem mãi, gồm tiểu vận mọi năm. Sửa giờ sinh không mất lá đã mua.", target: rec.item,
                             what: "lá số đầy đủ của \(who ?? "người này")")
        VStack(alignment: .leading, spacing: 4) {
            if credit > 0 {
                PlusInvite(title: title ?? head, text: text, button: "Dùng lượt mở đã có (còn \(credit))", items: items) { ask = true }
                Button("Xem các gói") { offer = o }.font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(minHeight: 44).padding(.horizontal, 4)
            } else {
                PlusInvite(title: title ?? head, text: text, items: items) { offer = o }
            }
        }
        .paywall($offer)
        .alert("Dùng lượt mở lá số?", isPresented: $ask) {
            Button("Để sau", role: .cancel) {}
            Button("Dùng lượt") { pm.useCredit(StoreID.laso, rec.item) }
        } message: {
            Text((who.map { "Mở đầy đủ lá số của \($0)" } ?? "Mở đầy đủ lá số này") + " bằng một lượt đã mua. Bạn còn \(credit) lượt; lá số này sẽ giữ mở. Sửa giờ sinh không ảnh hưởng. Ngày sinh, giới tính được sửa tối đa \(Premium.lasoRebinds) lần.")
        }
    }
}

private struct LSDaiVanCard<Extra: View>: View {
    let lines: [String]
    var link: String? = nil
    var onLink: (() -> Void)? = nil
    @ViewBuilder var extra: () -> Extra
    var body: some View {
        LSCard(gap: 10) {
            HStack {
                Text("Đại vận hiện tại").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Spacer()
            }
            ForEach(Array(lines.enumerated()), id: \.offset) { _, l in
                lsMd(l).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            }
            extra()
            if let link, let onLink { LSLink(text: link, action: onLink) }
        }
    }
}

private struct LSHubFree: View {
    let rec: LSRecord
    let c: Chart
    let st: LaSoStory.Story
    let text: LaSoText
    let go: (String) -> Void
    @ObservedObject private var store = LSStore.shared
    @State private var all = false

    var body: some View {
        let read = store.read[rec.id] ?? []
        let vy = c.input.viewYear
        VStack(alignment: .leading, spacing: 12) {
            LSWhatIs()
            LSIntro(st: st)
            if let ch = st.chapters.first {
                LSPrimary(text: (read.contains(0) ? "Đọc lại chương 1 · " : "Đọc chương 1 · ") + ch.title) { go("story:\(rec.id):0") }
            }
            if read.isEmpty { LSGuideRow(lines: st.guide) }
            let dv = LaSoUi.shared.daiVanFree(st: st)
            if !dv.isEmpty { LSDaiVanCard(lines: dv) { EmptyView() } }
            LSCard(gap: 8) {
                Text("Tiểu vận năm \(String(vy)) · \(LaSoUi.shared.canChiYear(y: vy))").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                lsMd(LaSoUi.shared.yearLead(text: text, input: c.input, year: vy)).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            }
            LSCard(gap: 0) {
                Text("12 cung trong một câu").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Text("Mỗi cung là một mảng đời; chạm để xem đủ sao của cung").font(LAType.label).foregroundColor(LAColor.ink2).padding(.bottom, 4)
                let order = LaSoUi.shared.order(c: c).map { $0.int32Value }
                ForEach(Array((all ? order : Array(order.prefix(4))).enumerated()), id: \.element) { i, k in
                    if i > 0 { Rectangle().fill(LAColor.line).frame(height: 1) }
                    LSRow(action: { go("palace:\(rec.id):\(k)") }) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(LaSoUi.shared.roleLabel(c: c, chi: k) + (k == c.than ? " · Thân cư" : "")).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                            if let n = LaSoUi.shared.palaceSection(st: st, k: k)?.nho {
                                lsMd(n).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                LSExpand(text: all ? "Thu gọn" : "Xem cả 12 cung", open: all) { all.toggle() }
            }
            LSAskCard(rec: rec, c: c, text: text, full: false).id("ask")
            LSInvite(rec: rec, st: st)
            if !read.isEmpty { LSGuideRow(lines: st.guide) }
            LSFootnote()
        }
    }
}

private struct LSHubFull: View {
    let rec: LSRecord
    let c: Chart
    let st: LaSoStory.Story
    let text: LaSoText
    let go: (String) -> Void
    @ObservedObject private var store = LSStore.shared
    @State private var all = false

    var body: some View {
        let read = store.read[rec.id] ?? []
        let total = st.chapters.count
        let reading = !read.isEmpty && read.count < total
        let vy = c.input.viewYear
        let film = Int(LaSoUi.shared.filmIndex(st: st))
        VStack(alignment: .leading, spacing: 12) {
            if reading, let n = (0..<total).first(where: { !read.contains($0) }) {
                Text("Đã đọc \(read.count)/\(total) chương").font(LAType.label).foregroundColor(LAColor.ink2).padding(.horizontal, 4)
                LSPrimary(text: "Đọc tiếp chương \(n + 1) · \(st.chapters[n].title)") { go("story:\(rec.id):\(n)") }
            }
            LSWhatIs(folded: true)
            LSIntro(st: st)
            if !reading {
                LSPrimary(text: read.count >= total ? "Đọc lại bài luận" : "Đọc bài luận · \(total) chương, khoảng 10 phút") { go("story:\(rec.id):0") }
            }
            if read.isEmpty { LSGuideRow(lines: st.guide) }
            LSDaiVanCard(lines: [st.intro.season], link: film >= 0 ? "Xem chương \(st.chapters[film].title)" : nil, onLink: film >= 0 ? { go("story:\(rec.id):\(film)") } : nil) {
                if film >= 0 { LSPeriodStrip(ps: st.chapters[film].periods) }
            }
            LSCard(gap: 0) {
                Text("Tiểu vận").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Text("Vận từng năm: trọng tâm năm, mặt nào thuận, mặt nào cần giữ").font(LAType.label).foregroundColor(LAColor.ink2).padding(.bottom, 4)
                ForEach([vy, vy + 1], id: \.self) { y in
                    let yc = LaSoUi.shared.yearCard(text: text, input: c.input, year: y)
                    if y != vy { Rectangle().fill(LAColor.line).frame(height: 1) }
                    Button { if rec.hour >= 0 { go("year:\(rec.id):\(y)") } } label: {
                        HStack(alignment: .top, spacing: 12) {
                            LSDot(level: Int32(yc[0]) ?? 1).padding(.top, 6)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(LaSoUi.shared.keepNames(t: "Năm \(String(y)) · \(LaSoUi.shared.canChiYear(y: y))")).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                                Text((y == vy ? "Năm nay" : "Năm tới") + " · " + yc[1]).font(LAType.label).foregroundColor(LAColor.ink2)
                                if !yc[2].isEmpty { Text(yc[2]).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            if rec.hour >= 0 { Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(LAColor.ink2).padding(.top, 6) }
                        }
                        .padding(.vertical, 10).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).disabled(rec.hour < 0)
                }
                if rec.hour >= 0 {
                    LSLink(text: "Xem tiểu vận các năm khác") { go("year:\(rec.id):\(vy + 2)") }
                }
            }
            LSAskCard(rec: rec, c: c, text: text, full: true).id("ask")
            LSRoadCard(rec: rec, c: c, text: text, go: go)
            LSPairCard(rec: rec, c: c, text: text, go: go).id("pair")
            LSCard(gap: 0) {
                Text("Mục lục").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader).padding(.bottom, 4)
                LSToc(items: st.toc, current: -1, done: Set(read)) { go("story:\(rec.id):\($0)") }
            }
            LSCard(gap: 0) {
                Text("Tra nhanh 12 cung").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Text("Mỗi cung là một mảng đời; chấm màu là mức thuận lợi").font(LAType.label).foregroundColor(LAColor.ink2).padding(.bottom, 4)
                let order = LaSoUi.shared.order(c: c).map { $0.int32Value }
                ForEach(Array((all ? order : Array(order.prefix(4))).enumerated()), id: \.element) { i, k in
                    let s = LaSoUi.shared.palaceSection(st: st, k: k)
                    if i > 0 { Rectangle().fill(LAColor.line).frame(height: 1) }
                    LSRow(action: { go("palace:\(rec.id):\(k)") }) {
                        if let l = s?.level { LSDot(level: LaSoUi.shared.level(t: l)) } else { Circle().fill(LAColor.line).frame(width: 10, height: 10) }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(LaSoUi.shared.roleLabel(c: c, chi: k) + (k == c.than ? " · Thân cư" : "")).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                            if let t = s?.title.components(separatedBy: " · ").first { Text(t).font(LAType.label).foregroundColor(LAColor.ink2) }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        if let l = s?.level { Text(LaSoUi.shared.levelLabel(t: l)).font(LAType.label).foregroundColor(LAColor.ink2) }
                    }
                }
                LSExpand(text: all ? "Thu gọn" : "Xem cả 12 cung", open: all) { all.toggle() }
            }
            if !read.isEmpty { LSGuideRow(lines: st.guide) }
            LSFootnote()
        }
    }
}

/// Dải mười mùa đại vận: màu theo mức, mùa đang đi cao hơn và có viền.
private struct LSPeriodStrip: View {
    let ps: [LaSoStory.Period]
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(Array(ps.enumerated()), id: \.offset) { _, p in
                    VStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 5).fill(lsLevelColor(LaSoUi.shared.level(t: p.level))).frame(height: p.current ? 28 : 18)
                            .overlay(RoundedRectangle(cornerRadius: 5).stroke(p.current ? LAColor.ink : .clear, lineWidth: 2))
                        Text("\(p.from)").font(LAType.chip).foregroundColor(p.current ? LAColor.ink : LAColor.ink2).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(ps.map { "\($0.from) đến \($0.to) tuổi, \(LaSoUi.shared.levelLabel(t: $0.level))\($0.current ? ", đang đi" : "")" }.joined(separator: "; "))
            FlowLayout(hSpacing: 12, vSpacing: 4, center: false) {
                ForEach([(Int32(0), "thuận, rất thuận"), (1, "bình thường"), (2, "cần lưu tâm"), (3, "nhiều thử thách")], id: \.0) { item in
                    HStack(spacing: 4) { Circle().fill(lsLevelColor(item.0)).frame(width: 9, height: 9); Text(item.1).font(LAType.label).foregroundColor(LAColor.ink2) }
                }
            }
            Text("Ô viền đậm là đại vận đang đi; số là tuổi bắt đầu mỗi đại vận mười năm").font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
    }
}

private struct LSToc: View {
    let items: [LaSoStory.TocItem]
    let current: Int
    let done: Set<Int>
    let onOpen: (Int) -> Void
    var body: some View {
        ForEach(Array(items.enumerated()), id: \.offset) { _, it in
            let idx = Int(it.index)
            Button { onOpen(idx) } label: {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(idx == current ? lsFill : LAColor.lunar.opacity(0.12))
                        if done.contains(idx) && idx != current {
                            Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)).foregroundColor(LAColor.lunar)
                        } else {
                            Text("\(idx + 1)").font(LAType.secondaryStrong).foregroundColor(idx == current ? lsOnFill : LAColor.lunar)
                        }
                    }
                    .frame(width: 28, height: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(it.title).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                        if !it.summary.isEmpty { Text(it.summary).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink2)
                }
                .padding(.vertical, 6).frame(minHeight: 56).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Chương \(idx + 1), \(it.title)\(done.contains(idx) ? ", đã đọc" : "")")
        }
    }
}

// MARK: - Mục bài luận

private struct LSSection: View {
    let s: LaSoStory.Section
    var sub: String? = nil
    var onPalace: (() -> Void)? = nil
    @State private var open: Bool
    @State private var more = false
    @State private var basis = false

    init(s: LaSoStory.Section, sub: String? = nil, onPalace: (() -> Void)? = nil) {
        self.s = s
        self.sub = sub
        self.onPalace = onPalace
        _open = State(initialValue: !s.collapsed)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 6) {
                Text(LaSoUi.shared.keepNames(t: s.title)).font(sub != nil ? LAType.title : LAType.emphasis).foregroundColor(LAColor.ink)
                    .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading).accessibilityAddTraits(.isHeader)
                if let l = s.level { LSLevelTag(t: l) }
                if onPalace != nil { Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink2) }
            }
            .frame(minHeight: onPalace != nil ? 44 : 0)
            .contentShape(Rectangle())
            .onTapGesture { onPalace?() }
            if let sub { Text(sub).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
            if let n = s.nho {
                if s.plain {
                    lsMd(n).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                } else {
                    lsMd(n).font(s.lead ? LAType.body : LAType.bodyStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                        .padding(.leading, 14).padding(.trailing, 12).padding(.vertical, 10).frame(maxWidth: .infinity, alignment: .leading)
                        .background(LAColor.lunar.opacity(0.07))
                        .overlay(alignment: .leading) { Rectangle().fill(LAColor.lunar).frame(width: 3) }
                }
            }
            if let h = s.hint, !s.collapsed || !open {
                lsMd(h).font(LAType.secondary).italic().foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
            if s.collapsed && !open {
                LSExpand(text: "Xem vì sao", open: false) { open = true }
            } else {
                if !s.why.isEmpty {
                    Text("Vì sao").font(LAType.secondaryStrong).foregroundColor(LAColor.lunar).padding(.top, 4)
                    ForEach(Array(s.why.enumerated()), id: \.offset) { _, w in
                        lsMd(w).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    }
                }
                let heads = LaSoUi.shared.bodyHeads(s: s)
                let texts = LaSoUi.shared.bodyTexts(s: s)
                if !s.compact || more {
                    ForEach(Array(texts.enumerated()), id: \.offset) { i, p in
                        if !heads[i].isEmpty { Text(heads[i]).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar).padding(.top, 6) }
                        lsMd(p).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    }
                }
                if s.compact && !texts.isEmpty { LSExpand(text: more ? "Thu gọn lời luận" : "Đọc lời luận đầy đủ", open: more) { more.toggle() } }
                if !s.todo.isEmpty {
                    Text(s.chi == nil ? "Ba việc cho 12 tháng tới" : "Việc nên làm").font(LAType.secondaryStrong).foregroundColor(LAColor.lunar).padding(.top, 6)
                    ForEach(Array(s.todo.enumerated()), id: \.offset) { _, t in
                        HStack(alignment: .top, spacing: 8) {
                            Text("·").font(LAType.bodyStrong).foregroundColor(LAColor.lunar)
                            Text(t).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                if let b = s.basis, !b.isEmpty {
                    LSExpand(text: s.basisLabel ?? "Đồng minh, sức ép và căn cứ", open: basis) { basis.toggle() }
                    if basis {
                        ForEach(Array(b.components(separatedBy: " · ").enumerated()), id: \.offset) { _, part in
                            lsMd(part.trimmingCharacters(in: .whitespaces).capitalizedFirst).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                if s.collapsed { LSExpand(text: "Thu gọn", open: true) { open = false } }
                if let onPalace, s.chi != nil {
                    LSLink(text: "Xem chi tiết cung " + (s.title.components(separatedBy: " · ").last ?? ""), action: onPalace)
                }
            }
        }
    }
}

// MARK: - Chương

private struct LSStoryScreen: View {
    let rec: LSRecord
    let index: Int
    let go: (String) -> Void
    let replaceTop: (String) -> Void
    @ObservedObject private var text = LSText.shared
    @ObservedObject private var store = LSStore.shared
    @ObservedObject private var premium = Premium.shared
    @State private var toc = false

    var body: some View {
        if let st = text.story(rec), index < st.chapters.count {
            let full = premium.open(rec.item)
            let ch = st.chapters[index]
            let total = st.chapters.count
            let read = Set(store.read[rec.id] ?? [])
            VStack(alignment: .leading, spacing: 12) {
                Button { toc = true } label: {
                    VStack(spacing: 8) {
                        HStack(alignment: .center, spacing: 4) {
                            ForEach(0..<total, id: \.self) { k in
                                RoundedRectangle(cornerRadius: 4).fill(k == index ? LAColor.lunar : read.contains(k) ? LAColor.lunar.opacity(0.45) : LAColor.line)
                                    .frame(height: k == index ? 8 : 4)
                            }
                        }
                        .frame(height: 10)
                        HStack(spacing: 4) {
                            Spacer()
                            Text("Mục lục các chương").font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                            Image(systemName: "chevron.down").font(.system(size: 12, weight: .semibold)).foregroundColor(LAColor.lunar)
                        }
                    }
                    .padding(.horizontal, 4).padding(.vertical, 6).frame(minHeight: 48).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Chương \(index + 1) trên \(total). Mở mục lục")
                if !full && index > 0 {
                    LSCard(gap: 6) {
                        Text("Chương \(index + 1) · \(ch.title)").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        if index < st.toc.count, !st.toc[index].summary.isEmpty { Text(st.toc[index].summary).font(LAType.secondary).foregroundColor(LAColor.ink2) }
                    }
                    LSInvite(rec: rec, st: st, title: "Đọc chương \(index + 1) và các chương còn lại", text: "Chương này có trong bản đầy đủ của lá số.")
                } else {
                    LSCard(gap: 6) {
                        Text(ch.title).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        if let l = ch.lead { Text(l).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
                        if ch.skippable && index + 1 < total { LSLink(text: "Bỏ qua, tới \(st.chapters[index + 1].title)") { replaceTop("story:\(rec.id):\(index + 1)") } }
                        if !ch.periods.isEmpty { LSPeriodStrip(ps: ch.periods) }
                        let film = ch.key == "cac_mua"
                        ForEach(Array(ch.sections.enumerated()), id: \.offset) { k, s in
                            if k > 0 || !ch.periods.isEmpty { LSRule() }
                            let chi = s.chi?.int32Value
                            LSSection(s: s, onPalace: !film && ch.key != "mang_theo" && chi != nil ? { go("palace:\(rec.id):\(chi!)") } : nil)
                        }
                        if ch.key == "mang_theo", let e = st.ending {
                            Text(e).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true).padding(.top, 10)
                        }
                    }
                    .onAppear { store.markRead(rec.id, index) }
                    if index + 1 < total && full {
                        Text("Chương sau: \(st.chapters[index + 1].title)").font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.horizontal, 4)
                    }
                    if !full && index == 0 && total > 1 {
                        LSInvite(rec: rec, st: st, title: "Đọc tiếp chương 2 · \(st.chapters[1].title)", text: "Các chương sau có trong bản đầy đủ của lá số.")
                    }
                }
                HStack(spacing: 10) {
                    if index > 0 {
                        Button { replaceTop("story:\(rec.id):\(index - 1)") } label: {
                            Text("Chương trước").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, minHeight: 48)
                                .overlay(Capsule().stroke(LAColor.line, lineWidth: 1.5))
                        }
                        .buttonStyle(.plain)
                    }
                    if index + 1 < total && (full || index > 0) {
                        Button { replaceTop("story:\(rec.id):\(index + 1)") } label: {
                            Text("Chương sau").font(LAType.secondaryStrong).foregroundColor(lsOnFill).frame(maxWidth: .infinity, minHeight: 48).background(Capsule().fill(lsFill))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 4)
            }
            .sheet(isPresented: $toc) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Mục lục").font(LAType.title).foregroundColor(LAColor.ink).padding(.bottom, 8).accessibilityAddTraits(.isHeader)
                        LSToc(items: st.toc, current: index, done: read) { n in toc = false; replaceTop("story:\(rec.id):\(n)") }
                    }
                    .padding(20)
                }
                .background(LAColor.paper.ignoresSafeArea())
                .presentationDetents([.medium, .large])
            }
        } else {
            HStack(spacing: 10) {
                ProgressView().tint(LAColor.lunar)
                Text("Đang soạn bài luận…").font(LAType.secondary).foregroundColor(LAColor.ink2)
            }
            .padding(.top, 8)
        }
    }
}

// MARK: - Lưới 12 cung

private struct LSGridTab: View {
    let rec: LSRecord
    let go: (String) -> Void
    @State private var sel: Int32 = -1
    @State private var yearOn = UserDefaults.standard.string(forKey: "qa_ls_year") == "1"
    @State private var vy: Int32 = lsViewYear()
    @State private var guide = UserDefaults.standard.string(forKey: "qa_ls_guide") == "1"

    var body: some View {
        let c = rec.chart(vy)
        let k = sel < 0 ? c.menh : sel
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                LSChip(text: "Lá gốc", on: !yearOn) { yearOn = false }
                LSChip(text: "Lớp năm", on: yearOn) { yearOn = true }
                Spacer()
            }
            if yearOn {
                HStack {
                    Button { vy -= 1 } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }.accessibilityLabel("Năm trước")
                    Spacer()
                    VStack(spacing: 0) {
                        Text("Năm \(String(vy)) · \(LaSoUi.shared.canChiYear(y: vy))").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                        Text("Sao lưu, tiểu hạn, đại vận của năm").font(LAType.label).foregroundColor(LAColor.ink2)
                    }
                    Spacer()
                    Button { vy += 1 } label: { Image(systemName: "chevron.right").frame(width: 44, height: 44) }.accessibilityLabel("Năm sau")
                }
                .foregroundColor(LAColor.lunar)
                .padding(.horizontal, 4).background(RoundedRectangle(cornerRadius: 14).fill(LAColor.paper))
            }
            LSGrid(rec: rec, c: c, sel: k, year: yearOn) { sel = $0 }
            Text("Chạm một cung để xem; cung đang chọn sáng cùng ba cung tam hợp, xung chiếu. M miếu, V vượng, Đ đắc, B bình, H hãm.")
                .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            LSLink(text: "Cách đọc lưới 12 cung") { guide = true }.padding(.horizontal, 4)
            LSQuickPalace(c: c, k: k) { go("palace:\(rec.id):\(k)") }
            LSFootnote()
        }
        .sheet(isPresented: $guide) { LSGridGuideSheet() }
    }
}

/// "Cách đọc lá số" (GuideSheet Android, LS26): giải thích từng ký hiệu theo đúng khung ô của lưới.
private struct LSGridGuideSheet: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    row(Text("Mệnh  4").font(LAType.metaStrong).foregroundColor(LAColor.lunar), "Trên cùng mỗi ô",
                        "Tên cung và tuổi bắt đầu đại vận (10 năm; sách Thái Thứ Lang gọi là đại hạn).")
                    row(Text("Tử Vi V").font(LAType.metaStrong).foregroundColor(LAColor.ink), "Chữ đậm: chính tinh", "M V Đ B H là độ sáng: miếu, vượng, đắc, bình, hãm.")
                    row(HStack(spacing: 4) { badge("Lộc"); badge("Kỵ") }, "Tứ Hóa", "Lộc, Quyền, Khoa, Kỵ, thụt vào dưới sao mang hóa.")
                    row(Text("Lộc Tồn").font(LAType.meta).foregroundColor(LAColor.acc), "Xanh: sao tốt", "Xám: sao cần lưu ý. Ô chỉ hiện sao chính yếu, \"+N sao\" là số sao còn lại.")
                    row(Text("Thái Âm").font(LAType.meta).italic().foregroundColor(LAColor.ink2), "Vô chính diệu",
                        "Cung không có chính tinh: dòng \"mượn cung đối\" và chữ nghiêng là chính tinh mượn từ cung đối diện.")
                    row(Text("Thân cư").font(LAType.metaStrong).foregroundColor(LAColor.lunar).padding(.horizontal, 5)
                            .overlay(RoundedRectangle(cornerRadius: 5).stroke(LAColor.lunar, lineWidth: 1.2)), "Cung an Thân", "Nơi Thân cư, nói về nửa sau cuộc đời.")
                    row((Text("Canh Thìn  ").foregroundColor(LAColor.ink2) + Text("Ngọ").foregroundColor(LAColor.lunar)).font(LAType.meta), "Dưới cùng mỗi ô",
                        "Can chi của cung; chữ nâu đồng bên phải là năm tiểu hạn (năm có chi ấy, tiểu hạn đến cung này).")
                    row(Text("Tuần").font(LAType.metaStrong).foregroundColor(LAColor.paper).padding(.horizontal, 7).background(Capsule().fill(LAColor.ink)),
                        "Tuần, Triệt", "Nhãn nền đậm trong hai cung bị ảnh hưởng (ảnh xuất đặt trên vạch giữa hai cung).")
                    Text("Ô giữa là thiên bàn: ngày giờ sinh, bản mệnh, cục, mệnh chủ, thân chủ và hạn năm đang xem. Chạm một cung để chọn; ba cung tam phương tứ chính có viền đồng nhạt.")
                        .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
                .padding(20)
            }
            .background(LAColor.paper.ignoresSafeArea())
            .navigationTitle("Cách đọc lá số")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Xong") { dismiss() } } }
        }
        .presentationDetents([.large])
    }

    private func badge(_ t: String) -> some View {
        Text(t).font(LAType.meta).foregroundColor(LAColor.paper).padding(.horizontal, 5).background(RoundedRectangle(cornerRadius: 4).fill(t == "Kỵ" ? LAColor.ink2 : LAColor.lunar))
    }

    private func row<S: View>(_ sample: S, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            sample.frame(width: 104).frame(minHeight: 40).background(RoundedRectangle(cornerRadius: 10).fill(LAColor.paper2))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                Text(text).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct LSGrid: View {
    let rec: LSRecord
    let c: Chart
    let sel: Int32
    let year: Bool
    /// Ảnh tải về: bề rộng cố định, ẩn họ tên hay ngày giờ sinh, có vẽ tam phương không.
    var width: CGFloat? = nil
    var marks = true
    var showName = true
    var showBirth = true
    let onSelect: (Int32) -> Void
    private let line: CGFloat = 1
    private let cellH: CGFloat = 166

    var body: some View {
        let w = width ?? (UIScreen.main.bounds.width - 32)
        let cw = (w - line * 5) / 4
        let tp = sel < 0 ? Set<Int32>() : Set(LaSoUi.shared.tamPhuong(chi: sel).map { $0.int32Value })
        let cells = (0..<12).map { LaSoUi.shared.cell(c: c, chi: Int32($0), year: year) }
        VStack(spacing: line) {
            HStack(spacing: line) { ForEach([5, 6, 7, 8], id: \.self) { cellView($0, cells, tp, cw) } }
            HStack(spacing: line) {
                VStack(spacing: line) { ForEach([4, 3], id: \.self) { cellView($0, cells, tp, cw) } }
                LSCenter(rec: rec, c: c, sel: sel, marks: marks && sel >= 0, showName: showName, showBirth: showBirth).frame(width: cw * 2 + line, height: cellH * 2 + line)
                VStack(spacing: line) { ForEach([9, 10], id: \.self) { cellView($0, cells, tp, cw) } }
            }
            HStack(spacing: line) { ForEach([2, 1, 0, 11], id: \.self) { cellView($0, cells, tp, cw) } }
        }
        .padding(line)
        .background(gridLine)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func cellView(_ chi: Int, _ cells: [LaSoUi.Cell], _ tp: Set<Int32>, _ cw: CGFloat) -> some View {
        LSCellView(cell: cells[chi], on: Int32(chi) == sel, tp: tp.contains(Int32(chi)) && Int32(chi) != sel) { onSelect(Int32(chi)) }
            .frame(width: cw, height: cellH)
    }
}

private struct LSCellView: View {
    let cell: LaSoUi.Cell
    let on: Bool
    let tp: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 3) {
                    Text(cell.role).font(LAType.chip).foregroundColor(LAColor.lunar).lineLimit(1).minimumScaleFactor(0.75)
                    Spacer(minLength: 0)
                    Text("\(cell.from)").font(LAType.chip).foregroundColor(LAColor.ink2)
                }
                .padding(.bottom, 2)
                if cell.borrowed {
                    Text("Vô chính diệu").font(LAType.meta).italic().foregroundColor(LAColor.ink2).lineLimit(1).minimumScaleFactor(0.7)
                    Text("mượn cung đối").font(LAType.meta).italic().foregroundColor(LAColor.ink2).lineLimit(1).minimumScaleFactor(0.7)
                    ForEach(cell.borrowedStars, id: \.self) { n in Text(n).font(LAType.meta).italic().foregroundColor(LAColor.ink2).lineLimit(1).minimumScaleFactor(0.7) }
                }
                ForEach(Array(cell.chinh.enumerated()), id: \.offset) { _, s in starLine(s, chinh: true) }
                ForEach(Array(cell.others.enumerated()), id: \.offset) { _, s in starLine(s, chinh: false) }
                ForEach(cell.luu, id: \.self) { n in Text(n).font(LAType.meta).foregroundColor(LAColor.lunar).lineLimit(1).minimumScaleFactor(0.7) }
                if cell.rest > 0 { Text("+\(cell.rest) sao").font(LAType.meta).foregroundColor(LAColor.ink2) }
                Spacer(minLength: 0)
                if cell.isThan || cell.tuan || cell.triet || !cell.badges.isEmpty {
                    FlowLayout(hSpacing: 3, vSpacing: 2, center: false) {
                        if cell.isThan { pill("Thân cư", filled: false) }
                        if cell.tuan { inkPill("Tuần") }
                        if cell.triet { inkPill("Triệt") }
                        ForEach(cell.badges, id: \.self) { pill($0, filled: true) }
                    }
                }
                HStack(spacing: 2) {
                    Text(cell.canChi).font(LAType.chip).fontWeight(.regular).foregroundColor(LAColor.ink2).lineLimit(1).minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                    Text(cell.tieuHanChi).font(LAType.chip).foregroundColor(LAColor.lunar).lineLimit(1)
                }
            }
            .padding(.leading, 6).padding(.trailing, 5).padding(.top, 5).padding(.bottom, 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(on ? cellSel : tp ? cellTp : LAColor.paper)
            .overlay(Rectangle().stroke(on ? LAColor.lunar : tp ? LAColor.lunar.opacity(0.45) : .clear, lineWidth: on ? 2 : 1.5))
            .overlay(Rectangle().inset(by: 1).stroke(cell.dashed && !on ? LAColor.lunar : .clear, style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(cell.desc)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func starLine(_ s: LaSoUi.Star, chinh: Bool) -> some View {
        HStack(spacing: 4) {
            (Text(s.name).font(chinh ? LAType.metaStrong : LAType.meta).foregroundColor(s.tone == 0 ? LAColor.ink : s.tone == 1 ? LAColor.acc : LAColor.ink2)
             + Text(chinh && !s.bright.isEmpty ? " \(s.bright)" : "").font(LAType.chip).foregroundColor(LAColor.ink2))
                .lineLimit(1).minimumScaleFactor(0.7)
            if let h = s.hoa { LSHoaBadge(label: h, kind: s.hoaKind) }
        }
    }

    private func pill(_ t: String, filled: Bool) -> some View {
        Text(t).font(LAType.chip).foregroundColor(filled ? lsOnFill : LAColor.lunar).lineLimit(1)
            .padding(.horizontal, 4)
            .background(RoundedRectangle(cornerRadius: 5).fill(filled ? lsFill : .clear))
            .overlay(RoundedRectangle(cornerRadius: 5).stroke(filled ? .clear : LAColor.lunar, lineWidth: 1.2))
    }

    private func inkPill(_ t: String) -> some View {
        Text(t).font(LAType.chip).foregroundColor(LAColor.paper).lineLimit(1)
            .padding(.horizontal, 4)
            .background(RoundedRectangle(cornerRadius: 5).fill(LAColor.ink))
    }
}

/// Thiên bàn: dòng ngày giờ, âm dương, mệnh cục; đường tam hợp và xung chiếu của cung đang chọn vẽ phía sau.
private struct LSCenter: View {
    let rec: LSRecord
    let c: Chart
    let sel: Int32
    var marks = true
    var showName = true
    var showBirth = true

    var body: some View {
        ZStack {
            tb
            if marks { Canvas { ctx, size in
                let inset: CGFloat = 12
                func pt(_ chi: Int32) -> CGPoint {
                    let a = LaSoUi.shared.anchor(chi: chi).map { CGFloat($0.floatValue) }
                    return CGPoint(x: inset + a[0] * (size.width - 2 * inset), y: inset + a[1] * (size.height - 2 * inset))
                }
                let a = pt(sel), b = pt(sel + 4), d = pt(sel + 8), x = pt(sel + 6)
                var tri = Path(); tri.move(to: a); tri.addLine(to: b); tri.addLine(to: d); tri.closeSubpath()
                ctx.fill(tri, with: .color(LAColor.lunar.opacity(0.05)))
                ctx.stroke(tri, with: .color(LAColor.lunar.opacity(0.35)), lineWidth: 1)
                var dash = Path(); dash.move(to: a); dash.addLine(to: x)
                ctx.stroke(dash, with: .color(LAColor.lunar.opacity(0.35)), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                for p in [b, d, x] { ctx.fill(Path(ellipseIn: CGRect(x: p.x - 3, y: p.y - 3, width: 6, height: 6)), with: .color(LAColor.lunar.opacity(0.75))) }
                ctx.fill(Path(ellipseIn: CGRect(x: a.x - 4.5, y: a.y - 4.5, width: 9, height: 9)), with: .color(LAColor.lunar))
            } }
            Rectangle().stroke(tbTitle.opacity(0.35), lineWidth: 1).padding(5)
            VStack(spacing: 1) {
                Text("Lá số tử vi").font(LAType.chip).foregroundColor(tbTitle)
                Text(rec.name.isEmpty || !showName ? "Lá số" : rec.name).font(.custom("PlayfairDisplay-Bold", size: 16.5, relativeTo: .body)).foregroundColor(tbInk)
                    .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8).padding(.top, 2).padding(.bottom, 5)
                ForEach(showBirth ? LaSoUi.shared.centerLines(c: c, day: Int32(rec.d), month: Int32(rec.m), year: Int32(rec.y), hour: Int32(rec.hour), minute: Int32(rec.minute)) : [], id: \.self) { l in
                    Text(l).font(LAType.meta).foregroundColor(tbInk).lineLimit(1).minimumScaleFactor(0.7)
                }
                Rectangle().fill(tbTitle.opacity(0.3)).frame(height: 1).padding(.vertical, 6).padding(.horizontal, 12)
                ForEach(Array(LaSoUi.shared.viewLines(c: c).enumerated()), id: \.offset) { i, l in
                    Text(l).font(LAType.meta).foregroundColor(i == 0 ? tbInk : tbInk2).lineLimit(1).minimumScaleFactor(0.7)
                }
            }
            .padding(.horizontal, 6).padding(.vertical, 4)
            .background(RoundedRectangle(cornerRadius: 8).fill(tb.opacity(0.94)))
            .padding(.horizontal, 6)
            VStack {
                Spacer()
                Text("Lịch Âm").font(LAType.chip).foregroundColor(tbTitle.opacity(0.7)).padding(.bottom, 10)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Dưới lưới: tóm tắt cung đang chọn và lối vào màn cung.
private struct LSQuickPalace: View {
    let c: Chart
    let k: Int32
    let open: () -> Void
    var body: some View {
        let sl = LaSoUi.shared.starList(c: c, chi: k)
        LSCard(gap: 6) {
            Text("Cung " + LaSoUi.shared.roleLabel(c: c, chi: k)).font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text(LaSoUi.shared.subLine(c: c, k: k)).font(LAType.label).foregroundColor(LAColor.ink2)
            LSStarList(sl: sl, borrowed: LaSoUi.shared.borrowed(c: c, chi: k), tiles: false)
            LSLink(text: "Xem chi tiết cung", action: open)
        }
    }
}

private struct LSStarList: View {
    let sl: LaSoUi.StarList
    let borrowed: Bool
    let tiles: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Chính tinh").font(LAType.secondaryStrong).foregroundColor(LAColor.lunar).padding(.top, 4)
            if let n = sl.borrowedNote { Text(n).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
            ForEach(Array(sl.chinh.enumerated()), id: \.offset) { _, s in
                HStack(spacing: 12) {
                    if tiles { LSBronzeTile(han: s.han ?? "星") }
                    VStack(alignment: .leading, spacing: 0) {
                        Text(s.name + (borrowed ? " (mượn)" : "")).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                        Text(s.brightLabel.lowercased()).font(LAType.label).foregroundColor(LAColor.ink2)
                    }
                    Spacer(minLength: 0)
                    if let h = s.hoa { LSHoaBadge(label: h, kind: s.hoaKind) }
                }
                .padding(.vertical, tiles ? 4 : 1)
            }
            HStack(alignment: .top, spacing: 14) {
                column("Sao tốt", sl.good, LAColor.acc)
                column("Cần lưu ý", sl.bad, LAColor.ink2)
            }
            .padding(.top, 6)
        }
    }

    private func column(_ title: String, _ l: [LaSoUi.Star], _ tc: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(title) · \(l.count)").font(LAType.secondaryStrong).foregroundColor(tc)
            ForEach(Array(l.enumerated()), id: \.offset) { _, s in
                (Text(s.name).font(s.key ? LAType.bodyStrong : LAType.body).foregroundColor(LAColor.ink)
                 + Text(s.brightLabel.isEmpty ? "" : " \(s.brightLabel.lowercased())").font(LAType.body).foregroundColor(LAColor.ink2)
                 + Text(s.hoa.map { " · \($0)" } ?? "").font(LAType.bodyStrong).foregroundColor(hoaColor(s.hoaKind)))
                    .fixedSize(horizontal: false, vertical: true)
            }
            if l.isEmpty { Text("Không có").font(LAType.secondary).foregroundColor(LAColor.ink2) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Màn cung

private struct LSPalaceScreen: View {
    let rec: LSRecord
    let go: (String) -> Void
    @State private var k: Int32
    @State private var aspects = false
    @State private var van = false
    @ObservedObject private var text = LSText.shared
    @ObservedObject private var premium = Premium.shared

    init(rec: LSRecord, start: Int, go: @escaping (String) -> Void) {
        self.rec = rec
        self.go = go
        _k = State(initialValue: start < 0 ? rec.chart().menh : Int32(start))
    }

    var body: some View {
        let c = rec.chart()
        let order = LaSoUi.shared.order(c: c).map { $0.int32Value }
        let st = text.story(rec)
        let s = st.flatMap { LaSoUi.shared.palaceSection(st: $0, k: k) }
        let full = premium.open(rec.item)
        let open = full || k == c.menh
        let sub = LaSoUi.shared.subLine(c: c, k: k)
        VStack(alignment: .leading, spacing: 12) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(order, id: \.self) { o in
                            LSChip(text: LaSoUi.shared.roleLabel(c: c, chi: o), on: o == k) { k = o; aspects = false; van = false }.id(o)
                        }
                    }
                    .padding(.horizontal, 4)
                }
                .onAppear { proxy.scrollTo(k, anchor: .center) }
                .onChange(of: k) { v in withAnimation { proxy.scrollTo(v, anchor: .center) } }
            }
            .padding(.horizontal, -4)
            LSCard(gap: 6) {
                if let s, open {
                    LSSection(s: full ? LaSoUi.shared.noTodo(s: s) : s, sub: sub).id(k)
                } else if let s {
                    Text(LaSoUi.shared.keepNames(t: s.title)).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    Text(sub).font(LAType.label).foregroundColor(LAColor.ink2)
                    if let h = s.hint { lsMd(h).font(LAType.secondary).italic().foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
                    if let n = s.nho {
                        lsMd(n).font(LAType.bodyStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                            .padding(.leading, 14).padding(.trailing, 12).padding(.vertical, 10).frame(maxWidth: .infinity, alignment: .leading)
                            .background(LAColor.lunar.opacity(0.07))
                            .overlay(alignment: .leading) { Rectangle().fill(LAColor.lunar).frame(width: 3) }
                    }
                } else {
                    Text("Cung " + LaSoUi.shared.roleLabel(c: c, chi: k)).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    Text(sub).font(LAType.label).foregroundColor(LAColor.ink2)
                }
                LSRule()
                LSStarList(sl: LaSoUi.shared.starList(c: c, chi: k), borrowed: LaSoUi.shared.borrowed(c: c, chi: k), tiles: true)
                LSExpand(text: "Ba cung chiếu về", open: aspects) { aspects.toggle() }
                if aspects {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Hội về cả bốn cung (bản cung, hai cung tam hợp, cung xung chiếu):").font(LAType.label).foregroundColor(LAColor.ink2)
                        ForEach(LaSoUi.shared.hoiLines(c: c, chi: k), id: \.self) { l in
                            let parts = l.components(separatedBy: ": ")
                            (Text(parts[0] + ": ").bold() + Text(parts.dropFirst().joined(separator: ": "))).font(LAType.body).foregroundColor(LAColor.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        ForEach(Array(LaSoUi.shared.aspects(c: c, chi: k).enumerated()), id: \.offset) { _, a in
                            LSRule()
                            Text(a.head).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                            Text(a.chinh).font(LAType.bodyStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                            if let g = a.good { (Text("Tốt: ").bold().foregroundColor(LAColor.acc) + Text(g)).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true) }
                            if let b = a.bad { (Text("Cần lưu ý: ").bold() + Text(b)).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true) }
                        }
                    }
                }
                LSExpand(text: "Thời vận ở cung này", open: van) { van.toggle() }
                if van {
                    ForEach(LaSoUi.shared.vanLines(c: c, k: k), id: \.self) { l in
                        Text(l).font(LAType.body).foregroundColor(l.hasPrefix("Sao lưu") ? LAColor.lunar : LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    }
                }
                if let st {
                    let n = Int(LaSoUi.shared.chapterOf(st: st, k: k))
                    if n >= 0 && (full || n == 0) {
                        LSRule()
                        LSLink(text: "Đọc trong chương \(n + 1) · \(st.chapters[n].title)") { go("story:\(rec.id):\(n)") }
                    }
                }
            }
            if !open, s != nil {
                LSInvite(rec: rec, st: st, title: "Luận đầy đủ cung " + LaSoUi.shared.roleLabel(c: c, chi: k),
                         text: "Lời luận theo bộ chính tinh, độ sáng, sao phụ, Tứ Hóa của cung; mức thuận lợi và việc nên làm.")
            }
            HStack(spacing: 10) {
                if let i = order.firstIndex(of: k) {
                    let prev = order[(i + 11) % 12], next = order[(i + 1) % 12]
                    Button { k = prev; aspects = false; van = false } label: {
                        Text("‹ " + LaSoUi.shared.roleLabel(c: c, chi: prev)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, minHeight: 48)
                            .overlay(Capsule().stroke(LAColor.line, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                    Button { k = next; aspects = false; van = false } label: {
                        Text(LaSoUi.shared.roleLabel(c: c, chi: next) + " ›").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, minHeight: 48)
                            .overlay(Capsule().stroke(LAColor.line, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - Tiểu vận từng năm (Android LaSoFlow TieuVanView)

/// Trang tiểu vận một năm: dải chọn năm, các mục tiểu vận (bản đầy đủ), nút năm trước, năm sau.
/// Bản miễn phí chỉ có thẻ mời (năm nay đã có tóm ở trang lá số).
private struct LSYearScreen: View {
    let rec: LSRecord
    let year: Int
    let replaceTop: (String) -> Void
    @ObservedObject private var text = LSText.shared
    @ObservedObject private var premium = Premium.shared
    @State private var secs: [LaSoStory.Section]? = nil
    @State private var builtFor: Int? = nil

    var body: some View {
        let now = lsViewYear()
        let range = LaSoUi.shared.viewYearRange(input: rec.input(Int32(now)), now: Int32(now), view: Int32(year)).map { Int($0.int32Value) }
        let lo = range[0], hi = range[1]
        let full = premium.open(rec.item)
        VStack(alignment: .leading, spacing: 12) {
            ScrollViewReader { sp in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(lo...hi, id: \.self) { y in
                            LSChip(text: y == now ? "\(String(y)) · năm nay" : String(y), on: y == year) { replaceTop("year:\(rec.id):\(y)") }.id(y)
                        }
                    }
                    .padding(.horizontal, 2)
                }
                .onAppear { sp.scrollTo(year, anchor: .center) }
            }
            if let t = text.text {
                if !full {
                    LSInvite(rec: rec, st: text.story(rec), title: year == now ? "Tiểu vận chi tiết năm \(String(year))" : "Tiểu vận năm \(String(year))",
                             text: "Từng mặt trong năm, sao lưu niên, vận theo từng tháng âm; xem được năm tới và các năm khác.")
                } else if let secs, builtFor == year {
                    ForEach(Array(secs.enumerated()), id: \.offset) { _, s in
                        LSCard(gap: 6) { LSSection(s: s, onPalace: nil) }
                    }
                    Text("Tiểu vận tính theo cung tiểu hạn và sao lưu niên của năm, đặt trong đại vận đang đi; để tham khảo và chiêm nghiệm.")
                        .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
                } else {
                    Text("Đang soạn tiểu vận năm \(String(year))…").font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.horizontal, 4)
                        .onAppear { build(t) }
                }
            } else {
                Text("Chưa tải được lời luận.").font(LAType.secondary).foregroundColor(LAColor.ink2)
            }
            HStack(spacing: 10) {
                if year > lo {
                    Button { replaceTop("year:\(rec.id):\(year - 1)") } label: {
                        HStack(spacing: 6) { Image(systemName: "chevron.left").font(.system(size: 14, weight: .semibold)); Text("Năm \(String(year - 1))") }
                            .font(LAType.bodyStrong).foregroundColor(LAColor.lunar).frame(maxWidth: .infinity, minHeight: 52)
                            .overlay(Capsule().stroke(LAColor.lunar.opacity(0.6), lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                }
                if year < hi {
                    Button { replaceTop("year:\(rec.id):\(year + 1)") } label: {
                        HStack(spacing: 6) { Text("Năm \(String(year + 1))"); Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)) }
                            .font(LAType.bodyStrong).foregroundColor(lsOnFill).frame(maxWidth: .infinity, minHeight: 52)
                            .background(Capsule().fill(lsFill))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 4)
        }
        .onChange(of: year) { _ in secs = nil; builtFor = nil }
    }

    private func build(_ t: LaSoText) {
        let y = year
        let input = rec.input(Int32(y))
        let jd = AppZone.todayJd()
        DispatchQueue.global(qos: .userInitiated).async {
            let s = LaSoUi.shared.tieuVanAs(text: t, input: input, todayJd: jd, addr: rec.addr ?? "AUTO")
            DispatchQueue.main.async { if y == year { secs = s; builtFor = y } }
        }
    }
}

// MARK: - Lộ trình 10 năm (Android LaSoRoad)

/// Lộ trình 10 năm ở bản đầy đủ: lời dẫn, khoảng hợp cho việc lớn, việc chưa có năm thuận hẳn, từng năm gập sẵn, cách chọn năm.
private struct LSRoadCard: View {
    let rec: LSRecord
    let c: Chart
    let text: LaSoText
    let go: (String) -> Void
    @State private var road: Road? = nil
    @State private var years = false
    @State private var how = false

    var body: some View {
        let y0 = Int(c.input.viewYear)
        LSCard(gap: 8) {
            Text("Lộ trình 10 năm").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text("Từ \(String(y0)) tới \(String(y0 + 9)): năm hợp cho việc lớn, năm nên giữ nhịp, đại vận đi qua.")
                .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            if let road {
                lsMd(road.lead).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                Text("Khoảng hợp cho việc lớn").font(LAType.secondaryStrong).foregroundColor(LAColor.lunar).accessibilityAddTraits(.isHeader).padding(.top, 6)
                if let e = road.empty { Text(e).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true) }
                ForEach(Array(road.windows.enumerated()), id: \.offset) { _, w in
                    LSRule()
                    VStack(alignment: .leading, spacing: 6) {
                        Text(w.title).font(LAType.bodyStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        Text("Năm " + w.span).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                        ForEach(w.basis, id: \.self) { b in
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text("·").font(LAType.secondaryStrong).foregroundColor(LAColor.lunar)
                                Text(b).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        Text(w.todo).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 6)
                }
                ForEach(Array(road.pending.enumerated()), id: \.offset) { _, p in
                    LSRule()
                    VStack(alignment: .leading, spacing: 6) {
                        Text(p.title).font(LAType.bodyStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        Text("Chưa có năm thuận hẳn, có năm dùng được").font(LAType.secondaryStrong).foregroundColor(LAColor.ink2)
                        Text(p.text).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 6)
                }
                LSRule()
                LSExpand(text: years ? "Thu gọn từng năm" : "Xem từng năm, \(String(y0)) tới \(String(y0 + 9))", open: years) { years.toggle() }
                if years {
                    ForEach(Array(road.years.enumerated()), id: \.offset) { i, r in
                        if i > 0 { LSRule() }
                        Button { if rec.hour >= 0 { go("year:\(rec.id):\(r.year)") } } label: { yearRow(r) }
                            .buttonStyle(.plain).disabled(rec.hour < 0)
                    }
                }
                LSExpand(text: how ? "Thu gọn" : "Năm hợp chọn thế nào", open: how) { how.toggle() }
                if how {
                    ForEach(road.notes, id: \.self) { Text($0).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
                }
            } else {
                Text("Đang dựng lộ trình…").font(LAType.secondary).foregroundColor(LAColor.ink2)
                    .onAppear {
                        let jd = AppZone.todayJd()
                        DispatchQueue.global(qos: .userInitiated).async {
                            let r = LaSoUi.shared.road(text: text, c: c, todayJd: jd)
                            DispatchQueue.main.async { road = r }
                        }
                    }
            }
        }
        .id("road")
    }

    private func yearRow(_ r: RoadYear) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                LSDot(level: LaSoUi.shared.level(t: r.level))
                Text(LaSoUi.shared.keepNames(t: r.label)).font(LAType.bodyStrong).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading)
                Text(r.level.label.lowercased()).font(LAType.label).foregroundColor(LAColor.ink2)
                if rec.hour >= 0 { Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(LAColor.ink2) }
            }
            lsMd(r.line).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            if let d = r.dai { lsMd(d).font(LAType.secondary).foregroundColor(r.daiChange ? LAColor.lunar : LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
            if !r.fits.isEmpty { Text("Năm hợp: " + r.fits.joined(separator: "; ") + ".").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true) }
            ForEach(r.plans, id: \.self) { Text($0).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true) }
            if let k = r.keep { lsMd(k).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true) }
        }
        .padding(.vertical, 8).frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
    }
}

// MARK: - Đặt cạnh lá số người nhà (Android LaSoPairCard, LaSoKin)

/// Người nhà của một lá theo quan hệ trong danh sách: lá "Bản thân" có bạn đời (vợ, chồng), con, bố mẹ; lá vợ, chồng có bạn đời là
/// "Bản thân" và các con; lá bố, mẹ có bạn đời là người kia và con là "Bản thân"; lá con có bố mẹ là "Bản thân" và vợ, chồng.
struct LSKin {
    var partner: LSRecord?
    var children: [LSRecord] = []
    var parents: [LSRecord] = []

    static func of(_ r: LSRecord, _ all: [LSRecord]) -> LSKin {
        let o = all.filter { $0.id != r.id }
        let spouse: (LSRecord) -> Bool = { $0.rel == "vo" || $0.rel == "chong" }
        switch r.rel {
        case "self": return LSKin(partner: o.first(where: spouse), children: o.filter { $0.rel == "con" },
                                  parents: o.filter { $0.rel == "bo" } + o.filter { $0.rel == "me" })
        case "vo", "chong": return LSKin(partner: o.first { $0.rel == "self" }, children: o.filter { $0.rel == "con" })
        case "bo": return LSKin(partner: o.first { $0.rel == "me" }, children: o.filter { $0.rel == "self" })
        case "me": return LSKin(partner: o.first { $0.rel == "bo" }, children: o.filter { $0.rel == "self" })
        case "con": return LSKin(partner: nil, parents: [o.first { $0.rel == "self" }, o.first(where: spouse)].compactMap { $0 })
        default: return LSKin(partner: nil)
        }
    }

    static func short(_ r: LSRecord) -> String {
        let n = r.name.trimmingCharacters(in: .whitespaces).components(separatedBy: " ").last ?? ""
        return n.isEmpty ? r.relLabel.lowercased() : n
    }
}

/// Thẻ ở bản đầy đủ của lá đang xem: mỗi người nhà đã mở đầy đủ thì đặt hai cung cạnh nhau; chưa mở hay chưa có giờ thì một dòng nhắc.
private struct LSPairCard: View {
    let rec: LSRecord
    let c: Chart
    let text: LaSoText
    let go: (String) -> Void
    @ObservedObject private var store = LSStore.shared
    @ObservedObject private var premium = Premium.shared

    var body: some View {
        let kin = LSKin.of(rec, store.list)
        let people = [kin.partner].compactMap { $0 } + kin.children + kin.parents
        if !people.isEmpty {
            let me = LaSoUi.shared.goiAs(c: c, addr: rec.addr ?? "AUTO")
            LSCard(gap: 8) {
                Text("Đặt cạnh lá số người nhà").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Text("Hai lá đặt cạnh nhau để tìm cách sống cùng cho thuận: nét hợp, chỗ cần nhường, việc nên làm.")
                    .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                ForEach(Array(people.enumerated()), id: \.element.id) { i, o in
                    let partner = o.id == kin.partner?.id
                    let parent = !partner && kin.parents.contains { $0.id == o.id }
                    let grown = parent && c.ageView >= 23
                    let kind = partner ? 0 : grown ? 1 : parent ? 2 : 3
                    let who = LSKin.short(o)
                    LSRule()
                    if o.hour < 0 {
                        LSRow(action: { go("chart:\(o.id)") }) {
                            Text("Lá số của \(who) chưa có giờ sinh nên chưa đặt cạnh được. Chạm để mở lá đó và thêm giờ sinh.")
                                .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
                        }
                    } else if !premium.open(o.item) {
                        let what = kind == 0 ? "Phu Thê của \(me) với Mệnh của \(who)." : kind == 1 ? "Phụ Mẫu của \(me) với Mệnh của \(who)."
                            : kind == 2 ? "Tử Tức của \(who) với Mệnh của \(me)." : "Tử Tức của \(me) với Mệnh của \(who)."
                        LSRow(action: { go("chart:\(o.id)") }) {
                            Text("Lá số của \(who) chưa mở đầy đủ. Mở đầy đủ lá đó (hoặc có gói Plus) để đặt cạnh " + what)
                                .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
                        }
                    } else {
                        LSPairBlock(mine: rec.input(c.input.viewYear), other: o.input(c.input.viewYear), kind: kind, text: text, openFirst: i == 0)
                    }
                }
            }
        }
    }
}

private struct LSPairBlock: View {
    let mine: LaSoInput
    let other: LaSoInput
    let kind: Int
    let text: LaSoText
    let openFirst: Bool
    @State private var read: LaSoPair.Read? = nil
    @State private var open: Bool? = nil
    @State private var why = false

    var body: some View {
        let isOpen = open ?? openFirst
        VStack(alignment: .leading, spacing: 6) {
            if let r = read {
                Text(r.title).font(LAType.bodyStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Text(r.sub).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                if isOpen {
                    ForEach(Array(r.parts.enumerated()), id: \.offset) { _, pt in
                        Text(pt.label).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar).accessibilityAddTraits(.isHeader).padding(.top, 4)
                        ForEach(pt.lines, id: \.self) { lsMd($0).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true) }
                    }
                    if !r.todo.isEmpty {
                        Text("Nên làm").font(LAType.secondaryStrong).foregroundColor(LAColor.lunar).accessibilityAddTraits(.isHeader).padding(.top, 4)
                        ForEach(r.todo, id: \.self) { t in
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text("·").font(LAType.bodyStrong).foregroundColor(LAColor.lunar)
                                lsMd(t).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    LSExpand(text: "Căn cứ và cách đặt cạnh", open: why) { why.toggle() }
                    if why {
                        Text(r.basis).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                        Text(r.note).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                    }
                }
                LSExpand(text: isOpen ? "Thu gọn" : "Xem phần đặt cạnh", open: isOpen) { open = !isOpen }
            } else {
                Text("Đang đặt hai lá cạnh nhau…").font(LAType.secondary).foregroundColor(LAColor.ink2)
                    .onAppear {
                        let a = mine, b = other, k = kind, t = text
                        DispatchQueue.global(qos: .userInitiated).async {
                            let r = LaSoUi.shared.pairRead(text: t, mine: a, other: b, kind: Int32(k))
                            DispatchQueue.main.async { read = r }
                        }
                    }
            }
        }
        .padding(.vertical, 4)
    }
}

/// "Câu hỏi của bạn" (AskCard Android, LS2): chọn 1–2 điều đang lo, lưu theo từng lá số. Bản đầy đủ: mỗi điều trả lời riêng năm nay
/// và năm tới (nền gốc, đại vận, từng năm, việc nên làm, nên tránh có căn cứ). Bản miễn phí: câu mở đầu của mỗi điều; phần đầy đủ nằm
/// sau thẻ mời sẵn có ở cuối trang (không đặt nút mua cạnh câu mở).
private struct LSAskCard: View {
    let rec: LSRecord
    let c: Chart
    let text: LaSoText
    let full: Bool
    @State private var codes: [String] = []
    @State private var answers: [LaSoAskUi.Block] = []
    @State private var busy = false
    @State private var open: Set<Int> = [0]

    private var key: String { "laso.worries.\(rec.id)" }

    var body: some View {
        let ui = LaSoAskUi.shared
        LSCard(gap: 8) {
            Text("Câu hỏi của bạn").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text(codes.isEmpty ? "Chọn một hoặc hai điều đang lo, lá số trả lời riêng cho năm nay và năm tới." : "Chạm để đổi điều đang lo, chọn tối đa hai.")
                .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 8, alignment: .leading)], alignment: .leading, spacing: 8) {
                ForEach(ui.options(c: c, codes: codes), id: \.key) { o in
                    LSChip(text: o.label, on: o.on) { save(ui.toggle(c: c, codes: codes, key: o.key)) }
                        .accessibilityAddTraits(o.on ? .isSelected : [])
                }
            }
            ForEach(ui.situations(c: c, codes: codes), id: \.key) { s in
                HStack(spacing: 8) {
                    Text(s.label + ":").font(LAType.label).foregroundColor(LAColor.ink2)
                    LSChip(text: s.yes, on: s.has) { save(ui.setSituation(c: c, codes: codes, key: s.key, has: true)) }
                    LSChip(text: s.no, on: !s.has) { save(ui.setSituation(c: c, codes: codes, key: s.key, has: false)) }
                }
            }
            if !codes.isEmpty && answers.isEmpty && busy {
                Text("Đang soạn lời trả lời…").font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.top, 6)
            }
            ForEach(Array(answers.enumerated()), id: \.offset) { i, a in
                Rectangle().fill(LAColor.line).frame(height: 1).padding(.top, 6)
                block(i, a)
            }
            if !full && !answers.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "lock").font(.system(size: 14)).foregroundColor(LAColor.ink2).padding(.top, 2)
                    Text("Phần trả lời đầy đủ (nền gốc, đại vận, từng năm, việc nên làm, nên tránh, có căn cứ) nằm trong bản đầy đủ của lá số.")
                        .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 4)
            }
        }
        .onAppear { codes = UserDefaults.standard.stringArray(forKey: key) ?? [] }
        .task(id: codes) { await load() }
    }

    @ViewBuilder private func block(_ i: Int, _ a: LaSoAskUi.Block) -> some View {
        let isOpen = open.contains(i)
        VStack(alignment: .leading, spacing: 6) {
            Text(a.title).font(LAType.bodyStrong).foregroundColor(LAColor.ink).padding(.top, 4).accessibilityAddTraits(.isHeader)
            lsMd(a.opener).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(LAColor.lunar.opacity(0.08)))
            if full {
                if isOpen {
                    ForEach(Array(zip(a.heads, a.paras).enumerated()), id: \.offset) { _, hp in
                        Text(hp.0).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar).padding(.top, 4)
                        lsMd(hp.1).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    }
                    bullets("Việc nên làm", a.todo)
                    bullets("Nên tránh", a.avoid)
                    if let t = a.houseTitle { bullets(t, a.house) }
                }
                LSExpand(text: isOpen ? "Thu gọn" : "Đọc trả lời đầy đủ", open: isOpen) {
                    if isOpen { open.remove(i) } else { open.insert(i) }
                }
            }
        }
    }

    @ViewBuilder private func bullets(_ title: String, _ items: [String]) -> some View {
        if !items.isEmpty {
            Text(title).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar).padding(.top, 6)
            ForEach(items, id: \.self) { t in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("·").font(LAType.bodyStrong).foregroundColor(LAColor.lunar)
                    lsMd(t).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func save(_ v: [String]) {
        codes = v
        UserDefaults.standard.set(v, forKey: key)
    }

    private func load() async {
        guard !codes.isEmpty else { answers = []; return }
        busy = true
        let t = text, ch = c, cs = codes, today = AppZone.todayJd(), ad = rec.addr ?? "AUTO"
        let r = await Task.detached(priority: .userInitiated) { LaSoAskUi.shared.answers(text: t, c: ch, codes: cs, todayJd: today, addr: ad) }.value
        if cs == codes { answers = r }
        busy = false
    }
}

/// Nơi sinh ở nước ngoài: những nơi có nhiều gia đình Việt; máy đang ở nước ngoài thì thêm "Nơi đang ở" lên đầu.
struct LSCitySheet: View {
    var title = "Nơi sinh ở nước ngoài"
    let onPick: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let list = LaSoUi.shared.ABROAD.map { ($0[0], $0[1]) }
        let here = TimeZone.current.identifier
        let rows = (here.contains("/") && !here.hasPrefix("Asia/Ho_Chi_Minh") && !here.hasPrefix("Asia/Saigon") && !list.contains { $0.1 == here }
            ? [("Nơi đang ở (" + (here.components(separatedBy: "/").last ?? "").replacingOccurrences(of: "_", with: " ") + ")", here)] : []) + list
        NavigationStack {
            List(rows, id: \.1) { r in
                Button { onPick(r.1); dismiss() } label: { Text(r.0).font(LAType.body).foregroundColor(LAColor.ink).frame(minHeight: 44) }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}

// MARK: - Tải lá số

/// Ảnh lá số đủ sao 12 cung để lưu, gửi (LaSoExport Android): có tên ứng dụng Lịch Âm để người nhận biết nguồn.
private struct LSExportCard: View {
    let rec: LSRecord
    let c: Chart
    let showName: Bool
    let showBirth: Bool
    let tamHop: Bool
    var body: some View {
        VStack(spacing: 10) {
            Text("Lá số tử vi" + (showName && !rec.name.isEmpty ? ": " + rec.name : "")).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
            Text("\(rec.male ? "Nam" : "Nữ") · \(LaSoUi.shared.yearLabel(input: c.input))").font(LAType.label).foregroundColor(LAColor.ink2)
            LSGrid(rec: rec, c: c, sel: tamHop ? c.menh : -1, year: false, width: 398, marks: tamHop, showName: showName, showBirth: showBirth) { _ in }
            Text("Lập bằng ứng dụng Lịch Âm").font(LAType.label).foregroundColor(LAColor.lunar)
        }
        .padding(16)
        .frame(width: 430)
        .background(LAColor.bg)
    }
}

/// Màn "Tải lá số": ảnh đầu màn, tùy chọn ảnh gập lại, chia sẻ hay lưu ảnh, gửi dạng chữ.
private struct LSExportScreen: View {
    let rec: LSRecord
    @State private var showName = true
    @State private var showBirth = false
    @State private var dark = false
    @State private var tamHop = false
    @State private var more = false
    @State private var img: UIImage?
    @State private var full = false

    var body: some View {
        let c = rec.chart()
        VStack(alignment: .leading, spacing: 12) {
            Button { if img != nil { full = true } } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2)
                    if let img { Image(uiImage: img).resizable().scaledToFit() } else { ProgressView().tint(LAColor.lunar) }
                }
                .aspectRatio(img.map { $0.size.width / $0.size.height } ?? 0.7, contentMode: .fit)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(LAColor.line, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Lá số đủ sao 12 cung của \(rec.name.isEmpty ? "lá số" : rec.name)")
            .accessibilityHint("Xem to")
            Text("Bản in lá số đủ sao 12 cung, có tên ứng dụng Lịch Âm để người nhận biết nguồn. Chạm ảnh để xem to.")
                .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            LSCard(gap: 0) {
                Button { more.toggle() } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Tùy chọn ảnh").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                            Text(summary).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                        Image(systemName: more ? "chevron.up" : "chevron.down").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink2)
                    }
                    .frame(minHeight: 56).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if more {
                    toggle("Hiện họ tên", "Tắt khi gửi cho người ngoài", $showName)
                    toggle("Hiện ngày giờ sinh", "Ngày dương, ngày âm, can chi tháng ngày giờ", $showBirth)
                    toggle("Nền tối", "Để xem trên máy; in thì dùng nền sáng", $dark)
                    toggle("Tam phương tứ chính cung Mệnh", "Đánh dấu hai cung tam hợp, cung xung chiếu của cung Mệnh", $tamHop)
                    if !showName || !showBirth {
                        Text("Người rành tử vi vẫn có thể suy ra tháng và giờ sinh từ vị trí các sao.").font(LAType.label).foregroundColor(LAColor.ink2)
                            .fixedSize(horizontal: false, vertical: true).padding(.vertical, 6)
                    }
                }
            }
            if let img {
                let im = Image(uiImage: img)
                ShareLink(item: im, message: Text("Lá số tử vi lập bằng ứng dụng Lịch Âm"), preview: SharePreview("Lá số tử vi", image: im)) {
                    HStack(spacing: 8) {
                        Image(systemName: "square.and.arrow.up").font(.system(size: 16, weight: .semibold))
                        Text("Chia sẻ hoặc lưu ảnh").font(LAType.bodyStrong)
                    }
                    .foregroundColor(lsOnFill).frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(lsFill))
                }
            }
            ShareLink(item: LaSoUi.shared.shareText(c: c, name: rec.name, showName: showName, showBirth: showBirth)) {
                Text("Gửi dạng chữ").font(LAType.secondaryStrong).foregroundColor(LAColor.lunar).frame(maxWidth: .infinity, minHeight: 44)
            }
        }
        .task(id: "\(showName)\(showBirth)\(dark)\(tamHop)") { render(c) }
        .fullScreenCover(isPresented: $full) {
            ZStack(alignment: .topTrailing) {
                Color.black.ignoresSafeArea()
                if let img {
                    ScrollView([.horizontal, .vertical]) { Image(uiImage: img).resizable().scaledToFit().frame(width: UIScreen.main.bounds.width * 2) }
                }
                Button { full = false } label: {
                    Image(systemName: "xmark").font(.system(size: 17, weight: .bold)).foregroundColor(.white).frame(width: 44, height: 44)
                        .background(Circle().fill(Color.white.opacity(0.2)))
                }
                .padding(16).accessibilityLabel("Đóng")
            }
        }
    }

    private var summary: String {
        let parts = [showName ? "có họ tên" : "ẩn họ tên", showBirth ? "có ngày giờ sinh" : "ẩn ngày giờ sinh"] + (dark ? ["nền tối"] : []) + (tamHop ? ["có tam phương tứ chính"] : [])
        let s = parts.joined(separator: ", ")
        return s.prefix(1).uppercased() + s.dropFirst()
    }

    @MainActor private func render(_ c: Chart) {
        let v = LSExportCard(rec: rec, c: c, showName: showName, showBirth: showBirth, tamHop: tamHop)
            .environment(\.colorScheme, dark ? .dark : .light)
            .environment(\.dynamicTypeSize, .large)
        let r = ImageRenderer(content: v)
        r.scale = 3
        img = r.uiImage
    }

    private func toggle(_ t: String, _ sub: String, _ on: Binding<Bool>) -> some View {
        VStack(spacing: 0) {
            Rectangle().fill(LAColor.line).frame(height: 1)
            Toggle(isOn: on) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(t).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text(sub).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
            }
            .tint(LAColor.lunar).padding(.vertical, 8)
        }
    }
}

// MARK: - Bản luận cũ (app Flutter 2.x)

/// Bài luận của lá số lập ở app cũ (Android LegacyReadings): đọc GetStorage.gs, interpretation_cache.gs trong Documents một lần, ở luồng nền.
final class LSLegacy: ObservableObject {
    static let shared = LSLegacy()
    @Published private(set) var map: [String: LegacyIos.LegacyReading]? = nil
    private var started = false

    func load() {
        if started { return }
        started = true
        // CI: qa_ls_legacy=1 dùng bài mẫu cho lá "seed" (Nguyễn Văn An, 15/4/1990, giờ Thìn).
        if UserDefaults.standard.string(forKey: "qa_ls_legacy") == "1" {
            let item = ##"{"ho_ten":"Nguyễn Văn An","gioi_tinh":"Nam","ngay_sinh":"1990-04-15T00:00:00.000","gio_sinh":"Thìn (7h-9h)","created_at":"2026-04-20T10:00:00.000","interpretation_data":{"raw_content":"# Tổng quan lá số\nNgười tuổi Canh Ngọ, **Mệnh Lộ Bàng Thổ**.\n- Tính tình thẳng thắn, chịu khó.\n- Trung vận khá, hậu vận an nhàn."},"data":{"input_summary":{"ho_ten":"Nguyễn Văn An","gioi_tinh":"Nam","duong_lich_str":"15/04/1990","am_lich_str":"21/03/1990","nam_xem":"2026"}}}"##
            let cache = #"{"nguyễn văn an|nam|15/04/1990|21/03/1990|2026_MỆNH":"Cung Mệnh có **Tử Vi** tọa thủ.","nguyễn văn an|nam|15/04/1990|21/03/1990|2026_QUAN LỘC":"Công việc ổn định."}"#
            let m = LegacyIos.shared.readings(getStorageRaw: "{\"laso_list\":[\(item)]}", interpCacheRaw: cache)
            map = m["legacy0"].map { ["seed": $0] } ?? [:]
            return
        }
        DispatchQueue.global(qos: .utility).async {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            func file(_ name: String) -> String? {
                guard let docs else { return nil }
                for n in ["\(name).gs", "\(name).bak"] {
                    if let s = try? String(contentsOf: docs.appendingPathComponent(n), encoding: .utf8), !s.isEmpty { return s }
                }
                return nil
            }
            let gs = file("GetStorage")
            let m = gs == nil ? [:] : LegacyIos.shared.readings(getStorageRaw: gs, interpCacheRaw: file("interpretation_cache"))
            DispatchQueue.main.async { self.map = m }
        }
    }

    /// Bài cũ của [rec] nếu còn đúng lá đó (chưa sửa ngày, giờ sinh, giới tính).
    func reading(_ rec: LSRecord) -> LegacyIos.LegacyReading? {
        guard rec.id.hasPrefix("legacy") || rec.id == "seed", let r = map?[rec.id], !r.isEmpty,
              r.matches(year: Int32(rec.y), month: Int32(rec.m), day: Int32(rec.d), male: rec.male, hour: Int32(rec.hour)) else { return nil }
        return r
    }
}

private struct LSLegacyRow: View {
    let rec: LSRecord
    let onOpen: () -> Void
    @ObservedObject private var legacy = LSLegacy.shared
    var body: some View {
        Group {
            if legacy.reading(rec) != nil {
                Button(action: onOpen) {
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Bản luận cũ từ phiên bản trước").font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                            Text("Bài luận lập ở phiên bản trước, để đọc lại và tham khảo").font(LAType.label).foregroundColor(LAColor.ink2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(LAColor.ink3)
                    }
                    .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(LAColor.paper))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .onAppear { if rec.id.hasPrefix("legacy") || rec.id == "seed" { legacy.load() } }
    }
}

private struct LSLegacyScreen: View {
    let rec: LSRecord
    @ObservedObject private var legacy = LSLegacy.shared
    @State private var open: Set<Int> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let r = legacy.reading(rec) {
                LSCard(gap: 6) {
                    // Chủ sản phẩm 8/12/2026 (Android): không nói bài cũ "chưa soát" hay "khác sách".
                    Text("Đây là bài luận của lá số này ở phiên bản Lịch Âm trước" + (r.made.map { " (lập ngày \($0))" } ?? "") + ", giữ nguyên để bạn đọc lại. "
                         + "Phiên bản mới luận theo cách tính và nội dung soạn mới, nên có chỗ cách diễn đạt và nhận định khác. Bài luận chính hiện nay nằm ở phần Luận giải.")
                        .font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                }
                if let g = r.general {
                    LSCard(gap: 8) {
                        Text("Bài luận chung").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        LSLegacyText(md: g)
                    }
                }
                if !r.palaceTexts.isEmpty {
                    LSCard(gap: 0) {
                        Text("Luận từng cung").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader).padding(.bottom, 4)
                        ForEach(Array(r.palaceNames.enumerated()), id: \.offset) { i, name in
                            LSExpand(text: "Cung \(name)", open: open.contains(i)) { if open.contains(i) { open.remove(i) } else { open.insert(i) } }
                            if open.contains(i) { LSLegacyText(md: r.palaceTexts[i]).padding(.bottom, 10) }
                        }
                    }
                }
            } else if legacy.map != nil {
                Text("Lá số này không có bản luận cũ, hoặc thông tin lá số đã sửa sau khi chuyển sang.").font(LAType.body).foregroundColor(LAColor.ink2)
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4)
            } else {
                ProgressView().tint(LAColor.lunar).padding(.top, 8)
            }
        }
        .onAppear { legacy.load() }
    }
}

/// Chữ bài cũ: máy chủ app cũ trả markdown đơn giản (#, -, *, **đậm**).
private struct LSLegacyText: View {
    let md: String
    var body: some View {
        let lines = md.replacingOccurrences(of: "\r", with: "").components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.trimmingCharacters(in: CharacterSet(charactersIn: "-*_=")).isEmpty }
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                if line.hasPrefix("#") {
                    Text(String(line.drop(while: { $0 == "#" })).trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "**", with: ""))
                        .font(LAType.bodyStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                } else if line.hasPrefix("- ") || line.hasPrefix("* ") || line.hasPrefix("• ") {
                    Text(Self.bold("• " + String(line.dropFirst(2)).trimmingCharacters(in: .whitespaces))).font(LAType.body).foregroundColor(LAColor.ink)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(Self.bold(line)).font(LAType.body).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    static func bold(_ s: String) -> AttributedString {
        var out = AttributedString()
        for (i, part) in s.components(separatedBy: "**").enumerated() {
            var a = AttributedString(part)
            if i % 2 == 1 { a.inlinePresentationIntent = .stronglyEmphasized }
            out += a
        }
        return out
    }
}
