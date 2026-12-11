import SwiftUI
import LichAmCore

// Đặt tên cho con (Android ui/datten, docs/design/dat-ten-v1): màn đầu → Tìm tên → Tên gợi ý → Chi tiết; Xem tên định đặt; Tên cần tránh;
// Chọn họ; Cách đặt tên; So sánh tên đã lưu. Không chấm điểm: một lời chốt (Nên chọn, Cân nhắc, Góp ý) theo tên chính với mệnh của bé.
// Kiểm tra cứng (kỵ húy, nói lái, giấy khai sinh) luôn miễn phí; phân tích đầy đủ một tên mở bằng lượt miễn phí, Plus hoặc mua Đặt tên.
// Lời và cách xếp ở core naming/DatTenUi.

/// Bộ tên (datten.json, khoảng 300 KB): nạp ở luồng nền một lần, lần mở sau vẽ ngay.
final class DTEngine: ObservableObject {
    static let shared = DTEngine()
    @Published private(set) var engine: NameEngine?
    private var loading = false
    func load() {
        guard engine == nil, !loading else { return }
        loading = true
        DispatchQueue.global(qos: .userInitiated).async {
            let e = Bundle.main.url(forResource: "datten", withExtension: "json")
                .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
                .map { DatTenUi.shared.load(text: $0) }
            DispatchQueue.main.async { self.engine = e; self.loading = false }
        }
    }
}

/// Lưu trên máy (prefs "datten" Android): bé, tên cần tránh, mức kiêng, tên đã lưu và chữ Hán đã chọn.
final class DTStore: ObservableObject {
    static let shared = DTStore()
    private let d = UserDefaults.standard
    private func k(_ s: String) -> String { "datten." + s }

    @Published var sex: Int { didSet { d.set(sex, forKey: k("sex")) } }
    @Published var surname: String { didSet { d.set(surname, forKey: k("surname")) } }
    @Published var headOrder: Bool { didSet { d.set(headOrder, forKey: k("headOrder")) } }
    @Published var birthJd: Int { didSet { d.set(birthJd, forKey: k("birthJd")) } }
    @Published var wishes: [String] { didSet { d.set(wishes, forKey: k("wishes")) } }
    @Published var middle: String { didSet { d.set(middle, forKey: k("middle")) } }
    @Published var avoids: [Avoid] { didSet { d.set(DatTenUi.shared.encodeAvoids(a: avoids), forKey: k("avoids")) } }
    @Published var near: Bool { didSet { d.set(near, forKey: k("ruleNear")) } }
    @Published var ruleMiddle: Bool { didSet { d.set(ruleMiddle, forKey: k("ruleMiddle")) } }
    @Published var docTrai: Bool { didSet { d.set(docTrai, forKey: k("ruleDocTrai")) } }
    @Published var saved: [String] { didSet { d.set(saved, forKey: k("saved")) } }
    @Published var savedChars: [String: String] { didSet { d.set(savedChars, forKey: k("savedChars")) } }
    @Published var siblings: [String] { didSet { d.set(siblings, forKey: k("siblings")) } }
    @Published var familyAsked: [String] { didSet { d.set(familyAsked, forKey: k("familyAsked")) } }
    @Published var eldersAsked: Bool { didSet { d.set(eldersAsked, forKey: k("eldersAsked")) } }
    @Published var lastCheck: String { didSet { d.set(lastCheck, forKey: k("lastCheck")) } }
    /// Ngày giờ sinh của bé cho Bát tự, dạng Android ("2026-05-15 14:30;z=Asia/Tokyo;vn"); rỗng là chưa nhập.
    @Published var born: String { didSet { d.set(born, forKey: k("born")) } }
    @Published private var parents: [String: Int]

    private init() {
        let d = UserDefaults.standard
        // CI: qa_datten seed điền sẵn dữ liệu thử như bản bench Android.
        if d.string(forKey: "qa_datten") == "seed" {
            d.set(DatTenUi.shared.encodeAvoids(a: [DatTenUi.shared.avoid(name: "Hùng", who: "Ông nội", dislike: false), DatTenUi.shared.avoid(name: "Lan", who: "Bà ngoại", dislike: false),
                                                  DatTenUi.shared.avoid(name: "Phúc", who: "Cụ nội", dislike: false), DatTenUi.shared.avoid(name: "Bảo", who: "Ông ngoại", dislike: false),
                                                  DatTenUi.shared.avoid(name: "Tuấn", who: "", dislike: true)]), forKey: "datten.avoids")
            d.set(1, forKey: "datten.sex"); d.set("Nguyễn", forKey: "datten.surname"); d.set(false, forKey: "datten.headOrder")
            d.set(Int(LunarCalendar.shared.jdFromDate(day: 15, month: 5, year: 2026)), forKey: "datten.birthJd")
            d.set(["thong_minh", "binh_an"], forKey: "datten.wishes"); d.set("", forKey: "datten.middle"); d.set(true, forKey: "datten.eldersAsked")
            d.set(d.string(forKey: "qa_dt_check") ?? "", forKey: "datten.lastCheck")
            d.set(d.string(forKey: "qa_dt_saved") == "1" ? ["Nguyễn Minh Châu", "Nguyễn Bảo An", "Nguyễn Ngọc Khê"] : [String](), forKey: "datten.saved")
            d.removeObject(forKey: "datten.savedChars")
        }
        sex = d.object(forKey: "datten.sex") as? Int ?? 2
        surname = d.string(forKey: "datten.surname") ?? ""
        headOrder = d.bool(forKey: "datten.headOrder")
        birthJd = d.integer(forKey: "datten.birthJd")
        wishes = d.stringArray(forKey: "datten.wishes") ?? []
        middle = d.string(forKey: "datten.middle") ?? ""
        avoids = DatTenUi.shared.decodeAvoids(s: d.string(forKey: "datten.avoids") ?? "")
        near = d.object(forKey: "datten.ruleNear") as? Bool ?? true
        ruleMiddle = d.object(forKey: "datten.ruleMiddle") as? Bool ?? true
        docTrai = d.bool(forKey: "datten.ruleDocTrai")
        saved = d.stringArray(forKey: "datten.saved") ?? []
        savedChars = d.dictionary(forKey: "datten.savedChars") as? [String: String] ?? [:]
        siblings = d.stringArray(forKey: "datten.siblings") ?? []
        familyAsked = d.stringArray(forKey: "datten.familyAsked") ?? []
        eldersAsked = d.bool(forKey: "datten.eldersAsked")
        lastCheck = d.string(forKey: "datten.lastCheck") ?? ""
        born = d.string(forKey: "datten.born") ?? ""
        parents = d.dictionary(forKey: "datten.parents") as? [String: Int] ?? [:]
    }

    var rules: AvoidRules { DatTenUi.shared.rules(near: near, middle: ruleMiddle, docTrai: docTrai) }
    var lunarYear: Int { Int(DatTenUi.shared.lunarYear(jd: Int32(birthJd))) }
    /// [tên mệnh, hành]; nil khi chưa có ngày sinh.
    var menh: [String]? { let m = DatTenUi.shared.menh(jd: Int32(birthJd)); return m.count == 2 ? m : nil }
    var hasElders: Bool { DatTenUi.shared.hasElders(own: avoids) }

    /// Năm sinh bố ("bo") / mẹ ("me") người dùng tự nhập: nil chưa chỉnh, 0 để trống.
    func parentYear(_ key: String) -> Int? { parents[key] }
    func setParentYear(_ key: String, _ y: Int) { parents[key] = y; d.set(parents, forKey: "datten.parents") }

    /// Bố mẹ có năm sinh: ("Bố", năm), ("Mẹ", năm); chưa chỉnh thì lấy theo hồ sơ và người vợ / chồng trong Gia đình.
    func parentYears() -> [(String, Int)] {
        let p = ProfileStore.shared
        let sp = FamilyStore.shared.members.first { $0.relation == "vo" || $0.relation == "chong" }
        let def = DatTenUi.shared.defaultParentYears(gender: Int32(p.genderCode), birthYear: Int32(p.birthYear ?? 0), spouseRel: sp?.relation ?? "", spouseYear: sp?.year ?? 0).map { $0.intValue }
        var out: [(String, Int)] = []
        for (i, (key, who)) in [("bo", "Bố"), ("me", "Mẹ")].enumerated() {
            let y = parentYear(key).map { $0 > 0 ? $0 : 0 } ?? def[i]
            if y > 0 { out.append((who, y)) }
        }
        return out
    }

    func choiceOf(_ engine: NameEngine, _ name: String) -> String {
        DatTenUi.shared.savedChoice(engine: engine, name: name, stored: savedChars[name], wishes: wishes)
    }

    func toggleSave(_ name: String, _ choice: String) {
        if let i = saved.firstIndex(of: name) { saved.remove(at: i); savedChars[name] = nil }
        else { saved.insert(name, at: 0); savedChars[name] = choice }
    }

    func updateChoice(_ name: String, _ choice: String) {
        if saved.contains(name), savedChars[name] != choice { savedChars[name] = choice }
    }

    /// Tên bố mẹ, ông bà trong hồ sơ để mời thêm vào Tên cần tránh (chưa hỏi, chưa có).
    func familyPending() -> [Avoid] {
        let p = ProfileStore.shared
        let m = FamilyStore.shared.members
        return DatTenUi.shared.familySuggest(selfName: p.name, gender: Int32(p.genderCode), relations: m.map(\.relation), names: m.map(\.name), own: avoids, asked: familyAsked)
    }

    func familyDone(_ add: [Avoid], pending: [Avoid]) {
        if !add.isEmpty { avoids += add }
        familyAsked += pending.map { DatTenUi.shared.familyKey(name: $0.name) }
    }
}

// MARK: - Khối hình

/// Ô chữ Hán sơn mài đỏ lì xì (nhóm Gia đình), chữ kem, viền chỉ vàng; [han] nil: ô viền nét đứt.
struct DTSonTile: View {
    let han: String?
    var size: CGFloat = 44
    var body: some View {
        let r = size * 0.29
        Group {
            if let han {
                ZStack {
                    RoundedRectangle(cornerRadius: r, style: .continuous).fill(HubTone.giaDinh.fill)
                    RoundedRectangle(cornerRadius: max(2, r - 3), style: .continuous).stroke(HubGold.opacity(0.5), lineWidth: 1).padding(3)
                    Text(han).font(.system(size: size * 0.5, weight: .bold, design: .serif)).foregroundColor(HubCream).lineLimit(1).minimumScaleFactor(0.5)
                }
            } else {
                RoundedRectangle(cornerRadius: r, style: .continuous).stroke(LAColor.line, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

private struct DTElDot: View {
    let hanh: String
    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(tuElementColor(hanh)).frame(width: 11, height: 11)
                .overlay(Circle().stroke(hanh == "Kim" ? LAColor.ink2 : .clear, lineWidth: 1.5))
            Text(hanh).font(LAType.labelStrong).foregroundColor(LAColor.ink2).lineLimit(1)
        }
    }
}

/// Nhãn chốt: 0 Nên chọn (nền xanh), 1 Cân nhắc (viền nâu đồng), 2 Góp ý (viền xám).
private struct DTLevel: View {
    let level: Int
    let text: String
    var big = false
    var body: some View {
        let col: Color = level == 0 ? .white : level == 1 ? LAColor.lunar : LAColor.ink2
        Text(text).font(big ? LAType.bodyStrong : LAType.labelStrong).foregroundColor(col).lineLimit(1)
            .padding(.horizontal, big ? 14 : 10).padding(.vertical, big ? 4 : 3)
            .background(RoundedRectangle(cornerRadius: 12).fill(level == 0 ? LAColor.accFill : .clear))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(level == 0 ? .clear : level == 1 ? LAColor.lunar : LAColor.ink3, lineWidth: 1.5))
            .fixedSize()
    }
}

private struct DTCheck: View {
    let text: String
    var sub: String? = nil
    /// 0 ổn, 1 cần lưu ý, 2 cần lưu ý (đậm), 3 trung tính.
    var kind = 0
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: kind == 0 ? "checkmark" : "info.circle")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(kind == 0 ? LAColor.acc : kind == 2 ? LAColor.ink : kind == 3 ? LAColor.ink2 : LAColor.lunar)
                .frame(width: 18).padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text(text).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                if let sub { dtSub(sub) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 4)
    }
}

