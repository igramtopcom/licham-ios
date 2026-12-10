import SwiftUI
import LichAmCore

// Xem tuổi hợp (cặp đôi, làm ăn) và Chọn tuổi xông đất (TuoiScreens, TuoiVisuals Android; docs/design/xem-tuoi-v2).
// Lời và phép tính ở TuoiUi (core), dùng chung với Android. Xem tuổi giữ màu xanh mặc định; Xông đất mặc màu nhóm Thờ cúng.

// MARK: - Màu

/// Điểm nhấn của màn: xanh mặc định (Xem tuổi) hoặc nâu nhóm Thờ cúng (Xông đất).
struct TuAcc {
    let acc: Color, fill: Color, container: Color, line: Color
    static let normal = TuAcc(acc: LAColor.acc, fill: LAColor.accFill, container: LAColor.accContainer, line: LAColor.accLine)
    static let thoCung = TuAcc(acc: HubTone.thoCung.ink, fill: HubTone.thoCung.fill, container: HubTone.thoCung.container, line: HubTone.thoCung.accLine)
}

/// Pha hai màu sáng/tối (lerp Android) theo giao diện.
func tuMix(_ a: (UInt32, UInt32), _ b: (UInt32, UInt32), _ t: (CGFloat, CGFloat)) -> Color {
    func mix(_ x: UInt32, _ y: UInt32, _ k: CGFloat) -> UIColor {
        func ch(_ v: UInt32, _ s: UInt32) -> CGFloat { CGFloat((v >> s) & 0xFF) / 255 }
        func m(_ s: UInt32) -> CGFloat { ch(x, s) + (ch(y, s) - ch(x, s)) * k }
        return UIColor(red: m(16), green: m(8), blue: m(0), alpha: 1)
    }
    return Color(UIColor { $0.userInterfaceStyle == .dark ? mix(a.1, b.1, t.1) : mix(a.0, b.0, t.0) })
}

private enum TC {
    static let paper: (UInt32, UInt32) = (0xFFFDF8, 0x1F1D19)
    static let line: (UInt32, UInt32) = (0xE6DCC8, 0x38342C)
    static let gold: (UInt32, UInt32) = (0xC9962C, 0xD3A447)
    static let ink3: (UInt32, UInt32) = (0x4A514B, 0xBDB8AC)
    /// Viền huy hiệu: kẻ mảnh pha vàng đồng.
    static let ring = tuMix(line, gold, (0.7, 0.7))
    static let tetContainer = LAColor.dyn(0xFBEAE6, 0x3A221E)
    static let tetInk = LAColor.dyn(0x8E2A20, 0xF29A8D)
}

/// Màu ngũ hành, tông dịu (nội dung, không phải màu giao diện).
func tuElementColor(_ e: String) -> Color {
    switch e {
    case "Kim": return LAColor.dyn(0x766654, 0xC8BBA8)
    case "Mộc": return LAColor.dyn(0x4E8A5B, 0x7DBA88)
    case "Thủy": return LAColor.dyn(0x3E6E9E, 0x7FA8D4)
    case "Hỏa": return LAColor.dyn(0xC0533F, 0xE38A76)
    default: return LAColor.dyn(0xB08A3E, 0xD9B46A)
    }
}

private func elementHex(_ e: String) -> (UInt32, UInt32) {
    switch e {
    case "Kim": return (0x766654, 0xC8BBA8)
    case "Mộc": return (0x4E8A5B, 0x7DBA88)
    case "Thủy": return (0x3E6E9E, 0x7FA8D4)
    case "Hỏa": return (0xC0533F, 0xE38A76)
    default: return (0xB08A3E, 0xD9B46A)
    }
}

private func faintInk(_ s: ColorScheme) -> Color { s == .dark ? LAColor.ink2 : LAColor.ink3 }

// MARK: - Khối hình chung

/// Huy hiệu tuổi: vòng viền vàng đồng, chữ Hán địa chi nâu đồng. [dim]: tuổi nên tránh (mờ).
struct TuMedal: View {
    let han: String
    let size: CGFloat
    var dim = false
    var body: some View {
        ZStack {
            if dim { Circle().fill(LAColor.paper2) }
            else {
                Circle().fill(RadialGradient(colors: [LAColor.paper, tuMix(TC.paper, TC.gold, (0.16, 0.22))], center: .center, startRadius: 0, endRadius: size / 2))
            }
            Circle().stroke(dim ? LAColor.line : TC.ring, lineWidth: 2)
            Text(han).font(.system(size: size * 0.44, weight: .bold, design: .serif)).foregroundColor(dim ? LAColor.ink3 : LAColor.lunar)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Chip mệnh: chấm màu ngũ hành và tên (nạp âm đủ "Lộ Bàng Thổ", hoặc tên hành).
struct TuElementChip: View {
    let element: String
    var text: String? = nil
    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(tuElementColor(element)).frame(width: 8, height: 8)
            Text(text ?? element).font(LAType.labelStrong).foregroundColor(LAColor.ink2).multilineTextAlignment(.center)
        }
        .padding(.horizontal, 10).padding(.vertical, 2)
        .background(RoundedRectangle(cornerRadius: 12).fill(tuMix(TC.paper, elementHex(element), (0.14, 0.14))))
    }
}

/// Con dấu kết luận: khung vuông bo viền đôi. [level] 2 rất hợp, 1 hợp, 0 còn lại.
struct TuSeal: View {
    let text: String
    let level: Int
    let a: TuAcc
    var body: some View {
        let col = level >= 1 ? a.acc : LAColor.ink2
        Text(text).font(LAType.greeting).foregroundColor(col)
            .padding(.horizontal, 16).padding(.vertical, 4)
            .background(RoundedRectangle(cornerRadius: 10).fill(level == 2 ? a.container : Color.clear))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(col.opacity(0.6), lineWidth: 1))
            .padding(3)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(col, lineWidth: 1.5))
    }
}

private func levelWord(_ l: Int) -> String { l == 0 ? "Hợp" : l == 1 ? "Bình hòa" : "Chưa hợp" }

