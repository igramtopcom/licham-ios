import SwiftUI
import LichAmCore

// Bộ phận dùng chung của tab Tiện ích, theo Android (HubTone, HubGrid, Lacquer, LacGlyph): màu nhóm, ô icon sơn mài,
// ấn nhóm, chỉ vàng, thẻ nhóm, đầu sơn mài có mây lành.

// MARK: - Path SVG

/// Đọc path SVG (M L H V C S Q T A Z, hoa và thường) thành Path. Có bộ nhớ đệm: icon vẽ lại không phải đọc lại.
enum SVGPath {
    private static var cache: [String: Path] = [:]

    static func parse(_ d: String) -> Path {
        if let p = cache[d] { return p }
        let p = build(d)
        cache[d] = p
        return p
    }

    private struct Scan {
        let c: [UInt8]
        var i = 0
        mutating func skip() { while i < c.count, c[i] == 32 || c[i] == 44 || c[i] == 9 || c[i] == 10 || c[i] == 13 { i += 1 } }
        mutating func hasNumber() -> Bool {
            skip()
            guard i < c.count else { return false }
            let ch = c[i]
            return (ch >= 48 && ch <= 57) || ch == 45 || ch == 43 || ch == 46
        }
        mutating func num() -> CGFloat {
            skip()
            let s = i
            if i < c.count, c[i] == 45 || c[i] == 43 { i += 1 }
            var dot = false
            while i < c.count {
                let ch = c[i]
                if ch >= 48 && ch <= 57 { i += 1 } else if ch == 46 && !dot { dot = true; i += 1 } else { break }
            }
            if i < c.count, c[i] == 101 || c[i] == 69 {
                i += 1
                if i < c.count, c[i] == 45 || c[i] == 43 { i += 1 }
                while i < c.count, c[i] >= 48 && c[i] <= 57 { i += 1 }
            }
            return CGFloat(Double(String(decoding: c[s..<i], as: UTF8.self)) ?? 0)
        }
        /// Cờ của lệnh cung: một chữ số 0/1, có thể viết liền ("011").
        mutating func flag() -> Bool {
            skip()
            guard i < c.count else { return false }
            let v = c[i] == 49
            i += 1
            return v
        }
    }