private func dtSub(_ s: String) -> some View {
    Text(s).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
}

private func dtTitle(_ s: String) -> some View {
    Text(s).font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader).fixedSize(horizontal: false, vertical: true)
}

private struct DTLink: View {
    let text: String
    var color: Color = LAColor.acc
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text).font(LAType.secondaryStrong).foregroundColor(color).multilineTextAlignment(.leading)
                .frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct DTPrimary: View {
    let text: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text).font(LAType.bodyStrong).foregroundColor(.white)
                .frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(LAColor.accFill))
        }
        .buttonStyle(.plain)
    }
}

private struct DTSubHeader: View {
    let title: String
    var sub: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            if let sub { Text(sub).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
        }
        .padding(.horizontal, 4).frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct DTInput: View {
    let placeholder: String
    @Binding var text: String
    var onSubmit: (() -> Void)? = nil
    var body: some View {
        TextField(placeholder, text: $text)
            .font(LAType.body).foregroundColor(LAColor.ink).textInputAutocapitalization(.words).autocorrectionDisabled()
            .submitLabel(onSubmit != nil ? .search : .done)
            .onSubmit { onSubmit?() }
            .padding(.horizontal, 14).frame(minHeight: 52)
            .background(RoundedRectangle(cornerRadius: 14).fill(LAColor.paper))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(LAColor.line, lineWidth: 1.5))
    }
}

private struct DTChip: View {
    let text: String
    let on: Bool
    var dot: Color? = nil
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let dot { Circle().fill(dot).frame(width: 9, height: 9) }
                Text(text).font(LAType.secondaryStrong).foregroundColor(on ? .white : LAColor.ink).lineLimit(1)
            }
            .padding(.horizontal, 14).frame(minHeight: 48)
            .background(Capsule().fill(on ? LAColor.accFill : .clear))
            .overlay(Capsule().stroke(on ? .clear : LAColor.line, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }
}

private struct DTRule: View { var body: some View { Rectangle().fill(LAColor.line).frame(height: 1) } }

// MARK: - Trang

struct DatTenView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var loader = DTEngine.shared
    @StateObject private var results = DTResultsModel()
    @State private var stack: [String] = {
        let s = UserDefaults.standard.string(forKey: "qa_dt_screen")
        return ["home"] + (s.map { [$0] } ?? [])
    }()
    @State private var forward = true

    /// Đi tới, lùi trang con có hiệu ứng trượt (như LaSoView).
    private func push(_ k: String) { move(true) { $0.append(k) } }
    private func pop() { guard stack.count > 1 else { return }; move(false) { $0.removeLast() } }
    private func move(_ f: Bool, _ change: @escaping (inout [String]) -> Void) {
        forward = f
        DispatchQueue.main.async { withAnimation(.easeInOut(duration: 0.28)) { change(&stack) } }
    }

    var body: some View {
        VStack(spacing: 0) {
            TVHeader(title: "Đặt tên cho con") { if stack.count > 1 { pop() } else { dismiss() } }
            if let engine = loader.engine {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            Color.clear.frame(height: 0).id("top")
                            DTPage(engine: engine, top: stack.last ?? "home", results: results, go: { push($0) }, back: { pop() },
                                   replaceTop: { stack[stack.count - 1] = $0 }, reset: { stack = $0 })
                                .slidePage(String(stack.count), forward: forward)
                        }
                        .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 32)
                    }
                    .onChange(of: stack) { _ in proxy.scrollTo("top") }
                }
            } else {
                Spacer()
                ProgressView().tint(LAColor.acc)
                Spacer()
            }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .innerStackNav(depth: stack.count) { pop() }
        .onAppear { loader.load() }
    }
}

/// Bộ lọc và trang đang xem ở Tên gợi ý: mở chi tiết rồi quay lại vẫn còn.
final class DTResultsModel: ObservableObject {
    @Published var hanh: String?
    @Published var style = ""
    @Published var pop = 0
    @Published var noMid = false
    @Published var wishF: [String] = []
    @Published var parentsOk = false
    @Published var shown = Int(DatTenUi.shared.PAGE)
    @Published var chars: [String: Int] = [:]
    @Published var dropWish = false
    var pageKey = ""
    private var cacheKey = ""
    private var cache: [NameEngine.Suggestion] = []
    func clear() { wishF = []; style = ""; pop = 0; noMid = false; parentsOk = false }
    func list(_ key: String, _ make: () -> [NameEngine.Suggestion]) -> [NameEngine.Suggestion] {
        if key != cacheKey { cache = make(); cacheKey = key }
        return cache
    }
}

private struct DTPage: View {
    let engine: NameEngine
    let top: String
    @ObservedObject var results: DTResultsModel
    let go: (String) -> Void
    let back: () -> Void
    let replaceTop: (String) -> Void
    let reset: ([String]) -> Void
    @ObservedObject private var store = DTStore.shared

    var body: some View {
        switch top {
        case "find": DTFind(engine: engine) { if !store.hasElders && !store.eldersAsked { go("elders") } else { go("results") } } onAvoid: { go("avoid") } onSurname: { go("surname") }
        case "elders": DTElders(engine: engine) { store.eldersAsked = true; replaceTop("results") }
        case "results": DTResults(engine: engine, ui: results, onEdit: back) { go("detail:" + $0) }
        case "check": DTCheckScreen(engine: engine, onAvoid: { go("avoid") }, onFind: { reset(["home", "find"]) })
        case "avoid": DTAvoid(engine: engine)
        case "surname": DTSurname(engine: engine) { s, head in store.surname = s; store.headOrder = head; back() }
        case "guide": DTGuide()
        case "compare": DTCompare(engine: engine) { go("detail:" + $0) }
        case "battu": DTBatTu(engine: engine) { go("detail:" + $0) }
        default:
            if top.hasPrefix("detail:") {
                DTDetail(engine: engine, key: String(top.dropFirst(7)), onAvoid: { go("avoid") })
            } else {
                DTHome(engine: engine, go: go)
            }
        }
    }
}

// MARK: - Màn đầu

private struct DTFamilyCard: View {
    let pending: [Avoid]
    let onDone: ([Avoid]) -> Void
    @State private var off: Set<String> = []
    var body: some View {
        let chosen = pending.filter { !off.contains(DatTenUi.shared.familyKey(name: $0.name)) }
        ZCard(gap: 8) {
            HStack { dtTitle("Tên trong hồ sơ gia đình"); Spacer(); Image(systemName: "shield").foregroundColor(LAColor.acc) }
            Text("Hồ sơ có tên bố mẹ, ông bà của bé. Thêm vào Tên cần tránh để app không gợi ý trùng (kỵ húy)?").font(LAType.secondary).foregroundColor(LAColor.ink)
            FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                ForEach(pending, id: \.name) { a in
                    let k = DatTenUi.shared.familyKey(name: a.name)
                    DTChip(text: DatTenUi.shared.familyChip(a: a), on: !off.contains(k)) { if off.contains(k) { off.remove(k) } else { off.insert(k) } }
                }
            }
            ZTonal(text: chosen.isEmpty ? "Không thêm tên nào" : "Thêm \(chosen.count) tên vào Tên cần tránh") { onDone(chosen) }
            DTLink(text: "Không cần", color: LAColor.ink2) { onDone([]) }
        }
    }
}

private struct DTHome: View {
    let engine: NameEngine
    let go: (String) -> Void
    @ObservedObject private var store = DTStore.shared
    @ObservedObject private var premium = Premium.shared
    @ObservedObject private var family = FamilyStore.shared
    @Environment(\.dynamicTypeSize) private var dts
    @State private var offer: PaywallOffer?