/// Nút tròn một điều: tích (Hợp), gạch (Bình hòa), vòng liền chấm giữa (Chưa hợp); dưới là tên và mức.
struct TuPip: View {
    let name: String
    let level: Int
    var nameLines = 1
    let a: TuAcc
    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                switch level {
                case 0:
                    Circle().fill(a.fill)
                    Image(systemName: "checkmark").font(.system(size: 17, weight: .bold)).foregroundColor(.white)
                case 1:
                    Circle().fill(LAColor.paper2)
                    Circle().stroke(LAColor.line, lineWidth: 1.5)
                    RoundedRectangle(cornerRadius: 2).fill(LAColor.control).frame(width: 14, height: 2.5)
                default:
                    Circle().fill(tuMix(TC.paper, TC.ink3, (0.10, 0.10)))
                    Circle().stroke(LAColor.ink3, lineWidth: 2)
                    Circle().fill(LAColor.ink3).frame(width: 8, height: 8)
                }
            }
            .frame(width: 40, height: 40)
            if !name.isEmpty {
                Text(name).font(LAType.labelStrong).foregroundColor(LAColor.ink).multilineTextAlignment(.center)
                    .lineLimit(nameLines, reservesSpace: true)
            }
            Text(levelWord(level)).font(LAType.label).foregroundColor(level == 0 ? a.acc : LAColor.ink2).multilineTextAlignment(.center).lineLimit(2)
        }
        .frame(minHeight: 76)
        .padding(.vertical, 4).padding(.horizontal, 2)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name.isEmpty ? levelWord(level) : "\(name): \(levelWord(level))")
    }
}

/// Hàng nút tiêu chí giãn đều; tên dài ("Hành cung") thì mọi tên chừa hai dòng để mức thẳng hàng.
struct TuPips: View {
    let items: [TuoiUi.Pip]
    let a: TuAcc
    let onTap: (Int) -> Void
    var body: some View {
        let lines = items.contains { $0.name.contains(" ") } ? 2 : 1
        HStack(alignment: .top, spacing: 6) {
            ForEach(items.indices, id: \.self) { i in
                Button { onTap(i) } label: { TuPip(name: items[i].name, level: Int(items[i].level), nameLines: lines, a: a) }
                    .buttonStyle(.plain).frame(maxWidth: .infinity)
                    .accessibilityHint("Xem giải thích")
            }
        }
    }
}

/// Thẻ giấy bo 22 (Paper Android).
private struct TuPaper<C: View>: View {
    @Environment(\.colorScheme) private var scheme
    var pad: CGFloat = 16
    @ViewBuilder let content: () -> C
    var body: some View {
        VStack(alignment: .leading, spacing: 8, content: content)
            .padding(pad).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 22).fill(LAColor.paper))
            .shadow(color: scheme == .dark ? .clear : Color(hex: 0x4A3414).opacity(0.08), radius: 1.5, y: 1)
    }
}

private struct TuGroupTitle: View {
    let text: String
    var body: some View { Text(text).font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader) }
}

private struct TuFootnote: View {
    @Environment(\.colorScheme) private var scheme
    let text: String
    var body: some View {
        Text(text).font(LAType.label).foregroundColor(LAColor.ink3).padding(.horizontal, 4).frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Hai lựa chọn trên nền giấy xám (Cặp đôi / Làm ăn, nhóm tuổi xông đất).
private struct TuSegment: View {
    let items: [String]
    @Binding var sel: Int
    let a: TuAcc
    var font: Font = LAType.secondaryStrong
    var body: some View {
        HStack(spacing: 4) {
            ForEach(items.indices, id: \.self) { i in
                Button { sel = i } label: {
                    Text(items[i]).font(font).foregroundColor(sel == i ? .white : LAColor.ink)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(RoundedRectangle(cornerRadius: 14).fill(sel == i ? a.fill : Color.clear))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(sel == i ? [.isSelected, .isButton] : .isButton)
            }
        }
        .padding(4).background(RoundedRectangle(cornerRadius: 18).fill(LAColor.paper2))
    }
}

private struct TuTonalButton: View {
    let text: String
    let a: TuAcc
    var body: some View {
        HStack(spacing: 6) {
            Text(text).font(LAType.bodyStrong)
            Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold))
        }
        .foregroundColor(a.acc).frame(maxWidth: .infinity, minHeight: 48).padding(.horizontal, 16)
        .background(Capsule().fill(a.container))
    }
}

private struct TuLinkRow: View {
    let text: String
    var icon = "chevron.right"
    let a: TuAcc
    var body: some View {
        HStack {
            Text(text).font(LAType.secondaryStrong).foregroundColor(a.acc).frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: icon).font(.system(size: 14, weight: .semibold)).foregroundColor(a.acc)
        }
        .frame(minHeight: 48).contentShape(Rectangle())
    }
}

