import SwiftUI
import LichAmCore

// Bản đồ sao (chiêm tinh phương Tây, Android ui/natal): bìa sơn mài có ba ấn bộ ba và vòng sao · Nét chính · Sáu chủ đề ·
// Năm tới · Cân bằng · Đông Tây cùng nhìn · Cho người muốn xem kỹ (giờ sinh chắc đến đâu, bảng thiên văn) · Thuật ngữ.
// Toàn bộ tính và lời ở trên máy (core natal, natal/read). Plus (SPEC-033): miễn phí bìa, vòng sao, Nét chính, chủ đề đầu, thuật ngữ.

private let nGold = Color(hex: 0xE8BE5A)
private let nCream = Color(hex: 0xFFF3D6)
private let nHarm = Color(hex: 0x8FD3A6)
private let nTense = Color(hex: 0xF0937A)
private let nWarm = LAColor.dyn(0xFBF0D5, 0x332C1E)

// MARK: - Lưu trên máy

struct NatalRec: Codable, Identifiable, Equatable {
    var id: String
    var name: String
    var rel: String
    /// -1 chưa chọn, 0 nữ, 1 nam.
    var male: Int
    var y: Int
    var m: Int
    var d: Int
    /// 0 giờ phút, 1 canh giờ, 2 không nhớ.
    var mode: Int
    var h: Int = 12
    var min: Int = 0
    var chi: Int = 6
    var place: String = "hanoi"
    var off: Double? = nil
    var pg: Bool = false

    var kt: NatalRecord {
        NatalUi.shared.record(id: id, name: name, relation: rel, male: Int32(male), year: Int32(y), month: Int32(m), day: Int32(d), mode: Int32(mode),
                              hour: Int32(h), minute: Int32(min), chi: Int32(chi), placeId: place, offset: off ?? .nan, placeGuessed: pg)
    }
    var display: String { name.trimmingCharacters(in: .whitespaces).isEmpty ? rel : name }
    var item: String { "natal.\(kt.premiumKey)" }

    static func blank(_ rel: String = "Người nhà") -> NatalRec {
        NatalRec(id: "n\(Int64(Date().timeIntervalSince1970 * 1000))", name: "", rel: rel, male: -1, y: 1990, m: 1, d: 1, mode: 0)
    }
}

final class NatalStoreS: ObservableObject {
    static let shared = NatalStoreS()
    private let d = UserDefaults.standard
    @Published var records: [NatalRec] { didSet { if let data = try? JSONEncoder().encode(records) { d.set(data, forKey: "natal.records") } } }
    @Published var selected: String? { didSet { d.set(selected, forKey: "natal.selected") } }

    private init() {
        let d = UserDefaults.standard
        // CI: qa_natal seed có ba bản đồ mẫu (giờ phút ở Hà Nội; canh giờ ở Sài Gòn năm dùng UTC+8; không nhớ giờ); empty là chưa có.
        switch d.string(forKey: "qa_natal") {
        case "seed":
            let r = [NatalRec(id: "me", name: "Nguyễn Văn An", rel: "Tôi", male: 1, y: 1990, m: 4, d: 15, mode: 0, h: 8, min: 30, place: "hanoi"),
                     NatalRec(id: "lan", name: "Trần Thị Lan", rel: "Người yêu", male: 0, y: 1962, m: 9, d: 2, mode: 1, chi: 5, place: "hcm"),
                     NatalRec(id: "minh", name: "Minh", rel: "Người nhà", male: 1, y: 2001, m: 11, d: 20, mode: 2, place: "danang")]
            d.set(try? JSONEncoder().encode(r), forKey: "natal.records")
            d.set(d.string(forKey: "qa_natal_sel") ?? "me", forKey: "natal.selected")
        case "empty":
            d.removeObject(forKey: "natal.records"); d.removeObject(forKey: "natal.selected")
        default: break
        }
        records = d.data(forKey: "natal.records").flatMap { try? JSONDecoder().decode([NatalRec].self, from: $0) } ?? []
        selected = d.string(forKey: "natal.selected")
    }

    func save(_ r: NatalRec) {
        if let i = records.firstIndex(where: { $0.id == r.id }) { records[i] = r } else { records.append(r) }
        selected = r.id
    }
    func delete(_ id: String) {
        records.removeAll { $0.id == id }
        selected = records.first?.id
    }
    func feedback(_ id: String, _ theme: String) -> Bool? { d.string(forKey: "natal.fb.\(id).\(theme)").map { $0 == "1" } }
    func setFeedback(_ id: String, _ theme: String, _ v: Bool) { d.set(v ? "1" : "0", forKey: "natal.fb.\(id).\(theme)"); objectWillChange.send() }

    /// Gợi ý người đầu tiên: lá số "Bản thân" (có giờ thì lấy giờ phút), không thì năm sinh trong hồ sơ. Nơi sinh tạm theo miền.
    func suggestion() -> NatalRec? {
        if let l = LSStore.shared.list.first(where: { $0.rel == "self" }) {
            return NatalRec(id: "me", name: l.name.isEmpty ? "Tôi" : l.name, rel: "Tôi", male: l.male ? 1 : 0, y: l.y, m: l.m, d: l.d,
                            mode: l.hour >= 0 ? 0 : 2, h: l.hour >= 0 ? l.hour : 12, min: l.minute, place: l.place == "vn_s" ? "hcm" : "hanoi", pg: true)
        }
        return nil
    }
}

/// Đọc kho lời natal/*.json một lần ở luồng nền.
final class NatalLoader: ObservableObject {
    static let shared = NatalLoader()
    @Published private(set) var ready = NatalUi.shared.loaded
    @Published private(set) var failed = false
    private var loading = false
    func load() {
        guard !ready, !loading else { return }
        loading = true
        DispatchQueue.global(qos: .userInitiated).async {
            var files: [String: String] = [:]
            for n in ["natal_core", "natal_signs", "natal_houses", "natal_aspects", "natal_misc", "natal_deep", "natal_year", "natal_synastry", "natal_pair_deep"] {
                if let u = Bundle.main.url(forResource: n, withExtension: "json", subdirectory: "natal"), let s = try? String(contentsOf: u, encoding: .utf8) { files[n + ".json"] = s }
            }
            let ok = files["natal_core.json"] != nil && files["natal_deep.json"] != nil && files["natal_year.json"] != nil
            if ok { NatalUi.shared.load(f: files) }
            DispatchQueue.main.async { self.ready = ok; self.failed = !ok; self.loading = false }
        }
    }
}

// MARK: - Ký hiệu thiên thể

/// Ký hiệu thiên thể vẽ bằng nét (không dùng ký tự ☉☽♀♂: nhiều máy hiện thành emoji màu). Hộp đơn vị [-1, 1], [s] nửa cạnh.
func natalGlyph(_ ctx: inout GraphicsContext, _ id: String, _ c: CGPoint, _ s: CGFloat, _ color: Color, _ w: CGFloat) {
    func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: c.x + x * s, y: c.y + y * s) }
    var path = Path()
    func line(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) { path.move(to: p(x1, y1)); path.addLine(to: p(x2, y2)) }
    func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) { path.addEllipse(in: CGRect(x: c.x + (x - r) * s, y: c.y + (y - r) * s, width: 2 * r * s, height: 2 * r * s)) }
    /// Cung tròn theo chiều kim đồng hồ trên màn (như drawArc của Compose): từ [start] quét [sweep] độ.
    func arc(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ start: Double, _ sweep: Double, move: Bool = true) {
        let cc = p(x, y)
        if move { path.move(to: CGPoint(x: cc.x + r * s * CGFloat(cos(start * .pi / 180)), y: cc.y + r * s * CGFloat(sin(start * .pi / 180)))) }
        path.addArc(center: cc, radius: r * s, startAngle: .degrees(start), endAngle: .degrees(start + sweep), clockwise: sweep < 0)
    }
    switch id {
    case "sun":
        circle(0, 0, 0.78)
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - 0.16 * s, y: c.y - 0.16 * s, width: 0.32 * s, height: 0.32 * s)), with: .color(color))
    case "moon":
        arc(0, 0, 0.82, 70, 220); arc(0.26, 0, 0.68, 250, -140, move: false)
    case "mercury":
        circle(0, -0.05, 0.38); line(0, 0.33, 0, 0.95); line(-0.28, 0.66, 0.28, 0.66); arc(0, -0.78, 0.32, 20, 140)
    case "venus":
        circle(0, -0.32, 0.5); line(0, 0.18, 0, 0.95); line(-0.32, 0.58, 0.32, 0.58)
    case "mars":
        circle(-0.22, 0.22, 0.5); line(0.13, -0.13, 0.75, -0.75); line(0.75, -0.75, 0.3, -0.75); line(0.75, -0.75, 0.75, -0.3)
    case "jupiter":
        line(-0.75, 0.35, 0.7, 0.35); line(0.38, -0.85, 0.38, 0.9)
        path.move(to: p(-0.75, 0.35)); path.addCurve(to: p(-0.6, -0.72), control1: p(-0.05, -0.05), control2: p(0, -0.95))
    case "saturn":
        line(-0.32, -0.9, -0.32, 0.55); line(-0.62, -0.55, 0, -0.55)
        path.move(to: p(-0.32, -0.05)); path.addCurve(to: p(0.32, 0.3), control1: p(0.05, -0.45), control2: p(0.65, -0.25))
        path.addQuadCurve(to: p(0.42, 0.88), control: p(0.12, 0.62))
    case "uranus":
        line(-0.55, -0.82, -0.55, 0.1); line(0.55, -0.82, 0.55, 0.1); line(-0.55, -0.36, 0.55, -0.36); line(0, -0.82, 0, 0.42); circle(0, 0.66, 0.22)
    case "neptune":
        arc(0, -0.42, 0.56, 0, 180); line(0, -0.9, 0, 0.92); line(-0.34, 0.56, 0.34, 0.56); line(-0.56, -0.42, -0.56, -0.82); line(0.56, -0.42, 0.56, -0.82)
    case "pluto":
        circle(0, -0.52, 0.24); arc(0, -0.42, 0.5, 0, 180); line(0, 0.08, 0, 0.95); line(-0.32, 0.6, 0.32, 0.6)
    case "node":
        arc(0, -0.1, 0.6, 180, 180); circle(-0.6, 0.35, 0.22); circle(0.6, 0.35, 0.22)
        line(-0.6, -0.1, -0.6, 0.13); line(0.6, -0.1, 0.6, 0.13)
    default: break
    }
    ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
}