    var body: some View {
        let ui = DatTenUi.shared
        let pending = store.familyPending()
        ZCard(gap: 10) {
            HStack(spacing: 14) {
                DTSonTile(han: "名", size: 56)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Chọn tên cho bé").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    Text("Nghĩa đẹp, hợp mệnh của bé, không trùng tên người thân.").font(LAType.secondary).foregroundColor(LAColor.ink2)
                }
            }
            dtSub("Ý nghĩa bố mẹ gửi gắm vào tên là điều quan trọng nhất; hợp mệnh để tham khảo.")
        }
        let actions = Group {
            big("Tìm tên cho bé", "Gợi ý theo mệnh và điều bố mẹ mong", "magnifyingglass") { go("find") }
            big("Xem tên định đặt", "Nghĩa từng chữ, hợp mệnh, điều cần tránh", "pencil") { go("check") }
        }
        if dts >= .xxLarge { VStack(spacing: 10) { actions } } else { HStack(alignment: .top, spacing: 10) { actions }.fixedSize(horizontal: false, vertical: true) }
        if !pending.isEmpty { DTFamilyCard(pending: pending) { store.familyDone($0, pending: pending) } }
        ZCard(gap: 8) {
            if store.avoids.isEmpty {
                HStack { dtTitle("Tên cần tránh"); Spacer(); Image(systemName: "shield").foregroundColor(LAColor.acc) }
                Text("Chưa có tên nào. Thêm tên ông bà, cụ kỵ để app không gợi ý trùng (kỵ húy).").font(LAType.secondary).foregroundColor(LAColor.ink)
                ZTonal(text: "Thêm tên cần tránh") { go("avoid") }
                dtSub("Danh sách chỉ lưu trên máy này.")
            } else {
                HStack { dtTitle("Tên cần tránh · \(store.avoids.count)"); Spacer(); DTLink(text: "Sửa") { go("avoid") } }
                let elders = store.avoids.filter { !$0.dislike }
                if !elders.isEmpty {
                    elders.enumerated().reduce(Text("")) { acc, e in
                        acc + Text(e.offset > 0 ? "   " : "") + Text(e.element.name).bold().foregroundColor(LAColor.ink) + Text(e.element.who.isEmpty ? "" : " · \(e.element.who.lowercased())").foregroundColor(LAColor.ink2)
                    }
                    .font(LAType.secondary).fixedSize(horizontal: false, vertical: true)
                }
                if !store.hasElders { Text("Chưa có tên ông bà, cụ kỵ. Thêm để app không gợi ý trùng (kỵ húy).").font(LAType.secondary).foregroundColor(LAColor.ink) }
                let dis = store.avoids.filter(\.dislike)
                if !dis.isEmpty { dtSub("Bố mẹ không thích: " + dis.map(\.name).joined(separator: ", ")) }
            }
        }
        if !store.saved.isEmpty {
            ZCard(gap: 2) {
                dtTitle("Tên đã lưu · \(store.saved.count)")
                ForEach(store.saved, id: \.self) { n in
                    let r = ui.savedRow(engine: engine, name: n, menhElement: store.menh?[1], avoids: store.avoids, rules: store.rules, choice: store.choiceOf(engine, n))
                    Button { go("detail:" + choiceKey(n, store.choiceOf(engine, n))) } label: {
                        HStack(spacing: 12) {
                            DTSonTile(han: r.han, size: 44)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(n).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                                if let g = r.gloss { dtSub(g) }
                                if let e = r.elder { Text(e).font(LAType.secondaryStrong).foregroundColor(LAColor.ink) }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3)
                        }
                        .padding(.vertical, 6).frame(minHeight: 60).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                if store.saved.count >= 2 {
                    let open = premium.open("datten")
                    ZTonal(text: "So sánh, gửi ông bà bình chọn") {
                        if open { go("compare") } else {
                            offer = .datten("So sánh tên đã lưu", "Đặt các tên đã lưu cạnh nhau theo nghĩa, hợp mệnh, chuỗi hành, âm điệu, độ phổ biến; làm thiệp có chữ Hán gửi ông bà bình chọn. Lượt xem đầy đủ miễn phí không mở phần này.",
                                            ui.FULL_ONLY + ui.NAME_ITEMS)
                        }
                    }.padding(.top, 8)
                    dtSub(open ? "Đặt \(min(store.saved.count, Int(ui.MAX_COMPARE))) tên cạnh nhau theo từng tiêu chí, gửi cho ông bà chọn." : "Có ở bản đầy đủ Đặt tên cho con.").padding(.top, 4)
                }
            }
        }
        DTBornCard(open: premium.open("datten")) {
            if premium.open("datten") { go("battu") } else {
                offer = .datten("Bát tự của bé", "Nhập ngày giờ sinh: app tính tứ trụ theo tiết khí, xét can ngày mạnh yếu và mùa sinh để chọn chữ hợp lá số của bé, nói rõ khi bát tự và mệnh khác nhau thì dung hòa thế nào. Lượt xem đầy đủ miễn phí không mở phần này.",
                                DatTenUi.shared.FULL_ONLY + DatTenUi.shared.NAME_ITEMS)
            }
        }
        Button { go("guide") } label: {
            HStack {
                Text("Cách đặt tên theo truyền thống").font(LAType.emphasis).foregroundColor(LAColor.ink)
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink2)
            }
            .padding(.horizontal, 4).frame(minHeight: 56).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .paywall($offer)
    }

    private func big(_ t: String, _ s: String, _ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: icon).font(.system(size: 20, weight: .semibold)).foregroundColor(LAColor.acc)
                    .frame(width: 44, height: 44).background(RoundedRectangle(cornerRadius: 14).fill(LAColor.accContainer))
                Text(t).font(LAType.emphasis).foregroundColor(LAColor.ink)
                dtSub(s)
            }
            .padding(16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).frame(minHeight: 100)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LAColor.paper))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

func choiceKey(_ name: String, _ choice: String) -> String { DatTenUi.shared.choiceKey(name: name, choice: choice) }

// MARK: - Tìm tên

private struct DTFind: View {
    let engine: NameEngine
    let onGo: () -> Void
    let onAvoid: () -> Void
    let onSurname: () -> Void
    @ObservedObject private var store = DTStore.shared
    @ObservedObject private var family = FamilyStore.shared
    @State private var picking = false
    @State private var customMiddle = !DTStore.shared.middle.isEmpty
    @State private var editing: String?
    @State private var yearText = ""

    var body: some View {
        let ui = DatTenUi.shared
        let sys = ui.system(engine: engine, surname: store.surname, headOrder: store.headOrder)
        DTSubHeader(title: "Tìm tên cho bé")
        ZCard(gap: 0) {
            field("Bé là") {
                HStack(spacing: 4) {
                    ForEach([(0, "Bé trai"), (1, "Bé gái"), (2, "Chưa biết")], id: \.0) { code, t in
                        let on = store.sex == code
                        Button { store.sex = code } label: {
                            Text(t).font(LAType.secondaryStrong).foregroundColor(on ? .white : LAColor.ink).lineLimit(1).minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity, minHeight: 48)
                                .background(RoundedRectangle(cornerRadius: 14).fill(on ? LAColor.accFill : .clear))
                        }
                        .buttonStyle(.plain).accessibilityAddTraits(on ? [.isSelected] : [])
                    }
                }
                .padding(4).background(RoundedRectangle(cornerRadius: 18).fill(LAColor.paper2))
                if store.sex == 2 { dtSub("App gợi ý tên đặt được cho cả bé trai và bé gái.") }
            }
            DTRule()
            field("Họ của bé") {
                let p = ProfileStore.shared
                let sp = family.members.first { $0.relation == "vo" || $0.relation == "chong" }
                let quick = ui.surnameChoices(engine: engine, selfName: p.name, gender: Int32(p.genderCode), spouseRel: sp?.relation ?? "", spouseName: sp?.name ?? "")
                if !quick.isEmpty {
                    FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                        ForEach(quick, id: \.label) { c in DTChip(text: c.label, on: ui.sameKey(a: c.value, b: store.surname)) { store.surname = c.value; store.headOrder = false } }
                    }
                }
                Button(action: onSurname) {
                    HStack {
                        Text(store.surname.isEmpty ? "Chọn họ" : store.surname).font(LAType.body).foregroundColor(store.surname.isEmpty ? LAColor.ink3 : LAColor.ink)
                        Spacer()
                        Text("Đổi").font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                    }
                    .padding(.horizontal, 14).frame(minHeight: 52)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(LAColor.line, lineWidth: 1.5)).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if let s = sys { dtSub("Người \(s.group): \(s.text)") }
            }
            DTRule()
            field("Ngày sinh hoặc dự sinh") {
                Button { picking = true } label: {
                    HStack {
                        Text(store.birthJd > 0 ? ui.dateLabel(jd: Int32(store.birthJd)) : "Chọn ngày").font(LAType.body).foregroundColor(store.birthJd > 0 ? LAColor.ink : LAColor.ink3)
                        Spacer()
                        Text(store.birthJd > 0 ? "Đổi" : "Chọn").font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                    }
                    .padding(.horizontal, 14).frame(minHeight: 52)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(LAColor.line, lineWidth: 1.5)).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if let m = store.menh {
                    (Text("Bé tuổi ") + Text(ui.yearLabel(lunarYear: Int32(store.lunarYear))).bold() + Text(", mệnh ") + Text(m[0]).bold().foregroundColor(LAColor.lunar) + Text("."))
                        .font(LAType.secondary).foregroundColor(LAColor.ink)
                    let best = ui.bestHanh(element: m[1])
                    FlowLayout(hSpacing: 10, vSpacing: 6, center: false) {
                        dtSub("Nên chọn chữ hành")
                        ForEach(Array(best.enumerated()), id: \.offset) { i, h in
                            HStack(spacing: 6) { DTElDot(hanh: h); dtSub(i == 0 && best.count > 1 ? "(sinh \(m[1]))" : "(cùng hành)") }
                        }
                    }
                }
                if store.birthJd == 0 { dtSub("Bé sinh tháng 1, 2 dương lịch có thể còn tuổi năm trước; app tính theo ngày Tết.") }
                else if let t = ui.tetNote(jd: Int32(store.birthJd)) { dtSub(t) }
            }
            DTRule()
            field("Bố mẹ mong con") {
                FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                    ForEach(ui.WISHES, id: \.key) { w in
                        let on = store.wishes.contains(w.key)
                        DTChip(text: w.label, on: on) {
                            if on { store.wishes.removeAll { $0 == w.key } } else if store.wishes.count < 3 { store.wishes.append(w.key) }
                        }
                    }
                }
                dtSub("Chọn tối đa 3")
            }
            if ui.canChooseMiddle(sys: sys) {
                DTRule()
                field("Tên đệm") {
                    HStack(spacing: 8) {
                        DTChip(text: "Để app gợi ý", on: !customMiddle) { customMiddle = false; store.middle = "" }
                        DTChip(text: "Tự chọn", on: customMiddle) { customMiddle = true }
                    }
                    if customMiddle {
                        DTInput(placeholder: "Ví dụ: Minh", text: Binding(get: { store.middle }, set: { store.middle = String($0.trimmingCharacters(in: .whitespaces).split(separator: " ").first ?? "") }))
                    }
                }
            }
            DTRule()
            valueRow("Tên cần tránh", ui.avoidLine(a: store.avoids).isEmpty ? "Chưa có" : ui.avoidLine(a: store.avoids), store.avoids.isEmpty ? "Thêm" : "Sửa", onAvoid)
            DTRule()
            let parents = store.parentYears()
            ForEach(Array([("bo", "Bố"), ("me", "Mẹ")].enumerated()), id: \.offset) { i, kv in
                let y = parents.first { $0.0 == kv.1 }?.1
                valueRow("Năm sinh \(kv.1.lowercased())", y.map { ui.yearLabel(lunarYear: Int32($0)) } ?? "Chưa có (không bắt buộc)", y != nil ? "Sửa" : "Thêm") {
                    yearText = y.map(String.init) ?? ""; editing = kv.0
                }
                if i == 0 { DTRule() }
            }
        }
        DTPrimary(text: store.menh == nil ? "Chọn ngày sinh để gợi ý" : "Gợi ý tên") { if store.menh == nil { picking = true } else { onGo() } }
        .sheet(isPresented: $picking) {
            ZBirthSheet(start: Int32(store.birthJd > 0 ? store.birthJd : Int(AppZone.todayJd())), showSign: false, action: "Chọn ngày này") { jd in
                picking = false; store.birthJd = Int(jd)
            }
        }
        .alert("Năm sinh của \(editing == "bo" ? "bố" : "mẹ")", isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } })) {
            TextField("Năm sinh âm lịch, ví dụ 1992", text: $yearText).keyboardType(.numberPad)
            Button("Lưu") { if let k = editing, let y = Int(yearText), (1900...2030).contains(y) { store.setParentYear(k, y) }; editing = nil }
            if let k = editing, store.parentYears().contains(where: { $0.0 == (k == "bo" ? "Bố" : "Mẹ") }) { Button("Để trống") { store.setParentYear(k, 0); editing = nil } }
            Button("Hủy", role: .cancel) { editing = nil }
        } message: {
            Text("Sinh tháng 1, tháng 2 dương lịch, trước Tết thì lấy năm trước.")
        }
    }

    private func field<C: View>(_ label: String, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
            content()
        }
        .padding(.vertical, 12)
    }

    private func valueRow(_ label: String, _ value: String, _ action: String, _ tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(label).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text(value).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(action).font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
            }
            .padding(.vertical, 8).frame(minHeight: 56).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Tên ông bà

