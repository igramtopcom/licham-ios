import SwiftUI
import LichAmCore

/// Tông nâu đồng của Gieo quẻ (LunarTone Android): nút, chữ liên kết, viền nhấn đều nâu đồng.
enum GQ {
    static let acc = LAColor.lunar
    static let fill = LAColor.lunar
    static let on = LAColor.dyn(0xFFFFFF, 0x1F1D19)
    static let container = LAColor.dyn(0xF5EAD3, 0x473B23)
    static let line = LAColor.dyn(0x926A31, 0xC09F62)
    /// Đỏ son con dấu, hào động: nền tối đỏ sáng hơn cho đủ tương phản.
    static let seal = LAColor.dyn(0xA8352A, 0xE06A4E)
    static let tone = Tone(acc: acc, accFill: fill, accContainer: container, solar: LAColor.solar, bind: LAColor.bind, thread: nil)
}

/// Bảng màu sơn mài cho cảnh thờ (LacPalette Android); nền tối không đảo màu, chỉ hạ độ chói.
struct LacPalette {
    let then0: Color, then1: Color, son: Color, vang: Color, men: Color, nau: Color
    let tre: Color, tre2: Color, tre3: Color, ink: Color, glow: Color, la: Color, cau: Color
    let dark: Bool

    static func of(_ scheme: ColorScheme) -> LacPalette { scheme == .dark ? dark_ : light }
    private static let light = LacPalette(
        then0: Color(hex: 0x3A2216), then1: Color(hex: 0x1E110A), son: Color(hex: 0xA8352A), vang: Color(hex: 0xC9A24A), men: Color(hex: 0xEFE3C8),
        nau: Color(hex: 0x7A4A22), tre: Color(hex: 0xC9A86A), tre2: Color(hex: 0xA9864A), tre3: Color(hex: 0xE6D3A8), ink: Color(hex: 0x2A1A10),
        glow: Color(hex: 0xF3EDDF), la: Color(hex: 0x4F6B3A), cau: Color(hex: 0xB9A04A), dark: false)
    private static let dark_ = LacPalette(
        then0: Color(hex: 0x2A180F), then1: Color(hex: 0x140B06), son: Color(hex: 0x9A2F25), vang: Color(hex: 0xB8954E), men: Color(hex: 0xD9CCB0),
        nau: Color(hex: 0x8E5C30), tre: Color(hex: 0xB39458), tre2: Color(hex: 0x8E7040), tre3: Color(hex: 0xCDBB92), ink: Color(hex: 0x1A0F09),
        glow: Color(hex: 0xD9CCB0), la: Color(hex: 0x46603A), cau: Color(hex: 0xA38E45), dark: true)
}

private func ln(_ a: CGPoint, _ b: CGPoint) -> Path { var p = Path(); p.move(to: a); p.addLine(to: b); return p }
private func oval(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path { Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: 2 * rx, height: 2 * ry)) }

/// Nền cảnh thờ sơn mài: nền then, khung chỉ vàng lùi 7, hạt thoi giữa cạnh trên dưới, mép án sơn son chỉ vàng (mặt án cách đáy 12).
struct GQShelf: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let p = LacPalette.of(scheme)
        Canvas { ctx, size in
            let w = size.width, h = size.height
            let r = min(14, w * 0.12)
            let bg = Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: r)
            ctx.fill(bg, with: .radialGradient(Gradient(colors: [p.then0, p.then1]), center: CGPoint(x: w * 0.42, y: h * 0.4), startRadius: 0, endRadius: max(w, h) * 0.78))
            if p.dark { ctx.stroke(bg, with: .color(Color(hex: 0xC9A24A).opacity(0.25)), lineWidth: 1) }
            let i: CGFloat = 7
            ctx.stroke(Path(roundedRect: CGRect(x: i, y: i, width: w - 2 * i, height: h - 2 * i), cornerRadius: max(2, r - 5)), with: .color(p.vang.opacity(0.8)), lineWidth: 0.75)
            let b: CGFloat = 2.6
            for y in [i, h - i] {
                var d = Path(); d.move(to: CGPoint(x: w / 2, y: y - b)); d.addLine(to: CGPoint(x: w / 2 + b, y: y))
                d.addLine(to: CGPoint(x: w / 2, y: y + b)); d.addLine(to: CGPoint(x: w / 2 - b, y: y)); d.closeSubpath()
                ctx.fill(d, with: .color(p.vang))
            }
            let m: CGFloat = 14, top = h - 12, bh: CGFloat = 6
            ctx.fill(Path(CGRect(x: m, y: top, width: w - 2 * m, height: bh)), with: .color(p.son))
            ctx.stroke(ln(CGPoint(x: m, y: top + 0.4), CGPoint(x: w - m, y: top + 0.4)), with: .color(p.vang), lineWidth: 0.75)
            ctx.stroke(ln(CGPoint(x: m, y: top + bh), CGPoint(x: w - m, y: top + bh)), with: .color(p.vang), lineWidth: 0.75)
            if p.dark { ctx.stroke(ln(CGPoint(x: m, y: top + 1.2), CGPoint(x: w - m, y: top + 1.2)), with: .color(.white.opacity(0.15)), lineWidth: 0.5) }
        }
        .accessibilityHidden(true)
    }
}