struct NatalIcon: View {
    let id: String
    var color: Color = LAColor.acc
    var size: CGFloat = 16
    var body: some View {
        Canvas { ctx, sz in natalGlyph(&ctx, id, CGPoint(x: sz.width / 2, y: sz.height / 2), sz.width / 2 * 0.9, color, sz.width * 0.085) }
            .frame(width: size, height: size).accessibilityHidden(true)
    }
}

// MARK: - Vòng sao

/// Vành 12 cung, 12 nhà (Cung Mọc bên trái), thiên thể dàn cho khỏi chồng, đường góc chiếu (xanh hài hòa, cam giằng co, nét đứt).
/// Chạm một thiên thể, Cung Mọc hay Thiên Đỉnh để mở lời giải. Không rõ giờ: không vẽ nhà, Bạch Dương bên trái.
private struct NatalWheel: View {
    let r: NatalReading
    let onTap: (String) -> Void
    private var chart: Natal.Chart { r.chart }

    var body: some View {
        let spread = NatalUi.shared.spread(r: r).map { $0.doubleValue }
        let lines = NatalUi.shared.wheelLines(r: r).map { $0.map { $0.doubleValue } }
        let band = NatalUi.shared.ascBand(r: r)?.map { $0.doubleValue }
        let ref = r.hasHouses ? chart.asc : 0
        let bodies = chart.bodies
        GeometryReader { geo in
            let side = geo.size.width
            Canvas { ctx, size in
                let half = min(size.width, size.height) / 2, cx = size.width / 2, cy = size.height / 2
                let r0 = half * 0.86, r1 = half * 0.71, r2 = half * 0.585, r3 = half * 0.37
                let dim = nGold.opacity(0.38)
                func at(_ l: Double, _ rr: CGFloat) -> CGPoint {
                    let a = (180 + (l - ref)) * .pi / 180
                    return CGPoint(x: cx + rr * CGFloat(cos(a)), y: cy - rr * CGFloat(sin(a)))
                }
                func circ(_ rr: CGFloat) -> Path { Path(ellipseIn: CGRect(x: cx - rr, y: cy - rr, width: 2 * rr, height: 2 * rr)) }
                func seg(_ a: CGPoint, _ b: CGPoint) -> Path { var p = Path(); p.move(to: a); p.addLine(to: b); return p }
                ctx.stroke(circ(r0), with: .color(nGold), lineWidth: 1.2)
                ctx.fill(circ(r1), with: .color(Color.white.opacity(0.035)))
                ctx.stroke(circ(r1), with: .color(nGold), lineWidth: 0.8)
                ctx.stroke(circ(r2), with: .color(dim), lineWidth: 0.8)
                ctx.stroke(circ(r3), with: .color(dim), lineWidth: 0.8)
                for l in stride(from: 0, to: 360, by: 5) {
                    let len = l % 30 == 0 ? r0 - r1 : (l % 10 == 0 ? half * 0.03 : half * 0.018)
                    ctx.stroke(seg(at(Double(l), r1), at(Double(l), r1 + len)), with: .color(l % 30 == 0 ? nGold : dim), lineWidth: l % 30 == 0 ? 1 : 0.7)
                }
                let gs = (r0 - r1) * 0.62
                for s in 0..<12 { ZGlyphs.draw(&ctx, s, at: at(Double(s) * 30 + 15, (r0 + r1) / 2), size: gs, color: nGold) }
                if r.hasHouses {
                    let cusps = chart.cusps.map { $0.doubleValue }
                    for (k, cu) in cusps.enumerated() {
                        let axis = k % 3 == 0
                        ctx.stroke(seg(at(cu, axis ? r3 - half * 0.05 : r3), at(cu, r1)), with: .color(axis ? nCream : dim), lineWidth: axis ? 1.3 : 0.8)
                        let next = cusps[(k + 1) % 12], mid = cu + NatalUi.shared.rev(x: next - cu) / 2
                        ctx.draw(Text("\(k + 1)").font(.custom("BeVietnamPro-Regular", size: LAType.textScale * (11))).foregroundColor(nCream.opacity(band != nil ? 0.4 : 0.72)), at: at(mid, r3 + half * 0.06))
                    }
                    if let b = band {
                        var p = Path()
                        let sweep = NatalUi.shared.rev(x: b[1] - b[0])
                        for i in 0...24 { let q = at(b[0] + sweep * Double(i) / 24, r0); if i == 0 { p.move(to: q) } else { p.addLine(to: q) } }
                        ctx.stroke(p, with: .color(nCream.opacity(0.55)), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    }
                    for (l, s) in [(chart.asc, band != nil ? "Mọc?" : "Mọc"), (chart.mc, "Đỉnh")] {
                        let ang = (180 + (l - ref)) * .pi / 180
                        let tw: CGFloat = s.count > 3 ? 34 : 28, th: CGFloat = 16
                        let ext = abs(CGFloat(cos(ang))) * tw / 2 + abs(CGFloat(sin(ang))) * th / 2
                        let q = at(l, r0)
                        ctx.fill(Path(ellipseIn: CGRect(x: q.x - 2.2, y: q.y - 2.2, width: 4.4, height: 4.4)), with: .color(nCream))
                        ctx.draw(Text(s).font(LAType.labelStrong).foregroundColor(nCream), at: at(l, r0 + 4 + ext))
                    }
                }
                for ln in lines {
                    var c2 = ctx
                    c2.opacity = ln[3]
                    c2.stroke(seg(at(ln[0], r3), at(ln[1], r3)), with: .color(ln[2] > 0.5 ? nHarm : nTense),
                              style: StrokeStyle(lineWidth: 1.1, dash: ln[2] > 0.5 ? [] : [6, 4]))
                }
                let pr = (r2 + r3) / 2 + half * 0.045
                for (i, p) in bodies.enumerated() {
                    let shown = spread[i]
                    ctx.stroke(seg(at(p.lon, r1), at(p.lon, r1 - half * 0.035)), with: .color(nCream), lineWidth: 1.2)
                    ctx.stroke(seg(at(p.lon, r1 - half * 0.035), at(shown, p.retro ? r2 + half * 0.08 : r2 - half * 0.01)), with: .color(dim), lineWidth: 0.6)
                    natalGlyph(&ctx, p.body.id, at(shown, pr), half * 0.05, nCream, 1.5)
                    if p.retro { ctx.draw(Text("℞").font(.system(size: 10, weight: .bold)).foregroundColor(nGold), at: at(shown, r2 + half * 0.035)) }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture(coordinateSpace: .local) { pos in
                let half = side / 2
                func at(_ l: Double, _ rr: CGFloat) -> CGPoint {
                    let a = (180 + (l - ref)) * .pi / 180
                    return CGPoint(x: half + rr * CGFloat(cos(a)), y: half - rr * CGFloat(sin(a)))
                }
                func dist(_ a: CGPoint) -> CGFloat { hypot(a.x - pos.x, a.y - pos.y) }
                let rp = half * (0.585 + 0.37) / 2 + half * 0.045
                let hits = bodies.enumerated().map { (i, p) in (p.body.id, at(spread[i], rp)) }
                if let near = hits.min(by: { dist($0.1) < dist($1.1) }), dist(near.1) < max(half * 0.11, 24) { onTap("b:\(near.0)"); return }
                if r.hasHouses {
                    if dist(at(chart.asc, half * 0.94)) < half * 0.12 { onTap("asc") } else if dist(at(chart.mc, half * 0.94)) < half * 0.12 { onTap("mc") }
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel(NatalUi.shared.wheelDesc(r: r))
    }
}

// MARK: - Mảnh chung

private struct NSection: View {
    let title: String
    var hint: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(LAType.emphasis).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            if let hint { Text(hint).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true) }
        }
        .padding(.horizontal, 4).padding(.top, 8).frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct NLevel: View {
    let l: Natal.Level
    var body: some View {
        let n = Int(NatalUi.shared.levelDots(l: l))
        let col: Color = l == .clear ? LAColor.acc : (l == .medium ? LAColor.ink2 : LAColor.ink3)
        HStack(spacing: 3) {
            ForEach(0..<3, id: \.self) { i in
                Circle().fill(i < n ? col : .clear).overlay(Circle().stroke(col.opacity(i < n ? 0 : 0.6), lineWidth: 1)).frame(width: 7, height: 7)
            }
            Text(NatalUi.shared.levelName(l: l)).font(LAType.labelStrong).foregroundColor(col).padding(.leading, 3)
        }
        .accessibilityElement().accessibilityLabel("độ rõ: \(NatalUi.shared.levelName(l: l))")
    }
}

private struct NNote: View {
    let text: String
    var body: some View {
        Text(text).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12).padding(.vertical, 10).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(LAColor.paper2))
    }
}

private struct NCallout: View {
    let label: String
    let text: String
    var body: some View {
        (Text(label + ": ").bold().foregroundColor(LAColor.ink) + Text(text))
            .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(nWarm))
    }
}

private struct NChip: View {
    let text: String
    let on: Bool
    var small = false
    var locked = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if locked { Image(systemName: "lock.fill").font(.system(size: 12)).foregroundColor(LAColor.ink3) }
                Text(text).font(small ? LAType.label : LAType.secondaryStrong).foregroundColor(on ? .white : (locked ? LAColor.ink3 : LAColor.ink2)).lineLimit(1)
            }
            .padding(.horizontal, small ? 12 : 16).frame(minHeight: 44)
            .background(Capsule().fill(on ? LAColor.accFill : .clear))
            .overlay(Capsule().stroke(on ? .clear : LAColor.line, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? [.isSelected] : [])
        .accessibilityValue(locked ? "Cần Lịch Âm Plus" : "")
    }
}

/// Chip "vì sao": ký hiệu, nhãn, độ rõ; chạm mở lời giải.
private struct NWhyChips: View {
    let why: [Why]
    var showLevel: (Why) -> Bool = { _ in true }
    var cusp = false
    let onWhy: (String) -> Void
    var body: some View {
        FlowLayout(hSpacing: 6, vSpacing: 6, center: false) {
            ForEach(Array(why.enumerated()), id: \.offset) { _, w in
                Button { onWhy(NatalUi.shared.targetKey(t: w.target)) } label: {
                    HStack(spacing: 8) {
                        if let ic = NatalUi.shared.whyIcon(w: w) { NatalIcon(id: ic, size: 14) }
                        Text(w.label).font(LAType.label).foregroundColor(LAColor.ink).multilineTextAlignment(.leading)
                        if showLevel(w) {
                            if cusp && NatalUi.shared.whyIsAsc(w: w) { Text("chưa chắc vì sát ranh").font(LAType.labelStrong).foregroundColor(LAColor.ink3) }
                            else { NLevel(l: w.level) }
                        }
                    }
                    .padding(.horizontal, 10).padding(.vertical, 4).frame(minHeight: 40)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(LAColor.line, lineWidth: 1))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct NLink: View {
    let text: String
    let action: () -> Void
    var body: some View {
        Button(action: action) { Text(text).font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(minHeight: 44).contentShape(Rectangle()) }.buttonStyle(.plain)
    }
}

private struct NTonal: View {
    let text: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text).font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(maxWidth: .infinity, minHeight: 48)
                .background(Capsule().fill(LAColor.accContainer))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Trang

private final class NatalReadyBox: ObservableObject {
    @Published var ready: NatalUi.Ready?
    @Published var key: NatalRec?
    private var job = 0
    func prepare(_ rec: NatalRec) {
        if key == rec, ready != nil { return }
        key = rec
        job += 1
        let my = job
        let kt = rec.kt
        let jd = AppZone.todayJd()
        let vy = LunarCalendar.shared.jdToDate(jd: jd).year
        DispatchQueue.global(qos: .userInitiated).async {
            let r = NatalUi.shared.prepare(rec: kt, viewYear: vy, todayJd: jd)
            DispatchQueue.main.async { if my == self.job { self.ready = r } }
        }
    }
}

struct NatalView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var loader = NatalLoader.shared
    @ObservedObject private var store = NatalStoreS.shared
    @ObservedObject private var pm = Premium.shared
    @StateObject private var box = NatalReadyBox()
    @State private var editing: NatalRec? = {
        switch UserDefaults.standard.string(forKey: "qa_natal_form") {
        case "new": return NatalRec.blank()
        case "edit": return NatalStoreS.shared.records.first { $0.id == (NatalStoreS.shared.selected ?? "") } ?? NatalStoreS.shared.records.first
        default: return nil
        }
    }()
    @State private var detail: String? = UserDefaults.standard.string(forKey: "qa_natal_detail")
    @State private var glossary = UserDefaults.standard.string(forKey: "qa_natal_terms") == "1"
    @State private var offer: PaywallOffer?
    @State private var pairOpen = UserDefaults.standard.string(forKey: "qa_natal_pair") != nil
    @State private var partnerId: String? = UserDefaults.standard.string(forKey: "qa_natal_pair").flatMap { $0.isEmpty || $0 == "1" ? nil : $0 } ?? UserDefaults.standard.string(forKey: "natal.partner")
    @State private var addingPartner = false

    private var rec: NatalRec? { store.records.first { $0.id == store.selected } ?? store.records.first }

    var body: some View {
        VStack(spacing: 0) {
            TVHeader(title: "Bản đồ sao") { dismiss() }
            if loader.ready {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            content(proxy)
                        }
                        .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 32)
                    }
                    .onAppear {
                        if let s = UserDefaults.standard.string(forKey: "qa_natal_scroll") { DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { proxy.scrollTo(s, anchor: .top) } }
                    }
                }
            } else if loader.failed {
                Spacer(); Text("Chưa tải được kho lời bản đồ sao.").font(LAType.secondary).foregroundColor(LAColor.ink2); Spacer()
            } else {
                Spacer(); ProgressView().tint(LAColor.acc); Spacer()
            }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .thayFloat(pairOpen ? "Bản đồ sao: Hợp đôi" : "Bản đồ sao",
                   suggestions: pairOpen ? ["Hai người hợp nhau ở điểm nào?", "Dễ lệch nhịp ở đâu, nên làm gì?", "Nói chuyện với nhau thế nào cho thuận?"]
                       : ["Giải thích bộ ba của tôi dễ hiểu hơn", "Bản đồ này mạnh ở điều gì?", "Tôi nên chú ý gì trong tình cảm?"],
                   extra: { rec.map { "Đang xem Bản đồ sao của \($0.rel == "Tôi" ? "người hỏi" : $0.display) (sinh \($0.d)/\($0.m)/\(String($0.y)))." } ?? "Đang ở trang Bản đồ sao, chưa lập bản đồ." })
        .onAppear { loader.load() }
        .sheet(item: $editing) { e in
            NatalForm(initial: e, canDelete: store.records.contains { $0.id == e.id }, onDelete: { store.delete(e.id); editing = nil }) { saved in
                // Lập người thứ hai từ Hợp đôi: giữ người đang xem, chọn người mới làm người thứ hai.
                let keep = addingPartner ? rec?.id : nil
                store.save(saved)
                if let keep { store.selected = keep; partnerId = saved.id; UserDefaults.standard.set(saved.id, forKey: "natal.partner") }
                addingPartner = false; editing = nil
            }
        }
        .sheet(item: Binding(get: { detail.map { NKeyId(id: $0) } }, set: { detail = $0?.id })) { k in
            if let r = box.ready?.reading { NatalDetailSheet(d: NatalUi.shared.detail(r: r, key: k.id)) }
        }
        .sheet(isPresented: $glossary) { NatalGlossary() }
        .paywall($offer)
    }