    private static func build(_ d: String) -> Path {
        var s = Scan(c: Array(d.utf8))
        var p = Path()
        var cur = CGPoint.zero, start = CGPoint.zero
        var lastC: CGPoint? = nil, lastQ: CGPoint? = nil
        var cmd: UInt8 = 0
        while true {
            s.skip()
            guard s.i < s.c.count else { break }
            let ch = s.c[s.i]
            let isLetter = (ch >= 65 && ch <= 90) || (ch >= 97 && ch <= 122)
            if isLetter { cmd = ch; s.i += 1 } else if cmd == 0 || cmd == 90 || cmd == 122 { break }
            let rel = cmd >= 97
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { rel ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y) }
            var nextC: CGPoint? = nil, nextQ: CGPoint? = nil
            switch cmd | 0x20 {
            case 109: // m
                let q = pt(s.num(), s.num())
                p.move(to: q); cur = q; start = q
                cmd = rel ? 108 : 76 // cặp số tiếp theo là lệnh L
            case 108: // l
                let q = pt(s.num(), s.num())
                p.addLine(to: q); cur = q
            case 104: // h
                let x = s.num()
                cur = CGPoint(x: rel ? cur.x + x : x, y: cur.y); p.addLine(to: cur)
            case 118: // v
                let y = s.num()
                cur = CGPoint(x: cur.x, y: rel ? cur.y + y : y); p.addLine(to: cur)
            case 99: // c
                let c1 = pt(s.num(), s.num()), c2 = pt(s.num(), s.num()), e = pt(s.num(), s.num())
                p.addCurve(to: e, control1: c1, control2: c2); cur = e; nextC = c2
            case 115: // s
                let c1 = lastC.map { CGPoint(x: 2 * cur.x - $0.x, y: 2 * cur.y - $0.y) } ?? cur
                let c2 = pt(s.num(), s.num()), e = pt(s.num(), s.num())
                p.addCurve(to: e, control1: c1, control2: c2); cur = e; nextC = c2
            case 113: // q
                let c1 = pt(s.num(), s.num()), e = pt(s.num(), s.num())
                p.addQuadCurve(to: e, control: c1); cur = e; nextQ = c1
            case 116: // t
                let c1 = lastQ.map { CGPoint(x: 2 * cur.x - $0.x, y: 2 * cur.y - $0.y) } ?? cur
                let e = pt(s.num(), s.num())
                p.addQuadCurve(to: e, control: c1); cur = e; nextQ = c1
            case 97: // a
                let rx = s.num(), ry = s.num(), rot = s.num()
                let large = s.flag(), sweep = s.flag()
                let e = pt(s.num(), s.num())
                arc(&p, from: cur, rx: rx, ry: ry, deg: rot, large: large, sweep: sweep, to: e); cur = e
            case 122: // z
                p.closeSubpath(); cur = start
            default:
                return p
            }
            lastC = nextC; lastQ = nextQ
            if cmd == 90 || cmd == 122 { continue }
            if !s.hasNumber() { continue }
        }
        return p
    }

    /// Cung elip của SVG đổi ra các đoạn Bézier bậc ba (mỗi đoạn tối đa 90°), theo phụ lục F.6 của đặc tả SVG.
    private static func arc(_ p: inout Path, from p0: CGPoint, rx rx0: CGFloat, ry ry0: CGFloat, deg: CGFloat, large: Bool, sweep: Bool, to p1: CGPoint) {
        if p0 == p1 { return }
        var rx = abs(rx0), ry = abs(ry0)
        if rx == 0 || ry == 0 { p.addLine(to: p1); return }
        let phi = deg * .pi / 180, cp = cos(phi), sp = sin(phi)
        let dx = (p0.x - p1.x) / 2, dy = (p0.y - p1.y) / 2
        let x1 = cp * dx + sp * dy, y1 = -sp * dx + cp * dy
        let lam = (x1 * x1) / (rx * rx) + (y1 * y1) / (ry * ry)
        if lam > 1 { let k = lam.squareRoot(); rx *= k; ry *= k }
        let num = rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1
        let den = rx * rx * y1 * y1 + ry * ry * x1 * x1
        var coef = den == 0 ? 0 : max(0, num / den).squareRoot()
        if large == sweep { coef = -coef }
        let cxp = coef * rx * y1 / ry, cyp = -coef * ry * x1 / rx
        let cx = cp * cxp - sp * cyp + (p0.x + p1.x) / 2
        let cy = sp * cxp + cp * cyp + (p0.y + p1.y) / 2
        func ang(_ ux: CGFloat, _ uy: CGFloat, _ vx: CGFloat, _ vy: CGFloat) -> CGFloat { atan2(ux * vy - uy * vx, ux * vx + uy * vy) }
        let ux = (x1 - cxp) / rx, uy = (y1 - cyp) / ry, vx = (-x1 - cxp) / rx, vy = (-y1 - cyp) / ry
        var th = ang(1, 0, ux, uy)
        var dth = ang(ux, uy, vx, vy)
        if !sweep && dth > 0 { dth -= 2 * .pi } else if sweep && dth < 0 { dth += 2 * .pi }
        let n = max(1, Int(ceil(abs(dth) / (.pi / 2) - 0.001)))
        let seg = dth / CGFloat(n)
        let t = 4 / 3 * tan(seg / 4)
        func map(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: cx + rx * x * cp - ry * y * sp, y: cy + rx * x * sp + ry * y * cp)
        }
        for k in 0..<n {
            let c1 = cos(th), s1 = sin(th), c2 = cos(th + seg), s2 = sin(th + seg)
            let end = k == n - 1 ? p1 : map(c2, s2)
            p.addCurve(to: end, control1: map(c1 - t * s1, s1 + t * c1), control2: map(c2 + t * s2, s2 - t * c2))
            th += seg
        }
    }
}

// MARK: - Màu nhóm

/// Vai trò một lớp của icon sơn mài: M vàng thếp, P cẩn trứng, K nét khắc màu nền, G nét vàng, S son, SL nét son,
/// H lỗ khoét màu nền, E nét kem, GT nét vàng mảnh.
enum LacRole { case M, P, K, G, S, SL, H, E, GT }

let HubCream = Color(hex: 0xFFF3D6)
let HubGold = Color(hex: 0xE8BE5A)

