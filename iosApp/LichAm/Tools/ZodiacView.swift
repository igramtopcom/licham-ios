import SwiftUI
import LichAmCore

// 12 cung hoàng đạo (Android ui/zodiac/ZodiacPage, ZodiacPeriods): cung của bạn và người thân theo ngày sinh, đúng thời điểm Mặt
// Trời vào cung; lời hôm nay / ngày mai theo vị trí thật của Mặt Trăng; tháng này, năm nay; tính cách; hợp cung; vòng 12 cung.

/// Ký hiệu 12 cung vẽ bằng nét (lưới 24), cùng nét với Android (không dùng ký tự ♈… vì máy hiện thành emoji).
enum ZGlyphs {
    static let paths: [[String]] = [
        ["M12 21V10", "M12 10C12 5.5 9.5 3.5 7 3.5S3 5.3 3 7.5 4.6 11 6.6 11", "M12 10c0-4.5 2.5-6.5 5-6.5S21 5.3 21 7.5 19.4 11 17.4 11"],
        ["M7 15.5a5 5 0 1 0 10 0a5 5 0 1 0-10 0", "M3.5 3.5c.8 4 4 7 8.5 7s7.7-3 8.5-7"],
        ["M4.5 4c4.5 1.6 10.5 1.6 15 0", "M4.5 20c4.5-1.6 10.5-1.6 15 0", "M9 5.2v13.6", "M15 5.2v13.6"],
        ["M4 9.5a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0-5 0", "M6.5 7C8.5 4.8 11 4 13.5 4c3 0 5.3 1 6.5 2.8", "M15 14.5a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0-5 0", "M17.5 17c-2 2.2-4.5 3-7 3-3 0-5.3-1-6.5-2.8"],
        ["M4 15.5a3 3 0 1 0 6 0a3 3 0 1 0-6 0", "M10 15.5C10 12 8 10 8 7.5a4 4 0 0 1 8 0c0 3.5-3 6.5-3 9.5a2.5 2.5 0 0 0 5 .5"],
        ["M3.5 6.5c1.2 0 2 .8 2 2V19", "M5.5 9c0-1.7 1.2-2.8 2.8-2.8S11 7.3 11 9v10", "M11 9c0-1.7 1.2-2.8 2.8-2.8s2.7 1.1 2.7 2.8v6.5c0 2.6 1.6 4 3.5 3.5", "M16.5 12.5c1.5-1 3.5-.5 3.5 1.5 0 2.5-2.5 5-6 6"],
        ["M3.5 20h17", "M3.5 15.5h5a3.5 3.5 0 1 1 7 0h5"],
        ["M3.5 6.5c1.2 0 2 .8 2 2V19", "M5.5 9c0-1.7 1.2-2.8 2.8-2.8S11 7.3 11 9v10", "M11 9c0-1.7 1.2-2.8 2.8-2.8s2.7 1.1 2.7 2.8v8.5c0 1.1.9 2 2 2h2.5", "M19 17l2 2.5-2 2.5"],
        ["M4.5 19.5L19.5 4.5", "M12 4.5h7.5V12", "M7 11.5l5.5 5.5"],
        ["M3.5 6c1.4 0 2.3 1 2.3 2.4V17", "M5.8 9c0-2 1.4-3.4 3.3-3.4S12.5 7 12.5 9v7.5c0 2 1.3 3.5 3.3 3.5a2.6 2.6 0 0 0 0-5.2c-1.9 0-3.3 1.5-3.3 3.5 0 1.6-1 2.5-2.3 2.5"],
        ["M3 10.5l3-3 3 3 3-3 3 3 3-3 3 3", "M3 17l3-3 3 3 3-3 3 3 3-3 3 3"],
        ["M5.5 3.5c3.8 4.4 3.8 12.6 0 17", "M18.5 3.5c-3.8 4.4-3.8 12.6 0 17", "M4 12h16"],
    ]

    static func draw(_ ctx: inout GraphicsContext, _ i: Int, at: CGPoint, size: CGFloat, color: Color) {
        let k = size / 24
        let t = CGAffineTransform(translationX: at.x - size / 2, y: at.y - size / 2).scaledBy(x: k, y: k)
        for d in paths[i % 12] {
            ctx.stroke(SVGPath.parse(d).applying(t), with: .color(color), style: StrokeStyle(lineWidth: 1.75 * k, lineCap: .round, lineJoin: .round))
        }
    }
}

struct ZGlyph: View {
    let sign: Sign
    var color: Color = LAColor.acc
    var body: some View {
        Canvas { ctx, size in ZGlyphs.draw(&ctx, Int(sign.ordinal), at: CGPoint(x: size.width / 2, y: size.height / 2), size: size.width, color: color) }
            .accessibilityHidden(true)
    }
}

/// Ký hiệu cung trong vòng vàng (SignMedal Android).
struct ZMedal: View {
    let sign: Sign
    let size: CGFloat
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [LAColor.paper, LAColor.paper.opacity(0.0)], center: .center, startRadius: 0, endRadius: size / 2))
            Circle().fill(LAColor.gold.opacity(scheme == .dark ? 0.22 : 0.14))
            Circle().strokeBorder(LAColor.gold, lineWidth: size * 0.035)
            ZGlyph(sign: sign).frame(width: size * 0.5, height: size * 0.5)
        }
        .frame(width: size, height: size)
    }
}

/// Vài chấm sao trên nền sơn mài chàm (LacquerMotif.STARS).
private struct ZStars: View {
    var body: some View {
        Canvas { ctx, size in
            let pts: [(CGFloat, CGFloat, CGFloat)] = [(0.86, 0.18, 1.6), (0.93, 0.42, 1.1), (0.74, 0.30, 0.9), (0.80, 0.70, 1.3), (0.95, 0.82, 0.9), (0.66, 0.12, 0.8)]
            for (x, y, r) in pts {
                let c = CGPoint(x: size.width * x, y: size.height * y)
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)), with: .color(HubGold.opacity(0.75)))
                if r > 1.2 {
                    var s = Path()
                    s.move(to: CGPoint(x: c.x - 4, y: c.y)); s.addLine(to: CGPoint(x: c.x + 4, y: c.y))
                    s.move(to: CGPoint(x: c.x, y: c.y - 4)); s.addLine(to: CGPoint(x: c.x, y: c.y + 4))
                    ctx.stroke(s, with: .color(HubGold.opacity(0.45)), lineWidth: 0.7)
                }
            }
        }
        .allowsHitTesting(false)
    }
}

let zChiem = HubTone.chiem.fill
let zCream2 = HubCream.opacity(0.8)