    /// Lời mời Bản đồ sao đầy đủ (natalOffer Android).
    private func natalOffer(_ ready: NatalUi.Ready) -> PaywallOffer {
        PaywallOffer(title: "Xem đầy đủ bản đồ sao", body: "Bản đầy đủ đọc thêm các mặt khác của bản đồ, cùng phần cho người muốn xem kỹ.",
                     includes: NatalUi.shared.offerItems(r: ready.reading, eastWest: ready.ew != nil, year: ready.year), traditional: false)
    }

    @ViewBuilder private func content(_ proxy: ScrollViewProxy) -> some View {
        if let rec {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(store.records) { r in NChip(text: r.display, on: r.id == rec.id) { store.selected = r.id } }
                    NChip(text: "+ Thêm người", on: false) { editing = NatalRec.blank() }
                }
            }
            if pairOpen {
                NatalPairSection(me: rec, records: store.records,
                                 partnerId: Binding(get: { partnerId }, set: { partnerId = $0; UserDefaults.standard.set($0, forKey: "natal.partner") }),
                                 onAdd: { addingPartner = true; editing = NatalRec.blank("Người yêu") },
                                 onBack: { pairOpen = false }, onLocked: { offer = $0 })
            } else if let ready = box.ready, box.key == rec {
                page(rec, ready)
            } else {
                pending(rec)
            }
            Color.clear.frame(height: 0).onAppear { box.prepare(rec) }.onChange(of: rec) { box.prepare($0) }
        } else {
            intro
        }
    }

    private var intro: some View {
        let sug = store.suggestion()
        return ZLacquerCard(header: {
            ZEyebrow(text: "Chiêm tinh")
            Text("Bầu trời lúc bạn chào đời").font(LAType.greeting).foregroundColor(HubCream).accessibilityAddTraits(.isHeader)
            Text("Vị trí thật của Mặt Trời, Mặt Trăng và tám hành tinh lúc sinh, cùng Cung Mọc và 12 nhà. Ứng dụng tính đúng giờ lịch sử của Việt Nam (miền Nam từng dùng UTC+8).")
                .font(LAType.secondary).foregroundColor(zCream2).fixedSize(horizontal: false, vertical: true)
        }, content: {
            Text(sug != nil ? "Ngày sinh lấy sẵn từ Lá số tử vi của bạn. Kiểm tra lại giờ và nơi sinh rồi lập bản đồ." : "Cần ngày sinh, giờ sinh (tới phút càng tốt) và nơi sinh.")
                .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            NPrimary(text: "Lập bản đồ sao") { editing = sug ?? NatalRec.blank("Tôi").with { $0.id = "me" } }
        })
    }

    private func pending(_ rec: NatalRec) -> some View {
        ZLacquerCard(header: {
            ZEyebrow(text: NatalUi.shared.eyebrow(rec: rec.kt))
            Text(rec.display).font(LAType.title).foregroundColor(HubCream).accessibilityAddTraits(.isHeader)
            Text(NatalUi.shared.birthLine(rec: rec.kt)).font(LAType.label).foregroundColor(zCream2)
            Text(NatalUi.shared.pending(rec: rec.kt)).font(LAType.secondary).foregroundColor(zCream2).frame(maxWidth: .infinity, minHeight: 160, alignment: .topLeading).padding(.top, 8)
        }, content: { EmptyView() }, hasBody: false)
    }

    @ViewBuilder private func page(_ rec: NatalRec, _ ready: NatalUi.Ready) -> some View {
        let r = ready.reading
        let full = pm.open(rec.item)
        let voice = ready.voice
        NatalCover(rec: rec, r: r, onEdit: { editing = rec }, onTap: { detail = $0 }).keepPlus(rec.item, full)
        if rec.pg {
            NNotice(msg: "Nơi sinh đang lấy tạm theo miền. Chọn đúng tỉnh hoặc thành phố để Cung Mọc và các nhà chính xác hơn.", action: "Chọn nơi sinh") { editing = rec }
        }
        if let n = NatalUi.shared.timeNotice(rec: rec.kt, r: r) { NNotice(msg: n[0], action: n[1]) { editing = rec } }
        NPairEntry(rec: rec) { pairOpen = true }
        NatalKeys(r: r) { detail = $0 }
        NatalThemes(rec: rec, ready: ready, full: full, onLocked: { offer = natalOffer(ready) }, onWhy: { detail = $0 }, onTerms: { glossary = true })
        NatalYearSection(y: ready.year, full: full, voice: voice) { offer = natalOffer(ready) }.id("year")
        if full {
            NatalBalance(r: r).id("balance")
            if let ew = ready.ew { NatalEastWest(e: ew) }
            NatalDeepSection(rec: rec, r: r) { detail = $0 }.id("deep")
        } else {
            PlusInvite(title: "Xem đầy đủ bản đồ sao", text: "Bản đầy đủ đọc thêm các mặt khác của bản đồ, cùng phần cho người muốn xem kỹ.",
                       items: NatalUi.shared.offerItems(r: r, eastWest: ready.ew != nil, year: ready.year)) { offer = natalOffer(ready) }.id("invite")
        }
        let sc = NatalShareText.shared.card(rec: rec.kt, r: r)
        ShareImageButton(label: "Chia sẻ ảnh bản đồ", title: "Bản đồ sao", text: sc.share) { NatalShareCard(c: sc) }.id("share")
        NTonal(text: "Thuật ngữ trong bản đồ sao") { glossary = true }
        Text("Hoàng đạo nhiệt đới, nhà Placidus. Mọi phần tính trên máy, không cần mạng. Nội dung để tham khảo, chiêm nghiệm.")
            .font(LAType.label).foregroundColor(LAColor.ink3).multilineTextAlignment(.center).frame(maxWidth: .infinity)
    }
}