/// Lời bàn: tiêu đề và các dòng có dấu (tích cho điểm hợp, chấm xám cho điều nên lưu tâm).
private struct TuTalkList: View {
    let title: String
    let items: [String]
    let good: Bool
    let a: TuAcc
    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 6).accessibilityAddTraits(.isHeader)
                ForEach(items, id: \.self) { t in
                    HStack(alignment: .top, spacing: 10) {
                        if good {
                            ZStack {
                                Circle().fill(a.container)
                                Image(systemName: "checkmark").font(.system(size: 9, weight: .bold)).foregroundColor(a.acc)
                            }
                            .frame(width: 18, height: 18).padding(.top, 2)
                        } else {
                            Circle().fill(LAColor.ink3).frame(width: 8, height: 8).padding(.top, 7).padding(.horizontal, 5)
                        }
                        Text(t).font(LAType.secondary).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
}

private struct TuCloseButton: View {
    let a: TuAcc
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text("Đóng").font(LAType.bodyStrong).foregroundColor(a.acc).frame(maxWidth: .infinity, minHeight: 48).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct TuHeader: View {
    let title: String
    let back: () -> Void
    var body: some View {
        HStack(spacing: 4) {
            Button(action: back) {
                Image(systemName: "chevron.left").font(.system(size: 18, weight: .semibold)).foregroundColor(LAColor.ink)
                    .frame(width: 44, height: 44).background(Circle().fill(LAColor.paper))
            }
            .buttonStyle(.plain).accessibilityLabel("Quay lại")
            Text(title).font(LAType.emphasis).foregroundColor(LAColor.ink).lineLimit(1)
                .frame(maxWidth: .infinity).accessibilityAddTraits(.isHeader)
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 8).frame(minHeight: 60)
    }
}

/// Bảng chọn người: người trong Gia đình (chọn nhanh) và "Nhập năm sinh khác" (bánh xe năm).
struct TuPickSheet: View {
    let title: String
    let people: [TuoiUi.TPerson]
    let initial: Int
    let a: TuAcc
    let onPick: (TuoiUi.TPerson?, Int) -> Void
    @State private var typing = false

    var body: some View {
        if typing || people.isEmpty {
            YearPickerSheet(title: title, note: TuoiUi.shared.PICK_YEAR, year: initial) { y in onPick(nil, y) }
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    Text(TuoiUi.shared.PICK_LEAD).font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.bottom, 6)
                    ForEach(people.indices, id: \.self) { i in
                        let p = people[i]
                        Button { onPick(p, Int(p.year)) } label: {
                            HStack(spacing: 12) {
                                TuMedal(han: TuoiUi.shared.chiHan(year: p.year), size: 44)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(p.label).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                                    Text(TuoiUi.shared.personSub(p: p)).font(LAType.label).foregroundColor(LAColor.ink2)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3)
                            }
                            .frame(minHeight: 64).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    Button { typing = true } label: { TuTonalButton(text: "Nhập năm sinh khác", a: a) }.buttonStyle(.plain).padding(.top, 6)
                }
                .padding(20)
            }
            .background(LAColor.paper.ignoresSafeArea())
            .presentationDetents([.medium, .large])
        }
    }
}

// MARK: - Xem tuổi hợp