/// Thẻ đầu sơn mài chàm, thân giấy (LacquerCard Android).
struct ZLacquerCard<H: View, B: View>: View {
    @ViewBuilder let header: () -> H
    @ViewBuilder let content: () -> B
    var hasBody = true
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8, content: header)
                .padding(22).frame(maxWidth: .infinity, alignment: .leading)
                .background(ZStack { LacquerBackground(fill: zChiem, corner: 24, clouds: false); ZStars() })
            if hasBody { VStack(alignment: .leading, spacing: 12, content: content).padding(18).frame(maxWidth: .infinity, alignment: .leading) }
        }
        .background(LAColor.paper)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: scheme == .dark ? .clear : Color(hex: 0x4A3414).opacity(0.08), radius: 1.5, y: 1)
    }
}

struct ZEyebrow: View {
    let text: String
    var body: some View { Text(text.uppercased()).font(LAType.caps).tracking(1.2).foregroundColor(HubGold) }
}

/// Thẻ giấy (SectionCard Android).
struct ZCard<C: View>: View {
    var gap: CGFloat = 10
    @ViewBuilder let content: () -> C
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        VStack(alignment: .leading, spacing: gap, content: content)
            .padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LAColor.paper))
            .shadow(color: scheme == .dark ? .clear : Color(hex: 0x4A3414).opacity(0.08), radius: 1.5, y: 1)
    }
}

struct ZRule: View { var body: some View { Rectangle().fill(LAColor.line).frame(height: 1) } }

/// Ghi chú có vạch vàng bên trái (GoldNote Android).
struct ZGoldNote<C: View>: View {
    @ViewBuilder let content: () -> C
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RoundedRectangle(cornerRadius: 2).fill(LAColor.gold).frame(width: 3)
            VStack(alignment: .leading, spacing: 4, content: content).frame(maxWidth: .infinity, alignment: .leading)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct ZBullets: View {
    let items: [String]
    var dot: Color = LAColor.acc
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, t in
                HStack(alignment: .top, spacing: 10) {
                    Circle().fill(dot).frame(width: 7, height: 7).padding(.top, 7)
                    Text(t).font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(3).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}

struct ZChip: View {
    let text: String
    let on: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text).font(LAType.secondaryStrong).foregroundColor(on ? LAColor.acc : LAColor.ink2).lineLimit(1)
                .padding(.horizontal, 16).frame(minHeight: 48)
                .background(Capsule().fill(on ? LAColor.accContainer : .clear))
                .overlay(Capsule().stroke(on ? .clear : LAColor.line, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? [.isSelected] : [])
    }
}

/// Nút tông nhạt (TonalAction Android).
struct ZTonal: View {
    let text: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text).font(LAType.bodyStrong).foregroundColor(LAColor.acc)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(Capsule().fill(LAColor.accContainer))
        }
        .buttonStyle(.plain)
    }
}

/// Người đang xem: [id] "me", "fam:<id>", "date:<jd>", "sign:<key>". Ngày sinh y/m/d = 0 khi chỉ biết cung; [hour] chi giờ sinh, -1 không rõ.
struct ZWho: Identifiable, Equatable {
    let id: String
    let chip: String
    let owner: String?
    let sign: Sign
    let y: Int, m: Int, d: Int
    let hour: Int
    let relation: String?
    var hasDate: Bool { y > 0 }
    static func == (a: ZWho, b: ZWho) -> Bool { a.id == b.id && a.sign == b.sign && a.y == b.y && a.m == b.m && a.d == b.d }
}