private struct DTElders: View {
    let engine: NameEngine
    let onDone: () -> Void
    @ObservedObject private var store = DTStore.shared
    @State private var names: [String: String] = [:]
    private let who = ["Ông nội", "Bà nội", "Ông ngoại", "Bà ngoại"]
    var body: some View {
        let pending = store.familyPending()
        DTSubHeader(title: "Tên ông bà hai bên", sub: "Theo tục kỵ húy, nhiều nhà tránh đặt trùng tên ông bà. Ghi tên để app không gợi ý trùng.")
        if !pending.isEmpty { DTFamilyCard(pending: pending) { store.familyDone($0, pending: pending) } }
        ZCard(gap: 12) {
            ForEach(who, id: \.self) { w in
                VStack(alignment: .leading, spacing: 6) {
                    Text(w).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    DTInput(placeholder: "Tên của \(w.lowercased())", text: Binding(get: { names[w] ?? "" }, set: { names[w] = $0 }))
                }
            }
            dtSub("Gõ cả họ tên cũng được, app tránh tên chính (chữ cuối). Cụ kỵ, người thân khác thêm sau ở Tên cần tránh. Chỉ lưu trên máy này.")
        }
        DTPrimary(text: "Lưu và xem tên gợi ý") {
            let add = who.compactMap { w in names[w].flatMap { DatTenUi.shared.avoidSyllable(engine: engine, input: $0) }.map { DatTenUi.shared.avoid(name: $0, who: w, dislike: false) } }
            if !add.isEmpty { store.avoids += add }
            onDone()
        }
        HStack { Spacer(); DTLink(text: "Bỏ qua, xem tên gợi ý ›", action: onDone); Spacer() }
    }
}

// MARK: - Tên gợi ý

private struct DTResults: View {
    let engine: NameEngine
    @ObservedObject var ui: DTResultsModel
    let onEdit: () -> Void
    let onOpen: (String) -> Void
    @ObservedObject private var store = DTStore.shared
    @ObservedObject private var premium = Premium.shared
    @State private var sib1 = DTStore.shared.siblings.first ?? ""
    @State private var sib2 = DTStore.shared.siblings.dropFirst().first ?? ""
    @State private var offer: PaywallOffer?

    var body: some View {
        let D = DatTenUi.shared
        if let menh = store.menh {
            let all = premium.open("datten")
            let wishes = ui.dropWish ? [] : store.wishes
            let req0 = D.request(engine: engine, sex: Int32(store.sex), surname: store.surname, headOrder: store.headOrder, menhElement: menh[1], wishes: wishes,
                                middle: store.middle, avoids: store.avoids, rules: store.rules, filterHanh: ui.hanh)
            let dBt = store.decideBt(all)
            let req = D.withBt(req: req0, bt: dBt)
            let baseKey = "\(store.born)|\(store.sex)|\(store.surname)|\(store.headOrder)|\(menh[1])|\(wishes)|\(store.middle)|\(D.encodeAvoids(a: store.avoids))|\(store.near)\(store.ruleMiddle)\(store.docTrai)|\(ui.hanh ?? "")"
            let parents = store.parentYears()
            let pWho = parents.map { $0.0.lowercased() }
            let pEl = parents.map { D.parentMenh(year: Int32($0.1))[1] }
            let sys = D.system(engine: engine, surname: store.surname, headOrder: store.headOrder)
            let canNoMiddle = D.canChooseMiddle(sys: sys) && store.middle.trimmingCharacters(in: .whitespaces).isEmpty
            let fullReq = all ? D.fullRequest(req: req, siblings: store.siblings, noMiddle: ui.noMid && canNoMiddle, parentWho: pWho, parentElements: pEl) : req
            let list = ui.list(baseKey + (all ? "|full|\(store.siblings)|\(ui.noMid && canNoMiddle)|\(pEl)" : "")) { D.fullList(engine: engine, req: fullReq) }
            let lf = D.listFilter(wishes: ui.wishF.filter { wishes.contains($0) }, style: ui.style, pop: Int32(ui.pop), parentsOk: ui.parentsOk && !parents.isEmpty)
            let shownList = all ? D.filter(list: list, f: lf) : list
            let best = D.bestTags(engine: engine, req: fullReq, list: list, f: lf)

            DTSubHeader(title: "Tên gợi ý")
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(D.headLine(sex: Int32(store.sex), surname: store.surname, menhName: menh[0])).font(LAType.label).foregroundColor(LAColor.ink)
                    dtSub(D.headSub(wishes: wishes, avoidCount: Int32(store.avoids.count)))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                DTLink(text: "Sửa", action: onEdit)
            }
            .padding(.leading, 16).padding(.trailing, 8).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 18).fill(LAColor.accContainer.opacity(0.6)))
            FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                DTChip(text: "Tất cả", on: ui.hanh == nil) { ui.hanh = nil }
                ForEach(D.bestHanh(element: menh[1]), id: \.self) { h in DTChip(text: "Hành \(h)", on: ui.hanh == h, dot: tuElementColor(h)) { ui.hanh = ui.hanh == h ? nil : h } }
            }
            if let n = D.systemNote(sys: sys, surname: store.surname) { dtSub(n).padding(.horizontal, 4) }
            if list.isEmpty {
                ZCard(gap: 8) {
                    dtTitle("Không có tên hợp")
                    Text("Chưa có tên đủ các ý đã chọn. Thử bớt một điều mong con.").font(LAType.secondary).foregroundColor(LAColor.ink)
                    if !store.wishes.isEmpty && !ui.dropWish { ZTonal(text: "Bớt điều mong") { ui.dropWish = true } }
                }
            }
            if all && !list.isEmpty {
                siblingCard
                filterCard(wishes: wishes, parents: pWho.count, canNoMiddle: canNoMiddle, active: lf.active || ui.noMid)
                dtSub(lf.active ? "Có \(shownList.count) tên khớp bộ lọc, trong \(list.count) tên hợp mệnh của bé." : D.listLead(n: Int32(list.count), hasWishes: !wishes.isEmpty)).padding(.horizontal, 4)
                if let b = store.fullBt(all) { dtSub(D.btListLead(engine: engine, b: b, menhName: menh[0])).padding(.horizontal, 4) }
                if shownList.isEmpty {
                    ZCard(gap: 8) {
                        dtTitle("Chưa có tên khớp bộ lọc")
                        Text("Thử bỏ bớt một điều kiện lọc.").font(LAType.secondary).foregroundColor(LAColor.ink)
                        ZTonal(text: "Bỏ lọc") { ui.clear() }
                    }
                }
                ForEach(Array(shownList.prefix(ui.shown).enumerated()), id: \.offset) { _, s0 in
                    card(s0, req: fullReq, menh: menh[1], full: true, pWho: pWho, pEl: pEl, best: best[s0.full])
                }
                let rest = shownList.count - ui.shown
                if rest > 0 { ZTonal(text: "Xem thêm \(min(Int(D.PAGE), rest)) tên (còn \(rest))") { ui.shown += Int(D.PAGE) } }
            } else {
                ForEach(Array(list.prefix(Int(D.FREE_NAMES)).enumerated()), id: \.offset) { _, s0 in
                    card(s0, req: req, menh: menh[1], full: false, pWho: [], pEl: [], best: best[s0.full])
                }
            }
            dtSub("Chạm vào tên để xem mức hợp mệnh. Hành của chữ theo nghĩa hoặc bộ chữ.").padding(.horizontal, 4)
            if !all && list.count > Int(D.FREE_NAMES) {
                PlusInvite(title: "Xem cả danh sách gợi ý", text: "Chỉ có ở bản đầy đủ: thêm \(D.aboutCount(n: Int32(list.count) - D.FREE_NAMES)) tên hợp mệnh của bé.", button: "Xem cả danh sách",
                           items: ["Cả danh sách: \(D.aboutCount(n: Int32(list.count))) tên gợi ý", "Lọc theo gu nhà mình: hiện đại hay truyền thống, tránh tên đại trà", "Hợp bộ tên với anh chị của bé", "Phân tích mọi tên"],
                           note: premium.trialLeft(.datten) > 0 && !premium.isPlus ? D.trialListNote(left: Int32(premium.trialLeft(.datten))) : nil) {
                    offer = .datten("Cả danh sách tên gợi ý", "Chỉ có ở bản đầy đủ; lượt xem đầy đủ miễn phí không mở danh sách.",
                                    ["Cả danh sách: \(D.aboutCount(n: Int32(list.count))) tên gợi ý"] + D.FULL_ONLY.filter { !$0.hasPrefix("Cả danh sách") } + D.NAME_ITEMS)
                }
            }
            // Đổi bộ lọc thì về trang đầu; quay lại từ chi tiết một tên thì giữ trang đang xem.
            let pageKey = "\(baseKey)|\(ui.wishF)|\(ui.style)|\(ui.pop)|\(ui.noMid)|\(ui.parentsOk)|\(store.siblings)"
            Color.clear.frame(height: 0).paywall($offer)
                .onAppear { resetPage(pageKey) }
                .onChange(of: pageKey) { resetPage($0) }
        }
    }

    private func card(_ s0: NameEngine.Suggestion, req: NameEngine.Request, menh: String, full: Bool, pWho: [String], pEl: [String], best: String?) -> some View {
        let D = DatTenUi.shared
        let s = ui.chars[s0.full].map { D.rechar(engine: engine, req: req, s: s0, i: Int32($0)) } ?? s0
        let saved = store.saved.contains(s.full)
        return Button { onOpen(choiceKey(s.full, D.suggestionChoice(s: s))) } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    FlowLayout(hSpacing: 10, vSpacing: 8, center: false) {
                        ForEach(Array(D.tiles(engine: engine, s: s).enumerated()), id: \.offset) { _, t in
                            VStack(spacing: 4) {
                                DTSonTile(han: t.han, size: 44)
                                Text(t.text).font(LAType.title).foregroundColor(LAColor.ink).lineLimit(1)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Button { store.toggleSave(s.full, D.suggestionChoice(s: s)) } label: {
                        Image(systemName: saved ? "bookmark.fill" : "bookmark").font(.system(size: 20)).foregroundColor(saved ? LAColor.acc : LAColor.ink3)
                            .frame(width: 48, height: 48).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(saved ? "Bỏ lưu tên \(s.full)" : "Lưu tên \(s.full)")
                }
                VStack(alignment: .leading, spacing: 4) {
                    if let d = D.decide(engine: engine, s: s, menhElement: menh, bt: store.decideBt(premium.open("datten"))) {
                        HStack(alignment: .top, spacing: 8) {
                            DTLevel(level: Int(D.level(d: d)), text: D.levelShort(d: d))
                            Text(d.sentence).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    if let b = best { Text(b).font(LAType.secondaryStrong).foregroundColor(LAColor.acc) }
                    ForEach(Array(D.reasonLines(s: s).enumerated()), id: \.offset) { _, l in line(l.text, l.ok) }
                    if let a = D.alt(s: s, orig: s0, menh: menh) {
                        VStack(alignment: .leading, spacing: 2) {
                            dtSub(a.text)
                            DTLink(text: "Dùng chữ \(a.han) ›") { if a.index < 0 { ui.chars[s0.full] = nil } else { ui.chars[s0.full] = Int(a.index) } }
                        }
                        .padding(.leading, 24)
                    }
                    if full {
                        ForEach(Array(D.fullLines(s: s, parentWho: pWho, parentElements: pEl).enumerated()), id: \.offset) { _, l in line(l.text, l.ok) }
                        dtSub(D.tags(s: s)).padding(.leading, 24)
                    }
                }
                .padding(.trailing, 12)
            }
            .padding(.leading, 18).padding(.trailing, 6).padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LAColor.paper))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Xem chi tiết")
    }

    private func line(_ t: String, _ ok: Bool) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: ok ? "checkmark" : "info.circle").font(.system(size: 13, weight: .semibold)).foregroundColor(ok ? LAColor.acc : LAColor.ink2).frame(width: 16).padding(.top, 3)
            Text(t).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var siblingCard: some View {
        let kids = FamilyStore.shared.members.filter { $0.relation == "ct" || $0.relation == "cg" }.map { $0.name.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        let more = kids.filter { k in ![sib1, sib2].contains { DatTenUi.shared.sameKey(a: $0.trimmingCharacters(in: .whitespaces), b: k) } }
        return ZCard(gap: 8) {
            dtTitle("Hợp bộ với anh chị")
            dtSub("Gõ tên anh, chị của bé. App ưu tiên tên cùng chữ đệm, cùng nhóm nghĩa (ngọc, sông nước, cây cỏ, đức tính) hoặc cùng vần.")
            DTInput(placeholder: "Ví dụ: Ngọc Anh", text: $sib1, onSubmit: applySiblings)
            if !sib1.isEmpty || !sib2.isEmpty { DTInput(placeholder: "Tên anh, chị thứ hai (nếu có)", text: $sib2, onSubmit: applySiblings) }
            if !more.isEmpty && (sib1.isEmpty || sib2.isEmpty) {
                FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                    dtSub("Trong hồ sơ gia đình:")
                    ForEach(more.prefix(3), id: \.self) { k in DTChip(text: k, on: false) { if sib1.isEmpty { sib1 = k } else { sib2 = k }; applySiblings() } }
                }
            }
            let v = [sib1, sib2].map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            if v != store.siblings { ZTonal(text: "Xếp lại theo tên anh chị", action: applySiblings) }
            if !store.siblings.isEmpty { dtSub("Tên hợp bộ có dòng lý do riêng; không gợi ý trùng tên chính của anh chị.") }
        }
    }

    private func resetPage(_ key: String) {
        if ui.pageKey != key { ui.pageKey = key; ui.shown = Int(DatTenUi.shared.PAGE) }
    }

    private func applySiblings() {
        let v = [sib1, sib2].map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        if v != store.siblings { store.siblings = Array(v.prefix(2)) }
    }

    private func filterCard(wishes: [String], parents: Int, canNoMiddle: Bool, active: Bool) -> some View {
        ZCard(gap: 10) {
            HStack { dtTitle("Lọc theo gu nhà mình"); Spacer(); if active { DTLink(text: "Bỏ lọc") { ui.clear() } } }
            if !wishes.isEmpty {
                Text("Chỉ tên mang ý").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                    ForEach(wishes, id: \.self) { w in
                        let on = ui.wishF.contains(w)
                        DTChip(text: DatTenUi.shared.wishLabel(key: w), on: on) { if on { ui.wishF.removeAll { $0 == w } } else { ui.wishF.append(w) } }
                    }
                }
            }
            Text("Kiểu tên").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
            FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                ForEach([("", "Mọi kiểu"), ("m", "Hiện đại"), ("t", "Truyền thống")], id: \.0) { k, t in DTChip(text: t, on: ui.style == k) { ui.style = k } }
            }
            Text("Độ phổ biến").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
            FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                ForEach(Array(["Mọi mức", "Tránh tên đại trà", "Tên quen tai"].enumerated()), id: \.offset) { i, t in DTChip(text: t, on: ui.pop == i) { ui.pop = i } }
            }
            if canNoMiddle {
                Text("Số chữ").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                HStack(spacing: 8) {
                    DTChip(text: "Có tên đệm", on: !ui.noMid) { ui.noMid = false }
                    DTChip(text: "Không tên đệm", on: ui.noMid) { ui.noMid = true }
                }
            }
            if parents > 0 {
                let ps = store.parentYears()
                Text("Mệnh bố mẹ").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                DTChip(text: ps.count > 1 ? "Hòa với mệnh cả bố và mẹ" : "Hòa với mệnh của \(ps[0].0.lowercased())", on: ui.parentsOk) { ui.parentsOk.toggle() }
            }
            dtSub("Kiểu tên do app gắn theo xu hướng đặt tên; độ phổ biến theo số lần gặp trong họ tên người Việt app có. Tên quen với thế hệ trước xếp cuối.")
        }
    }
}