struct XemTuoiView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var dts
    @ObservedObject private var profile = ProfileStore.shared
    @ObservedObject private var family = FamilyStore.shared
    @State private var business: Bool
    @State private var husband: Int
    @State private var wife: Int
    @State private var aYear: Int
    @State private var aMale: Bool
    @State private var bYear: Int
    @State private var bMale: Bool
    @State private var picking: String?
    @State private var sheet: Int?
    @State private var bed = false
    @State private var more = false
    @State private var years: [WeddingYears.Year]?
    @State private var goWedding = false
    @State private var goContract = false
    @State private var goBed = false
    @State private var shareItem: SlipShare?

    private let ui = TuoiUi.shared
    private let a = TuAcc.normal
    private static let d = UserDefaults.standard

    init() {
        let d = Self.d
        let p = ProfileStore.shared
        let birth = p.birthYear ?? 0
        let female = p.female == true
        let spouse = Int(TuoiUi.shared.spouseYear(family: FamilyStore.shared.members))
        func saved(_ k: String) -> Int? { let v = d.integer(forKey: "tuoi." + k); return v > 0 ? v : nil }
        _business = State(initialValue: d.bool(forKey: "tuoi.business"))
        _husband = State(initialValue: saved("husband") ?? (!female ? birth : spouse))
        _wife = State(initialValue: saved("wife") ?? (female ? birth : spouse))
        _aYear = State(initialValue: saved("aYear") ?? birth)
        _aMale = State(initialValue: d.object(forKey: "tuoi.aMale") != nil ? d.bool(forKey: "tuoi.aMale") : p.female != true)
        _bYear = State(initialValue: saved("bYear") ?? 0)
        _bMale = State(initialValue: d.object(forKey: "tuoi.bMale") != nil ? d.bool(forKey: "tuoi.bMale") : true)
        let s = d.integer(forKey: "qa_tuoi_sheet")
        _sheet = State(initialValue: s > 0 ? s - 1 : nil)
        _bed = State(initialValue: d.string(forKey: "qa_tuoi_bed") == "1")
    }

    private var people: [TuoiUi.TPerson] {
        ui.people(selfYear: Int32(profile.birthYear ?? 0), selfFemale: Int32(profile.genderCode), family: family.members)
    }
    private var pair: TuoiHop.PairResult? {
        ui.pairOf(business: business, h: Int32(husband), w: Int32(wife), a: Int32(aYear), aMale: aMale, b: Int32(bYear), bMale: bMale)
    }

    var body: some View {
        let p = pair
        VStack(spacing: 0) {
            TuHeader(title: "Xem tuổi hợp") { dismiss() }
            ScrollViewReader { proxy in ScrollView {
                VStack(spacing: 16) {
                    TuSegment(items: ["Cặp đôi", "Làm ăn"], sel: Binding(get: { business ? 1 : 0 }, set: { business = $0 == 1 }), a: a)
                    hero(p)
                    if let p { result(p) } else { TuFootnote(text: ui.FOOT_EMPTY) }
                    TuFootnote(text: ui.FOOT)
                }
                .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 32)
            }
            .onAppear {
                if let at = Self.d.string(forKey: "qa_tuoi_at"), !at.isEmpty {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { proxy.scrollTo("qa-" + at, anchor: .top) }
                }
            } }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(isPresented: $goWedding) { PickDaysView(purpose: .cuoiHoi) }
        .navigationDestination(isPresented: $goContract) { PickDaysView(purpose: .kyHopDong) }
        .navigationDestination(isPresented: $goBed) { HuongView(roomCode: "giuong") }
        .onChange(of: business) { _ in save() }
        .onChange(of: husband) { _ in save() }
        .onChange(of: wife) { _ in save() }
        .onChange(of: aYear) { _ in save() }
        .onChange(of: aMale) { _ in save() }
        .onChange(of: bYear) { _ in save() }
        .onChange(of: bMale) { _ in save() }
        .task(id: "\(husband)-\(wife)") { loadYears() }
        .sheet(isPresented: Binding(get: { picking != nil }, set: { if !$0 { picking = nil } })) {
            if let who = picking {
                TuPickSheet(title: ui.pickTitle(who: who), people: people, initial: initialYear(who), a: a) { person, y in
                    picking = nil
                    switch who {
                    case "husband": husband = y
                    case "wife": wife = y
                    case "a": aYear = y; if let m = person?.male, m >= 0 { aMale = m == 1 }
                    default: bYear = y; if let m = person?.male, m >= 0 { bMale = m == 1 }
                    }
                }
            }
        }
        .sheet(isPresented: Binding(get: { sheet != nil && p != nil }, set: { if !$0 { sheet = nil } })) {
            if let i = sheet, let p { criterionSheet(p, i) }
        }
        .sheet(isPresented: Binding(get: { bed && p != nil && !business }, set: { if !$0 { bed = false } })) {
            if let p { bedSheet(p) }
        }
    }

    private func initialYear(_ who: String) -> Int {
        let v = who == "husband" ? husband : who == "wife" ? wife : who == "a" ? aYear : bYear
        return v > 0 ? v : (profile.birthYear ?? 1990)
    }

    private func save() {
        let d = Self.d
        d.set(business, forKey: "tuoi.business"); d.set(husband, forKey: "tuoi.husband"); d.set(wife, forKey: "tuoi.wife")
        d.set(aYear, forKey: "tuoi.aYear"); d.set(aMale, forKey: "tuoi.aMale"); d.set(bYear, forKey: "tuoi.bYear"); d.set(bMale, forKey: "tuoi.bMale")
    }

    private func loadYears() {
        guard husband > 0, wife > 0 else { years = nil; return }
        years = nil
        let g = Int32(husband), b = Int32(wife), t = AppZone.todayJd()
        DispatchQueue.global(qos: .userInitiated).async {
            let list = TuoiUi.shared.weddingYears(groom: g, bride: b, today: t, dongChi: false)
            DispatchQueue.main.async { if Int32(husband) == g && Int32(wife) == b { years = list } }
        }
    }

    // MARK: thẻ chính

    private func hero(_ p: TuoiHop.PairResult?) -> some View {
        VStack(spacing: 14) {
            HStack(alignment: .top, spacing: 0) {
                if !business {
                    slot("Nam", year: husband, male: true, gender: false) { picking = "husband" }
                } else {
                    slot("Bạn", year: aYear, male: aMale, gender: true, onGender: { aMale = $0 }) { picking = "a" }
                }
                link(ui.linkText(p: p)).frame(width: 88)
                if !business {
                    slot("Nữ", year: wife, male: false, gender: false) { picking = "wife" }
                } else {
                    slot("Đối tác", year: bYear, male: bMale, gender: true, onGender: { bMale = $0 }) { picking = "b" }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            if let p {
                TuSeal(text: p.grade.label, level: Int(ui.sealLevel(p: p)), a: a)
                Text(ui.of(r: p, business: business).lead).font(LAType.secondary).foregroundColor(LAColor.ink2)
                    .multilineTextAlignment(.center).padding(.horizontal, 8).fixedSize(horizontal: false, vertical: true)
            } else {
                Text(ui.emptyText(business: business)).font(LAType.secondary).foregroundColor(LAColor.ink2)
                    .multilineTextAlignment(.center).padding(.horizontal, 8).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 18)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 24).fill(LinearGradient(colors: [tuMix(TC.paper, TC.gold, (0.09, 0.12)), LAColor.paper], startPoint: .top, endPoint: .bottom)))
        .shadow(color: scheme == .dark ? .clear : Color(hex: 0x4A3414).opacity(0.08), radius: 1.5, y: 1)
    }

    /// Đường nối hai huy hiệu: nét đứt vàng đồng và chữ quan hệ mệnh.
    private func link(_ text: String) -> some View {
        VStack(spacing: 6) {
            Line().stroke(TC.ring, style: StrokeStyle(lineWidth: 2, dash: [6, 4])).frame(height: 2)
            Text(text).font(LAType.labelStrong).foregroundColor(LAColor.lunar).multilineTextAlignment(.center)
        }
        .padding(.top, 40)
    }

    private struct Line: Shape {
        func path(in r: CGRect) -> Path { var p = Path(); p.move(to: CGPoint(x: 0, y: r.midY)); p.addLine(to: CGPoint(x: r.maxX, y: r.midY)); return p }
    }

    /// Ô một người: vai, huy hiệu (chưa chọn: vòng có dấu), Can Chi, mệnh nạp âm, "Đổi tuổi ›"; làm ăn có nút Nam / Nữ.
    private func slot(_ role: String, year: Int, male: Bool, gender: Bool, onGender: ((Bool) -> Void)? = nil, onPick: @escaping () -> Void) -> some View {
        let faint = faintInk(scheme)
        let glyph: String? = role == "Nam" ? "♂" : role == "Nữ" ? "♀" : nil
        return VStack(spacing: 6) {
            Button(action: onPick) {
                VStack(spacing: 4) {
                    HStack(spacing: 4) {
                        if let glyph { Text(glyph).font(.system(size: 17, weight: .semibold)).foregroundColor(faint) }
                        Text(role).font(LAType.label).foregroundColor(faint)
                    }
                    if year > 0 {
                        TuMedal(han: ui.chiHan(year: Int32(year)), size: 76)
                    } else {
                        ZStack {
                            Circle().fill(LAColor.paper)
                            Circle().stroke(TC.ring, lineWidth: 2)
                            if let glyph { Text(glyph).font(.system(size: 38, weight: .regular)).foregroundColor(a.acc) }
                            else { Image(systemName: "plus").font(.system(size: 26, weight: .semibold)).foregroundColor(a.acc) }
                        }
                        .frame(width: 76, height: 76)
                    }
                    Text(year > 0 ? ui.cc(y: Int32(year)) : "Chọn tuổi").font(LAType.bodyStrong).foregroundColor(year > 0 ? LAColor.ink : a.acc)
                        .multilineTextAlignment(.center).padding(.top, 4)
                    if year > 0 {
                        TuElementChip(element: ui.napElement(year: Int32(year)), text: ui.napName(year: Int32(year)))
                        if !gender { Spacer(minLength: 0) }
                        HStack(spacing: 2) {
                            Text("Đổi tuổi").font(LAType.labelStrong)
                            Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold))
                        }
                        .foregroundColor(a.acc)
                    } else {
                        Text("Gia đình hoặc năm sinh").font(LAType.label).foregroundColor(faint).multilineTextAlignment(.center)
                        if !gender { Spacer(minLength: 0) }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: gender ? nil : .infinity, alignment: .top)
                .padding(.vertical, 4).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(year > 0 ? "\(role): \(ui.cc(y: Int32(year))). Đổi tuổi" : "Chọn tuổi \(role.lowercased())")
            if gender {
                Spacer(minLength: 0)
                HStack(spacing: 6) {
                    ForEach([true, false], id: \.self) { m in
                        let on = male == m
                        Button { onGender?(m) } label: {
                            Text(m ? "Nam" : "Nữ").font(LAType.secondaryStrong).foregroundColor(on ? .white : LAColor.ink)
                                .frame(minWidth: 58, minHeight: 48).padding(.horizontal, 4)
                                .background(Capsule().fill(on ? a.fill : Color.clear))
                                .overlay(Capsule().stroke(on ? Color.clear : LAColor.control, lineWidth: 1.5))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? [.isSelected, .isButton] : .isButton)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: kết quả

    @ViewBuilder
    private func result(_ p: TuoiHop.PairResult) -> some View {
        let talk = ui.of(r: p, business: business)
        let large = dts >= .xxLarge
        TuPaper {
            TuGroupTitle(text: "5 điều xét theo tuổi")
            TuPips(items: ui.pips(p: p), a: a) { sheet = $0 }
            ForEach(0..<5, id: \.self) { i in
                let k = p.criteria[i]
                let lv = Int(ui.lv(l: k.level))
                Button { sheet = i } label: {
                    HStack(alignment: .top, spacing: 10) {
                        if !large { Text(ui.shortName(n: k.name)).font(LAType.labelStrong).foregroundColor(LAColor.ink2).frame(width: 84, alignment: .leading).padding(.top, 1) }
                        VStack(alignment: .leading, spacing: 2) {
                            if large { Text(ui.shortName(n: k.name)).font(LAType.labelStrong).foregroundColor(LAColor.ink2) }
                            Text(ui.fact(r: p, i: Int32(i), business: business)).font(LAType.secondary).foregroundColor(lv == 2 ? LAColor.ink2 : LAColor.ink)
                            Text(ui.definition(r: p, i: Int32(i))).font(LAType.label).foregroundColor(faintInk(scheme))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 6).contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityHint("Xem lời khuyên")
            }
            Text("Bấm từng điều để xem lời khuyên").font(LAType.label).foregroundColor(faintInk(scheme)).frame(maxWidth: .infinity)
        }
        if !business {
            TuPaper {
                TuGroupTitle(text: "Năm cưới")
                if let years {
                    ForEach(years.indices, id: \.self) { i in yearLine(years[i]) }
                } else {
                    Text("Đang xem các năm…").font(LAType.secondary).foregroundColor(LAColor.ink3)
                }
            }
            .id("qa-years")
        }
        TuPaper {
            let str = ui.strengthsShort(t: talk)
            let cau = ui.cautionsShort(t: talk)
            TuTalkList(title: ui.goodTitle(business: business), items: more ? str : Array(str.prefix(2)), good: true, a: a)
            TuTalkList(title: "Nên lưu tâm", items: more ? cau : Array(cau.prefix(2)), good: false, a: a)
            if !more && (str.count > 2 || cau.count > 2) {
                Button { more = true } label: { TuLinkRow(text: "Xem thêm \(ui.moreCount(t: talk)) ý", a: a) }.buttonStyle(.plain)
            }
            Text(ui.closingText(t: talk)).font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.top, 4).fixedSize(horizontal: false, vertical: true)
            if !business {
                Button {
                    profile.groom = Int(p.a.year); profile.bride = Int(p.b.year)
                    goWedding = true
                } label: { TuTonalButton(text: "Chọn năm, ngày cưới", a: a) }.buttonStyle(.plain)
                Button { bed = true } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Xem hướng kê giường hợp tuổi").font(LAType.secondaryStrong).foregroundColor(a.acc)
                            Text(ui.BED_LINK_SUB).font(LAType.label).foregroundColor(faintInk(scheme))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(a.acc)
                    }
                    .frame(minHeight: 48).padding(.vertical, 4).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else {
                Button { goContract = true } label: { TuTonalButton(text: "Chọn ngày ký hợp đồng", a: a) }.buttonStyle(.plain)
            }
            Button {
                let card = TuoiShareCardView(c: ui.shareCard(r: p, business: business, years: years ?? []))
                let text = ui.shareText(r: p, business: business, years: ui.yearShareLines(list: years ?? []))
                if let img = ShareRender.image(card) { shareItem = SlipShare(image: img, text: text, title: "Phiếu xem tuổi") }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "square.and.arrow.up").font(.system(size: 17, weight: .semibold))
                    Text("Gửi phiếu kết quả").font(LAType.bodyStrong)
                }
                .foregroundColor(a.acc).frame(maxWidth: .infinity, minHeight: 48)
                .overlay(Capsule().stroke(a.line, lineWidth: 1.5))
            }
            .buttonStyle(.plain)
            .sheet(item: $shareItem) { it in SlipShareSheet(share: it) }
            .fullScreenCover(isPresented: .constant(UserDefaults.standard.string(forKey: "qa_share_card") == "tuoi")) {
                ScrollView { TuoiShareCardView(c: ui.shareCard(r: p, business: business, years: years ?? [])) }.background(Color(hex: 0xF6F1E7).ignoresSafeArea())
            }
        }
        .id("qa-talk")
    }

    private func yearLine(_ y: WeddingYears.Year) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 8) {
                Text(ui.yearTitle(y: y)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                verdictChip(Int(ui.yearVerdict(y: y)), ui.yearLabel(y: y))
            }
            Text(ui.yearBrief(y: y)).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func verdictChip(_ v: Int, _ label: String) -> some View {
        switch v {
        case 0:
            Text(label).font(LAType.secondaryStrong).foregroundColor(a.acc).padding(.horizontal, 12).padding(.vertical, 2)
                .background(RoundedRectangle(cornerRadius: 12).fill(a.container))
        case 1:
            Text(label).font(LAType.labelStrong).foregroundColor(a.acc).padding(.horizontal, 10).padding(.vertical, 3)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(a.line, lineWidth: 1.5))
        default:
            Text(label).font(LAType.labelStrong).foregroundColor(LAColor.ink2).padding(.horizontal, 10).padding(.vertical, 3)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(LAColor.ink3, lineWidth: 1.5))
        }
    }

    // MARK: bảng

    private func criterionSheet(_ p: TuoiHop.PairResult, _ i: Int) -> some View {
        let s = ui.sheet(pair: p, i: Int32(i), business: business)
        let (ra, rb) = business ? ("Bạn", "Đối tác") : ("Nam", "Nữ")
        return ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    TuPip(name: "", level: Int(s.level), a: a).frame(width: 52)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.title).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        Text(s.sub).font(LAType.label).foregroundColor(faintInk(scheme))
                    }
                }
                HStack(spacing: 10) {
                    VStack(spacing: 1) { Text(ra).font(LAType.label).foregroundColor(LAColor.ink2); Text(s.left).font(LAType.secondaryStrong).foregroundColor(LAColor.ink) }
                        .frame(maxWidth: .infinity)
                    VStack(spacing: 1) { Text(rb).font(LAType.label).foregroundColor(LAColor.ink2); Text(s.right).font(LAType.secondaryStrong).foregroundColor(LAColor.ink) }
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 16).fill(LAColor.paper2))
                Text(s.meaning).font(LAType.secondary).foregroundColor(LAColor.ink)
                Text(s.definition).font(LAType.label).foregroundColor(LAColor.ink2)
                if let t = s.school { block("Tùy phái", t) }
                if let t = s.palace { block("Vì sao Cung và Hành cung khác nhau", t) }
                if let t = s.advice { block("Nên làm", t) }
                TuCloseButton(a: a) { sheet = nil }
            }
            .padding(20)
        }
        .background(LAColor.paper.ignoresSafeArea())
        .presentationDetents([.medium, .large])
    }

    private func block(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text(text).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func bedSheet(_ p: TuoiHop.PairResult) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Hướng kê giường").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Text(ui.BED_LEAD).font(LAType.secondary).foregroundColor(LAColor.ink2)
                ForEach(ui.bedPeople(r: p), id: \.who) { b in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(b.who).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                        Text(b.sub).font(LAType.label).foregroundColor(LAColor.ink2)
                        Text("Hướng tốt: \(b.dirs)").font(LAType.secondary).foregroundColor(LAColor.ink).padding(.top, 4)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 10).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 16).fill(LAColor.paper2))
                    .accessibilityElement(children: .combine)
                }
                Text(ui.BED_FULL).font(LAType.secondary).foregroundColor(LAColor.ink2)
                Button { bed = false; goBed = true } label: { TuLinkRow(text: "Mở Xem hướng hợp tuổi", a: a) }.buttonStyle(.plain)
                TuCloseButton(a: a) { bed = false }
            }
            .padding(20)
        }
        .background(LAColor.paper.ignoresSafeArea())
        .presentationDetents([.medium, .large])
    }
}