struct ZodiacView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dts
    @ObservedObject private var family = FamilyStore.shared
    @State private var myJd: Int
    @State private var other: String?
    @State private var sel: String
    @State private var mode: String
    @State private var pickFor: String?
    @State private var cuspPick: String?
    @State private var compatWith: String?
    @State private var tomorrow: Bool
    @State private var now = Date()
    private let evening: Bool
    private static let d = UserDefaults.standard
    private let ui = ZodiacUi.shared
    private let tx = ZodiacText.shared

    init() {
        let d = Self.d
        // CI: qa_zd_date "y-m-d" đặt ngày sinh của bạn; qa_zd_mode main | grid | compat; qa_zd_tomorrow "1" mở lời ngày mai.
        if d.string(forKey: "qa_zd_date") == "none" { d.removeObject(forKey: "zodiac.myJd"); d.removeObject(forKey: "zodiac.sel") }
        if let s = d.string(forKey: "qa_zd_date") {
            let p = s.split(separator: "-").compactMap { Int32($0) }
            if p.count == 3 {
                let jd = Int(LunarCalendar.shared.jdFromDate(day: p[2], month: p[1], year: p[0]))
                if d.integer(forKey: "zodiac.myJd") != jd { d.set(jd, forKey: "zodiac.myJd") }
            }
        }
        _myJd = State(initialValue: d.integer(forKey: "zodiac.myJd"))
        _other = State(initialValue: d.string(forKey: "zodiac.other"))
        _sel = State(initialValue: d.string(forKey: "zodiac.sel") ?? "me")
        _mode = State(initialValue: d.string(forKey: "qa_zd_mode") ?? "main")
        let ev = AppZone.hour() >= 18
        evening = ev
        _tomorrow = State(initialValue: d.string(forKey: "qa_zd_tomorrow").map { $0 == "1" } ?? ev)
    }

    private var today: Int32 { AppZone.todayJd(now: now) }

    private var people: [ZWho] {
        var p: [ZWho] = []
        if myJd > 0 {
            let s = LunarCalendar.shared.jdToDate(jd: Int32(myJd))
            p.append(ZWho(id: "me", chip: "Bạn", owner: "Bạn", sign: ui.signForJd(jd: Int32(myJd)), y: Int(s.year), m: Int(s.month), d: Int(s.day), hour: -1, relation: nil))
        }
        for m in family.members where m.hasDate {
            let rel = Family.shared.relation(code: m.relation).label
            let n = m.name.isEmpty ? rel : m.name
            p.append(ZWho(id: "fam:\(m.id)", chip: "\(n) · \(rel.lowercased())", owner: n,
                          sign: ui.signForDate(y: m.dy, m: m.dm, d: m.dd, hour: m.hour), y: Int(m.dy), m: Int(m.dm), d: Int(m.dd), hour: Int(m.hour), relation: m.relation))
        }
        if let o = other {
            if o.hasPrefix("date:"), let jd = Int32(o.dropFirst(5)) {
                let s = LunarCalendar.shared.jdToDate(jd: jd)
                p.append(ZWho(id: o, chip: "Sinh \(s.day)/\(s.month)/\(s.year)", owner: nil, sign: ui.signForJd(jd: jd), y: Int(s.year), m: Int(s.month), d: Int(s.day), hour: -1, relation: nil))
            } else if o.hasPrefix("sign:"), let s = ui.signOf(key: String(o.dropFirst(5))) {
                p.append(ZWho(id: o, chip: ui.name(s: s), owner: nil, sign: s, y: 0, m: 0, d: 0, hour: -1, relation: nil))
            }
        }
        return p
    }

    private func select(_ id: String) { sel = id; Self.d.set(id, forKey: "zodiac.sel") }
    private func setOther(_ o: String) { other = o; Self.d.set(o, forKey: "zodiac.other") }

    var body: some View {
        let ps = people
        let me = ps.first { $0.id == "me" }
        let who = ps.first { $0.id == sel } ?? me ?? ps.first
        VStack(spacing: 0) {
            TVHeader(title: mode == "grid" ? "12 cung" : mode == "compat" ? "Hợp cung" : "12 cung hoàng đạo") {
                if mode != "main" { mode = "main" } else { dismiss() }
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    switch mode {
                    case "grid":
                        ZodiacGrid(people: ps, mine: me?.sign, now: now) { s in setOther("sign:\(s.key)"); select("sign:\(s.key)"); mode = "main" }
                        ZTonal(text: "Tìm cung theo ngày sinh") { pickFor = "other" }
                        ZTonal(text: "So sánh hai cung") { compatWith = nil; mode = "compat" }
                    case "compat":
                        ZCompatView(people: ps, start: who ?? me, with: compatWith,
                                    noDate: family.members.filter { !$0.hasDate }.map { $0.name.isEmpty ? Family.shared.relation(code: $0.relation).label : $0.name })
                    default:
                        mainContent(ps, me, who)
                    }
                }
                .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 32)
            }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .innerStackNav(depth: mode != "main" ? 2 : 1) { mode = "main" }
        .sheet(item: Binding(get: { pickFor.map { ZPick(id: $0) } }, set: { pickFor = $0?.id })) { p in
            ZBirthSheet(start: Int32(p.id == "me" && myJd > 0 ? myJd : Int(LunarCalendar.shared.jdFromDate(day: 1, month: 1, year: 1990)))) { jd in
                pickFor = nil
                if p.id == "me" { myJd = Int(jd); Self.d.set(Int(jd), forKey: "zodiac.myJd"); select("me") }
                else { setOther("date:\(jd)"); select("date:\(jd)"); mode = "main" }
            }
        }
    }

    private struct ZPick: Identifiable { let id: String }

    @ViewBuilder
    private func mainContent(_ ps: [ZWho], _ me: ZWho?, _ who: ZWho?) -> some View {
        if ps.count > 1 || (me == nil && who != nil) {
            FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                ForEach(ps) { p in ZChip(text: p.chip, on: p.id == who?.id) { select(p.id); cuspPick = nil } }
                if me == nil { ZChip(text: "+ Ngày sinh của bạn", on: false) { pickFor = "me" } }
            }
        }
        if let w = who {
            let shown: Sign = cuspPick.flatMap { c in c.hasPrefix(w.id + "|") ? ui.signOf(key: String(c.dropFirst(w.id.count + 1))) : nil } ?? w.sign
            let natal: PersonalMoon.Result? = (w.id == "me" && w.hasDate) ? ui.natal(y: Int32(w.y), m: Int32(w.m), d: Int32(w.d), hour: Int32(w.hour)) : nil
            hero(w, shown, natal)
            ZDaily(sun: shown, natal: natal, today: today, evening: evening, tomorrow: $tomorrow)
            ZMonthCard(sun: shown, today: today, now: now)
            ZYearCard(sun: shown, today: today)
            ZTraits(sign: shown)
            matches(shown)
        } else {
            askBirth
        }
        if who == nil {
            ZodiacGrid(people: ps, mine: nil, now: now) { s in setOther("sign:\(s.key)"); select("sign:\(s.key)") }
        } else {
            Button { mode = "grid" } label: {
                ZCard(gap: 2) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Xem 12 cung").font(LAType.emphasis).foregroundColor(LAColor.ink)
                            Text("Ngày giao cung, tìm theo ngày sinh").font(LAType.label).foregroundColor(LAColor.ink2)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundColor(LAColor.ink3)
                    }
                }
            }
            .buttonStyle(.plain)
        }
        Text("Nội dung để tham khảo, chiêm nghiệm.").font(LAType.label).foregroundColor(LAColor.ink3).multilineTextAlignment(.center).frame(maxWidth: .infinity)
    }

    private var askBirth: some View {
        ZLacquerCard(header: {
            ZEyebrow(text: "Chiêm tinh · cung Mặt Trời")
            Text("Cung của bạn là gì?").font(LAType.title).foregroundColor(HubCream).accessibilityAddTraits(.isHeader)
            Text("Chọn ngày sinh dương lịch để biết cung, lời hôm nay và cung hợp với bạn.").font(LAType.secondary).foregroundColor(zCream2)
        }, content: {
            Button { pickFor = "me" } label: {
                Text("Chọn ngày sinh").font(LAType.bodyStrong).foregroundColor(.white)
                    .frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(LAColor.accFill))
            }
            .buttonStyle(.plain)
            Text("Ngày sinh chỉ lưu trên máy. Ngày sinh người thân thêm trong mục Gia đình.").font(LAType.label).foregroundColor(LAColor.ink3)
        })
    }

    private func hero(_ w: ZWho, _ shown: Sign, _ natal: PersonalMoon.Result?) -> some View {
        let birth: Zodiac.Birth? = w.hasDate ? ui.birth(y: Int32(w.y), m: Int32(w.m), d: Int32(w.d), hour: Int32(w.hour)) : nil
        let cusp = birth?.cusp
        let showCusp = cusp != nil
        let medal: CGFloat = dts >= .xxLarge ? 104 : 88
        return ZLacquerCard(header: {
            HStack(spacing: 18) {
                LacquerSeal(fill: zChiem, size: medal) { ZGlyph(sign: shown, color: HubCream).frame(width: medal * 0.46, height: medal * 0.46) }
                VStack(alignment: .leading, spacing: 3) {
                    ZEyebrow(text: ui.eyebrow(owner: w.owner))
                    Text(tx.fullName(s: shown)).font(LAType.greeting).foregroundColor(HubCream).accessibilityAddTraits(.isHeader)
                    Text(ui.rangeLabel(s: shown)).font(LAType.secondaryStrong).foregroundColor(HubCream)
                    Text(ui.heroSub(s: shown)).font(LAType.label).foregroundColor(zCream2)
                }
            }
        }, content: {
            if let c = cusp, let b = birth {
                ZGoldNote {
                    Text("Sinh ngày giao cung").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text(ui.cuspText(y: Int32(w.y), m: Int32(w.m), d: Int32(w.d), hour: Int32(w.hour), who: w.owner == "Bạn" ? "bạn" : (w.owner ?? "người này")))
                        .font(LAType.secondary).foregroundColor(LAColor.ink2).lineSpacing(3)
                }
                if b.unsure {
                    HStack(spacing: 8) {
                        ForEach([c.before, c.after], id: \.ordinal) { s in ZChip(text: ui.name(s: s), on: s == shown) { cuspPick = "\(w.id)|\(s.key)" } }
                    }
                    Text(w.id == "me" ? "Chưa có giờ sinh nên chưa chốt được cung; chọn cung muốn đọc." : "Thêm giờ sinh trong mục Gia đình để biết chắc.")
                        .font(LAType.label).foregroundColor(LAColor.ink3)
                } else {
                    let otherSign = b.sign == c.before ? c.after : c.before
                    Button { cuspPick = "\(w.id)|\((shown == otherSign ? b.sign : otherSign).key)" } label: {
                        Text(shown == otherSign ? "Về cung \(ui.name(s: b.sign))" : "Đọc thêm cung \(ui.name(s: otherSign))")
                            .font(LAType.bodyStrong).foregroundColor(LAColor.acc).frame(minHeight: 48, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                }
            }
            if let m = natal {
                // Mặt Trăng gốc: chạm để sang Bản đồ sao (NatalMoonNote Android).
                NavigationLink { NatalView() } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        ZGoldNote {
                            Text(ui.natalTitle(r: m)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                            Text(ui.natalText(r: m, hourKnown: w.hour >= 0)).font(LAType.secondary).foregroundColor(LAColor.ink2).lineSpacing(3)
                        }
                        HStack(spacing: 4) {
                            Text("Xem Bản đồ sao").font(LAType.bodyStrong)
                            Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold))
                        }
                        .foregroundColor(LAColor.acc).frame(minHeight: 44).padding(.leading, 15)
                    }
                    .multilineTextAlignment(.leading)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Mở Bản đồ sao")
            }
        }, hasBody: showCusp || natal != nil)
    }

    private func matches(_ s: Sign) -> some View {
        ZCard(gap: 4) {
            Text("Hợp với \(ui.name(s: s))").font(LAType.emphasis).foregroundColor(LAColor.ink).padding(.bottom, 4).accessibilityAddTraits(.isHeader)
            ForEach(ui.matches(s: s), id: \.ordinal) { o in
                Button { compatWith = "sign:\(o.key)"; mode = "compat" } label: {
                    HStack(spacing: 12) {
                        ZMedal(sign: o, size: 40)
                        Text(ui.name(s: o)).font(LAType.secondary).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading)
                        Text(ui.compatLabel(a: s, b: o)).font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                        Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(LAColor.ink3)
                    }
                    .frame(minHeight: 52).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            ZTonal(text: "So sánh hợp cung") { compatWith = nil; mode = "compat" }.padding(.top, 8)
        }
    }
}