/// Ống xăm tre già: hai đốt, sớ tre mờ, hai chỉ vàng; bảy thẻ tre dẹt đầu son, xòe nhẹ. [jitter] 0..1 làm thẻ nảy khi lắc. 150 × 210.
struct GQTube: View {
    var jitter: CGFloat = 0
    var phase: CGFloat = 0
    @Environment(\.colorScheme) private var scheme
    private static let sticks: [(CGFloat, CGFloat)] = [(-11, 0.10), (-6, 0.06), (-2, 0.13), (3, 0.03), (7, 0.09), (11, 0.14), (-9, 0.16)]

    var body: some View {
        let p = LacPalette.of(scheme)
        Canvas { ctx, size in
            let w = size.width, h = size.height
            let cx = w / 2, rx = w * 0.19, ry = rx * 0.17
            let top = h * 0.38, bottom = h - ry
            let sw = w * 0.034
            for (i, s) in Self.sticks.enumerated() {
                let bounce = jitter * h * 0.05 * CGFloat(sin(Double(phase) * 6.28 + Double(i) * 1.7))
                let y0 = h * s.1 - bounce
                var c = ctx
                c.translateBy(x: cx, y: h * 0.72); c.rotate(by: .degrees(Double(s.0))); c.translateBy(x: -cx, y: -h * 0.72)
                c.fill(Path(CGRect(x: cx - sw / 2, y: y0, width: sw, height: top + 12 - y0)), with: .color(p.tre3))
                c.fill(Path(CGRect(x: cx - sw / 2, y: y0, width: sw, height: h * 0.042)), with: .color(p.son))
            }
            ctx.fill(oval(cx, top, rx, ry), with: .color(p.ink))
            // Đáy và miệng ống là elip dẹt: vẽ thân rồi đè elip miệng.
            var c2 = ctx
            c2.clip(to: Path(CGRect(x: 0, y: top, width: w, height: h)))
            c2.fill(Path(CGRect(x: cx - rx, y: top, width: 2 * rx, height: bottom - top)), with: .color(p.tre))
            c2.fill(oval(cx, bottom, rx, ry), with: .color(p.tre))
            for f in [-0.56, 0.36, 0.68] as [CGFloat] {
                ctx.stroke(ln(CGPoint(x: cx + rx * f, y: top + ry * 2), CGPoint(x: cx + rx * f, y: bottom - ry)), with: .color(p.tre2.opacity(0.35)), lineWidth: 0.7)
            }
            ctx.stroke(ln(CGPoint(x: cx - rx * 0.68, y: top + ry * 2), CGPoint(x: cx - rx * 0.68, y: bottom - ry)), with: .color(p.glow.opacity(0.3)), lineWidth: 1)
            func ring(_ y: CGFloat, _ color: Color, _ width: CGFloat) {
                var a = Path()
                a.addArc(center: .zero, radius: 1, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
                ctx.stroke(a.applying(CGAffineTransform(a: rx, b: 0, c: 0, d: ry, tx: cx, ty: y)), with: .color(color), lineWidth: width)
            }
            for f in [0.4, 0.72] as [CGFloat] {
                let y = top + (bottom - top) * f
                ring(y, p.tre2, 2); ring(y - 1.6, p.glow.opacity(0.25), 0.7)
            }
            ring(top + (bottom - top) * 0.07, p.vang, 1.2)
            ring(top + (bottom - top) * 0.92, p.vang, 1.2)
            ctx.stroke(oval(cx, top, rx, ry), with: .color(p.vang), lineWidth: 1.2)
        }
        .frame(width: 150, height: 210)
    }
}

/// Vẽ hình quẻ 6 hào (hào 6 trên cùng) trong khung rộng [barW]; [count] hào đã có, phần còn lại khung nét đứt.
func gqDrawHex(_ ctx: inout GraphicsContext, lines: [Bool], moving: Set<Int>, color: Color, pending: Color, barH: CGFloat, gap: CGFloat,
               split: CGFloat, barW: CGFloat, appear: CGFloat = 1, marker: Color? = nil) {
    var y: CGFloat = 0
    for i in stride(from: 5, through: 0, by: -1) {
        if i == 2 { y += split }
        let top = y
        if i >= lines.count {
            ctx.stroke(Path(roundedRect: CGRect(x: 1, y: top + 1, width: barW - 2, height: barH - 2), cornerRadius: barH / 4),
                       with: .color(pending), style: StrokeStyle(lineWidth: 1.5, dash: [5, 3.5]))
        } else {
            gqDrawBar(&ctx, yang: lines[i], x: 0, y: top, w: barW, h: barH, frac: i == lines.count - 1 ? appear : 1, color: color)
            if moving.contains(i + 1) && (i != lines.count - 1 || appear >= 1) {
                gqDrawMark(&ctx, yang: lines[i], x: barW + barH * 1.3, y: top + barH / 2, h: barH, color: marker ?? color)
            }
        }
        y += barH + gap
    }
}

func gqDrawBar(_ ctx: inout GraphicsContext, yang: Bool, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, frac: CGFloat, color: Color) {
    let seg = w * 0.43, total = w * frac
    if yang { ctx.fill(Path(roundedRect: CGRect(x: x, y: y, width: total, height: h), cornerRadius: h / 4), with: .color(color)) }
    else {
        ctx.fill(Path(roundedRect: CGRect(x: x, y: y, width: min(seg, total), height: h), cornerRadius: h / 4), with: .color(color))
        if total > w - seg { ctx.fill(Path(roundedRect: CGRect(x: x + w - seg, y: y, width: total - (w - seg), height: h), cornerRadius: h / 4), with: .color(color)) }
    }
}

/// Dấu hào động: ○ lão dương, × lão âm.
func gqDrawMark(_ ctx: inout GraphicsContext, yang: Bool, x: CGFloat, y: CGFloat, h: CGFloat, color: Color) {
    let r = h * 0.62
    if yang { ctx.stroke(oval(x, y, r, r), with: .color(color), lineWidth: h * 0.22) }
    else {
        let d = r * 0.7071
        var p = Path()
        p.move(to: CGPoint(x: x - d, y: y - d)); p.addLine(to: CGPoint(x: x + d, y: y + d))
        p.move(to: CGPoint(x: x + d, y: y - d)); p.addLine(to: CGPoint(x: x - d, y: y + d))
        ctx.stroke(p, with: .color(color), lineWidth: h * 0.24)
    }
}

/// Hình quẻ cỡ nhỏ trong lời quẻ (nâu đồng), có chỗ cho dấu hào động.
struct GQHexGlyph: View {
    let lines: [Bool]
    var moving: Set<Int> = []
    var barW: CGFloat = 96
    var barH: CGFloat = 10
    var gap: CGFloat = 7
    var body: some View {
        Canvas { ctx, _ in
            gqDrawHex(&ctx, lines: lines, moving: moving, color: LAColor.lunar, pending: LAColor.line, barH: barH, gap: gap, split: gap, barW: barW, marker: GQ.seal)
        }
        .frame(width: barW + barH * 2.6, height: barH * 6 + gap * 6)
        .accessibilityHidden(true)
    }
}

/// Thẻ xăm rơi ra: thanh tre dẹt đầu son cắt bằng; số, hình 6 hào, tên quẻ.
struct GQStickCard: View {
    let number: Int
    let name: String
    let lines: [Bool]
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let p = LacPalette.of(scheme)
        VStack(spacing: 0) {
            Rectangle().fill(p.son).frame(height: 12)
            VStack(spacing: 6) {
                Text("\(number)").font(LAType.greeting).foregroundColor(p.nau)
                Canvas { ctx, size in
                    gqDrawHex(&ctx, lines: lines, moving: [], color: p.nau, pending: p.nau, barH: 3.6, gap: 2.8, split: 4.5, barW: size.width)
                }
                .frame(width: 30, height: 40)
                Text(name).font(LAType.labelStrong).foregroundColor(p.nau).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
            }
            .padding(.top, 6).padding(.bottom, 10).padding(.horizontal, 4)
        }
        .frame(width: 62)
        .background(p.tre3)
        .clipShape(RoundedRectangle(cornerRadius: 3))
        .shadow(color: .black.opacity(0.3), radius: 4, y: 3)
    }
}