private func mixDyn(_ a: (UInt32, UInt32), _ b: (UInt32, UInt32), _ t: (CGFloat, CGFloat)) -> Color {
    func mix(_ x: UInt32, _ y: UInt32, _ k: CGFloat) -> UIColor {
        func ch(_ v: UInt32, _ s: UInt32) -> CGFloat { CGFloat((v >> s) & 0xFF) / 255 }
        func m(_ s: UInt32) -> CGFloat { ch(x, s) + (ch(y, s) - ch(x, s)) * k }
        return UIColor(red: m(16), green: m(8), blue: m(0), alpha: 1)
    }
    return Color(UIColor { $0.userInterfaceStyle == .dark ? mix(a.1, b.1, t.1) : mix(a.0, b.0, t.0) })
}

/// Sáu nhóm công cụ và màu từng nhóm (HubTone Android, chủ sản phẩm chốt 20/11/2026).
enum HubTone: CaseIterable {
    case ngay, thoCung, dong, phongThuy, giaDinh, chiem

    var label: String {
        switch self {
        case .ngay: return "Xem ngày tốt"
        case .phongThuy: return "Phong thủy"
        case .dong: return "Tử vi phương Đông"
        case .chiem: return "Chiêm tinh"
        case .giaDinh: return "Gia đình"
        case .thoCung: return "Thờ cúng & lễ tết"
        }
    }

    var desc: String {
        switch self {
        case .ngay: return "Chọn ngày tốt cho cưới hỏi, làm nhà, khai trương, đi xa"
        case .phongThuy: return "Hướng nhà, bếp, giường, bàn làm việc, bàn thờ; la bàn và thước Lỗ Ban"
        case .dong: return "Tử vi theo tuổi mỗi ngày, lá số tử vi, gieo quẻ Kinh Dịch"
        case .chiem: return "Bản đồ sao, cung hoàng đạo, thần số học"
        case .giaDinh: return "Xem tuổi hợp, đặt tên cho con"
        case .thoCung: return "Văn khấn, ngày giỗ, cúng sao giải hạn, tuổi xông đất"
        }
    }

    /// Tên ngắn trên thanh nhóm.
    var short: String {
        switch self {
        case .ngay: return "Xem ngày"
        case .thoCung: return "Thờ cúng"
        case .dong: return "Tử vi"
        case .phongThuy: return "Phong thủy"
        case .giaDinh: return "Gia đình"
        case .chiem: return "Chiêm tinh"
        }
    }

    private var hex: (UInt32, UInt32) {
        switch self {
        case .ngay: return (0x1B6A3E, 0x1E5E3A)
        case .phongThuy: return (0x3F5A6B, 0x3F5A6B)
        case .dong: return (0x7A5812, 0x84621A)
        case .chiem: return (0x1F2A55, 0x2E3B73)
        case .giaDinh: return (0xB01F33, 0xB8303F)
        case .thoCung: return (0x6B3A1C, 0x7A4328)
        }
    }

    /// Nền ô icon tô đặc.
    var fill: Color { LAColor.dyn(hex.0, hex.1) }

    /// Chữ nhấn theo nhóm.
    var ink: Color {
        switch self {
        case .ngay: return LAColor.acc
        case .phongThuy: return LAColor.dyn(0x3F5A6B, 0xA9C3D1)
        case .dong: return LAColor.dyn(0x7A5812, 0xE6C27A)
        case .chiem: return LAColor.dyn(0x1F2A55, 0xA9B8EE)
        case .giaDinh: return LAColor.dyn(0xB01F33, 0xF2A0A8)
        case .thoCung: return LAColor.dyn(0x6B3A1C, 0xE6B08E)
        }
    }

    /// Nền nhạt cho nút tông nhạt.
    var bg: Color { mixDyn((0xFFFDF8, 0x1F1D19), hex, (0.10, 0.22)) }