// MARK: - Lời ngày

private struct ZDaily: View {
    let sun: Sign
    let natal: PersonalMoon.Result?
    let today: Int32
    let evening: Bool
    @Binding var tomorrow: Bool
    @Environment(\.dynamicTypeSize) private var dts
    private let ui = ZodiacUi.shared

    var body: some View {
        let jd = tomorrow ? today + 1 : today
        let r = ui.daily(sun: sun, jd: jd, natal: natal)
        ZCard(gap: 12) {
            if dts >= .xxLarge {
                Text(ui.weekdayDate(jd: jd)).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                seg
            } else {
                HStack {
                    Text(ui.weekdayDate(jd: jd)).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 8)
                    seg
                }
            }
            if evening && tomorrow {
                Text("Buổi tối nên mở sẵn lời ngày mai; bấm Hôm nay để xem lại lời hôm nay.").font(LAType.label).foregroundColor(LAColor.ink2)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(r.headline).font(LAType.emphasis).foregroundColor(LAColor.ink)
                Text(ui.moonLine(r: r)).font(LAType.label).foregroundColor(LAColor.lunar)
                Text(r.phaseLine).font(LAType.label).foregroundColor(LAColor.ink2)
            }
            if let s = r.shift { Text(s).font(LAType.secondary).foregroundColor(LAColor.ink2).lineSpacing(3) }
            if let p = r.personal {
                ZGoldNote {
                    Text("Riêng bạn").font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                    Text(p).font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(3)
                }
            }
            ForEach([("Công việc", r.work), ("Tình cảm", r.love), ("Tiền bạc", r.money), ("Sức khỏe", r.health)], id: \.0) { k, v in
                VStack(alignment: .leading, spacing: 2) {
                    Text(k).font(LAType.labelStrong).foregroundColor(LAColor.ink2)
                    Text(v).font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(3)
                }
            }
            if let t = r.tryToday {
                ZGoldNote {
                    Text("Thử làm").font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                    Text(t).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).lineSpacing(3)
                }
            }
            if !r.sky.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text(tomorrow ? "Trời ngày mai" : "Trời hôm nay").font(LAType.labelStrong).foregroundColor(LAColor.ink2)
                    ZBullets(items: r.sky, dot: LAColor.gold)
                }
            }
            ZRule()
            Text(ui.dailyFoot(sun: sun, jd: jd, r: r)).font(LAType.label).foregroundColor(LAColor.ink3)
            ShareLink(item: ui.dailyShare(sun: sun, jd: jd, r: r)) {
                Text("Chia sẻ lời \(tomorrow ? "ngày mai" : "hôm nay")").font(LAType.bodyStrong).foregroundColor(LAColor.acc)
                    .frame(maxWidth: .infinity, minHeight: 48).background(Capsule().fill(LAColor.accContainer))
            }
            .buttonStyle(.plain)
        }
    }

    private var seg: some View {
        HStack(spacing: 0) {
            ForEach([(false, "Hôm nay"), (true, "Ngày mai")], id: \.0) { v, label in
                Button { tomorrow = v } label: {
                    Text(label).font(LAType.labelStrong).foregroundColor(tomorrow == v ? LAColor.acc : LAColor.ink2)
                        .padding(.horizontal, 14).frame(minHeight: 42)
                        .background(Capsule().fill(tomorrow == v ? LAColor.paper : .clear))
                        .overlay(Capsule().stroke(tomorrow == v ? LAColor.line : .clear, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tomorrow == v ? [.isSelected] : [])
            }
        }
        .padding(3).background(Capsule().fill(LAColor.paper2))
    }
}

// MARK: - Tháng này, năm nay

private struct ZMonthCard: View {
    let sun: Sign
    let today: Int32
    let now: Date
    private let ui = ZodiacUi.shared

    var body: some View {
        let marks = ui.monthMarks(sun: sun, today: today)
        let t = Int64(now.timeIntervalSince1970)
        ZCard(gap: 10) {
            Text(ui.monthTitle(sun: sun, today: today)).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(marks.enumerated()), id: \.offset) { i, mk in
                    let past = mk.end <= t
                    let current = mk.sun && t >= mk.at && t < mk.end
                    ZTimeline(label: mk.label, title: mk.title, text: mk.text, sunDot: mk.sun, last: i == marks.count - 1, current: current, past: past)
                }
            }
            Text(ui.monthFoot(sun: sun)).font(LAType.label).foregroundColor(LAColor.ink3)
        }
    }
}