private struct NKeyId: Identifiable { let id: String }

extension NatalRec {
    func with(_ f: (inout NatalRec) -> Void) -> NatalRec { var c = self; f(&c); return c }
}

private struct NNotice: View {
    let msg: String
    let action: String
    let onAction: () -> Void
    var body: some View {
        ZCard(gap: 4) {
            Text(msg).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            NLink(text: action, action: onAction)
        }
    }
}

private struct NPrimary: View {
    let text: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(text).font(LAType.bodyStrong).foregroundColor(.white).frame(maxWidth: .infinity, minHeight: 52).background(Capsule().fill(LAColor.accFill))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Bìa

private struct NatalCover: View {
    let rec: NatalRec
    let r: NatalReading
    let onEdit: () -> Void
    let onTap: (String) -> Void
    var body: some View {
        ZLacquerCard(header: {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    ZEyebrow(text: NatalUi.shared.eyebrow(rec: rec.kt))
                    Text(rec.display).font(LAType.title).foregroundColor(HubCream).accessibilityAddTraits(.isHeader)
                    Text(NatalUi.shared.birthLine(rec: rec.kt)).font(LAType.label).foregroundColor(zCream2)
                }
                Spacer()
                TSPill(text: "Sửa", action: onEdit)
            }
            HStack(alignment: .top, spacing: 8) {
                ForEach(Array(NatalUi.shared.seals(r: r).enumerated()), id: \.offset) { _, s in seal(s) }
            }
            .padding(.top, 4)
            Text(r.hook).font(LAType.secondary).foregroundColor(HubCream).fixedSize(horizontal: false, vertical: true)
            NatalWheel(r: r, onTap: onTap).padding(.top, 4)
            Text("Chạm một ký hiệu để đọc lời giải · Nét liền: hài hòa · Nét đứt: giằng co").font(LAType.label).foregroundColor(zCream2)
                .multilineTextAlignment(.center).frame(maxWidth: .infinity)
        }, content: { EmptyView() }, hasBody: false)
    }

    private func seal(_ s: [String]) -> some View {
        let sign = Int(s[1]) ?? -1
        let maybe = s[2], note = s[3], target = s[4]
        return Button { target == "edit" ? onEdit() : onTap(target) } label: {
            VStack(spacing: 4) {
                LacquerSeal(fill: zChiem, size: 58) {
                    if sign >= 0 {
                        Canvas { ctx, sz in ZGlyphs.draw(&ctx, sign, at: CGPoint(x: sz.width / 2, y: sz.height / 2), size: sz.width, color: HubCream) }.frame(width: 26, height: 26)
                    } else {
                        Text("?").font(LAType.emphasis).foregroundColor(zCream2)
                    }
                }
                Text(s[0]).font(LAType.label).foregroundColor(zCream2)
                Text(sign >= 0 ? NatalUi.shared.signNames[sign] : (maybe.isEmpty ? "Chưa rõ" : maybe))
                    .font(maybe.isEmpty ? LAType.secondaryStrong : LAType.labelStrong).foregroundColor(HubCream).multilineTextAlignment(.center)
                if !note.isEmpty { Text(note).font(LAType.label).foregroundColor(HubGold) }
            }
            .padding(.vertical, 6).frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(target == "edit" ? "Thêm giờ sinh" : "Đọc lời giải")
    }
}

// MARK: - Nét chính

private struct NatalKeys: View {
    let r: NatalReading
    let onWhy: (String) -> Void
    var body: some View {
        let keys = r.keys
        let n = ["Một điều", "Hai điều", "Ba điều"][max(1, min(3, keys.count)) - 1]
        let sorted = Set(keys.map { $0.level }).count > 1
        NSection(title: "Nét chính", hint: "\(n) nổi bật nhất" + (sorted ? ", xếp theo độ rõ của dấu hiệu" : ""))
        ForEach(Array(keys.enumerated()), id: \.offset) { _, k in
            ZCard(gap: 10) {
                HStack(alignment: .top, spacing: 10) {
                    Text(k.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading)
                    NLevel(l: k.level)
                }
                Text(k.text).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                if !k.notes.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "clock").font(.system(size: 14)).foregroundColor(LAColor.ink3)
                        Text("Phụ thuộc giờ sinh: lệch vài phút có thể đổi").font(LAType.label).foregroundColor(LAColor.ink3)
                    }
                }
                NWhyChips(why: NatalUi.shared.keyWhy(k: k), showLevel: { $0.label != "Xem chi tiết" && k.why.count > 1 }, cusp: r.ascNearCusp, onWhy: onWhy)
            }
        }
    }
}

// MARK: - Sáu chủ đề

private struct NatalThemes: View {
    let rec: NatalRec
    let ready: NatalUi.Ready
    let full: Bool
    let onLocked: () -> Void
    let onWhy: (String) -> Void
    let onTerms: () -> Void
    @ObservedObject private var store = NatalStoreS.shared
    @State private var cur = Int(UserDefaults.standard.string(forKey: "qa_natal_theme") ?? "") ?? 0

    var body: some View {
        let r = ready.reading
        let themes = r.themes
        let sel = full ? min(cur, themes.count - 1) : 0
        let t = themes[sel]
        let dt = NatalUi.shared.deepOf(deep: ready.deep, t: t)
        let voice = ready.voice
        let fb = store.feedback(rec.id, t.id)
        NSection(title: "Sáu chủ đề", hint: full ? "Mỗi chủ đề ghép nhiều yếu tố của chính bản đồ này" : nil).id("themes")
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(themes.enumerated()), id: \.offset) { i, th in
                    if full || i == 0 { NChip(text: th.name, on: i == sel) { cur = i } }
                    else { NChip(text: th.name, on: false, locked: true, action: onLocked) }
                }
            }
        }
        ZCard(gap: 14) {
            Text(t.name).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            if full, let dt {
                ForEach(Array(dt.paras.enumerated()), id: \.offset) { _, p in Text(p).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
                if let n = dt.note { NNote(text: n) }
                if let p = NatalUi.shared.themePair(t: t, dt: dt) { NPairBoxes(plus: p[0], minus: p[1]) }
                if dt.showCounter, let c = t.counter { NNote(text: "Nếu thấy chưa đúng: \(c)") }
                if !dt.acts.isEmpty { NActs(label: NatalUi.shared.isSelf(v: voice) ? "Việc làm được" : "Gợi ý cho \(voice.display)", items: dt.acts) }
                NWhyChips(why: dt.why, showLevel: { NatalUi.shared.whyIsAsp(w: $0) }, cusp: r.ascNearCusp, onWhy: onWhy)
            } else {
                Text(t.text).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                if let s = NatalUi.shared.themeSub(t: t) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(s[0]).font(LAType.labelStrong).foregroundColor(LAColor.ink)
                        Text(s[1]).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                    }
                }
                if let p = NatalUi.shared.themePair(t: t, dt: nil) { NPairBoxes(plus: p[0], minus: p[1]) }
                if let c = t.counter { NNote(text: "Nếu thấy chưa đúng: \(c)") }
                if let x = t.tryIt { NCallout(label: NatalUi.shared.isSelf(v: voice) ? "Thử trong tuần" : "Gợi ý cho \(voice.display)", text: x) }
                if let q = t.q { NCallout(label: NatalUi.shared.isSelf(v: voice) ? "Tự hỏi" : "Gợi ý trò chuyện", text: q) }
                NWhyChips(why: t.why, showLevel: { $0.level != .clear }, cusp: r.ascNearCusp, onWhy: onWhy)
                if !full, let dt {
                    Button(action: onLocked) {
                        HStack(spacing: 10) {
                            Image(systemName: "lock.fill").font(.system(size: 16)).foregroundColor(LAColor.ink3)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Đọc sâu chủ đề này").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                                Text(NatalUi.shared.lockedWhat(dt: dt)).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(12).frame(minHeight: 56)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(LAColor.line, lineWidth: 1))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityValue("Cần Lịch Âm Plus")
                }
            }
            ZRule()
            Text(NatalUi.shared.isSelf(v: voice) ? "Đoạn này với bạn:" : "Đoạn này với \(voice.display):").font(LAType.label).foregroundColor(LAColor.ink3)
            HStack(spacing: 8) {
                NChip(text: NatalUi.shared.isSelf(v: voice) ? "Đúng với tôi" : "Thấy đúng", on: fb == true) { store.setFeedback(rec.id, t.id, true) }
                NChip(text: "Chưa đúng", on: fb == false) { store.setFeedback(rec.id, t.id, false) }
            }
            if fb == false {
                Text("Đã ghi trên máy. Hỏi Thầy Lão Đại để nói rõ chỗ chưa đúng, Thầy sẽ đọc lại cùng bạn.").font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
            }
            NLink(text: "Chữ như tam hợp, vuông, sao chủ… xem ở Thuật ngữ", action: onTerms)
            if full && themes.count > 1 {
                NTonal(text: "Chủ đề tiếp: \(themes[(sel + 1) % themes.count].name)") { cur = (sel + 1) % themes.count }
            }
        }
        if full && t.id == "Tình cảm" { NatalTalk(rec: rec, talk: ready.deep.talk, voice: voice) }
    }
}