    /// Hình giữa ấn nhóm (vàng, son), lưới 48, tô chẵn lẻ.
    var sealGlyph: (String, String?) {
        switch self {
        case .ngay: return ("M13 12h22a4 4 0 0 1 4 4v20a4 4 0 0 1-4 4H13a4 4 0 0 1-4-4V16a4 4 0 0 1 4-4zM14 7h4v9h-4zM30 7h4v9h-4z",
                            "M24 22a5.5 5.5 0 1 0 0 11a5.5 5.5 0 1 0 0-11z")
        case .thoCung: return ("M6 26h36c-1 9-8 14-18 14S7 35 6 26zM15.8 11h2.8v15h-2.8zM22.6 9h2.8v17h-2.8zM29.4 11h2.8v15h-2.8z",
                               "M17.2 6.4a2.6 2.6 0 1 0 0 5.2a2.6 2.6 0 1 0 0-5.2zM24 4.4a2.6 2.6 0 1 0 0 5.2a2.6 2.6 0 1 0 0-5.2zM30.8 6.4a2.6 2.6 0 1 0 0 5.2a2.6 2.6 0 1 0 0-5.2z")
        case .dong: return ("M7 7h34v34H7zM17 17v14h14V17z", "M24 20.5a3.5 3.5 0 1 0 0 7a3.5 3.5 0 1 0 0-7z")
        case .phongThuy: return ("M24 24h8L24 44l-8-20z", "M24 4l8 20H16z")
        case .giaDinh: return ("M24 6l19 16h-5v18H10V22H5zM20.5 40V30h7v10z", nil)
        case .chiem: return ("M22.76 7.02A17 17 0 1 0 37.6 30.76A14 14 0 1 1 22.76 7.02z", nil)
        }
    }
}

// MARK: - Icon

/// Icon hai lớp kiểu nét (lưới 24): nét chính kem, nhấn vàng. Dùng khi chưa có bản sơn mài (Bản đồ sao, Tarot).
struct DuoIcon {
    var base: [String]
    var thin: [String] = []
    var accent: [String] = []
    var accentFill: [String] = []

    static let banDoSao = DuoIcon(
        base: ["M12 3.75a8.25 8.25 0 1 1 0 16.5a8.25 8.25 0 1 1 0-16.5z", "M3.75 12h3M17.25 12h3"],
        thin: ["M12 6.75a5.25 5.25 0 1 1 0 10.5a5.25 5.25 0 1 1 0-10.5z", "M12 3.75v3M12 17.25v3"],
        accentFill: ["M12 8.9L12.75 11.25L15.1 12L12.75 12.75L12 15.1L11.25 12.75L8.9 12L11.25 11.25z"])
    static let tarot = DuoIcon(
        base: ["M10.25 5.25h7a1.5 1.5 0 0 1 1.5 1.5v11.5a1.5 1.5 0 0 1-1.5 1.5h-7a1.5 1.5 0 0 1-1.5-1.5V6.75a1.5 1.5 0 0 1 1.5-1.5z",
               "M8.75 17.4L6.6 17.95a1.5 1.5 0 0 1-1.8-1.1L2.95 9.6a1.5 1.5 0 0 1 1.1-1.8L8.75 6.6"],
        accentFill: ["M13.75 9.4L14.45 11.8L16.85 12.5L14.45 13.2L13.75 15.6L13.05 13.2L10.65 12.5L13.05 11.8z"])
}

enum HubIcon {
    case lac(String)
    case duo(DuoIcon)

    /// Icon sơn mài của một việc xem ngày (PurposeIcons + SonMaiIcons Android).
    static func purpose(_ code: String) -> HubIcon {
        switch code {
        case "DAT_BEP": return .lac("Bep")
        case "KE_GIUONG": return .lac("Giuong")
        default:
            let name = "p_" + code.lowercased()
            return .lac(SonMai.all[name] != nil ? name : "p_check")
        }
    }
}

private enum LacInk {
    static let goldHi = Color(hex: 0xF2D27F)
    static let gold = Color(hex: 0xE4BC62)
    static let goldLo = Color(hex: 0xD9A94A)
    static let egg = Color(hex: 0xF4EAD3)
    static let son = Color(hex: 0xC8432F)
}

/// Vẽ icon sơn mài trên ô màu [tile]: vàng thếp chuyển sắc chéo, cẩn trứng, son. [onRed]: ô đỏ thì chi tiết son đổi sang kem.
struct LacGlyph: View {
    let name: String
    let tile: Color
    var onRed = false