private struct ZTimeline: View {
    let label: String, title: String, text: String
    let sunDot: Bool, last: Bool, current: Bool, past: Bool
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 4) {
                Circle().fill(past ? LAColor.line : (sunDot ? LAColor.acc : LAColor.gold)).frame(width: current ? 12 : 10, height: current ? 12 : 10).padding(.top, 5)
                if !last { Rectangle().fill(LAColor.line).frame(width: 2).frame(maxHeight: .infinity) }
            }
            .frame(width: 12)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(LAType.labelStrong).foregroundColor(past ? LAColor.ink3 : (sunDot ? LAColor.acc : LAColor.lunar))
                Text(title).font(LAType.secondaryStrong).foregroundColor(past ? LAColor.ink2 : LAColor.ink)
                if current { Text("Đang diễn ra").font(LAType.labelStrong).foregroundColor(LAColor.acc) }
                Text(text).font(LAType.secondary).foregroundColor(past ? LAColor.ink2 : LAColor.ink).lineSpacing(3)
            }
            .padding(.bottom, last ? 0 : 14)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct ZYearCard: View {
    let sun: Sign
    let today: Int32
    @State private var all = false
    @State private var open: Set<Int64> = []
    @State private var touched: Set<Int64> = []
    private let ui = ZodiacUi.shared

    var body: some View {
        let y = ui.year(sun: sun, todayJd: today)
        let ms = y.milestones
        ZCard(gap: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(y.title).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                if let s = y.sub { Text(s).font(LAType.label).foregroundColor(LAColor.ink2) }
            }
            if !y.coming.isEmpty {
                ZGoldNote {
                    Text("Sắp tới").font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                    ForEach(y.coming, id: \.self) { Text($0).font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(3) }
                }
            }
            if !ms.isEmpty {
                ZRule()
                VStack(alignment: .leading, spacing: 2) {
                    Text("Mốc đáng nhớ").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    Text("Trong 12 tháng tới, tính từ cung \(ui.name(s: sun))").font(LAType.label).foregroundColor(LAColor.ink2)
                }
                ForEach(Array(ms.prefix(all ? ms.count : 3).enumerated()), id: \.offset) { i, m in
                    ZGoldNote {
                        Text("\(m.dates) · \(m.`where`)").font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                        Text(m.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                        if y.milestoneNow[i].boolValue { Text("Đang diễn ra").font(LAType.labelStrong).foregroundColor(LAColor.acc) }
                        Text(m.text).font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(3)
                    }
                }
                if ms.count > 3 {
                    Button { all.toggle() } label: {
                        Text(all ? "Thu gọn" : "Xem thêm \(ms.count - 3) mốc").font(LAType.bodyStrong).foregroundColor(LAColor.acc).frame(minHeight: 48, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                }
                Text("Nhà 1 là chính cung \(ui.name(s: sun)), nhà 7 là cung đối diện. Đi lùi (nghịch hành) là lúc sao trông như đi ngược trên trời, hợp để chậm lại và rà soát, không có gì đáng lo.")
                    .font(LAType.label).foregroundColor(LAColor.ink3)
            }
            ZRule()
            planet("Sao Mộc · điều dễ mở rộng", y.jupiter)
            ZRule()
            planet("Sao Thổ · việc cần bền bỉ", y.saturn)
            Text(y.foot).font(LAType.label).foregroundColor(LAColor.ink3)
        }
        .id(sun.key)
    }

    private func isOpen(_ st: ZodiacUi.Stay) -> Bool { touched.contains(st.from) ? open.contains(st.from) : st.current }

    @ViewBuilder
    private func planet(_ head: String, _ stays: [ZodiacUi.Stay]) -> some View {
        Text(head).font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
        ForEach(Array(stays.enumerated()), id: \.offset) { _, st in
            let on = isOpen(st)
            VStack(alignment: .leading, spacing: 4) {
                Button {
                    touched.insert(st.from)
                    if on { open.remove(st.from) } else { open.insert(st.from) }
                } label: {
                    HStack(spacing: 10) {
                        ZMedal(sign: st.sign, size: 36).opacity(st.past ? 0.55 : 1)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(st.period) · ở \(ZodiacUi.shared.name(s: st.sign))").font(LAType.labelStrong).foregroundColor(st.current ? LAColor.acc : LAColor.ink3)
                            Text(st.title).font(LAType.secondaryStrong).foregroundColor(st.past ? LAColor.ink2 : LAColor.ink).multilineTextAlignment(.leading)
                            if st.current { Text("Đang diễn ra").font(LAType.labelStrong).foregroundColor(LAColor.acc) }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: on ? "chevron.up" : "chevron.down").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3)
                    }
                    .frame(minHeight: 48).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint(on ? "Thu gọn" : "Xem thêm")
                if on {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(st.text).font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(3)
                        Text("Nên làm").font(LAType.labelStrong).foregroundColor(LAColor.ink2).padding(.top, 8)
                        ZBullets(items: st.tips)
                    }
                    .padding(.leading, 46)
                }
            }
        }
    }
}

// MARK: - Tính cách

private struct ZTraits: View {
    let sign: Sign
    @State private var openKey: String?
    var body: some View {
        let t = ZodiacText.shared.sign(s: sign)
        let open = openKey == sign.key
        ZCard(gap: 10) {
            Button { openKey = open ? nil : sign.key } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Tính cách \(t.name)").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                        Text(t.title).font(LAType.label).foregroundColor(LAColor.lunar)
                    }
                    Spacer()
                    Image(systemName: open ? "chevron.up" : "chevron.down").font(.system(size: 15, weight: .semibold)).foregroundColor(LAColor.ink2)
                }
                .frame(minHeight: 48).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(open ? "Thu gọn" : "Xem thêm")
            Text(t.keywords.joined(separator: "  ·  ")).font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
            Text(t.summary).font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(3)
            if open {
                ZRule()
                Text("Điểm mạnh").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                ZBullets(items: t.strengths)
                Text("Nên rèn thêm").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                ZBullets(items: t.cautions)
                Text("Công việc").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                Text(t.work).font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(3)
                Text("Tình cảm").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                Text(t.love).font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(3)
                ZGoldNote { Text(t.advice).font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(3) }
                Text(ZodiacUi.shared.symbolLine(s: sign)).font(LAType.label).foregroundColor(LAColor.ink2)
            }
        }
    }
}