private struct NPairBoxes: View {
    let plus: String
    let minus: String
    @Environment(\.dynamicTypeSize) private var dts
    var body: some View {
        let layout = dts >= .xxLarge ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
        layout {
            box("Điểm mạnh", plus, nWarm, LAColor.acc)
            box("Chỗ hay vấp", minus, LAColor.paper2, LAColor.ink2)
        }
    }
    private func box(_ title: String, _ body: String, _ bg: Color, _ fg: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased()).font(LAType.labelStrong).tracking(0.3).foregroundColor(fg)
            Text(body).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        }
        .padding(12).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 12).fill(bg))
    }
}

private struct NActs: View {
    let label: String
    let items: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
            ForEach(items, id: \.self) { a in
                HStack(alignment: .top, spacing: 8) {
                    Text("•").font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                    Text(a).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(nWarm))
    }
}

private struct NatalTalk: View {
    let rec: NatalRec
    let talk: TalkCard
    let voice: Voice
    var body: some View {
        ZCard(gap: 12) {
            Text(NatalUi.shared.isSelf(v: voice) ? "Gửi cho người ấy" : "Gửi cho \(voice.display)").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            Text(talk.intro).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
            ForEach(Array(NatalUi.shared.talkItems(t: talk).enumerated()), id: \.offset) { i, it in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(i + 1)").font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(width: 16)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(it[1]).font(LAType.secondary).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                        Text(it[0]).font(LAType.label).foregroundColor(LAColor.ink3)
                    }
                }
            }
            ShareLink(item: NatalUi.shared.talkText(rec: rec.kt, t: talk)) {
                Text("Gửi bằng chữ").font(LAType.secondaryStrong).foregroundColor(LAColor.acc).frame(maxWidth: .infinity, minHeight: 48).background(Capsule().fill(LAColor.accContainer))
            }
        }
    }
}

// MARK: - Năm tới

private struct NatalYearSection: View {
    let y: NatalYear
    let full: Bool
    let voice: Voice
    let onLocked: () -> Void
    @State private var open: YearEvent?

    var body: some View {
        NSection(title: NatalUi.shared.isSelf(v: voice) ? "Năm tới của bạn" : "Năm tới của \(voice.display)", hint: y.windowLine + " · " + y.sourcesLine)
        ZCard(gap: 12) {
            if !full {
                Text(y.summary).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                Button(action: onLocked) {
                    HStack(spacing: 10) {
                        Image(systemName: "lock.fill").font(.system(size: 16)).foregroundColor(LAColor.ink3)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Dòng thời gian cả năm").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                            Text(y.lockedLine).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(12).frame(minHeight: 56).overlay(RoundedRectangle(cornerRadius: 12).stroke(LAColor.line, lineWidth: 1)).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue("Cần Lịch Âm Plus")
            } else {
                ForEach(Array(y.overview.enumerated()), id: \.offset) { _, s in Text(s).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
                if let n = y.note { NNote(text: n) }
                if y.events.isEmpty { Text(y.summary).font(LAType.secondary).foregroundColor(LAColor.ink2) }
                ForEach(Array(y.timeline.enumerated()), id: \.offset) { _, m in month(m) }
                Text("Chạm một mốc để đọc lời, ngày chạm đúng và việc nên làm.").font(LAType.label).foregroundColor(LAColor.ink3)
            }
        }
        .sheet(item: Binding(get: { open.map { NYearBox(e: $0) } }, set: { open = $0?.e })) { b in NatalYearSheet(ev: b.e, voice: voice) }
    }

    private func month(_ m: YearMonth) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            ZRule()
            Text(m.label).font(LAType.labelStrong).foregroundColor(m.quiet ? LAColor.ink3 : LAColor.ink).padding(.top, 6).accessibilityAddTraits(.isHeader)
            if m.quiet { Text(y.quietLine).font(LAType.label).foregroundColor(LAColor.ink3) }
            ForEach(Array(m.marks.enumerated()), id: \.offset) { _, mk in
                Button { open = mk.event } label: {
                    if mk.minor {
                        HStack(spacing: 10) {
                            Text("\(mk.event.title) · \(mk.label)").font(LAType.label).foregroundColor(LAColor.ink3).frame(maxWidth: .infinity, alignment: .leading)
                            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(LAColor.ink3)
                        }
                        .padding(.vertical, 6).frame(minHeight: 48).contentShape(Rectangle())
                    } else {
                        HStack(spacing: 10) {
                            NYearDot(l: mk.event.level)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(mk.event.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                                Text("\(mk.label) · \(mk.event.gist)").font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            Text(NatalUi.shared.yearLevel(l: mk.event.level)).font(LAType.labelStrong).foregroundColor(nYearColor(mk.event.level))
                                .accessibilityLabel("mức: \(NatalUi.shared.yearLevel(l: mk.event.level))")
                            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(LAColor.ink3)
                        }
                        .padding(.vertical, 6).frame(minHeight: 48).contentShape(Rectangle())
                    }
                }
                .buttonStyle(.plain)
            }
            if let line = m.ongoingLine, let e = m.ongoing.first {
                Button { open = e } label: { Text(line).font(LAType.label).foregroundColor(LAColor.ink3).multilineTextAlignment(.leading).padding(.vertical, 6).frame(maxWidth: .infinity, alignment: .leading) }.buttonStyle(.plain)
            }
            if let line = m.upcomingLine, let e = NatalUi.shared.upcomingFirst(m: m) {
                Button { open = e } label: { Text(line).font(LAType.label).foregroundColor(LAColor.ink3).multilineTextAlignment(.leading).padding(.vertical, 6).frame(maxWidth: .infinity, alignment: .leading) }.buttonStyle(.plain)
            }
        }
    }
}

private struct NYearBox: Identifiable { let e: YearEvent; var id: String { e.id } }

private func nYearColor(_ l: Natal.Level) -> Color { l == .clear ? LAColor.acc : (l == .medium ? LAColor.ink2 : LAColor.ink3) }

private struct NYearDot: View {
    let l: Natal.Level
    var body: some View {
        let c = nYearColor(l)
        Circle().fill(l == .light ? .clear : c).overlay(Circle().stroke(c, lineWidth: l == .light ? 1.5 : 0)).frame(width: 10, height: 10)
    }
}

private struct NatalYearSheet: View {
    let ev: YearEvent
    let voice: Voice
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(ev.title).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    HStack(spacing: 8) {
                        NYearDot(l: ev.level)
                        Text("\(ev.tierLabel) · \(ev.span.prefix(1).uppercased() + ev.span.dropFirst())").font(LAType.label).foregroundColor(LAColor.ink3)
                    }
                }
                ForEach(Array(ev.paras.enumerated()), id: \.offset) { _, p in Text(p).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
                if !ev.timing.trimmingCharacters(in: .whitespaces).isEmpty {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "clock").font(.system(size: 15)).foregroundColor(LAColor.ink3)
                        Text(ev.timing).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12).frame(maxWidth: .infinity, alignment: .leading).background(RoundedRectangle(cornerRadius: 10).fill(LAColor.paper2))
                }
                if !ev.acts.isEmpty { NActs(label: NatalUi.shared.isSelf(v: voice) ? "Nên làm" : "Gợi ý cho \(voice.display)", items: ev.acts) }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Căn cứ").font(LAType.labelStrong).foregroundColor(LAColor.ink)
                    Text(ev.basis).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
                }
                Text(ev.about).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
                Text("Để tham khảo, chiêm nghiệm. Vị trí sao tính trên máy theo bộ tính của bản đồ, đối chiếu Swiss Ephemeris và lịch thực của NASA.")
                    .font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
        }
        .background(LAColor.paper.ignoresSafeArea())
        .presentationDetents([.large])
    }
}

// MARK: - Cân bằng, Đông Tây

private struct NatalBalance: View {
    let r: NatalReading
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let b = r.balance
        let ec: [Color] = scheme == .dark ? [Color(hex: 0xE8956A), Color(hex: 0xC9B27E), Color(hex: 0x8DB6D3), Color(hex: 0x70B8B0)]
            : [Color(hex: 0xC0602F), Color(hex: 0x8A7344), Color(hex: 0x4F7FA6), Color(hex: 0x2F7A73)]
        NSection(title: "Cân bằng", hint: "Bốn nguyên tố và ba nhịp, cùng một thang \(b.total) điểm")
        ZCard(gap: 10) {
            ForEach(Array(b.elements.enumerated()), id: \.offset) { i, row in bar(row, ec[i % 4], Int(b.total)) }
            Spacer().frame(height: 4)
            ForEach(Array(b.modes.enumerated()), id: \.offset) { _, row in bar(row, LAColor.acc, Int(b.total)) }
            Text(b.notes.joined(separator: " ")).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true).padding(.top, 4)
            Text("Mặt Trời, Mặt Trăng\(r.ascUsable ? ", Cung Mọc" : "") tính hai điểm; ba hành tinh ngoài không tính vì là dấu chung của cả thế hệ.")
                .font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
        }
    }
    private func bar(_ row: BarRow, _ color: Color, _ total: Int) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 10) {
                Text(row.label).font(LAType.label).foregroundColor(LAColor.ink2).frame(width: 92, alignment: .leading)
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(LAColor.line)
                        if row.value > 0 { Capsule().fill(color).frame(width: g.size.width * CGFloat(row.value) / CGFloat(max(total, 1))) }
                    }
                }
                .frame(height: 10)
                Text("\(row.value)").font(LAType.labelStrong).foregroundColor(LAColor.ink2).frame(width: 24, alignment: .trailing)
            }
            if !row.members.isEmpty { Text(row.members.joined(separator: ", ")).font(LAType.label).foregroundColor(LAColor.ink3).padding(.leading, 102) }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct NatalEastWest: View {
    let e: EastWest
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        NSection(title: "Đông Tây cùng nhìn", hint: "Đặt cạnh lá số tử vi, không quy đổi sao bên này ra sao bên kia")
        ZCard(gap: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text("BẢN ĐỒ SAO").font(LAType.labelStrong).tracking(0.3).foregroundColor(LAColor.acc)
                Text(e.west).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading).background(RoundedRectangle(cornerRadius: 12).fill(LAColor.accContainer))
            // Lá số tử vi thuộc nhóm âm lịch: nâu đồng.
            VStack(alignment: .leading, spacing: 4) {
                Text("LÁ SỐ TỬ VI").font(LAType.labelStrong).tracking(0.3).foregroundColor(LAColor.lunar)
                Text(e.eastTitle).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).fixedSize(horizontal: false, vertical: true)
                Text(e.eastLine).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(scheme == .dark ? Color(hex: 0x3A3020) : Color(hex: 0xF6ECD6)))
            Text(e.text).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            if let rule = e.rule { Text(rule).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true) }
        }
    }
}