    var body: some View {
        Canvas { ctx, size in
            let k = min(size.width, size.height) / 48
            ctx.scaleBy(x: k, y: k)
            let gold = GraphicsContext.Shading.linearGradient(Gradient(colors: [LacInk.goldHi, LacInk.gold, LacInk.goldLo]),
                                                              startPoint: CGPoint(x: 4, y: 4), endPoint: CGPoint(x: 44, y: 44))
            let son = GraphicsContext.Shading.color(onRed ? LacInk.egg : LacInk.son)
            let egg = GraphicsContext.Shading.color(LacInk.egg)
            let base = GraphicsContext.Shading.color(tile)
            func st(_ w: CGFloat) -> StrokeStyle { StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round) }
            for (r, d) in SonMai.all[name] ?? [] {
                let p = SVGPath.parse(d)
                switch r {
                case .M: ctx.fill(p, with: gold)
                case .P: ctx.fill(p, with: egg)
                case .S: ctx.fill(p, with: son)
                case .H: ctx.fill(p, with: base)
                case .K: ctx.stroke(p, with: base, style: st(2.2))
                case .G: ctx.stroke(p, with: gold, style: st(2.6))
                case .SL: ctx.stroke(p, with: son, style: st(2.6))
                case .E: ctx.stroke(p, with: egg, style: st(2.2))
                case .GT: ctx.stroke(p, with: gold, style: st(1.5))
                }
            }
        }
    }
}

/// Icon hai lớp kiểu nét trên lưới 24.
struct DuoGlyph: View {
    let icon: DuoIcon
    var line: Color = HubCream
    var accent: Color = HubGold

    var body: some View {
        Canvas { ctx, size in
            let k = min(size.width, size.height) / 24
            ctx.scaleBy(x: k, y: k)
            func st(_ w: CGFloat) -> StrokeStyle { StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round) }
            for d in icon.base { ctx.stroke(SVGPath.parse(d), with: .color(line), style: st(1.75)) }
            for d in icon.thin { ctx.stroke(SVGPath.parse(d), with: .color(line), style: st(1)) }
            for d in icon.accent { ctx.stroke(SVGPath.parse(d), with: .color(accent), style: st(1.75)) }
            for d in icon.accentFill { ctx.fill(SVGPath.parse(d), with: .color(accent)) }
        }
    }
}

/// Ô icon kiểu sơn mài: nền tô đặc màu nhóm, ánh sáng nhẹ phía trên, viền chỉ vàng mảnh bên trong.
struct AppIcon: View {
    let icon: HubIcon
    let tone: HubTone
    var box: CGFloat = 56
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let r = box * 0.29
        let dark = scheme == .dark
        ZStack {
            RoundedRectangle(cornerRadius: r, style: .continuous).fill(tone.fill)
            RoundedRectangle(cornerRadius: r, style: .continuous)
                .fill(LinearGradient(colors: [Color.white.opacity(0.09), .clear, Color.black.opacity(0.12)], startPoint: .top, endPoint: .bottom))
            RoundedRectangle(cornerRadius: r - 3, style: .continuous).stroke(HubGold.opacity(dark ? 0.6 : 0.42), lineWidth: 1).padding(3)
            if dark { RoundedRectangle(cornerRadius: r, style: .continuous).stroke(HubCream.opacity(0.16), lineWidth: 1) }
            switch icon {
            case .lac(let name):
                LacGlyph(name: name, tile: tone.fill, onRed: tone == .giaDinh).frame(width: box * 0.70, height: box * 0.70)
            case .duo(let d):
                DuoGlyph(icon: d, accent: tone == .dong || tone == .thoCung ? HubCream.opacity(0.8) : HubGold)
                    .frame(width: box * 0.54, height: box * 0.54)
            }
        }
        .frame(width: box, height: box)
        .accessibilityHidden(true)
    }
}

/// Ấn tròn nhỏ của nhóm: lòng sơn mài màu nhóm, viền vàng đôi, giữa là hình vàng riêng của nhóm.
struct GroupSeal: View {
    let tone: HubTone
    var body: some View {
        let fill = tone.fill
        let glyph = tone.sealGlyph
        ZStack {
            Circle().fill(fill)
            Circle().fill(LinearGradient(colors: [Color.white.opacity(0.1), Color.black.opacity(0.12)], startPoint: .top, endPoint: .bottom))
            Circle().inset(by: 1).stroke(HubGold, lineWidth: 1.5)
            Circle().inset(by: 4.5).stroke(HubGold.opacity(0.5), lineWidth: 0.8)
            Canvas { ctx, size in
                let k = size.width / 48
                ctx.scaleBy(x: k, y: k)
                ctx.fill(SVGPath.parse(glyph.0), with: .color(HubGold), style: FillStyle(eoFill: true))
                if let s = glyph.1 { ctx.fill(SVGPath.parse(s), with: .color(LacInk.son), style: FillStyle(eoFill: true)) }
            }
            .frame(width: 21, height: 21)
        }
        .frame(width: 38, height: 38)
        .accessibilityHidden(true)
    }
}