// MARK: - Vòng và lưới 12 cung

private struct ZodiacGrid: View {
    let people: [ZWho]
    let mine: Sign?
    let now: Date
    let onOpen: (Sign) -> Void
    @Environment(\.dynamicTypeSize) private var dts
    private let ui = ZodiacUi.shared

    var body: some View {
        let cols = dts >= .xxLarge ? 2 : 3
        ZodiacWheel(mine: mine, now: now, onOpen: onOpen)
        ZCard(gap: 10) {
            Text("Ngày của 12 cung").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text("Ngày Mặt Trời vào cung hay gặp nhất theo giờ Việt Nam (tính các năm 1960–2030); từng năm có thể sớm hay muộn một ngày. Ngày sinh sát ranh thì bấm Tìm cung theo ngày sinh ở dưới để biết chắc.")
                .font(LAType.label).foregroundColor(LAColor.ink2)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: cols), spacing: 8) {
                ForEach(ui.SIGNS, id: \.ordinal) { s in
                    let tags = (s == mine ? ["Của bạn"] : []) + people.filter { $0.sign == s && $0.owner != nil && $0.owner != "Bạn" }.compactMap { $0.owner }
                    let alt = ZodiacText.shared.sign(s: s).alt
                    Button { onOpen(s) } label: {
                        VStack(spacing: 3) {
                            ZMedal(sign: s, size: 44)
                            Text(ui.name(s: s)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).multilineTextAlignment(.center)
                            if !alt.isEmpty { Text("(\(alt))").font(LAType.label).foregroundColor(LAColor.ink2).multilineTextAlignment(.center) }
                            Text(ui.rangeLabel(s: s)).font(LAType.label).foregroundColor(LAColor.ink2).multilineTextAlignment(.center)
                            if !tags.isEmpty { Text(tags.joined(separator: ", ")).font(LAType.labelStrong).foregroundColor(s == mine ? LAColor.acc : LAColor.lunar).lineLimit(1) }
                        }
                        .padding(.vertical, 10).padding(.horizontal, 4).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(s == mine ? LAColor.acc : .clear, lineWidth: 2))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(ui.name(s: s)), \(ui.rangeLabel(s: s))")
                }
            }
        }
    }
}

/// Vòng hoàng đạo sơn mài: Bạch Dương ở đỉnh, theo chiều kim đồng hồ; chấm Mặt Trời đúng kinh độ lúc đang xem; cung của bạn tô sáng.
private struct ZodiacWheel: View {
    let mine: Sign?
    let now: Date
    let onOpen: (Sign) -> Void
    @Environment(\.colorScheme) private var scheme
    private let ui = ZodiacUi.shared

    var body: some View {
        let epoch = Int64(now.timeIntervalSince1970)
        let sunLon = CGFloat(ui.sunLongitude(epoch: epoch))
        let sunSign = ui.sunSign(epoch: epoch)
        VStack(spacing: 10) {
            ZEyebrow(text: "Vòng hoàng đạo")
            GeometryReader { g in
                let w = min(g.size.width, 320)
                ZStack {
                    Canvas { ctx, size in draw(&ctx, size, sunLon) }
                    VStack(spacing: 0) {
                        Text("Mặt Trời").font(LAType.label).foregroundColor(zCream2)
                        Text("đang ở").font(LAType.label).foregroundColor(zCream2)
                        Text(ui.name(s: sunSign)).font(LAType.emphasis).foregroundColor(HubCream)
                    }
                    .multilineTextAlignment(.center).frame(maxWidth: w * 0.42).accessibilityHidden(true)
                }
                .frame(width: w, height: w)
                .contentShape(Circle())
                .gesture(SpatialTapGesture().onEnded { v in
                    let dx = v.location.x - w / 2, dy = v.location.y - w / 2
                    let r = hypot(dx, dy) / (w / 2)
                    guard r >= 0.52, r <= 1 else { return }
                    let deg = (atan2(Double(dx), Double(-dy)) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
                    onOpen(ui.sign(i: Int32(Int((deg + 15) / 30) % 12)))
                })
                .frame(maxWidth: .infinity)
            }
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: 320)
            .accessibilityElement()
            .accessibilityLabel("Vòng 12 cung. Mặt Trời đang ở \(ui.name(s: sunSign))" + (mine.map { ". Cung của bạn: \(ui.name(s: $0))" } ?? ""))
            Text(mine != nil ? "Viền sáng là cung của bạn. Chạm một cung để đọc." : "Chạm một cung để đọc.")
                .font(LAType.label).foregroundColor(zCream2).multilineTextAlignment(.center)
        }
        .padding(.horizontal, 20).padding(.vertical, 22).frame(maxWidth: .infinity)
        .background(ZStack { LacquerBackground(fill: zChiem, corner: 24, clouds: false); ZStars() })
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: scheme == .dark ? .clear : Color(hex: 0x4A3414).opacity(0.10), radius: 2, y: 1)
    }

    private func draw(_ ctx: inout GraphicsContext, _ size: CGSize, _ sunLon: CGFloat) {
        let cx = size.width / 2, cy = size.height / 2, R = min(size.width, size.height) / 2
        func pt(_ r: CGFloat, _ deg: CGFloat) -> CGPoint {
            let a = deg * .pi / 180
            return CGPoint(x: cx + r * sin(a), y: cy - r * cos(a))
        }
        func circle(_ r: CGFloat) -> Path { Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r)) }
        ctx.fill(circle(R * 0.99), with: .color(Color.black.opacity(0.12)))
        if let m = mine {
            var p = Path()
            let start = Double(m.ordinal) * 30 - 15 - 90
            p.addArc(center: CGPoint(x: cx, y: cy), radius: R * 0.98, startAngle: .degrees(start), endAngle: .degrees(start + 30), clockwise: false)
            p.addArc(center: CGPoint(x: cx, y: cy), radius: R * 0.56, startAngle: .degrees(start + 30), endAngle: .degrees(start), clockwise: true)
            p.closeSubpath()
            ctx.fill(p, with: .color(HubGold.opacity(0.22)))
        }
        ctx.stroke(circle(R * 0.98), with: .color(HubGold), lineWidth: 1.6)
        ctx.stroke(circle(R * 0.56), with: .color(HubGold.opacity(0.55)), lineWidth: 1)
        ctx.stroke(circle(R * 0.50), with: .color(HubGold.opacity(0.35)), lineWidth: 0.8)
        for i in 0..<12 {
            var l = Path(); l.move(to: pt(R * 0.56, CGFloat(i) * 30 + 15)); l.addLine(to: pt(R * 0.98, CGFloat(i) * 30 + 15))
            ctx.stroke(l, with: .color(HubGold.opacity(0.40)), lineWidth: 1)
        }
        for i in 0..<36 {
            var l = Path(); l.move(to: pt(R * 0.50, CGFloat(i) * 10)); l.addLine(to: pt(R * 0.50 - 4, CGFloat(i) * 10))
            ctx.stroke(l, with: .color(HubGold.opacity(0.5)), lineWidth: 0.8)
        }
        let g = R * 0.20
        for i in 0..<12 {
            ZGlyphs.draw(&ctx, i, at: pt(R * 0.77, CGFloat(i) * 30), size: g, color: mine.map { Int($0.ordinal) == i } == true ? HubGold : HubCream)
        }
        let sp = pt(R * 0.50, sunLon)
        for k in 0..<8 {
            let a = CGFloat(k) * 45 * .pi / 180
            let ux = sin(a), uy = -cos(a)
            var l = Path(); l.move(to: CGPoint(x: sp.x + 7 * ux, y: sp.y + 7 * uy)); l.addLine(to: CGPoint(x: sp.x + 10 * ux, y: sp.y + 10 * uy))
            ctx.stroke(l, with: .color(HubGold), lineWidth: 1.4)
        }
        ctx.fill(Path(ellipseIn: CGRect(x: sp.x - 6, y: sp.y - 6, width: 12, height: 12)), with: .color(zChiem))
        ctx.fill(Path(ellipseIn: CGRect(x: sp.x - 5, y: sp.y - 5, width: 10, height: 10)), with: .color(HubGold))
    }
}