// MARK: - Cho người muốn xem kỹ

private struct NatalDeepSection: View {
    let rec: NatalRec
    let r: NatalReading
    let onTap: (String) -> Void
    @State private var timeOpen = UserDefaults.standard.string(forKey: "qa_natal_open") == "time"
    @State private var tableOpen = UserDefaults.standard.string(forKey: "qa_natal_open") == "table"

    var body: some View {
        NSection(title: "Cho người muốn xem kỹ")
        ZCard(gap: 2) {
            if rec.mode == 0 {
                let fragile = Int(NatalUi.shared.fragileCount(r: r))
                expander("Giờ sinh chắc đến đâu", fragile > 0 ? "\(fragile) kết quả đổi nếu giờ sinh lệch dưới 15 phút" : "Các kết quả chính vững trong 15 phút quanh giờ sinh", $timeOpen) { timeBody }
                ZRule()
            }
            expander("Bảng thiên văn", "Cung, độ, nhà của 10 thiên thể\(r.hasHouses ? ", Cung Mọc, Thiên Đỉnh" : ""); 12 đỉnh nhà; góc chiếu", $tableOpen) { tableBody }
        }
    }

    private func expander<C: View>(_ title: String, _ summary: String, _ open: Binding<Bool>, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Button { withAnimation(.easeInOut(duration: 0.2)) { open.wrappedValue.toggle() } } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                        if !open.wrappedValue { Text(summary).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: open.wrappedValue ? "chevron.up" : "chevron.down").font(.system(size: 15, weight: .semibold)).foregroundColor(LAColor.ink3)
                }
                .padding(.vertical, 8).frame(minHeight: 56).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(open.wrappedValue ? "Đang mở" : "Đang thu gọn")
            if open.wrappedValue { VStack(alignment: .leading, spacing: 8, content: content).padding(.bottom, 8) }
        }
    }

    @ViewBuilder private var timeBody: some View {
        if let cmp = NatalUi.shared.compare(rec: rec.kt, r: r) {
            Text(cmp[0][0]).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            ForEach(1..<cmp.count, id: \.self) { i in
                VStack(alignment: .leading, spacing: 2) {
                    Text(cmp[i][0]).font(LAType.labelStrong).foregroundColor(LAColor.ink)
                    Text(cmp[i][1]).font(LAType.label).foregroundColor(LAColor.acc)
                    Text(cmp[i][2]).font(LAType.label).foregroundColor(LAColor.ink3)
                }
                .padding(.horizontal, 12).padding(.vertical, 8).frame(maxWidth: .infinity, alignment: .leading).background(RoundedRectangle(cornerRadius: 10).fill(LAColor.paper2))
            }
        }
        Text("Giờ trong giấy khai sinh thường được làm tròn. Ứng dụng tính lại bản đồ từng phút để biết mỗi kết quả đổi khi nào:").font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
        ForEach(Array(r.sensitivity().enumerated()), id: \.offset) { _, s in
            VStack(alignment: .leading, spacing: 2) {
                Text(s.label).font(LAType.labelStrong).foregroundColor(LAColor.ink)
                Text(NatalUi.shared.sensLine(s: s)).font(LAType.label).foregroundColor(NatalUi.shared.shaky(s: s) ? LAColor.acc : LAColor.ink3)
            }
            .padding(.vertical, 4)
        }
        Text("Cung, nhà đổi khi giờ sinh lệch dưới 15 phút được đọc nhẹ đi một mức. Độ rõ của góc chiếu chỉ theo độ lệch; góc nào phụ thuộc giờ sinh có ghi chú riêng.")
            .font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private var tableBody: some View {
        let ch = r.chart
        VStack(spacing: 0) {
            row(nil, "Thiên thể", "Cung", "", "Độ", r.hasHouses ? "Nhà" : "", header: true, key: nil)
            ForEach(Array(ch.bodies.enumerated()), id: \.offset) { _, p in
                let c = NatalUi.shared.bodyRow(r: r, p: p)
                row(AnyView(NatalIcon(id: p.body.id)), c[0], c[1], c[2], c[3], c[4], key: "b:\(p.body.id)")
            }
            row(AnyView(NatalIcon(id: "node")), "Bắc Giao Điểm", NatalUi.shared.signNames[Int(NatalUi.shared.signOf(lon: ch.node))], "", NatalUi.shared.deg(lon: ch.node),
                r.hasHouses ? "\(ch.nodeHouse)" : "", key: "node")
            if r.hasHouses {
                row(AnyView(Text("AC").font(LAType.chip).foregroundColor(LAColor.acc)), "Cung Mọc", NatalUi.shared.signNames[Int(r.ascSign)], "", NatalUi.shared.deg(lon: ch.asc), "1", key: "asc")
                row(AnyView(Text("MC").font(LAType.chip).foregroundColor(LAColor.acc)), "Thiên Đỉnh", NatalUi.shared.signNames[Int(r.mcSign)], "", NatalUi.shared.deg(lon: ch.mc), "10", key: "mc")
            }
        }
        Text("℞ là đi lùi · mạnh: ở cung chủ quản hoặc cung vượng; thế khó: ở cung đối diện · giao điểm trung bình. Chạm một dòng để đọc lời giải.")
            .font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
        if r.hasHouses {
            Text("12 đỉnh nhà (Placidus)").font(LAType.labelStrong).foregroundColor(LAColor.ink).padding(.top, 8)
            let cl = NatalUi.shared.cuspLines(r: r)
            LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)], spacing: 4) {
                ForEach(cl, id: \.self) { Text($0).font(LAType.label).foregroundColor(LAColor.ink2) }
            }
        }
        Text("Góc chiếu chính").font(LAType.labelStrong).foregroundColor(LAColor.ink).padding(.top, 8)
        ForEach(Array(NatalUi.shared.tableRows(r: r).enumerated()), id: \.offset) { _, a in
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(a.name).font(LAType.label).foregroundColor(LAColor.ink2)
                    if a.outOfSign { Text("góc lệch cung").font(LAType.label).foregroundColor(LAColor.ink3) }
                    if a.fragile { Text("tùy giờ sinh").font(LAType.label).foregroundColor(LAColor.ink3) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(a.orb).font(LAType.label).foregroundColor(LAColor.ink3)
                NLevel(l: a.level)
            }
        }
        if NatalUi.shared.anyOutOfSign(r: r) {
            Text("Góc lệch cung: đúng độ nhưng hai thiên thể ở hai cung không cùng nhịp với loại góc, nên đọc nhẹ hơn.").font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
        }
        Text(NatalUi.shared.orbNote(r: r)).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
    }

    private func row(_ icon: AnyView?, _ name: String, _ sign: String, _ dig: String, _ deg: String, _ house: String, header: Bool = false, key: String?) -> some View {
        let st = header ? LAType.labelStrong : LAType.label
        let col = header ? LAColor.ink3 : LAColor.ink
        return Button { if let key { onTap(key) } } label: {
            HStack(spacing: 6) {
                HStack(spacing: 8) {
                    ZStack { icon }.frame(width: 22, height: 22)
                    Text(name).font(header ? st : LAType.labelStrong).foregroundColor(col).lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading).layoutPriority(1.45)
                VStack(alignment: .leading, spacing: 0) {
                    Text(sign).font(st).foregroundColor(col).lineLimit(1).minimumScaleFactor(0.8)
                    if !dig.isEmpty { Text(dig).font(LAType.label).foregroundColor(dig == "mạnh" ? LAColor.acc : LAColor.ink3) }
                }
                .frame(width: 92, alignment: .leading)
                Text(deg).font(st).foregroundColor(col).lineLimit(1).frame(width: 64, alignment: .leading)
                Text(house).font(st).foregroundColor(col).frame(width: 28, alignment: .trailing)
            }
            .frame(minHeight: header ? 36 : 48).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(key == nil)
    }
}

// MARK: - Bảng trượt

private struct NatalDetailSheet: View {
    let d: Detail
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(d.title).font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    Text(d.line).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
                }
                ForEach(Array(NatalUi.shared.detailParts(d: d).enumerated()), id: \.offset) { _, p in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(p[0]).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                        Text(p[1]).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                    }
                }
                if let n = d.note {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "clock").font(.system(size: 15)).foregroundColor(LAColor.ink3)
                        Text(n).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12).frame(maxWidth: .infinity, alignment: .leading).background(RoundedRectangle(cornerRadius: 10).fill(LAColor.paper2))
                }
                if let q = d.q { NCallout(label: "Tự hỏi", text: q) }
                if !d.aspects.isEmpty { Text("Góc chiếu: \(d.aspects.joined(separator: " · "))").font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true) }
            }
            .padding(20)
        }
        .background(LAColor.paper.ignoresSafeArea())
        .presentationDetents([.medium, .large])
    }
}