/// Đồng tiền Cảnh Hưng Thông Bảo (景興通寶): [back] mặt lưng trơn; mặt chữ 景 trên, 興 dưới, 通 phải, 寶 trái. Lỗ vuông.
struct GQCoin: View {
    let back: Bool
    let size: CGFloat
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let p = LacPalette.of(scheme)
        ZStack {
            Canvas { ctx, sz in
                let r = sz.width / 2, c = CGPoint(x: r, y: r), hole = r * 0.46
                var disc = Path(ellipseIn: CGRect(x: c.x - r * 0.97, y: c.y - r * 0.97, width: r * 1.94, height: r * 1.94))
                disc.addRect(CGRect(x: c.x - hole / 2, y: c.y - hole / 2, width: hole, height: hole))
                ctx.fill(disc, with: .color(p.vang), style: FillStyle(eoFill: true))
                ctx.stroke(oval(c.x, c.y, r * 0.94, r * 0.94), with: .color(p.nau), lineWidth: r * 0.07)
                ctx.stroke(oval(c.x, c.y, r * 0.8, r * 0.8), with: .color(p.nau.opacity(0.45)), lineWidth: r * 0.035)
                ctx.stroke(Path(CGRect(x: c.x - hole / 2, y: c.y - hole / 2, width: hole, height: hole)), with: .color(p.nau), lineWidth: r * 0.06)
            }
            if !back {
                let d = size / 2 * 0.6
                ForEach(Array([("景", CGSize(width: 0, height: -d)), ("興", CGSize(width: 0, height: d)), ("通", CGSize(width: d, height: 0)), ("寶", CGSize(width: -d, height: 0))].enumerated()), id: \.offset) { _, e in
                    Text(e.0).font(.system(size: size / 2 * 0.38, weight: .bold, design: .serif)).foregroundColor(p.ink).offset(e.1)
                }
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Đĩa gốm men rạn để xin âm dương. 200 × 60.
struct GQPlate: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let p = LacPalette.of(scheme)
        Canvas { ctx, size in
            let w = size.width, h = size.height
            let outer = Path(ellipseIn: CGRect(x: w * 0.04, y: h * 0.1, width: w * 0.92, height: h * 0.8))
            ctx.fill(outer, with: .color(p.men)); ctx.stroke(outer, with: .color(p.nau), lineWidth: 1.2)
            ctx.stroke(Path(ellipseIn: CGRect(x: w * 0.16, y: h * 0.22, width: w * 0.68, height: h * 0.52)), with: .color(p.nau.opacity(0.5)), lineWidth: 0.8)
            let cracks: [[(CGFloat, CGFloat)]] = [[(0.2, 0.45), (0.26, 0.55), (0.24, 0.68)], [(0.72, 0.3), (0.68, 0.45), (0.74, 0.55)], [(0.45, 0.78), (0.5, 0.7), (0.57, 0.76)]]
            for pts in cracks {
                var path = Path(); path.move(to: CGPoint(x: w * pts[0].0, y: h * pts[0].1))
                for q in pts.dropFirst() { path.addLine(to: CGPoint(x: w * q.0, y: h * q.1)) }
                ctx.stroke(path, with: .color(p.nau.opacity(0.18)), lineWidth: 0.6)
            }
        }
        .frame(width: 200, height: 60)
        .accessibilityHidden(true)
    }
}

/// Bát hương gốm hoa nâu, ba nén hương, một sợi khói trôi chậm; lá trầu, quả cau trên mặt án. [thick] khói đậm (rằm, mùng 1).
struct GQBurner: View {
    var thick = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: calm)) { tl in
            let ph = calm ? 0.3 : CGFloat(tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 4.8) / 4.8)
            Canvas { ctx, size in draw(&ctx, size, ph) }
        }
        .frame(width: 86, height: 83)
        .accessibilityHidden(true)
    }

    private func draw(_ ctx: inout GraphicsContext, _ size: CGSize, _ ph: CGFloat) {
        let p = LacPalette.of(scheme)
        let k = size.width / 98
        func o(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: (x - 238) * k, y: (y - 92) * k) }
        func ov(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: (cx - rx - 238) * k, y: (cy - ry - 92) * k, width: 2 * rx * k, height: 2 * ry * k))
        }
        func curve(_ pts: [CGFloat], close: Bool = false) -> Path {
            var path = Path(); path.move(to: o(pts[0], pts[1]))
            var i = 2
            while i + 5 < pts.count { path.addCurve(to: o(pts[i + 4], pts[i + 5]), control1: o(pts[i], pts[i + 1]), control2: o(pts[i + 2], pts[i + 3])); i += 6 }
            if close { path.closeSubpath() }
            return path
        }
        if !p.dark { ctx.fill(ov(270, 186, 17, 2.6), with: .color(.black.opacity(0.35))) }
        var smoke = Path()
        for s in 0...14 {
            let f = CGFloat(s) / 14
            let y = 121 - f * 26 - ph * 4
            let x = 270 + CGFloat(sin(Double(f * 5.5 + ph * 6.28))) * (1.2 + f * 2.6)
            if s == 0 { smoke.move(to: o(x, y)) } else { smoke.addLine(to: o(x, y)) }
        }
        ctx.stroke(smoke, with: .color(p.glow.opacity(thick ? 0.7 : 0.5)), style: StrokeStyle(lineWidth: 0.8, lineCap: .round))
        for (x, top) in [(263, 128), (270, 124), (277, 129)] as [(CGFloat, CGFloat)] {
            ctx.stroke(ln(o(x, 150), o(x, top)), with: .color(p.son), style: StrokeStyle(lineWidth: 1.4 * k, lineCap: .round))
            let e = o(x, top - 0.4)
            ctx.fill(Path(ellipseIn: CGRect(x: e.x - 1.3 * k, y: e.y - 1.3 * k, width: 2.6 * k, height: 2.6 * k)), with: .color(Color(hex: 0xE9A24A)))
        }
        var foot = Path(); foot.move(to: o(258, 182)); foot.addLine(to: o(282, 182)); foot.addLine(to: o(284, 186)); foot.addLine(to: o(256, 186)); foot.closeSubpath()
        ctx.fill(foot, with: .color(p.nau))
        var body = curve([246, 150, 246, 153, 247, 155, 249, 157, 243, 162, 242, 172, 248, 178, 251, 181, 254, 182, 258, 182])
        body.addLine(to: o(282, 182))
        body.addCurve(to: o(292, 178), control1: o(286, 182), control2: o(289, 181))
        body.addCurve(to: o(291, 157), control1: o(298, 172), control2: o(297, 162))
        body.addCurve(to: o(294, 150), control1: o(293, 155), control2: o(294, 153))
        body.closeSubpath()
        ctx.fill(body, with: .color(p.men))
        ctx.fill(ov(270, 150, 24, 4), with: .color(p.men))
        ctx.stroke(ov(270, 150, 24, 4), with: .color(p.nau), lineWidth: 1 * k)
        ctx.fill(ov(270, 150.6, 20, 2.6), with: .color(p.ink.opacity(0.55)))
        let band = StrokeStyle(lineWidth: 1.25 * k, lineCap: .round)
        ctx.stroke(curve([249, 158, 255, 161, 262, 162, 270, 162, 278, 162, 285, 161, 291, 158]), with: .color(p.nau), style: band)
        ctx.stroke(curve([247, 175, 253, 178, 261, 179, 270, 179, 279, 179, 287, 178, 293, 175]), with: .color(p.nau), style: band)
        for (x, y) in [(256, 168), (267, 169), (278, 168)] as [(CGFloat, CGFloat)] {
            ctx.fill(curve([x, y, x + 2, y - 4, x + 6, y - 4, x + 7, y, x + 6, y + 3, x + 2, y + 4, x, y], close: true), with: .color(p.nau.opacity(0.85)))
        }
        ctx.fill(curve([302, 183, 302, 179, 308.4, 177, 313.2, 179, 316.4, 177, 322.8, 178, 322.8, 181, 322.8, 184, 314.8, 186, 302, 183], close: true), with: .color(p.la))
        ctx.stroke(ln(o(303, 182.8), o(320, 182.8)), with: .color(p.glow.opacity(0.35)), lineWidth: 0.6 * k)
        ctx.fill(ov(329, 182.4, 3.8, 3.6), with: .color(p.cau))
        ctx.stroke(ln(o(329, 178.8), o(329, 177)), with: .color(p.la), lineWidth: 1.1 * k)
    }
}