// MARK: - Hợp cung

private struct ZCompatView: View {
    let people: [ZWho]
    let start: ZWho?
    let with: String?
    let noDate: [String]
    @State private var aId: String?
    @State private var bId: String?
    @State private var editing: String?
    @Environment(\.dynamicTypeSize) private var dts
    private let ui = ZodiacUi.shared
    private let tx = ZodiacText.shared

    init(people: [ZWho], start: ZWho?, with: String?, noDate: [String]) {
        self.people = people; self.start = start; self.with = with; self.noDate = noDate
        let all = Self.all(people)
        let a = start?.id
        _aId = State(initialValue: a)
        _bId = State(initialValue: with.flatMap { w in all.contains { $0.id == w } ? w : nil } ?? people.first { $0.id != a }?.id)
    }

    static func all(_ people: [ZWho]) -> [ZWho] {
        people + ZodiacUi.shared.SIGNS.map { s in ZWho(id: "sign:\(s.key)", chip: ZodiacUi.shared.name(s: s), owner: nil, sign: s, y: 0, m: 0, d: 0, hour: -1, relation: nil) }
            .filter { w in !people.contains { $0.id == w.id } }
    }

    private func name(_ w: ZWho) -> String { w.owner ?? ui.name(s: w.sign) }

    var body: some View {
        let all = Self.all(people)
        let a = all.first { $0.id == aId }
        let b = all.first { $0.id == bId }
        let large = dts >= .xxLarge
        let medal: CGFloat = large ? 68 : 56
        ZCard(gap: 10) {
            Text("So sánh hai cung").font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text("Mỗi bên chọn người thân hoặc một cung bất kỳ.").font(LAType.label).foregroundColor(LAColor.ink2)
            ZStack(alignment: .top) {
                Rectangle().fill(LAColor.gold.opacity(0.7)).frame(height: 1.5).padding(.horizontal, 60).padding(.top, medal / 2)
                HStack(alignment: .top, spacing: 0) {
                    slot("a", a, medal)
                    slot("b", b, medal)
                }
                if !large, let a, let b {
                    Text(ui.compatLabel(a: a.sign, b: b.sign)).font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(LAColor.gold.opacity(0.7), lineWidth: 1))
                        .frame(height: medal)
                }
            }
            .padding(.top, 4)
        }
        .sheet(item: Binding(get: { editing.map { ZSlot(id: $0) } }, set: { editing = $0?.id })) { s in
            ZPickSheet(title: s.id == "a" ? "Bên trái: chọn người hoặc cung" : "Bên phải: chọn người hoặc cung",
                       people: people.filter { $0.owner != nil && $0.id != (s.id == "a" ? bId : aId) },
                       current: (s.id == "a" ? aId : bId) ?? "") { id in
                if s.id == "a" { aId = id } else { bId = id }
                editing = nil
            }
        }
        if let a, let b {
            result(a, b, large)
        } else {
            ZCard(gap: 10) {
                Text("Chọn \(a == nil && b == nil ? "hai bên" : "bên còn trống") để xem hai cung hợp nhau thế nào").font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(3)
                ZTonal(text: a == nil ? "Chọn bên trái" : "Chọn bên phải") { editing = a == nil ? "a" : "b" }
            }
        }
        if !noDate.isEmpty {
            Text("\(noDate.joined(separator: ", ")) chưa có ngày sinh đầy đủ nên chưa có trong danh sách. Thêm ngày sinh trong mục Gia đình để so.")
                .font(LAType.label).foregroundColor(LAColor.ink2)
        }
        Text("Hợp cung chỉ xét cung Mặt Trời, để tham khảo cho vui và hiểu nhau hơn; tình cảm là do hai người vun đắp.")
            .font(LAType.label).foregroundColor(LAColor.ink3).multilineTextAlignment(.center).frame(maxWidth: .infinity)
    }

    private struct ZSlot: Identifiable { let id: String }

    private func slot(_ key: String, _ w: ZWho?, _ medal: CGFloat) -> some View {
        Button { editing = key } label: {
            VStack(spacing: 3) {
                if let w {
                    ZMedal(sign: w.sign, size: medal)
                    Text(name(w)).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).multilineTextAlignment(.center).padding(.top, 4)
                    Text(w.owner != nil ? "\(ui.name(s: w.sign)) · \(ui.element(s: w.sign))" : "Nguyên tố \(ui.element(s: w.sign))")
                        .font(LAType.label).foregroundColor(LAColor.ink2).lineLimit(1)
                    Text(ui.rangeLabel(s: w.sign)).font(LAType.label).foregroundColor(LAColor.ink3).lineLimit(1)
                } else {
                    Text("?").font(LAType.title).foregroundColor(LAColor.ink3)
                        .frame(width: medal, height: medal).background(Circle().fill(LAColor.paper2)).overlay(Circle().stroke(LAColor.line, lineWidth: 1.5))
                    Text("Chưa chọn").font(LAType.secondaryStrong).foregroundColor(LAColor.ink2).padding(.top, 4)
                    Text("Người thân").font(LAType.label).foregroundColor(LAColor.ink3).lineLimit(1)
                    Text("hoặc một cung").font(LAType.label).foregroundColor(LAColor.ink3).lineLimit(1)
                }
                HStack(spacing: 4) {
                    Text(w == nil ? "Chọn" : "Đổi").font(LAType.labelStrong).foregroundColor(LAColor.acc)
                    Image(systemName: "chevron.down").font(.system(size: 12, weight: .semibold)).foregroundColor(LAColor.acc)
                }
                .padding(.horizontal, 14).frame(minHeight: 40).overlay(Capsule().stroke(LAColor.accLine, lineWidth: 1.5)).padding(.top, 6)
            }
            .frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func result(_ a: ZWho, _ b: ZWho, _ large: Bool) -> some View {
        let elders: Set<String> = ["bo", "me", "ong", "ba"]
        let kids: Set<String> = ["ct", "cg"]
        func tip(_ w: ZWho, _ partner: ZWho) -> String {
            let elder = (w.id == "me" && kids.contains(partner.relation ?? "")) || (elders.contains(w.relation ?? "") && partner.id == "me")
            let label = w.owner != nil ? "\(name(w)) (\(ui.name(s: w.sign)))" : ui.name(s: w.sign)
            return ui.tip(s: w.sign, label: label, elder: elder)
        }
        let tips = (a.sign == b.sign && a.id == b.id) ? [tip(a, b)] : [tip(a, b), tip(b, a)]
        return ZCard(gap: 10) {
            if large {
                Text(ui.meet(a: a.sign, b: b.sign)).font(LAType.labelStrong).foregroundColor(LAColor.lunar)
                Text(ui.compatLabel(a: a.sign, b: b.sign)).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            } else {
                Text(ui.meet(a: a.sign, b: b.sign)).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            }
            Text(tx.aspect(a: a.sign, b: b.sign)).font(LAType.labelStrong).foregroundColor(LAColor.lunar)
            Text(tx.pairText(a: a.sign, b: b.sign)).font(LAType.secondary).foregroundColor(LAColor.ink).lineSpacing(3)
            if ui.showElements(a: a.sign, b: b.sign) {
                Text(tx.elements(a: a.sign, b: b.sign)).font(LAType.secondary).foregroundColor(LAColor.ink2).lineSpacing(3)
            }
            ZRule()
            Text("Để hai người hợp nhau hơn").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
            ZBullets(items: tips)
            Text("Gợi ý làm cùng nhau").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
            ZBullets(items: tx.activities(a: a.sign, b: b.sign))
        }
    }
}