/// Đường chỉ vàng mảnh, giữa có hạt thoi và hai chấm.
struct GoldRule: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let gold = scheme == .dark ? HubGold.opacity(0.55) : Color(hex: 0xC9A04A).opacity(0.7)
        Canvas { ctx, size in
            let y = size.height / 2, cx = size.width / 2
            var line = Path()
            line.move(to: CGPoint(x: 0, y: y)); line.addLine(to: CGPoint(x: cx - 16, y: y))
            line.move(to: CGPoint(x: cx + 16, y: y)); line.addLine(to: CGPoint(x: size.width, y: y))
            ctx.stroke(line, with: .color(gold), lineWidth: 1)
            var dia = Path()
            dia.move(to: CGPoint(x: cx, y: y - 3.4)); dia.addLine(to: CGPoint(x: cx + 3.4, y: y))
            dia.addLine(to: CGPoint(x: cx, y: y + 3.4)); dia.addLine(to: CGPoint(x: cx - 3.4, y: y)); dia.closeSubpath()
            ctx.fill(dia, with: .color(gold))
            for x in [cx - 9, cx + 9] { ctx.fill(Path(ellipseIn: CGRect(x: x - 1.2, y: y - 1.2, width: 2.4, height: 2.4)), with: .color(gold)) }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}

// MARK: - Sơn mài

/// Nền sơn mài: màu đặc chuyển sắc rất nhẹ, mây lành mờ góc phải, khung chỉ vàng lùi vào trong có hạt thoi giữa cạnh trên, dưới.
struct LacquerBackground: View {
    let fill: Color
    var corner: CGFloat = 24
    var clouds = true

    var body: some View {
        ZStack {
            fill
            LinearGradient(colors: [Color.white.opacity(0.07), .clear, Color.black.opacity(0.18)], startPoint: .top, endPoint: .bottom)
            Canvas { ctx, size in
                let w = size.width, h = size.height
                if clouds {
                    for (fx, fy, fs) in [(0.80, 0.40, 0.17), (0.94, 0.80, 0.11), (0.63, 0.86, 0.085)] as [(CGFloat, CGFloat, CGFloat)] {
                        cloud(&ctx, CGPoint(x: w * fx, y: h * fy), h * fs)
                    }
                }
                let i: CGFloat = 7, r = max(4, corner - i)
                ctx.stroke(Path(roundedRect: CGRect(x: i, y: i, width: w - 2 * i, height: h - 2 * i), cornerRadius: r), with: .color(HubGold.opacity(0.42)), lineWidth: 1)
                for (y, top) in [(i, true), (h - i, false)] {
                    let cx = w / 2
                    ctx.fill(Path(CGRect(x: cx - 13, y: y - 2, width: 26, height: 4)), with: .color(fill))
                    ctx.fill(Path(CGRect(x: cx - 13, y: y - 2, width: 26, height: 4)), with: .color(top ? Color.white.opacity(0.07) : Color.black.opacity(0.18)))
                    var dia = Path()
                    dia.move(to: CGPoint(x: cx, y: y - 3.6)); dia.addLine(to: CGPoint(x: cx + 3.6, y: y))
                    dia.addLine(to: CGPoint(x: cx, y: y + 3.6)); dia.addLine(to: CGPoint(x: cx - 3.6, y: y)); dia.closeSubpath()
                    ctx.fill(dia, with: .color(HubGold.opacity(0.9)))
                    for x in [cx - 9, cx + 9] { ctx.fill(Path(ellipseIn: CGRect(x: x - 1.2, y: y - 1.2, width: 2.4, height: 2.4)), with: .color(HubGold.opacity(0.7))) }
                }
            }
        }
    }