/// Chậu Cây Phúc Lành theo giai đoạn (0..7) và loại cây (mai / đào). Hệ tọa độ 120 × 142.
struct GQPlant: View {
    let stage: Int
    let mai: Bool
    let width: CGFloat
    var grow: CGFloat = 1
    var drop: CGFloat? = nil
    @Environment(\.colorScheme) private var scheme

    private enum C {
        static let leaf = Color(hex: 0x4F6B3A), leaf2 = Color(hex: 0x6E8B4E), trunk = Color(hex: 0x5A3A20), soil = Color(hex: 0x3E2A1A)
        static let seed = Color(hex: 0xB88A4A), mai = Color(hex: 0xE0B24A), maiCenter = Color(hex: 0x8A5A10), maiBud = Color(hex: 0xA9B54A)
        static let dao = Color(hex: 0xE3A0A0), daoCenter = Color(hex: 0xA8352A), daoBud = Color(hex: 0xD98C9C)
        static let men = Color(hex: 0xEFE3C8), nau = Color(hex: 0x7A4A22), vang = Color(hex: 0xC9A24A)
    }
    private static let flowers: [(CGFloat, CGFloat)] = [(36, 63), (44, 70), (49, 61), (85, 52), (78, 59), (71, 50), (49, 39), (56, 45), (66, 34), (61, 28), (57, 57), (64, 71), (70, 62)]
    private static let buds: [(CGFloat, CGFloat)] = [(37, 63), (48, 62), (84, 52), (72, 50), (50, 40), (65, 34), (58, 57), (69, 63)]