private struct ZPickSheet: View {
    let title: String
    let people: [ZWho]
    let current: String
    let onPick: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if !people.isEmpty {
                        Text("Người thân").font(LAType.labelStrong).foregroundColor(LAColor.ink2)
                        ForEach(people) { w in
                            Button { onPick(w.id) } label: {
                                HStack(spacing: 12) {
                                    ZMedal(sign: w.sign, size: 40)
                                    Text(w.owner == "Bạn" ? "Bạn" : w.chip).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading)
                                    Text(ZodiacUi.shared.name(s: w.sign)).font(LAType.label).foregroundColor(LAColor.ink2)
                                }
                                .padding(.horizontal, 8).frame(minHeight: 56)
                                .background(RoundedRectangle(cornerRadius: 12).fill(w.id == current ? LAColor.accContainer : .clear))
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Text("12 cung").font(LAType.labelStrong).foregroundColor(LAColor.ink2)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: dts >= .xxLarge ? 3 : 4), spacing: 6) {
                        ForEach(ZodiacUi.shared.SIGNS, id: \.ordinal) { s in
                            let id = "sign:\(s.key)"
                            Button { onPick(id) } label: {
                                VStack(spacing: 4) {
                                    ZMedal(sign: s, size: 44)
                                    Text(ZodiacUi.shared.name(s: s)).font(LAType.label).foregroundColor(LAColor.ink).multilineTextAlignment(.center)
                                }
                                .padding(.vertical, 8).frame(maxWidth: .infinity)
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(id == current ? LAColor.acc : .clear, lineWidth: 2))
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(16)
            }
            .background(LAColor.paper.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Đóng") { dismiss() } } }
        }
        .presentationDetents([.large])
    }
}

/// Chọn ngày sinh dương lịch (DatePickerSheet Android): hiện kèm âm lịch và cung của ngày đó.
struct ZBirthSheet: View {
    let start: Int32
    var showSign = true
    var action = "Chọn ngày sinh này"
    let onPick: (Int32) -> Void
    @State private var date = Date()
    @Environment(\.dismiss) private var dismiss

    private var jd: Int32 {
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return LunarCalendar.shared.jdFromDate(day: Int32(c.day!), month: Int32(c.month!), year: Int32(c.year!))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    DatePicker("Ngày sinh", selection: $date, in: Self.range, displayedComponents: .date)
                        .datePickerStyle(.wheel).labelsHidden().frame(maxWidth: .infinity)
                        .environment(\.locale, Locale(identifier: "vi_VN"))
                    Text("Âm lịch: \(HubText.shared.lunarLine(jd: jd))").font(LAType.secondary).foregroundColor(LAColor.lunar)
                    if showSign {
                        Text("Cung \(ZodiacUi.shared.name(s: ZodiacUi.shared.signForJd(jd: jd)))").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    }
                    Button { onPick(jd) } label: {
                        Text(action).font(LAType.bodyStrong).foregroundColor(.white)
                            .frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(LAColor.accFill))
                    }
                    .buttonStyle(.plain)
                    Text("Ngày sinh chỉ lưu trên máy.").font(LAType.label).foregroundColor(LAColor.ink3)
                }
                .padding(16)
            }
            .background(LAColor.bg.ignoresSafeArea())
            .navigationTitle("Ngày sinh")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Đóng") { dismiss() } } }
        }
        .onAppear {
            let s = LunarCalendar.shared.jdToDate(jd: start)
            if let d = Calendar(identifier: .gregorian).date(from: DateComponents(year: Int(s.year), month: Int(s.month), day: Int(s.day), hour: 12)) { date = d }
        }
    }

    private static let range: ClosedRange<Date> = {
        let c = Calendar(identifier: .gregorian)
        return c.date(from: DateComponents(year: 1900, month: 1, day: 1))!...c.date(from: DateComponents(year: 2100, month: 12, day: 31))!
    }()
}