    /// Mây cụm có đuôi cuộn, như hoa văn chạm gỗ đình làng.
    private func cloud(_ ctx: inout GraphicsContext, _ c: CGPoint, _ s: CGFloat) {
        var p = Path()
        func arc(_ center: CGPoint, _ r: CGFloat, _ a0: Double, _ a1: Double) {
            p.move(to: CGPoint(x: center.x + r * CGFloat(cos(a0 * .pi / 180)), y: center.y + r * CGFloat(sin(a0 * .pi / 180))))
            p.addArc(center: center, radius: r, startAngle: .degrees(a0), endAngle: .degrees(a1), clockwise: false)
        }
        arc(c, s, 180, 360)
        arc(CGPoint(x: c.x - 1.45 * s, y: c.y), 0.55 * s, 180, 360)
        arc(CGPoint(x: c.x + 1.6 * s, y: c.y), 0.62 * s, 180, 360)
        p.move(to: CGPoint(x: c.x - 2.0 * s, y: c.y)); p.addLine(to: CGPoint(x: c.x + 2.22 * s, y: c.y))
        arc(CGPoint(x: c.x - 0.2 * s + 0.35 * s, y: c.y - 0.75 * s + 0.35 * s), 0.35 * s, 90, 360)
        arc(CGPoint(x: c.x - 1.75 * s + 0.25 * s, y: c.y - 0.45 * s + 0.25 * s), 0.25 * s, 0, 200)
        ctx.stroke(p, with: .color(HubCream.opacity(0.11)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
    }
}

/// Ấn tròn trên nền sơn mài: lòng sáng hơn nền một chút, viền vàng đôi, 24 vạch khắc giữa hai viền.
struct LacquerSeal<C: View>: View {
    let fill: Color
    let size: CGFloat
    @ViewBuilder let content: () -> C

    var body: some View {
        ZStack {
            Circle().fill(fill)
            Circle().fill(RadialGradient(colors: [Color.white.opacity(0.16), Color.black.opacity(0.10)], center: .center, startRadius: 0, endRadius: size / 2))
            Canvas { ctx, sz in
                let r = sz.width / 2, c = CGPoint(x: r, y: r)
                ctx.stroke(Path(ellipseIn: CGRect(x: 1.2, y: 1.2, width: sz.width - 2.4, height: sz.width - 2.4)), with: .color(HubGold), lineWidth: 2)
                let inner = r - 9
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - inner, y: c.y - inner, width: 2 * inner, height: 2 * inner)), with: .color(HubGold.opacity(0.55)), lineWidth: 0.8)
                for i in 0..<24 {
                    let a = Double(i) * 15 * .pi / 180
                    let r1 = inner + 2, r2 = r - 4 - (i % 2 == 0 ? 0 : 1.5)
                    var t = Path()
                    t.move(to: CGPoint(x: c.x + r1 * CGFloat(sin(a)), y: c.y - r1 * CGFloat(cos(a))))
                    t.addLine(to: CGPoint(x: c.x + r2 * CGFloat(sin(a)), y: c.y - r2 * CGFloat(cos(a))))
                    ctx.stroke(t, with: .color(HubGold.opacity(i % 6 == 0 ? 0.9 : 0.45)), lineWidth: 1)
                }
            }
            content()
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

// MARK: - Ô và thẻ

/// Một mục trong lưới: tên ngắn (có thể xuống dòng bằng \n), icon, nhóm; [desc] một dòng mô tả; [soon] = sắp có trên iPhone.
struct HubCell: Identifiable {
    let key: String
    let tone: HubTone
    let icon: HubIcon
    let label: String
    var desc: String? = nil
    var soon = false
    var action: () -> Void = {}
    var id: String { key }
}

extension View {
    /// Bóng thẻ nhẹ trên nền giấy (nền tối không đổ bóng).
    func hubShadow(_ scheme: ColorScheme) -> some View {
        shadow(color: Color.black.opacity(scheme == .dark ? 0 : 0.06), radius: 8, x: 0, y: 2)
    }
}

/// Ô trong lưới: icon trên, tên dưới (tối đa 2 dòng). Sắp có: mờ, có nhãn nhỏ.
struct IconCell: View {
    let cell: HubCell
    var lines = 2
    var body: some View {
        Button(action: cell.action) {
            VStack(spacing: 6) {
                AppIcon(icon: cell.icon, tone: cell.tone).opacity(cell.soon ? 0.45 : 1)
                Text(cell.label + String(repeating: "\n", count: max(0, lines - 1 - cell.label.filter { $0 == "\n" }.count)))
                    .font(LAType.label).foregroundColor(cell.soon ? LAColor.ink2 : LAColor.ink)
                    .multilineTextAlignment(.center).lineLimit(2)
                if cell.soon { Text("Sắp có").font(LAType.label).foregroundColor(LAColor.ink3) }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8).padding(.horizontal, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(cell.soon)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(cell.label.replacingOccurrences(of: "\n", with: " ") + (cell.soon ? ", sắp có" : ""))
        .accessibilityAddTraits(cell.soon ? AccessibilityTraits() : .isButton)
    }
}

/// Dòng một mục (chữ rất lớn, hoặc nhóm ít mục có mô tả): icon, tên, mũi tên.
struct CellRow: View {
    let cell: HubCell
    var body: some View {
        Button(action: cell.action) {
            HStack(spacing: 12) {
                AppIcon(icon: cell.icon, tone: cell.tone, box: 52)
                VStack(alignment: .leading, spacing: 2) {
                    Text(cell.label.replacingOccurrences(of: "\n", with: " ")).font(LAType.bodyStrong).foregroundColor(LAColor.ink)
                    if let d = cell.desc { Text(d).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
                }
                Spacer(minLength: 4)
                if cell.soon { Text("Sắp có").font(LAType.label).foregroundColor(LAColor.ink2) }
                else { Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(LAColor.ink3) }
            }
            .padding(.vertical, 6).frame(minHeight: 60)
            .opacity(cell.soon ? 0.6 : 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(cell.soon)
        .accessibilityElement(children: .combine)
    }
}

/// Lưới icon 3 cột (chữ lớn: 2 cột; chữ rất lớn: danh sách).
struct IconGrid: View {
    let cells: [HubCell]
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        if dts >= .xxxLarge || (cells.count <= 2 && cells.allSatisfy { $0.desc != nil }) {
            VStack(spacing: 0) { ForEach(cells) { CellRow(cell: $0) } }.padding(.horizontal, 16)
        } else {
            let cols = dts >= .xxLarge ? 2 : 3
            VStack(spacing: 6) {
                ForEach(Array(stride(from: 0, to: cells.count, by: cols)), id: \.self) { i in
                    let row = Array(cells[i..<min(i + cols, cells.count)])
                    let lines = row.contains { $0.label.contains("\n") || $0.label.count > 12 } ? 2 : 1
                    HStack(alignment: .top, spacing: 2) {
                        ForEach(row) { IconCell(cell: $0, lines: lines) }
                        ForEach(0..<(cols - row.count), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
                    }
                }
            }
            .padding(.horizontal, 6)
        }
    }
}

/// Nhãn nhóm con trong một danh mục.
struct SubLabel: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(LAType.labelStrong).foregroundColor(LAColor.ink2)
            .padding(.horizontal, 16).padding(.top, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Thẻ một danh mục trên nền giấy: ấn nhóm, tên và mô tả, chỉ vàng, rồi lưới icon.
struct CategoryCard<C: View>: View {
    let tone: HubTone
    @ViewBuilder let content: () -> C
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var dts

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                GroupSeal(tone: tone)
                VStack(alignment: .leading, spacing: 2) {
                    Text(tone.label).font(LAType.emphasis).foregroundColor(LAColor.ink)
                    if dts < .xxLarge { Text(tone.desc).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true) }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            GoldRule().padding(.horizontal, 16).padding(.vertical, 4)
            content()
        }
        .padding(.top, 16).padding(.bottom, 14)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LAColor.paper))
        .hubShadow(scheme)
    }
}

/// Một công cụ ở mục "Hôm nay", kèm thông tin của hôm nay.
struct FeaturedTile: View {
    let tone: HubTone
    let icon: HubIcon
    let title: String
    let live: String
    let sub: String
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                AppIcon(icon: icon, tone: tone, box: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text(live).font(LAType.labelStrong).foregroundColor(tone.ink).lineLimit(2)
                    Text(sub).font(LAType.label).foregroundColor(LAColor.ink2).lineLimit(2)
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 148, maxHeight: .infinity, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(LAColor.paper))
            .hubShadow(scheme)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}