private struct NatalGlossary: View {
    /// Kho lời có thể chưa đọc xong khi mở bảng (bấm sớm, hoặc mở thẳng): terms() đọc kho chưa nạp sẽ dừng app.
    @ObservedObject private var loader = NatalLoader.shared
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Thuật ngữ").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                if !loader.ready {
                    ProgressView().frame(maxWidth: .infinity).padding(.vertical, 24)
                }
                ForEach(Array((loader.ready ? NatalUi.shared.terms() : []).enumerated()), id: \.offset) { _, t in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t[0]).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                        Text(t[1]).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                    }
                }
                Text("Sao tử vi an theo can chi và ngày giờ âm lịch, không ứng với vị trí thiên thể lúc sinh; thẻ Đông Tây chỉ đặt hai cách nhìn cạnh nhau.")
                    .font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
        }
        .background(LAColor.paper.ignoresSafeArea())
        .presentationDetents([.large])
        .onAppear { loader.load() }
    }
}

// MARK: - Nhập thông tin sinh

private struct NatalForm: View {
    let canDelete: Bool
    let onDelete: () -> Void
    let onSave: (NatalRec) -> Void
    private let initial: NatalRec
    @State private var r: NatalRec
    @State private var pickDate = false
    @State private var pickPlace = false
    @State private var confirmDelete = false

    init(initial: NatalRec, canDelete: Bool, onDelete: @escaping () -> Void, onSave: @escaping (NatalRec) -> Void) {
        self.initial = initial
        self.canDelete = canDelete
        self.onDelete = onDelete
        self.onSave = onSave
        _r = State(initialValue: initial)
    }

    var body: some View {
        let kt = r.kt
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(canDelete ? "Sửa thông tin sinh" : "Lập bản đồ sao").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                field("Xem cho") {
                    FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                        ForEach(["Tôi", "Người yêu", "Người nhà", "Người khác"], id: \.self) { rel in NChip(text: rel, on: r.rel == rel) { r.rel = rel } }
                    }
                }
                field("Tên gọi") {
                    TextField("Tên gọi", text: Binding(get: { r.name }, set: { r.name = String($0.prefix(40)) }))
                        .font(LAType.secondary).foregroundColor(LAColor.ink).tint(LAColor.acc)
                        .padding(.horizontal, 14).frame(minHeight: 48).overlay(RoundedRectangle(cornerRadius: 12).stroke(LAColor.line, lineWidth: 1.5))
                }
                field("Giới tính", "Để lập lá số tử vi đặt cạnh bản đồ sao") {
                    HStack(spacing: 8) {
                        NChip(text: "Nam", on: r.male == 1) { r.male = 1 }
                        NChip(text: "Nữ", on: r.male == 0) { r.male = 0 }
                    }
                }
                field("Ngày sinh") {
                    let l = LunarCalendar.shared.jdToLunar(dayNumber: LunarCalendar.shared.jdFromDate(day: Int32(r.d), month: Int32(r.m), year: Int32(r.y)), timeZone: 7.0)
                    valueButton("\(r.d)/\(r.m)/\(r.y)  ·  âm \(l.day)/\(l.month)\(l.isLeap ? " nhuận" : "")") { pickDate = true }
                }
                field("Giờ sinh", "Giờ đồng hồ ghi trong giấy khai sinh hoặc gia đình nhớ") {
                    FlowLayout(hSpacing: 8, vSpacing: 8, center: false) {
                        NChip(text: "Giờ phút", on: r.mode == 0) { r.mode = 0 }
                        NChip(text: "Canh giờ", on: r.mode == 1) { r.mode = 1 }
                        NChip(text: "Không nhớ", on: r.mode == 2) { r.mode = 2 }
                    }
                    switch r.mode {
                    case 0:
                        DatePicker("Giờ sinh", selection: Binding(get: {
                            Calendar.current.date(from: DateComponents(hour: r.h, minute: r.min)) ?? Date()
                        }, set: { d in
                            let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                            r.h = c.hour ?? 12; r.min = c.minute ?? 0
                        }), displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel).labelsHidden().environment(\.locale, Locale(identifier: "vi_VN")).frame(maxWidth: .infinity)
                    case 1:
                        FlowLayout(hSpacing: 6, vSpacing: 6, center: false) {
                            ForEach(0..<12, id: \.self) { i in
                                NChip(text: "\(NatalUi.shared.chiNames[i]) \(NatalUi.shared.chiHours[i])", on: r.chi == i, small: true) { r.chi = i }
                            }
                        }
                    default:
                        Text("Bản đồ sẽ tính theo 12 giờ trưa, chưa có Cung Mọc và 12 nhà.").font(LAType.label).foregroundColor(LAColor.ink3)
                    }
                }
                field("Nơi sinh") { valueButton(kt.place.name) { pickPlace = true } }
                VStack(alignment: .leading, spacing: 8) {
                    Text(NatalUi.shared.offsetLine(rec: kt)).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                    FlowLayout(hSpacing: 6, vSpacing: 6, center: false) {
                        NChip(text: "Tự động (UTC\(NatalUi.shared.fmtOffset(h: kt.autoOffset)))", on: r.off == nil, small: true) { r.off = nil }
                        ForEach(NatalUi.shared.offsetOptions(rec: kt).map { $0.doubleValue }, id: \.self) { o in
                            NChip(text: "UTC\(NatalUi.shared.fmtOffset(h: o))", on: r.off == o, small: true) { r.off = o }
                        }
                    }
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading).background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
                NPrimary(text: canDelete ? "Lưu và xem bản đồ" : "Lập bản đồ sao") {
                    var s = r
                    let n = s.name.trimmingCharacters(in: .whitespaces)
                    s.name = n.isEmpty && s.rel == "Tôi" ? "Tôi" : n
                    s.pg = s.pg && s.place == initial.place
                    onSave(s)
                }
                if canDelete {
                    Button { confirmDelete = true } label: { Text("Xóa bản đồ này").font(LAType.secondary).foregroundColor(LAColor.red).frame(minHeight: 44) }.buttonStyle(.plain)
                }
            }
            .padding(20)
        }
        .background(LAColor.paper.ignoresSafeArea())
        .presentationDetents([.large])
        .sheet(isPresented: $pickDate) {
            ZBirthSheet(start: LunarCalendar.shared.jdFromDate(day: Int32(r.d), month: Int32(r.m), year: Int32(r.y)), showSign: false, action: "Chọn ngày sinh này") { jd in
                let s = LunarCalendar.shared.jdToDate(jd: jd)
                r.d = Int(s.day); r.m = Int(s.month); r.y = Int(s.year)
            }
        }
        .sheet(isPresented: $pickPlace) {
            NatalPlacePicker(current: r.place) { p in r.place = p; r.pg = false; r.off = nil; pickPlace = false }
        }
        .alert("Xóa bản đồ của \(r.display)?", isPresented: $confirmDelete) {
            Button("Hủy", role: .cancel) {}
            Button("Xóa", role: .destructive) { onDelete() }
        } message: {
            Text("Thông tin sinh và phản hồi của bản đồ này sẽ bị xóa khỏi máy.")
        }
    }

    private func field<C: View>(_ label: String, _ hint: String? = nil, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(LAType.labelStrong).foregroundColor(LAColor.ink2)
                if let hint { Text(hint).font(LAType.label).foregroundColor(LAColor.ink3) }
            }
            content()
        }
    }

    private func valueButton(_ text: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(text).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3)
            }
            .padding(.horizontal, 14).frame(minHeight: 48)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(LAColor.line, lineWidth: 1.5)).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Chọn nơi sinh: tìm theo tên (không dấu cũng được); tỉnh thành Việt Nam trước, nước ngoài sau.
private struct NatalPlacePicker: View {
    let current: String
    let onPick: (String) -> Void
    @State private var q = ""
    private func norm(_ s: String) -> String { s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "vi")).replacingOccurrences(of: "đ", with: "d") }
    var body: some View {
        let nq = norm(q.trimmingCharacters(in: .whitespaces))
        let vn = NatalUi.shared.placesVN.filter { nq.isEmpty || norm($0.name).contains(nq) }
        let ab = NatalUi.shared.placesAbroad.filter { nq.isEmpty || norm($0.name).contains(nq) }
        VStack(alignment: .leading, spacing: 10) {
            Text("Nơi sinh").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
            TextField("Tìm tỉnh, thành phố", text: $q).font(LAType.secondary).foregroundColor(LAColor.ink).tint(LAColor.acc)
                .padding(.horizontal, 14).frame(minHeight: 48).overlay(RoundedRectangle(cornerRadius: 12).stroke(LAColor.line, lineWidth: 1.5))
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if !vn.isEmpty { Text("VIỆT NAM").font(LAType.labelStrong).foregroundColor(LAColor.ink3).padding(.vertical, 6) }
                    ForEach(vn, id: \.id) { p in row(p) }
                    if !ab.isEmpty { Text("NƯỚC NGOÀI").font(LAType.labelStrong).foregroundColor(LAColor.ink3).padding(.top, 12).padding(.bottom, 6) }
                    ForEach(ab, id: \.id) { p in row(p) }
                }
            }
        }
        .padding(20)
        .background(LAColor.paper.ignoresSafeArea())
        .presentationDetents([.large])
    }
    private func row(_ p: Place) -> some View {
        let on = p.id == current
        return Button { onPick(p.id) } label: {
            HStack {
                Text(p.name).font(on ? LAType.secondaryStrong : LAType.secondary).foregroundColor(on ? LAColor.acc : LAColor.ink).frame(maxWidth: .infinity, alignment: .leading)
                if let o = NatalUi.shared.placeOffset(p: p) { Text(o).font(LAType.label).foregroundColor(LAColor.ink3) }
            }
            .padding(.horizontal, 10).frame(minHeight: 46)
            .background(RoundedRectangle(cornerRadius: 10).fill(on ? LAColor.accContainer : .clear)).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Hợp đôi

/// Lối vào Hợp đôi ngay dưới bìa (Android PairEntry).
private struct NPairEntry: View {
    let rec: NatalRec
    let onOpen: () -> Void
    var body: some View {
        let who = rec.rel == "Tôi" ? "bạn" : { let g = NatalUi.shared.givenName(full: rec.name); return g.isEmpty ? rec.rel : g }()
        Button(action: onOpen) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Hợp đôi").font(LAType.secondaryStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    Text("Đặt bản đồ của \(who) cạnh bản đồ người yêu, bạn bè hay người nhà: điều hút hai người lại, chỗ dễ lệch nhịp.")
                        .font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundColor(LAColor.acc)
            }
            .card()
        }
        .buttonStyle(.plain)
        .accessibilityHint("Mở Hợp đôi")
    }
}