// MARK: - Chi tiết, Xem tên

private struct DTDetail: View {
    let engine: NameEngine
    let key: String
    let onAvoid: () -> Void
    @ObservedObject private var store = DTStore.shared
    @State private var choice: String

    init(engine: NameEngine, key: String, onAvoid: @escaping () -> Void) {
        self.engine = engine; self.key = key; self.onAvoid = onAvoid
        _choice = State(initialValue: key.contains("#") ? String(key.split(separator: "#", maxSplits: 1)[1]) : "")
    }

    var body: some View {
        let name = String(key.split(separator: "#", maxSplits: 1)[0])
        if let a = DatTenUi.shared.analyze(engine: engine, name: name, menhElement: store.menh?[1], avoids: store.avoids, rules: store.rules, choice: choice) {
            DTAnalysis(engine: engine, a: a, onChar: { pos, han in choice = DatTenUi.shared.setChoice(choice: choice, pos: pos, han: han); store.updateChoice(name, choice) }, onAvoid: onAvoid, onFind: nil)
            DTSaveShare(a: a, saved: store.saved.contains(name)) { store.toggleSave(name, choice) }
        }
    }
}

private struct DTCheckScreen: View {
    let engine: NameEngine
    let onAvoid: () -> Void
    let onFind: () -> Void
    @ObservedObject private var store = DTStore.shared
    @State private var input = DTStore.shared.lastCheck
    @State private var shown = DTStore.shared.lastCheck
    @State private var choice = ""

    var body: some View {
        let D = DatTenUi.shared
        DTSubHeader(title: "Xem tên định đặt", sub: "Gõ họ tên bố mẹ định đặt cho bé.")
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                DTInput(placeholder: "Ví dụ: Nguyễn Minh Châu", text: $input, onSubmit: submit)
                Button(action: submit) {
                    Image(systemName: "magnifyingglass").font(.system(size: 20, weight: .semibold)).foregroundColor(.white)
                        .frame(width: 52, height: 52).background(RoundedRectangle(cornerRadius: 14).fill(LAColor.accFill))
                }
                .buttonStyle(.plain).accessibilityLabel("Xem tên")
            }
            let info = [store.sex == 0 ? "Bé trai" : store.sex == 1 ? "Bé gái" : nil, store.lunarYear > 0 ? D.yearLabel(lunarYear: Int32(store.lunarYear)) : nil, store.menh.map { "mệnh \($0[0])" }].compactMap { $0 }
            HStack {
                dtSub(info.isEmpty ? "Chưa có ngày sinh của bé: chưa xét được hợp mệnh." : info.joined(separator: " · ")).frame(maxWidth: .infinity, alignment: .leading)
                DTLink(text: store.menh == nil ? "Thêm" : "Đổi", action: onFind)
            }
        }
        if !shown.isEmpty {
            if let a = D.analyze(engine: engine, name: shown, menhElement: store.menh?[1], avoids: store.avoids, rules: store.rules, choice: choice) {
                DTAnalysis(engine: engine, a: a, onChar: { pos, han in choice = D.setChoice(choice: choice, pos: pos, han: han) }, onAvoid: onAvoid, onFind: onFind)
                DTSaveShare(a: a, saved: store.saved.contains(a.display)) { store.toggleSave(a.display, choice) }
            } else {
                dtSub("Gõ đủ họ và tên, ví dụ: Nguyễn Minh Châu.").padding(.horizontal, 4)
            }
        }
    }

    private func submit() {
        let t = input.trimmingCharacters(in: .whitespaces)
        if t != shown { choice = "" }
        shown = t; store.lastCheck = t
    }
}

private struct DTAnalysis: View {
    let engine: NameEngine
    let a: NameEngine.Analysis
    let onChar: (Int32, Int32) -> Void
    let onAvoid: () -> Void
    let onFind: (() -> Void)?
    @ObservedObject private var store = DTStore.shared
    @ObservedObject private var premium = Premium.shared
    @State private var ask: UnlockAsk?
    @State private var offer: PaywallOffer?
    @State private var parentsOpen = false
    @State private var editing: String?
    @State private var yearText = ""