// MARK: - Chọn tuổi xông đất

struct XongDatView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var dts
    @ObservedObject private var profile = ProfileStore.shared
    @ObservedObject private var family = FamilyStore.shared
    @State private var host: Int
    @State private var picking: String?
    @State private var guest: Int?
    @State private var guestName = ""
    @State private var band = 0
    @State private var tips: Bool
    @State private var pip: Int?

    private let ui = TuoiUi.shared
    private let a = TuAcc.thoCung
    private static let d = UserDefaults.standard

    init() {
        let d = Self.d
        let h = d.integer(forKey: "tuoi.host")
        _host = State(initialValue: h > 0 ? h : (ProfileStore.shared.birthYear ?? 0))
        _tips = State(initialValue: d.string(forKey: "qa_xong_tips") == "1")
        let g = d.integer(forKey: "qa_xong_guest")
        _guest = State(initialValue: g > 0 ? g : nil)
        _band = State(initialValue: min(2, max(0, d.integer(forKey: "qa_xong_band"))))
    }

    private var today: Int32 { AppZone.todayJd() }
    private var people: [TuoiUi.TPerson] {
        ui.people(selfYear: Int32(profile.birthYear ?? 0), selfFemale: Int32(profile.genderCode), family: family.members)
    }

    var body: some View {
        VStack(spacing: 0) {
            TuHeader(title: "Chọn tuổi xông đất") { dismiss() }
            ScrollViewReader { proxy in ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    bandCard
                    if host > 0 { content } else { TuFootnote(text: ui.XONG_EMPTY) }
                }
                .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 32)
            }
            .onAppear {
                if let at = Self.d.string(forKey: "qa_xong_at"), !at.isEmpty {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { proxy.scrollTo("qa-" + at, anchor: .top) }
                }
            } }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .environment(\.tone, HubTone.thoCung.tone)
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: host) { v in if v > 0 { Self.d.set(v, forKey: "tuoi.host") } }
        .sheet(isPresented: Binding(get: { picking != nil }, set: { if !$0 { picking = nil } })) {
            if let who = picking {
                TuPickSheet(title: ui.pickTitle(who: who), people: people, initial: initialYear(who), a: a) { person, y in
                    picking = nil
                    if who == "host" { host = y }
                    else {
                        let n = person?.label ?? ""
                        guestName = (n.isEmpty || n == "Bạn") ? "" : n
                        pip = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { guest = y }
                    }
                }
            }
        }
        .sheet(isPresented: Binding(get: { guest != nil && host > 0 }, set: { if !$0 { guest = nil } })) {
            if let g = guest { guestSheet(g) }
        }
    }

    private func initialYear(_ who: String) -> Int {
        let v = who == "host" ? host : (guest ?? 0)
        return v > 0 ? v : (profile.birthYear ?? 1990)
    }

    // MARK: dải Tết

    private var bandCard: some View {
        let b = ui.band(today: today)
        let large = dts >= .xxLarge
        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(b.kicker).font(LAType.labelStrong).tracking(0.3).foregroundColor(TC.tetInk).accessibilityAddTraits(.isHeader)
                Text(b.count).font(.system(size: 28, weight: .bold)).foregroundColor(LAColor.ink)
                if !b.day.isEmpty { Text(b.day).font(LAType.label).foregroundColor(LAColor.ink2) }
                Button { picking = "host" } label: {
                    HStack(spacing: 6) {
                        Text(host > 0 ? "Gia chủ: \(ui.cc(y: Int32(host)))" : "Chọn tuổi gia chủ").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                            .padding(.vertical, 6)
                        if host > 0 { Text("Đổi").font(LAType.secondaryStrong).foregroundColor(a.acc) }
                        else { Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(a.acc) }
                    }
                    .padding(.horizontal, 14).frame(minHeight: 48)
                    .background(Capsule().fill(LAColor.paper))
                }
                .buttonStyle(.plain).padding(.top, 8)
                .accessibilityHint("Đổi tuổi gia chủ")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            ZStack {
                Circle().fill(LAColor.paper.opacity(0.7))
                Circle().stroke(TC.ring, lineWidth: 2)
                Text(b.han).font(.system(size: large ? 20 : 28, weight: .bold, design: .serif)).foregroundColor(TC.tetInk)
            }
            .frame(width: large ? 60 : 84, height: large ? 60 : 84)
            .accessibilityHidden(true)
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 24).fill(scheme == .dark
            ? LinearGradient(colors: [TC.tetContainer, TC.tetContainer], startPoint: .topLeading, endPoint: .bottomTrailing)
            : LinearGradient(colors: [TC.tetContainer, tuMix(TC.paper, TC.gold, (0.18, 0.18))], startPoint: .topLeading, endPoint: .bottomTrailing)))
    }

    // MARK: nội dung

    @ViewBuilder
    private var content: some View {
        let ly = ui.xongYear(today: today)
        TuGroupTitle(text: "Tuổi hợp xông đất").padding(.horizontal, 4).padding(.top, 4)
        TuSegment(items: (0..<3).map { ui.bandLabel(i: Int32($0)) }, sel: $band, a: a, font: LAType.labelStrong)
        cardsRow.padding(.horizontal, -16)
        Button { picking = "guest" } label: {
            HStack(spacing: 12) {
                Image(systemName: "door.left.hand.open").font(.system(size: 20, weight: .regular)).foregroundColor(a.acc)
                Text("Kiểm tra người định mời").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundColor(a.acc)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16).padding(.vertical, 8).frame(minHeight: 60)
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(a.line, lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        TuPaper {
            TuGroupTitle(text: "Tuổi nên tránh")
            HStack(alignment: .center, spacing: 18) {
                ForEach(ui.avoids(host: Int32(host), today: today), id: \.title) { v in
                    HStack(spacing: 10) {
                        TuMedal(han: v.han, size: 48, dim: true)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(v.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                            Text(v.why).font(LAType.label).foregroundColor(LAColor.ink2)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            ForEach(ui.avoidAdvices(host: Int32(host), today: today, people: people), id: \.self) { t in
                Text(t).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            }
        }
        .id("qa-avoid")
        TuPaper {
            TuGroupTitle(text: "Giờ xông đất")
            if let t = ui.xongTime(year: ly) {
                Text("Ngay sau giao thừa").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                Text(t.midnightLine).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                Text("Sáng mùng 1").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 4)
                Text(t.morningLine).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
            if let line = ui.dirLine(year: ly) {
                HStack(spacing: 10) {
                    Image(systemName: "safari").font(.system(size: 19)).foregroundColor(a.acc)
                    Text(line).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.top, 4)
                Text(ui.HY_TAI_NOTE).font(LAType.label).foregroundColor(faintInk(scheme)).fixedSize(horizontal: false, vertical: true)
            }
        }
        .id("qa-time")
        Button { withAnimation(.easeInOut(duration: 0.2)) { tips.toggle() } } label: {
            TuLinkRow(text: tips ? "Thu gọn lời dặn" : "Lời dặn khi xông đất", icon: tips ? "chevron.up" : "chevron.down", a: a)
        }
        .buttonStyle(.plain).padding(.horizontal, 4)
        if tips {
            ForEach(ui.tips(today: today), id: \.self) { t in TuFootnote(text: t) }
        }
    }

    private var cardsRow: some View {
        let cards = ui.cards(host: Int32(host), today: today, band: Int32(band), people: people)
        let grow = dts >= .xxxLarge ? 1.35 : dts >= .xxLarge ? 1.2 : 1.0
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 10) {
                ForEach(cards, id: \.year) { c in
                    Button { guestName = ""; pip = nil; guest = Int(c.year) } label: {
                        VStack(spacing: 4) {
                            TuMedal(han: c.han, size: 60)
                            Text(c.name).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 4)
                            Text(c.ageLine).font(LAType.label).foregroundColor(LAColor.ink2)
                            if let n = c.names {
                                Text(n).font(LAType.labelStrong).foregroundColor(a.acc).multilineTextAlignment(.center)
                                if c.canSelf { Text("Tự xông nhà được").font(LAType.label).foregroundColor(a.acc).multilineTextAlignment(.center) }
                            }
                            Text(c.reason).font(LAType.label).foregroundColor(faintInk(scheme)).multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                            if let tag = c.tag {
                                Text(tag).font(LAType.label).italic().foregroundColor(LAColor.ink2).multilineTextAlignment(.center).padding(.top, 2)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 8).padding(.vertical, 14)
                        .frame(width: 136 * grow).frame(minHeight: 196, maxHeight: .infinity, alignment: .top)
                        .background(RoundedRectangle(cornerRadius: 20).fill(LAColor.paper))
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(LAColor.line, lineWidth: 1))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 16)
        }
    }

    // MARK: bảng người định mời

    private func guestSheet(_ g: Int) -> some View {
        let s = ui.xongSheet(guest: Int32(g), host: Int32(host), today: today, name: guestName, people: people)
        return ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 14) {
                    TuMedal(han: s.han, size: 64)
                    VStack(alignment: .leading, spacing: 4) {
                        if let n = s.nameLine { Text(n).font(LAType.label).foregroundColor(LAColor.ink2) }
                        Text(s.title).font(LAType.greeting).foregroundColor(LAColor.ink)
                        HStack(spacing: 8) {
                            Text(s.age).font(LAType.label).foregroundColor(LAColor.ink2)
                            TuElementChip(element: s.element)
                        }
                    }
                }
                TuSeal(text: s.seal, level: Int(s.sealLevel), a: a).padding(.vertical, 4)
                if let t = s.summary { Text(t).font(LAType.secondary).foregroundColor(LAColor.ink) }
                TuTalkList(title: "Điểm hợp", items: s.pros, good: true, a: a)
                TuTalkList(title: "Tùy sách", items: s.tuySach, good: false, a: a)
                if let f = s.family { Text(f).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
                Text(s.hostTitle).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).padding(.top, 4).accessibilityAddTraits(.isHeader)
                TuPips(items: s.hostPips, a: a) { i in pip = pip == i ? nil : i }
                if let i = pip, i < 3 { Text(s.hostLines[i]).font(LAType.secondary).foregroundColor(LAColor.ink2) }
                Text(s.yearTitle).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                TuPips(items: s.yearPips, a: a) { i in pip = pip == i + 3 ? nil : i + 3 }
                if let i = pip, i >= 3 { Text(s.yearLines[i - 3]).font(LAType.secondary).foregroundColor(LAColor.ink2) }
                Button {
                    guest = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { picking = "guest" }
                } label: { TuTonalButton(text: "Kiểm tra người khác", a: a) }.buttonStyle(.plain).padding(.top, 4)
                TuCloseButton(a: a) { guest = nil }
            }
            .padding(20)
        }
        .background(LAColor.paper.ignoresSafeArea())
        .presentationDetents([.large])
    }
}

// MARK: - Phiếu kết quả dạng ảnh (TuoiShareImage Android)

/// Phiếu kết quả Xem tuổi để gửi Zalo: gáy xanh hai tuổi, mức chữ, câu dẫn, 5 điều, năm cưới, lời khuyên. Ngang 360 (ảnh 1080), cao theo nội dung.
struct TuoiShareCardView: View {
    let c: TuoiUi.ShareCard

    private enum K {
        static let bg = Color(hex: 0xF6F1E7), paper = Color(hex: 0xFFFDF8), ink = Color(hex: 0x1C2620), ink2 = Color(hex: 0x3E453F)
        static let line = Color(hex: 0xE6DCC8), green = Color(hex: 0x1B6A3E), lunar = Color(hex: 0x945700)
        static let gold = Color(hex: 0xE8BE5A), goldTint = Color(hex: 0xF3E6C8), cream = Color(hex: 0xFFF3D6)
    }

    private func f(_ size: CGFloat, _ w: Font.Weight = .regular) -> Font { ShareInk.font(size, w) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Text(c.head).font(f(10.7, .bold)).kerning(0.8).foregroundColor(K.gold)
                Text(c.title).font(f(20, .bold)).foregroundColor(K.cream).padding(.top, 5)
                ForEach(c.people, id: \.self) { Text($0).font(f(12.7, .medium)).foregroundColor(K.cream).padding(.top, 3) }
            }
            .padding(.horizontal, 19).padding(.top, 21).padding(.bottom, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(K.green)
            VStack(spacing: 2) {
                Rectangle().fill(K.gold).frame(height: 1.3)
                Rectangle().fill(K.gold).frame(height: 0.7)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(c.grade).font(f(22.7, .bold)).foregroundColor(K.green)
                Text(c.lead).font(f(12.7)).foregroundColor(K.ink2).padding(.top, 3).padding(.bottom, 11)
                rule(); label("5 điều xét theo tuổi")
                ForEach(Array(c.facts.enumerated()), id: \.offset) { _, x in item(x) }
                if !c.years.isEmpty {
                    rule(); label("Năm cưới")
                    ForEach(Array(c.years.enumerated()), id: \.offset) { _, x in item(x) }
                }
                rule()
                Text(c.closing).font(f(12)).foregroundColor(K.ink2).padding(.bottom, 11)
                Text(TuoiUi.shared.SHARE_FOOT).font(f(12, .bold)).foregroundColor(K.lunar)
                    .padding(.horizontal, 11).padding(.vertical, 9).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 9).fill(K.goldTint))
                Color.clear.frame(height: 24)
                HStack(spacing: 5) {
                    Circle().fill(Color(hex: 0xEAD293)).frame(width: 11, height: 11)
                    Text("Lịch Âm").font(f(13.3, .bold)).foregroundColor(K.lunar)
                }
                .frame(maxWidth: .infinity).padding(.bottom, 4)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 19).padding(.top, 19).padding(.bottom, 16)
        }
        .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(K.paper))
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .shadow(color: .black.opacity(0.08), radius: 2, y: 3)
        .padding(16)
        .frame(width: 360)
        .background(K.bg)
        .environment(\.colorScheme, .light)
    }

    private func label(_ t: String) -> some View {
        Text(t.uppercased()).font(f(10.7, .bold)).kerning(0.6).foregroundColor(K.green).padding(.bottom, 6)
    }

    private func rule() -> some View {
        Rectangle().fill(K.line).frame(height: 0.7).padding(.bottom, 11)
    }

    private func item(_ x: [String]) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(x.first ?? "").font(f(12.7, .bold)).foregroundColor(K.ink)
            Text(x.count > 1 ? x[1] : "").font(f(12)).foregroundColor(K.ink2)
        }
        .padding(.bottom, 7)
    }
}