private final class NatalPairBox: ObservableObject {
    @Published var ready: NatalUi.PairReady?
    @Published var key: String?
    private var job = 0
    func prepare(_ me: NatalRec, _ p: NatalRec, _ kind: Int) {
        let k = "\(me.id)|\(p.id)|\(kind)|\(me.y)\(me.m)\(me.d)\(me.mode)\(me.h)\(me.min)\(p.y)\(p.m)\(p.d)\(p.mode)\(p.h)\(p.min)"
        if key == k, ready != nil { return }
        key = k; ready = nil
        job += 1
        let my = job
        let a = me.kt, b = p.kt
        DispatchQueue.global(qos: .userInitiated).async {
            let r = NatalUi.shared.preparePair(me: a, partner: b, kind: Int32(kind))
            DispatchQueue.main.async { if my == self.job { self.ready = r } }
        }
    }
}

/// Hợp đôi (thay thân trang bản đồ khi mở, như Android PairSection): chọn người thứ hai, kiểu quan hệ, đọc lời.
/// Miễn phí đoạn tóm và chỗ dễ va nhất kèm cách làm; Plus đọc đủ ba phần, đọc sâu và Căn cứ.
private struct NatalPairSection: View {
    let me: NatalRec
    let records: [NatalRec]
    @Binding var partnerId: String?
    let onAdd: () -> Void
    let onBack: () -> Void
    let onLocked: (PaywallOffer) -> Void
    @ObservedObject private var pm = Premium.shared
    @StateObject private var box = NatalPairBox()
    @State private var kind: Int? = nil
    @State private var basisOpen = false

    var body: some View {
        let others = records.filter { $0.id != me.id }
        let partner = others.first { $0.id == partnerId } ?? others.first
        let meName = me.rel == "Tôi" ? "Bạn" : { let g = NatalUi.shared.givenName(full: me.name); return g.isEmpty ? me.rel : g }()
        Button(action: onBack) {
            HStack(spacing: 4) {
                Image(systemName: "chevron.left").font(.system(size: 15, weight: .semibold)).foregroundColor(LAColor.acc)
                Text("Về bản đồ của \(me.rel == "Tôi" ? "bạn" : meName)").font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
            }
            .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
        ZLacquerCard(header: {
            ZEyebrow(text: "Hợp đôi")
            Text(partner.map { NatalUi.shared.pairTitle(a: me.kt, b: $0.kt) } ?? "\(meName) và một người nữa")
                .font(LAType.title).foregroundColor(HubCream).accessibilityAddTraits(.isHeader)
            Text("Hai bản đồ gặp nhau ở đâu: góc chiếu giữa các sao cá nhân và nguyên tố của Mặt Trời, Mặt Trăng.")
                .font(LAType.label).foregroundColor(zCream2).fixedSize(horizontal: false, vertical: true)
        }, content: { EmptyView() }, hasBody: false)
        if let partner {
            let k = kind ?? Int(NatalUi.shared.guessKind(a: me.kt, b: partner.kt))
            VStack(alignment: .leading, spacing: 8) {
                Text("Người thứ hai").font(LAType.labelStrong).foregroundColor(LAColor.ink2)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        let labels = NatalUi.shared.personChips(others: others.map { $0.kt })
                        ForEach(Array(others.enumerated()), id: \.element.id) { i, r in
                            NChip(text: labels[i], on: r.id == partner.id) { partnerId = r.id; kind = nil }
                        }
                        NChip(text: "+ Thêm người", on: false, action: onAdd)
                    }
                }
                Text("Đọc theo").font(LAType.labelStrong).foregroundColor(LAColor.ink2).padding(.top, 4)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(NatalUi.shared.pairKinds.enumerated()), id: \.offset) { i, l in
                            NChip(text: l, on: i == k, small: true) { kind = i }
                        }
                    }
                }
            }
            if let ready = box.ready {
                pairBody(ready, k)
            } else {
                Text("Đang đặt hai bản đồ cạnh nhau…").font(LAType.secondary).foregroundColor(LAColor.ink3)
            }
            Color.clear.frame(height: 0)
                .onAppear { box.prepare(me, partner, k) }
                .onChange(of: "\(partner.id)|\(k)") { _ in box.prepare(me, partner, k) }
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Text("Cần bản đồ của người thứ hai").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                Text("Lập bản đồ cho người yêu, bạn bè hay người nhà (ngày sinh, giờ sinh nếu biết, nơi sinh) để xem hai bản đồ hút nhau ở đâu, dễ lệch nhịp ở đâu.")
                    .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                NPrimary(text: "Lập bản đồ người thứ hai", action: onAdd)
            }
            .card()
        }
    }

    @ViewBuilder private func pairBody(_ ready: NatalUi.PairReady, _ k: Int) -> some View {
        let r = ready.r
        let d = ready.deep
        let full = pm.open(ready.premiumKey)
        ForEach(r.dropped, id: \.self) { NNote(text: $0) }
        NSection(title: "Tóm lại").keepPlus(ready.premiumKey, full)
        Text(r.summary).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true).card()
        if let c = d.caution { NPairCaution(k: c) }
        if full {
            Text(r.lead).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 4).padding(.top, 4)
            NSection(title: "Điều hút hai người lại").id("pairpull")
            ForEach(Array(r.pulls.enumerated()), id: \.offset) { NPairPoint(p: $0.element) }
            NSection(title: "Chỗ dễ lệch nhịp", hint: "Chỗ nào cũng kèm cách làm ở phần sau")
            if r.rubs.isEmpty {
                Text("Giữa các sao cá nhân của hai người không có góc giằng co nào chặt. Chỗ lệch nhịp, nếu có, thường đến từ thói quen hằng ngày hơn là từ bản đồ.")
                    .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true).card()
            } else {
                ForEach(Array(r.rubs.enumerated()), id: \.offset) { NPairPoint(p: $0.element) }
            }
            NSection(title: "Cách ở cùng nhau cho êm")
            NBullets(items: r.ease).card()
            NSection(title: "Đọc sâu hai bản đồ", hint: "Từng chiều một: sao của ai chạm sao của ai, lệch bao nhiêu độ").id("pairdeep")
            ForEach(d.notes, id: \.self) { NNote(text: $0) }
            ForEach(Array(ready.groups.enumerated()), id: \.offset) { _, g in
                VStack(alignment: .leading, spacing: 2) {
                    Text(g.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    Text(g.hint).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 4).padding(.top, 6)
                ForEach(Array(g.cards.enumerated()), id: \.offset) { NPairDeepCard(p: $0.element) }
            }
            VStack(alignment: .leading, spacing: 8) {
                Button { withAnimation(.easeInOut(duration: 0.2)) { basisOpen.toggle() } } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Căn cứ").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                            Text(d.basisHint).font(LAType.label).foregroundColor(LAColor.ink3)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundColor(LAColor.ink2).rotationEffect(.degrees(basisOpen ? 90 : 0))
                    }
                    .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if basisOpen {
                    ForEach(d.basisLines, id: \.self) { Text($0).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
                }
            }
            .card()
        } else {
            PlusInvite(title: "Hợp đôi đầy đủ",
                       text: "Bản đầy đủ đọc các góc chiếu chặt nhất giữa hai bản đồ theo từng chiều: sao Kim với sao Hỏa, Mặt Trời với Mặt Trăng, sao Thổ, sao Mộc; Bắc Giao Điểm của mỗi người đặt vào bản đồ người kia, cùng cách ở cùng nhau cho êm.",
                       items: ready.includes) {
                onLocked(PaywallOffer(title: "Hợp đôi đầy đủ",
                                      body: "Bản đầy đủ đọc các góc chiếu chặt nhất giữa hai bản đồ theo từng chiều: sao Kim với sao Hỏa, Mặt Trời với Mặt Trăng, sao Thổ, sao Mộc; Bắc Giao Điểm của mỗi người đặt vào bản đồ người kia; chồng nhà khi có giờ sinh; mỗi người cần gì ở người kia, kèm việc làm được.",
                                      includes: ready.includes, traditional: false))
            }
        }
        let sc = NatalShareText.shared.pairCard(p: r)
        ShareImageButton(label: "Chia sẻ ảnh Hợp đôi", title: "Hợp đôi bản đồ sao", text: sc.share) { NatalPairShareCard(c: sc) }.id("pairshare")
        Text("Hoàng đạo nhiệt đới. Mọi phần tính trên máy, không cần mạng. Nội dung để tham khảo, chiêm nghiệm.")
            .font(LAType.label).foregroundColor(LAColor.ink3).multilineTextAlignment(.center).frame(maxWidth: .infinity)
    }
}

private struct NBullets: View {
    let items: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(items, id: \.self) { t in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("•").font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                    Text(t).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct NBasis: View {
    let text: String
    var body: some View {
        Text(text).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 10).padding(.vertical, 6).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 8).fill(LAColor.paper2))
    }
}

private struct NPairPoint: View {
    let p: PairPoint
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                Text(p.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                if let l = p.level { NLevel(l: l) }
            }
            Text(p.text).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            if !p.basis.isEmpty { NBasis(text: p.basis) }
        }
        .card()
    }
}

/// Chỗ dễ va nhất (miễn phí): tên góc, câu tóm, cách làm, căn cứ.
private struct NPairCaution: View {
    let k: PairCaution
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                Text(k.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                NLevel(l: k.level)
            }
            Text(k.text).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 4) {
                Text("Cách làm").font(LAType.labelStrong).foregroundColor(LAColor.ink)
                Text(k.tip).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
            .padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
            Text(k.basis).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
        }
        .card()
    }
}

private struct NPairDeepCard: View {
    let p: DeepPairCard
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                Text(p.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink).frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                if let l = p.level { NLevel(l: l) }
            }
            Text(p.text).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            if !p.items.isEmpty { NBullets(items: p.items) }
            if !p.acts.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Việc hai người làm được").font(LAType.labelStrong).foregroundColor(LAColor.ink)
                    NBullets(items: p.acts)
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
            }
            if !p.basis.isEmpty { NBasis(text: p.basis) }
        }
        .card()
    }
}