    var body: some View {
        let D = DatTenUi.shared
        let item = Premium.item(.datten, a.display)
        let full = D.nothingToLock(a: a) || premium.open("datten") || premium.open(item)
        if let banner = D.elderBanner(engine: engine, a: a) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "shield").font(.system(size: 18)).foregroundColor(LAColor.ink2)
                VStack(alignment: .leading, spacing: 4) {
                    Text(banner).font(LAType.bodyStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    Text("Theo tục kỵ húy, nhiều nhà tránh đặt trùng tên ông bà. Bạn đã ghi tên này trong Tên cần tránh.").font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                    if let f = onFind { DTLink(text: "Tìm tên khác không trùng ›", action: f) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(14).padding(.leading, 4)
            .background(RoundedRectangle(cornerRadius: 18).fill(LAColor.paper2))
            .overlay(alignment: .leading) { Rectangle().fill(LAColor.ink2).frame(width: 4).clipShape(RoundedRectangle(cornerRadius: 2)) }
            .clipShape(RoundedRectangle(cornerRadius: 18))
        }
        let tiles = D.tiles(a: a)
        let fBt = store.fullBt(premium.open("datten"))
        let d = D.decide(engine: engine, a: a, bt: fBt ?? store.warnBt())
        ZCard(gap: 10) {
            FlowLayout(hSpacing: 14, vSpacing: 8, center: true) {
                ForEach(Array(tiles.enumerated()), id: \.offset) { _, t in
                    VStack(spacing: 6) {
                        DTSonTile(han: t.han, size: tiles.count > 3 ? 40 : 48)
                        Text(t.text).font(tiles.count <= 3 ? LAType.dateField : LAType.title).foregroundColor(LAColor.ink).lineLimit(1)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore).accessibilityLabel(tiles.map(\.text).joined(separator: " "))
            if D.hasFit(a: a), let d {
                DTLevel(level: Int(D.level(d: d)), text: D.levelShort(d: d), big: D.elderBanner(engine: engine, a: a) == nil).frame(maxWidth: .infinity)
                Text(d.sentence).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).multilineTextAlignment(.center).frame(maxWidth: .infinity)
            }
            Text(D.fitText(engine: engine, a: a, d: d)).font(LAType.secondary).foregroundColor(D.hasFit(a: a) || a.noHan ? LAColor.ink : LAColor.ink2)
                .multilineTextAlignment(.center).frame(maxWidth: .infinity).fixedSize(horizontal: false, vertical: true)
            if let n = D.middleFitNote(a: a, bt: full ? fBt : nil) { dtSub(n).multilineTextAlignment(.center).frame(maxWidth: .infinity) }
        }
        ZCard(gap: 2) {
            dtTitle("Kiểm tra tên")
            dtSub("Theo phong tục và giấy tờ, không xét hợp mệnh")
            ForEach(Array(D.checks(a: a, avoids: store.avoids).enumerated()), id: \.offset) { _, c in DTCheck(text: c.text, sub: c.sub, kind: Int(c.kind)) }
            if !store.hasElders { DTLink(text: "Thêm tên ông bà ›", action: onAvoid) }
        }
        if full {
            let luan = D.luan(engine: engine, a: a, sex: Int32(store.sex), bt: fBt)
            if !luan.isEmpty {
                ZCard(gap: 12) {
                    dtTitle("Luận cả họ tên")
                    dtSub("Riêng cho tên \(a.display): nghĩa ghép, hành, âm điệu, cách gọi")
                    ForEach(luan, id: \.part) { g in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(g.part).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                            ForEach(g.texts, id: \.self) { Text($0).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true) }
                        }
                    }
                    if D.luanSurnameNote(engine: engine, a: a, sex: Int32(store.sex)) { dtSub("Hành của họ lấy theo bộ của chữ Hán; nhiều nhà không tính họ, chỉ xét đệm và tên.") }
                }
            }
            let rows = D.chars(a: a)
            if rows.contains(where: \.known) {
                ZCard(gap: 0) {
                    dtTitle("Nghĩa từng chữ")
                    ForEach(Array(rows.enumerated()), id: \.offset) { i, r in
                        HStack(spacing: 12) {
                            DTSonTile(han: r.han, size: 44)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(r.text).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                                Text(r.gloss).font(LAType.secondary).foregroundColor(r.known ? LAColor.ink : LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                                if !r.main { dtSub("Chữ đệm, không tính vào hợp mệnh") }
                                if let al = r.altLabel { DTLink(text: al + " ›") { onChar(Int32(i), r.altIndex) } }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            if let h = r.hanh { DTElDot(hanh: h) }
                        }
                        .padding(.vertical, 10)
                        if i < rows.count - 1 { DTRule() }
                    }
                }
            }
            if let mt = D.menhText(a: a, birthJd: Int32(store.birthJd)) {
                ZCard(gap: 8) {
                    dtTitle(D.fitTitle(bt: fBt))
                    Text(mt).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                    if let u = D.unsureNote(a: a) { dtSub(u) }
                    if let b = fBt {
                        let v = D.verdict(engine: engine, a: a, bt: b)
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: v.tone?.boolValue == true ? "checkmark" : "info.circle").font(.system(size: 14, weight: .semibold))
                                .foregroundColor(v.tone?.boolValue == true ? LAColor.acc : LAColor.ink2).padding(.top, 3)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(v.label).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                                Text(v.full).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    let parents = store.parentYears()
                    if !parents.isEmpty {
                        Button { parentsOpen.toggle() } label: {
                            HStack {
                                Text("Xem thêm với mệnh bố mẹ").font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                                Spacer()
                                Image(systemName: parentsOpen ? "chevron.up" : "chevron.down").font(.system(size: 13, weight: .semibold)).foregroundColor(LAColor.acc)
                            }
                            .frame(minHeight: 48).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if parentsOpen {
                            ForEach(parents, id: \.0) { who, y in
                                if let l = D.parentLine(a: a, who: who, year: Int32(y)) { Text(l).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true) }
                            }
                            dtSub("Nhiều nhà chỉ xét mệnh của bé; mệnh bố mẹ để tham khảo, không làm hạ mức của tên.")
                        }
                    } else {
                        DTLink(text: "Thêm năm sinh bố mẹ để xem hợp mệnh với bố mẹ ›") { yearText = ""; editing = "bo" }
                    }
                    dtSub("Hành của chữ theo nghĩa hoặc bộ chữ, cách phổ biến nhất ở Việt Nam; nơi khác có thể ghi khác.")
                }
            }
            if luan.isEmpty && !D.minorityName(a: a) {
                ZCard(gap: 2) {
                    dtTitle("Âm điệu")
                    let c = D.toneCheck(a: a)
                    DTCheck(text: c.text, sub: c.sub, kind: Int(c.kind))
                }
            }
        } else if D.canInvite(engine: engine, a: a) {
            PlusInvite(title: "Phân tích đầy đủ tên \(a.display)", text: D.TRIAL_SCOPE, items: D.NAME_ITEMS, note: premium.trialNote(.datten)) {
                unlock(.datten("Phân tích đầy đủ tên \(a.display)", D.TRIAL_SCOPE, D.NAME_ITEMS + D.FULL_ONLY), trial: .datten, item: item, what: "tên \(a.display)",
                       ask: &ask, offer: &offer)
            }
        }
        Color.clear.frame(height: 0)
            .unlockAlerts($ask, offer: $offer)
            .keepPlus(item, full && !D.nothingToLock(a: a))
            .alert("Năm sinh của \(editing == "bo" ? "bố" : "mẹ")", isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } })) {
                TextField("Năm sinh âm lịch, ví dụ 1992", text: $yearText).keyboardType(.numberPad)
                Button("Lưu") {
                    let k = editing
                    if let k, let y = Int(yearText), (1900...2030).contains(y) { store.setParentYear(k, y) }
                    editing = nil
                    // Nhập bố rồi đến mẹ ngay tại đây.
                    if k == "bo" { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { yearText = ""; editing = "me" } }
                }
                Button("Hủy", role: .cancel) { editing = nil }
            } message: {
                Text("Sinh tháng 1, tháng 2 dương lịch, trước Tết thì lấy năm trước.")
            }
    }
}