    var body: some View {
        let dark = scheme == .dark
        Canvas { ctx, size in
            let k = size.width / 120
            ctx.scaleBy(x: k, y: k)
            pot(&ctx, shadow: !dark)
            var c = ctx
            let s = 0.8 + 0.2 * grow
            c.translateBy(x: 60, y: 104); c.scaleBy(x: s, y: s); c.translateBy(x: -60, y: -104)
            plant(&c)
            if let d = drop, d < 1 {
                let y = 8 + d * 92
                let a = d < 0.85 ? 1 : (1 - d) / 0.15
                var p = Path(); p.move(to: CGPoint(x: 60, y: y - 9))
                p.addCurve(to: CGPoint(x: 63, y: y + 3), control1: CGPoint(x: 64, y: y - 3), control2: CGPoint(x: 66, y: y))
                p.addCurve(to: CGPoint(x: 57, y: y + 3), control1: CGPoint(x: 61, y: y + 5), control2: CGPoint(x: 59, y: y + 5))
                p.addCurve(to: CGPoint(x: 60, y: y - 9), control1: CGPoint(x: 54, y: y), control2: CGPoint(x: 56, y: y - 3))
                ctx.fill(p, with: .color(Color(hex: 0x7FB2D9).opacity(Double(a))))
            }
        }
        .frame(width: width, height: width * 142 / 120)
        .accessibilityHidden(true)
    }