private struct DTSaveShare: View {
    let a: NameEngine.Analysis
    let saved: Bool
    let onToggle: () -> Void
    @ObservedObject private var premium = Premium.shared
    var body: some View {
        let full = DatTenUi.shared.nothingToLock(a: a) || premium.open("datten") || premium.open(Premium.item(.datten, a.display))
        HStack(spacing: 10) {
            Button(action: onToggle) {
                HStack(spacing: 8) {
                    Image(systemName: saved ? "bookmark.fill" : "bookmark").font(.system(size: 17))
                    Text(saved ? "Đã lưu" : "Lưu tên").font(LAType.bodyStrong)
                }
                .foregroundColor(saved ? .white : LAColor.acc)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(Capsule().fill(saved ? LAColor.accFill : .clear))
                .overlay(Capsule().stroke(saved ? .clear : LAColor.acc, lineWidth: 1.5))
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(saved ? [.isSelected] : [])
            ShareLink(item: DatTenUi.shared.shareText(a: a, full: full)) {
                HStack(spacing: 8) {
                    Image(systemName: "square.and.arrow.up").font(.system(size: 17))
                    Text("Gửi người thân").font(LAType.bodyStrong)
                }
                .foregroundColor(LAColor.acc)
                .frame(maxWidth: .infinity, minHeight: 52)
                .overlay(Capsule().stroke(LAColor.acc, lineWidth: 1.5))
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - So sánh

private struct DTCompare: View {
    let engine: NameEngine
    let onOpen: (String) -> Void
    @ObservedObject private var store = DTStore.shared
    @ObservedObject private var premium = Premium.shared
    var body: some View {
        let D = DatTenUi.shared
        let names = Array(store.saved.prefix(Int(D.MAX_COMPARE)))
        let list = names.compactMap { D.analyze(engine: engine, name: $0, menhElement: store.menh?[1], avoids: store.avoids, rules: store.rules, choice: store.choiceOf(engine, $0)) }
        let fBt = store.fullBt(premium.open("datten"))
        let dBt = fBt ?? store.warnBt()
        let cmp = D.compare(engine: engine, list: list, sex: Int32(store.sex), hasElders: store.hasElders, bt: fBt, decideBt: dBt)
        DTSubHeader(title: "So sánh tên đã lưu", sub: "Đặt \(list.count) tên cạnh nhau theo từng tiêu chí; không chấm điểm.")
        ZCard(gap: 8) {
            dtTitle("Kết luận")
            Text(cmp.verdict).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
        }
        ForEach(Array(D.CRITS.enumerated()), id: \.offset) { _, c in
            let cells = list.indices.compactMap { i in D.cell(cmp: cmp, i: Int32(i), c: c).map { (i, $0) } }
            if !cells.isEmpty {
                ZCard(gap: 4) {
                    dtTitle(D.critTitle(c: c, bt: fBt))
                    if let h = D.critHint(c: c, expected: fBt?.expected == true) { dtSub(h) }
                    ForEach(cells, id: \.0) { i, cell in
                        Button { onOpen(choiceKey(names[i], store.choiceOf(engine, names[i]))) } label: {
                            HStack(alignment: .top, spacing: 10) {
                                Group {
                                    if let ok = cell.ok?.boolValue {
                                        Image(systemName: ok ? "checkmark" : "info.circle").font(.system(size: 15, weight: .semibold)).foregroundColor(ok ? LAColor.acc : LAColor.lunar)
                                    } else { Color.clear }
                                }
                                .frame(width: 18, height: 18).padding(.top, 2)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(cmp.cols[i].name).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                                    Text(cell.text).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding(.vertical, 6).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        // Thiệp ảnh "Ông bà thích tên nào?" kèm chữ (gửi Zalo cho ông bà nhắn lại số tên mình thích).
        let card = engine.card(list: list, hasElders: store.hasElders, bt: dBt)
        ShareImageButton(label: "Gửi ông bà bình chọn", title: "Tên cho bé", text: D.cardText(engine: engine, list: list, hasElders: store.hasElders, bt: dBt)) {
            DatTenShareCard(card: card)
        }
    }
}

// MARK: - Tên cần tránh

private struct DTAvoid: View {
    let engine: NameEngine
    @ObservedObject private var store = DTStore.shared
    @State private var name = ""
    @State private var who = ""
    @State private var dis = ""
    @State private var undo: Avoid?

    var body: some View {
        let D = DatTenUi.shared
        let pending = store.familyPending()
        DTSubHeader(title: "Tên cần tránh", sub: "Theo tục kỵ húy, nhiều nhà tránh tên ông bà, cụ kỵ ba đời, cả bên nội và bên ngoại. Danh sách chỉ lưu trên máy này.")
        if !pending.isEmpty { DTFamilyCard(pending: pending) { store.familyDone($0, pending: pending) } }
        ZCard(gap: 0) {
            dtTitle("Kỵ húy: tên ông bà, người thân")
            ForEach(Array(store.avoids.filter { !$0.dislike }.enumerated()), id: \.offset) { _, a in row(a.name, a.who) { remove(a) } }
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    DTInput(placeholder: "Tên", text: $name)
                    DTInput(placeholder: "Là ai (tùy chọn)", text: $who).frame(maxWidth: .infinity).layoutPriority(1.3)
                }
                FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                    ForEach(["Ông nội", "Bà nội", "Ông ngoại", "Bà ngoại", "Bố", "Mẹ", "Cụ", "Họ hàng khác"], id: \.self) { r in DTChip(text: r, on: who == r) { who = who == r ? "" : r } }
                }
                let syl = D.avoidSyllable(engine: engine, input: name)
                if name.trimmingCharacters(in: .whitespaces).contains(" "), let syl { dtSub("Sẽ tránh chữ \"\(syl)\" (tên chính)") }
                DTPrimary(text: "Thêm") {
                    if let syl { store.avoids.append(D.avoid(name: syl, who: who.trimmingCharacters(in: .whitespaces), dislike: false)); name = ""; who = "" }
                }
            }
            .padding(.top, 10)
        }
        if let u = undo {
            HStack {
                dtSub("Đã xóa \(u.name)").frame(maxWidth: .infinity, alignment: .leading)
                DTLink(text: "Hoàn tác") { store.avoids.append(u); undo = nil }
            }
            .padding(.horizontal, 4)
        }
        ZCard(gap: 0) {
            dtTitle("Bố mẹ không thích")
            ForEach(Array(store.avoids.filter(\.dislike).enumerated()), id: \.offset) { _, a in row(a.name, "Không gợi ý; khi xem tên thì nhắc nhẹ") { remove(a) } }
            HStack(spacing: 8) {
                DTInput(placeholder: "Tên không thích", text: $dis)
                Button {
                    if let s = D.avoidSyllable(engine: engine, input: dis) { store.avoids.append(D.avoid(name: s, who: "", dislike: true)); dis = "" }
                } label: {
                    Image(systemName: "plus").font(.system(size: 20, weight: .semibold)).foregroundColor(LAColor.acc)
                        .frame(width: 52, height: 52).background(RoundedRectangle(cornerRadius: 14).fill(LAColor.accContainer))
                }
                .buttonStyle(.plain).accessibilityLabel("Thêm tên không thích")
            }
            .padding(.top, 10)
        }
        ZCard(gap: 0) {
            dtTitle("Kiêng đến đâu")
            radio("Đúng chữ", "Tránh Hùng; vẫn gợi ý Hưng", !store.near) { store.near = false }
            radio("Cả chữ gần âm", "Tránh Hùng và Hưng; Lan và Nan (nhiều nơi đọc lẫn n, l)", store.near) { store.near = true }
            DTRule()
            toggle("Tránh cả khi làm tên đệm", "Không gợi ý Minh Hùng, Hùng Anh", $store.ruleMiddle)
            toggle("Tránh cả cách đọc trại xưa", "Hoa và Huê, Hoàng và Huỳnh, Vũ và Võ", $store.docTrai)
        }
    }

    private func remove(_ a: Avoid) {
        undo = a
        store.avoids = DatTenUi.shared.minus(a: store.avoids, x: a)
    }

    private func row(_ n: String, _ w: String, _ del: @escaping () -> Void) -> some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(n).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                    if !w.isEmpty { dtSub(w) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                DTLink(text: "Xóa", color: LAColor.ink2, action: del)
            }
            .frame(minHeight: 56)
            DTRule()
        }
    }

    private func radio(_ t: String, _ s: String, _ on: Bool, _ tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle().stroke(on ? LAColor.acc : LAColor.ink3, lineWidth: 2).frame(width: 22, height: 22)
                    if on { Circle().fill(LAColor.acc).frame(width: 11, height: 11) }
                }
                .padding(.top, 1)
                VStack(alignment: .leading, spacing: 2) { Text(t).font(LAType.secondaryStrong).foregroundColor(LAColor.ink); dtSub(s) }
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 8).frame(minHeight: 56).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }

    private func toggle(_ t: String, _ s: String, _ b: Binding<Bool>) -> some View {
        Toggle(isOn: b) {
            VStack(alignment: .leading, spacing: 2) { Text(t).font(LAType.secondaryStrong).foregroundColor(LAColor.ink); dtSub(s) }
        }
        .tint(LAColor.accFill)
        .padding(.vertical, 8).frame(minHeight: 56)
    }
}

// MARK: - Chọn họ

private struct DTSurname: View {
    let engine: NameEngine
    let onPick: (String, Bool) -> Void
    @ObservedObject private var store = DTStore.shared
    @State private var q = DTStore.shared.surname
    @State private var head = DTStore.shared.headOrder
    @FocusState private var focus: Bool

    var body: some View {
        let D = DatTenUi.shared
        let results = engine.searchSurnames(q: q, limit: 30)
        let typed = D.typedSurname(q: q)
        DTSubHeader(title: "Chọn họ", sub: "Hơn 500 họ: người Kinh, người Hoa và các dân tộc thiểu số. Có thể gõ họ ghép.")
        TextField("Gõ họ, ví dụ: Nguyễn, Niê, Giàng", text: $q)
            .font(LAType.body).foregroundColor(LAColor.ink).textInputAutocapitalization(.words).autocorrectionDisabled().focused($focus)
            .padding(.horizontal, 14).frame(minHeight: 52)
            .background(RoundedRectangle(cornerRadius: 14).fill(LAColor.paper))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(LAColor.acc, lineWidth: 2))
        ZCard(gap: 0) {
            if q.trimmingCharacters(in: .whitespaces).isEmpty { dtSub("Hay gặp").padding(.bottom, 4) }
            ForEach(Array(results.enumerated()), id: \.offset) { _, s in
                Button {
                    if engine.systemFor(s: s) != nil { q = s.h; focus = false } else { onPick(s.h, head) }
                } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(D.surnameTitle(s: s)).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                            dtSub(D.surnameSub(s: s))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        if D.sameKey(a: s.h, b: store.surname) { Image(systemName: "checkmark").font(.system(size: 16, weight: .semibold)).foregroundColor(LAColor.acc) }
                    }
                    .padding(.vertical, 6).frame(minHeight: 56).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                DTRule()
            }
            if !typed.isEmpty && !results.contains(where: { D.sameKey(a: $0.h, b: typed) }) {
                dtSub("Không thấy họ của nhà mình?").padding(.top, 8)
                DTLink(text: "Dùng đúng chữ đã gõ: \"\(typed)\" ›") { onPick(typed, head) }
            }
        }
        if let sys = D.typedSystem(engine: engine, typed: typed, results: results) {
            ZCard(gap: 8) {
                dtTitle("Cách đặt tên của người \(sys.group)")
                Text(sys.text).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                (Text("Ví dụ: ") + Text(sys.ex).bold().foregroundColor(LAColor.ink)).font(LAType.secondary).foregroundColor(LAColor.ink2)
                if sys.order != "head" {
                    FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                        DTChip(text: sys.order == "tail" ? "Tên trước, họ sau (\(sys.group))" : "Theo người \(sys.group)", on: !head) { head = false }
                        DTChip(text: "Họ trước, tên sau", on: head) { head = true }
                    }
                }
                ZTonal(text: "Dùng họ \(typed)") { onPick(typed, head) }
            }
        }
    }
}

// MARK: - Cách đặt tên

private struct DTGuide: View {
    var body: some View {
        DTSubHeader(title: "Cách đặt tên theo truyền thống")
        ForEach(DatTenUi.shared.GUIDE, id: \.title) { g in
            ZCard(gap: 4) {
                dtTitle(g.title)
                Text(g.text).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Bát tự của bé

extension DTStore {
    var bornValue: BatTuUi.Born? { born.isEmpty ? nil : BatTuUi.shared.decode(s: born) }
    /// Bát tự bản đầy đủ (ngày giờ sinh ở màn Bát tự); hết quyền thì ngày giờ vẫn lưu nhưng không dùng.
    func fullBt(_ open: Bool) -> BatTu? { open ? bornValue.map(dtBatTu) : nil }
    /// Lời cảnh báo mùa sinh, miễn phí: lấy ngày giờ ở màn Bát tự, không có thì ngày sinh hay dự sinh ở Tìm tên.
    func warnBt() -> BatTu? {
        if let b = bornValue { return dtBatTu(b) }
        return birthJd > 0 ? BatTuUi.shared.fromJd(jd: Int32(birthJd), today: AppZone.todayJd()) : nil
    }
    func decideBt(_ open: Bool) -> BatTu? { fullBt(open) ?? warnBt() }
    /// Ngày sinh cũng thành ngày sinh của bé cho hợp mệnh (như Android).
    func setBorn(_ b: BatTuUi.Born?) {
        born = b.map { BatTuUi.shared.encode(b: $0) } ?? ""
        if let b { birthJd = Int(b.jd) }
    }
}

/// Độ lệch UTC thật nơi sinh ở nước ngoài lúc đó (chưa rõ giờ thì lúc giữa trưa) và phần giờ mùa hè, theo phút.
private func dtZone(_ b: BatTuUi.Born) -> (real: Int32, dst: Int32) {
    guard b.abroad, let tz = TimeZone(identifier: b.place) else { return (420, 0) }
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = tz
    let has = b.hour >= 0
    guard let dt = cal.date(from: DateComponents(year: Int(b.year), month: Int(b.month), day: Int(b.day), hour: has ? Int(b.hour) : 12, minute: has ? Int(b.minute) : 0)) else { return (420, 0) }
    return (Int32(tz.secondsFromGMT(for: dt) / 60), Int32(tz.daylightSavingTimeOffset(for: dt) / 60))
}

func dtBatTu(_ b: BatTuUi.Born) -> BatTu {
    let z = dtZone(b)
    return BatTuUi.shared.batTu(b: b, today: AppZone.todayJd(), realOffset: z.real, dstMinutes: z.dst)
}

/// Thẻ ở màn đầu: bé đã chào đời thì nhập ngày giờ sinh để xem bát tự (phần đầy đủ).
private struct DTBornCard: View {
    let open: Bool
    let onOpen: () -> Void
    @ObservedObject private var store = DTStore.shared
    var body: some View {
        let U = BatTuUi.shared
        let today = AppZone.todayJd()
        let b = store.bornValue
        ZCard(gap: 6) {
            dtTitle(U.cardTitle(b: b, today: today))
            if let b {
                let bt = dtBatTu(b)
                Text(U.cardMain(b: b, bt: bt, placeLabel: LaSoUi.shared.abroadLabel(place: b.place))).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                dtSub(U.cardSub(bt: bt))
            } else {
                Text(U.CARD_EMPTY).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            }
            ZTonal(text: U.cardButton(b: b, today: today), action: onOpen)
            if !open { dtSub("Có ở bản đầy đủ Đặt tên cho con.") }
        }
    }
}

/// Bát tự của bé: nhập ngày giờ sinh dương lịch (hoặc chưa rõ giờ), xem tứ trụ, số chữ mỗi hành, chữ nên ưu tiên.
private struct DTBatTu: View {
    let engine: NameEngine
    let onOpen: (String) -> Void
    @ObservedObject private var store = DTStore.shared
    @State private var pickDate = false
    @State private var pickTime = false
    @State private var pickPlace = false

    var body: some View {
        let U = BatTuUi.shared
        let today = AppZone.todayJd()
        let b = store.bornValue
        let expected = b.map { U.expected(b: $0, today: today) } ?? false
        DTSubHeader(title: "Bát tự của bé", sub: "Tám chữ can chi của năm, tháng, ngày, giờ sinh.")
        ZCard(gap: 10) {
            field("Ngày sinh hoặc dự sinh (dương lịch)", value: b.map { "\($0.day)/\($0.month)/\($0.year)" }, empty: "Chọn ngày", action: b == nil ? "Chọn" : "Đổi") { pickDate = true }
            if expected {
                dtSub("Đây là ngày dự sinh: app xem trước theo mùa sinh.")
            } else {
                field("Giờ sinh", value: b.flatMap { $0.hour >= 0 ? "\($0.hour):" + String(format: "%02d", Int($0.minute)) : nil }, empty: "Chưa rõ giờ",
                      action: (b?.hour ?? -1) >= 0 ? "Đổi" : "Thêm giờ", enabled: b != nil) { pickTime = true }
                if let b, b.hour >= 0 { DTChip(text: "Chưa rõ giờ", on: false) { store.setBorn(U.withHour(b: b, hour: -1, minute: 0)) } }
                dtSub("Nhập giờ đồng hồ nơi bé sinh. Bé sinh ở nước ngoài thì nhập giờ ở đó, không đổi ra giờ Việt Nam. Chưa rõ giờ thì chỉ xét sáu chữ.")
                if let b { place(b) }
            }
        }
        if let b {
            result(b)
        } else {
            dtSub("Ngày giờ sinh chỉ lưu trên máy này, trong Đặt tên cho con.").padding(.horizontal, 4)
        }
        Color.clear.frame(height: 1)
            .sheet(isPresented: $pickDate) {
                ZBirthSheet(start: b?.jd ?? today, showSign: false, action: "Chọn ngày này") { jd in
                    let d = LunarCalendar.shared.jdToDate(jd: jd)
                    store.setBorn(b.map { U.withDate(b: $0, year: d.year, month: d.month, day: d.day) } ?? U.born(year: d.year, month: d.month, day: d.day))
                }
            }
            .sheet(isPresented: $pickTime) {
                if let b { DTTimeSheet(hour: b.hour >= 0 ? Int(b.hour) : 12, minute: Int(b.minute)) { h, m in store.setBorn(U.withHour(b: b, hour: Int32(h), minute: Int32(m))) } }
            }
            .sheet(isPresented: $pickPlace) {
                LSCitySheet(title: "Nơi bé sinh ở nước ngoài") { z in if let b = store.bornValue { store.setBorn(U.withPlace(b: b, place: z)) } }
            }
    }

    @ViewBuilder private func place(_ b: BatTuUi.Born) -> some View {
        let U = BatTuUi.shared
        if !b.abroad {
            HStack {
                (Text("Nơi sinh  ").bold() + Text("Việt Nam")).font(LAType.secondary).foregroundColor(LAColor.ink)
                Spacer()
                DTLink(text: "Sinh ở nước ngoài?") { pickPlace = true }
            }
        } else {
            let label = LaSoUi.shared.abroadLabel(place: b.place)
            field("Nơi sinh", value: label, empty: "", action: "Đổi") { pickPlace = true }
            if b.hour >= 0 {
                Toggle(isOn: Binding(get: { b.toVn }, set: { store.setBorn(U.withToVn(b: b, on: $0)) })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Đổi sang giờ Việt Nam").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                        dtSub("Mặc định tính theo giờ nơi sinh")
                    }
                }
                .tint(LAColor.accFill).frame(minHeight: 52)
                let dst = dtZone(b).dst
                if let note = U.dstNote(b: b, today: AppZone.todayJd(), placeLabel: label, dstMinutes: dst) {
                    dtSub(note)
                    Toggle(isOn: Binding(get: { b.dstBack }, set: { store.setBorn(U.withDst(b: b, on: $0)) })) {
                        Text(U.dstSwitch(dstMinutes: dst)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    }
                    .tint(LAColor.accFill).frame(minHeight: 52)
                }
            }
            DTLink(text: "Sinh ở Việt Nam") { store.setBorn(U.withPlace(b: b, place: "")) }
        }
    }

    @ViewBuilder private func result(_ b: BatTuUi.Born) -> some View {
        let U = BatTuUi.shared
        let D = DatTenUi.shared
        let bt = dtBatTu(b)
        let menh = U.menh(bt: bt)
        let saved = store.saved.compactMap { D.analyze(engine: engine, name: $0, menhElement: menh[1], avoids: store.avoids, rules: store.rules, choice: store.choiceOf(engine, $0)) }
        let req = D.request(engine: engine, sex: Int32(store.sex), surname: store.surname, headOrder: store.headOrder, menhElement: menh[1], wishes: store.wishes,
                            middle: store.middle, avoids: store.avoids, rules: store.rules, filterHanh: nil)
        let r = U.reading(engine: engine, bt: bt, saved: saved, req: req)
        ZCard(gap: 10) {
            dtTitle("Tứ trụ")
            HStack(alignment: .top, spacing: 6) {
                ForEach(Array(U.pillars(bt: bt).enumerated()), id: \.offset) { _, col in
                    VStack(spacing: 6) {
                        Text(col[0]).font(LAType.label).foregroundColor(LAColor.ink2).lineLimit(1)
                        if col.count == 2 {
                            Text(col[1]).font(LAType.secondary).foregroundColor(LAColor.ink3).multilineTextAlignment(.center)
                        } else {
                            Text(col[1]).font(LAType.bodyStrong).foregroundColor(LAColor.ink).lineLimit(1)
                            DTElDot(hanh: col[2])
                            Text(col[3]).font(LAType.bodyStrong).foregroundColor(LAColor.ink).lineLimit(1)
                            DTElDot(hanh: col[4])
                        }
                    }
                    .padding(.vertical, 10).padding(.horizontal, 4).frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
                }
            }
            .accessibilityElement(children: .combine)
            dtSub(U.pillarsNote(bt: bt))
        }
        ZCard(gap: 8) {
            dtTitle(U.countsTitle(bt: bt))
            if !bt.expected {
                let total = max(1, Int(U.total(bt: bt)))
                ForEach(U.HANH, id: \.self) { h in
                    let n = Int(U.count(bt: bt, hanh: h))
                    HStack(spacing: 10) {
                        DTElDot(hanh: h).frame(width: 72, alignment: .leading)
                        Text(n == 0 ? "thiếu" : "\(n)").font(LAType.secondaryStrong).foregroundColor(n == 0 ? LAColor.lunar : LAColor.ink).lineLimit(1).frame(minWidth: 40, alignment: .leading)
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(LAColor.paper2)
                                if n > 0 { Capsule().fill(tuElementColor(h)).frame(width: g.size.width * CGFloat(n) / CGFloat(total)) }
                            }
                        }
                        .frame(height: 10)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            ForEach(r.lines, id: \.self) { Text($0).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true) }
        }
        if let ml = r.menhLine {
            ZCard(gap: 6) {
                dtTitle(U.menhTitle(r: r))
                Text(ml).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            }
        }
        ZCard(gap: 8) {
            dtTitle("Chữ nên ưu tiên")
            Text(r.boostLine).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            if !r.saved.isEmpty {
                Divider().overlay(LAColor.line)
                Text("Tên đã lưu").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 6)
                ForEach(r.saved, id: \.name) { sb in
                    Button { onOpen(choiceKey(sb.name, store.choiceOf(engine, sb.name))) } label: {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: sb.hit ? "checkmark" : "info.circle").font(.system(size: 15, weight: .semibold))
                                .foregroundColor(sb.hit ? LAColor.acc : LAColor.ink2).frame(width: 18).padding(.top, 2)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(sb.name).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                                Text(sb.text).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(.vertical, 6).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Xem chi tiết")
                    let alts = U.alts(engine: engine, sb: sb)
                    if !alts.isEmpty {
                        FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                            ForEach(alts, id: \.self) { a in DTChip(text: a[0], on: false) { onOpen(choiceKey(a[1], "0=" + a[2])) } }
                        }
                    }
                }
            }
            if !r.picks.isEmpty {
                Divider().overlay(LAColor.line)
                Text(r.picksLine ?? "").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 6).fixedSize(horizontal: false, vertical: true)
                ForEach(r.picks, id: \.full) { s in
                    let row = U.pick(engine: engine, r: r, s: s, bt: bt)
                    Button { onOpen(choiceKey(s.full, DatTenUi.shared.suggestionChoice(s: s))) } label: {
                        HStack(spacing: 12) {
                            DTSonTile(han: row[0].isEmpty ? nil : row[0], size: 40)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.full).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                                if !row[1].isEmpty { dtSub(row[1]) }
                                dtSub(row[2])
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3)
                        }
                        .padding(.vertical, 4).frame(minHeight: 56).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Xem chi tiết")
                }
            }
        }
        ZCard(gap: 6) {
            Text(U.FOOT_TITLE).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            dtSub(U.foot(bt: bt))
        }
        ZTonal(text: "Xóa ngày giờ sinh đã nhập") { store.setBorn(nil) }
        Color.clear.frame(height: 60)
    }

    private func field(_ label: String, value: String?, empty: String, action: String, enabled: Bool = true, tap: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
            Button(action: tap) {
                HStack {
                    Text(value ?? empty).font(LAType.body).foregroundColor(value != nil ? LAColor.ink : LAColor.ink3)
                    Spacer()
                    Text(action).font(LAType.secondaryStrong).foregroundColor(enabled ? LAColor.acc : LAColor.ink3)
                }
                .padding(.horizontal, 14).frame(minHeight: 52)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(LAColor.line, lineWidth: 1.5))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain).disabled(!enabled)
        }
    }
}

/// Giờ sinh: bánh xe giờ phút 24 giờ.
private struct DTTimeSheet: View {
    let onDone: (Int, Int) -> Void
    @State private var date: Date
    @Environment(\.dismiss) private var dismiss
    init(hour: Int, minute: Int, onDone: @escaping (Int, Int) -> Void) {
        self.onDone = onDone
        _date = State(initialValue: Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date())
    }
    var body: some View {
        NavigationStack {
            DatePicker("Giờ sinh", selection: $date, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel).labelsHidden().environment(\.locale, Locale(identifier: "vi_VN"))
                .frame(maxWidth: .infinity)
                .navigationTitle("Giờ sinh").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Hủy") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Xong") {
                            let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                            onDone(c.hour ?? 12, c.minute ?? 0); dismiss()
                        }
                    }
                }
        }
        .presentationDetents([.medium])
    }
}