    private func leafShape(_ ctx: inout GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ deg: Double, _ c: Color = C.leaf) {
        var g = ctx
        g.translateBy(x: x, y: y); g.rotate(by: .degrees(deg))
        g.fill(Path(ellipseIn: CGRect(x: -r, y: -r * 0.5, width: r * 2, height: r)), with: .color(c))
    }
    private func blossom(_ ctx: inout GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat, _ petal: Color, _ center: Color) {
        for i in 0..<5 {
            let a = Double(i) * 2 * .pi / 5 - .pi / 2
            ctx.fill(oval(x + s * 0.9 * CGFloat(cos(a)), y + s * 0.9 * CGFloat(sin(a)), s * 0.62, s * 0.62), with: .color(petal))
        }
        ctx.fill(oval(x, y, s * 0.36, s * 0.36), with: .color(center))
    }
    private func pot(_ ctx: inout GraphicsContext, shadow: Bool) {
        if shadow { ctx.fill(Path(ellipseIn: CGRect(x: 30, y: 136, width: 60, height: 5)), with: .color(.black.opacity(0.3))) }
        var p = Path()
        p.move(to: CGPoint(x: 28, y: 108)); p.addLine(to: CGPoint(x: 92, y: 108)); p.addLine(to: CGPoint(x: 86, y: 136))
        p.addQuadCurve(to: CGPoint(x: 82, y: 138), control: CGPoint(x: 85, y: 138)); p.addLine(to: CGPoint(x: 38, y: 138))
        p.addQuadCurve(to: CGPoint(x: 34, y: 136), control: CGPoint(x: 35, y: 138)); p.closeSubpath()
        ctx.fill(p, with: .color(C.men))
        ctx.fill(Path(CGRect(x: 24, y: 102, width: 72, height: 7)), with: .color(C.men))
        ctx.stroke(Path(CGRect(x: 24, y: 102, width: 72, height: 7)), with: .color(C.nau), lineWidth: 1.2)
        ctx.stroke(ln(CGPoint(x: 31, y: 116), CGPoint(x: 89, y: 116)), with: .color(C.nau), lineWidth: 1.6)
        for x in [44, 56, 68] as [CGFloat] {
            let y: CGFloat = 124
            var l = Path(); l.move(to: CGPoint(x: x, y: y))
            l.addCurve(to: CGPoint(x: x + 7, y: y), control1: CGPoint(x: x + 2, y: y - 4), control2: CGPoint(x: x + 6, y: y - 4))
            l.addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: x + 6, y: y + 3), control2: CGPoint(x: x + 2, y: y + 4))
            ctx.fill(l, with: .color(C.nau.opacity(0.85)))
        }
        ctx.fill(Path(ellipseIn: CGRect(x: 28, y: 100, width: 64, height: 8)), with: .color(C.soil))
    }
    private func trunk(_ ctx: inout GraphicsContext) {
        var t = Path(); t.move(to: CGPoint(x: 60, y: 104))
        t.addCurve(to: CGPoint(x: 60, y: 76), control1: CGPoint(x: 55, y: 94), control2: CGPoint(x: 68, y: 86))
        t.addCurve(to: CGPoint(x: 60, y: 50), control1: CGPoint(x: 53, y: 68), control2: CGPoint(x: 64, y: 60))
        ctx.stroke(t, with: .color(C.trunk), style: StrokeStyle(lineWidth: 6.5, lineCap: .round))
        ctx.stroke(t, with: .color(C.vang.opacity(0.55)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
        let br: [[CGFloat]] = [[59, 80, 52, 76, 44, 74, 36, 64], [62, 64, 70, 62, 78, 60, 86, 52], [60, 54, 56, 50, 52, 46, 49, 39], [60, 51, 63, 44, 64, 38, 63, 29]]
        for b in br {
            var p = Path(); p.move(to: CGPoint(x: b[0], y: b[1]))
            p.addCurve(to: CGPoint(x: b[6], y: b[7]), control1: CGPoint(x: b[2], y: b[3]), control2: CGPoint(x: b[4], y: b[5]))
            ctx.stroke(p, with: .color(C.trunk), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
        }
    }
    private func cloud(_ ctx: inout GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ c: Color) {
        let h = w * 0.42
        var p = Path(); p.move(to: CGPoint(x: x, y: y))
        p.addCurve(to: CGPoint(x: x + w * 0.38, y: y - h * 0.62), control1: CGPoint(x: x + w * 0.05, y: y - h * 0.9), control2: CGPoint(x: x + w * 0.28, y: y - h * 1.15))
        p.addCurve(to: CGPoint(x: x + w * 0.8, y: y - h * 0.6), control1: CGPoint(x: x + w * 0.48, y: y - h * 1.37), control2: CGPoint(x: x + w * 0.76, y: y - h * 1.32))
        p.addCurve(to: CGPoint(x: x + w, y: y), control1: CGPoint(x: x + w * 0.96, y: y - h * 0.7), control2: CGPoint(x: x + w * 1.02, y: y - h * 0.05))
        p.closeSubpath()
        ctx.fill(p, with: .color(c))
    }
    private func stem(_ ctx: inout GraphicsContext, _ top: CGFloat, _ w: CGFloat, _ c: Color) {
        ctx.stroke(ln(CGPoint(x: 60, y: 104), CGPoint(x: 60, y: top)), with: .color(c), style: StrokeStyle(lineWidth: w, lineCap: .round))
    }
    private func plant(_ ctx: inout GraphicsContext) {
        let l = C.leaf, l2 = C.leaf2
        switch stage {
        case 0:
            ctx.fill(Path(ellipseIn: CGRect(x: 53, y: 96, width: 14, height: 9)), with: .color(C.seed))
        case 1:
            stem(&ctx, 90, 3, l); leafShape(&ctx, 54, 89, 7, -28, l2); leafShape(&ctx, 66, 89, 7, 28, l2)
        case 2:
            stem(&ctx, 76, 3.2, l); leafShape(&ctx, 50, 88, 10, -25); leafShape(&ctx, 70, 82, 10, 25); leafShape(&ctx, 60, 73, 7, -80, l2)
        case 3:
            stem(&ctx, 60, 4, C.trunk)
            leafShape(&ctx, 48, 90, 11, -25); leafShape(&ctx, 72, 84, 11, 25); leafShape(&ctx, 49, 74, 11, -30, l2); leafShape(&ctx, 71, 68, 11, 30, l2); leafShape(&ctx, 60, 57, 8, -85)
        case 4:
            trunk(&ctx)
            let ls: [(CGFloat, CGFloat, Double)] = [(35, 62, -30), (43, 69, 20), (86, 50, 30), (78, 57, -20), (49, 37, -60), (64, 28, -80), (55, 46, 40)]
            for (i, e) in ls.enumerated() { leafShape(&ctx, e.0, e.1, 9, e.2, i % 2 == 0 ? l : l2) }
        case 5:
            trunk(&ctx)
            cloud(&ctx, 24, 70, 30, l); cloud(&ctx, 70, 58, 30, l); cloud(&ctx, 40, 46, 26, l2); cloud(&ctx, 52, 36, 26, l2); cloud(&ctx, 46, 62, 22, l2)
        default:
            trunk(&ctx)
            leafShape(&ctx, 40, 70, 4.5, -30, l2); leafShape(&ctx, 80, 58, 4.5, 30, l2); leafShape(&ctx, 58, 33, 4, -70, l2)
            if stage == 6 {
                for (x, y) in Self.buds {
                    ctx.fill(Path(ellipseIn: CGRect(x: x - 2.6, y: y - 3.4, width: 5.2, height: 6.8)), with: .color(mai ? C.maiBud : C.daoBud))
                    ctx.fill(oval(x, y - 3, 1.5, 1.5), with: .color(mai ? C.mai : C.dao))
                }
            } else {
                for (x, y) in Self.flowers { blossom(&ctx, x, y, 4.4, mai ? C.mai : C.dao, mai ? C.maiCenter : C.daoCenter) }
                blossom(&ctx, 98, 96, 3.2, mai ? C.mai : C.dao, mai ? C.maiCenter : C.daoCenter)
            }
        }
    }
}

/// Ô chữ Hán sơn mài: nền nhóm Tử vi, chữ kem, viền chỉ vàng. [dim] chưa gặp; [soft] nền đồng nhạt, chữ nâu đồng.
struct GQHanTile: View {
    let text: String
    var size: CGFloat = 44
    var dim = false
    var font: CGFloat = 20
    var soft = false
    var body: some View {
        let r = size * 0.29
        ZStack {
            RoundedRectangle(cornerRadius: r).fill(dim ? LAColor.paper2 : soft ? GQ.container : HubTone.dong.fill)
            if !dim && !soft { RoundedRectangle(cornerRadius: r - 3).stroke(HubGold.opacity(0.45), lineWidth: 1).padding(3) }
            Text(text).font(.system(size: font, weight: .bold, design: .serif))
                .foregroundColor(dim ? LAColor.ink3 : soft ? LAColor.lunar : HubCream).lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Con dấu mức quẻ: khung đôi; Đại cát / Cát đỏ son nghiêng, Bình / Cần thận trọng nâu đồng.
struct GQTierSeal: View {
    let tier: QueText.Tier
    var body: some View {
        let ui = GieoQueUi.shared
        let red = ui.sealRed(t: tier)
        let col = red ? GQ.seal : LAColor.lunar
        Text(ui.sealWords(t: tier)).font(LAType.emphasis).foregroundColor(col).multilineTextAlignment(.center)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(col.opacity(0.6), lineWidth: 1))
            .padding(3)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(col, lineWidth: 2))
            .frame(minWidth: 76)
            .rotationEffect(.degrees(red ? -6 : 0))
            .accessibilityElement().accessibilityLabel("Mức quẻ: \(tier.label)")
    }
}
