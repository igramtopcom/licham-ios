import SwiftUI

/// Họa tiết góc tờ lịch theo dịp, chép SheetDecor.kt (drawMoonBamboo, drawPeachBranch) Android. Gốc ở góc trên bên phải, ngay dưới gáy;
/// thu 0,92 để còn khoảng cách với số âm hai chữ số trên máy hẹp. Các dịp lễ tết cổ truyền khác (FestivalMotifs.kt) sẽ chép ở đợt sau,
/// trong lúc chờ các dịp đó chưa có họa tiết (vẫn có gáy, chỉ thếp riêng).
enum SheetMotifs {
    private struct Corner {
        let u: CGFloat = 0.92
        let ox: CGFloat
        let oy: CGFloat = 47
        init(width: CGFloat) { ox = width - 100 * 0.92 }
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: ox + x * u, y: oy + y * u) }
    }

    static func draw(_ decor: String, in ctx: inout GraphicsContext, size: CGSize, dark: Bool) {
        switch decor {
        case "TET": peachBranch(&ctx, size, dark)
        case "RAM": moonBamboo(&ctx, size, dark, full: true)
        case "MUNG1": moonBamboo(&ctx, size, dark, full: false)
        default: break
        }
    }

    private static func peachBranch(_ ctx: inout GraphicsContext, _ size: CGSize, _ dark: Bool) {
        let k = Corner(width: size.width); let u = k.u
        let stemColor = dark ? Color(hex: 0xC9963C).opacity(0.32) : Color(hex: 0x5A3A24).opacity(0.34)
        let petal = dark ? Color(hex: 0xE8A0A0).opacity(0.34) : Color(hex: 0xD9707A).opacity(0.38)
        let heart = dark ? Color(hex: 0xC9963C).opacity(0.6) : Color(hex: 0x8E2A20).opacity(0.55)
        var stem = Path()
        stem.move(to: CGPoint(x: k.ox + 106 * u, y: k.oy))
        stem.addCurve(to: k.p(46, 32), control1: k.p(84, 6), control2: k.p(62, 16))
        stem.addCurve(to: k.p(34, 44), control1: k.p(42, 37), control2: k.p(38, 41))
        ctx.stroke(stem, with: .color(stemColor), style: StrokeStyle(lineWidth: 1.6 * u, lineCap: .round))
        for (a, b) in [(k.p(72, 11), k.p(66, 32)), (k.p(46, 32), k.p(34, 28)), (k.p(92, 4), k.p(98, 18))] {
            var l = Path(); l.move(to: a); l.addLine(to: b)
            ctx.stroke(l, with: .color(stemColor), style: StrokeStyle(lineWidth: 1.1 * u, lineCap: .round))
        }
        blossom(&ctx, k.p(64, 37), 9 * u, 8, petal, heart, u)
        blossom(&ctx, k.p(32, 26), 7 * u, -24, petal, heart, u)
        blossom(&ctx, k.p(98, 22), 7 * u, 30, petal, heart, u)
        let bud = k.p(80, 6)
        ctx.fill(Path(ellipseIn: CGRect(x: bud.x - 2.4 * u, y: bud.y - 2.4 * u, width: 4.8 * u, height: 4.8 * u)), with: .color(petal))
    }

    /// Hoa đào năm cánh tròn gộp một Path (chỗ cánh chồng nhau không đậm hơn); nhị nét mảnh.
    private static func blossom(_ ctx: inout GraphicsContext, _ c: CGPoint, _ r: CGFloat, _ rot: Double, _ petal: Color, _ heart: Color, _ u: CGFloat) {
        var path = Path()
        for i in 0..<5 {
            let ang = (rot - 90 + Double(i) * 72) * .pi / 180
            let d = 0.52 * r, pr = 0.52 * r
            let cx = c.x + d * CGFloat(cos(ang)), cy = c.y + d * CGFloat(sin(ang))
            path.addEllipse(in: CGRect(x: cx - pr, y: cy - pr, width: 2 * pr, height: 2 * pr))
        }
        ctx.fill(path, with: .color(petal))
        ctx.fill(Path(ellipseIn: CGRect(x: c.x - 0.16 * r, y: c.y - 0.16 * r, width: 0.32 * r, height: 0.32 * r)), with: .color(heart))
        for i in 0..<5 {
            let ang = (rot - 54 + Double(i) * 72) * .pi / 180
            var l = Path(); l.move(to: c); l.addLine(to: CGPoint(x: c.x + 0.5 * r * CGFloat(cos(ang)), y: c.y + 0.5 * r * CGFloat(sin(ang))))
            ctx.stroke(l, with: .color(heart.opacity(0.7)), lineWidth: 0.7 * u)
        }
    }

    /// Trăng và tre: vành trăng nét chỉ (rằm tròn, mùng 1 lưỡi liềm), dưới là nhành tre từ mép phải, lá mũi mác xòe chùm.
    private static func moonBamboo(_ ctx: inout GraphicsContext, _ size: CGSize, _ dark: Bool, full: Bool) {
        let k = Corner(width: size.width); let u = k.u
        let gold = dark ? Color(hex: 0xE6C27A) : Color(hex: 0xB98A2E)
        let leafColor = dark ? Color(hex: 0xE6C27A).opacity(0.40) : Color(hex: 0x5A4A24).opacity(0.44)
        let mc = k.p(76, 15); let mr = 12 * u
        let moon = CGRect(x: mc.x - mr, y: mc.y - mr, width: 2 * mr, height: 2 * mr)
        if full {
            ctx.fill(Path(ellipseIn: moon), with: .color(gold.opacity(0.16)))
            ctx.stroke(Path(ellipseIn: moon), with: .color(gold.opacity(0.55)), lineWidth: 0.9 * u)
        } else {
            // Trăng khuyết: hình tròn trừ đi hình tròn lệch lên phải (vẽ trong bản sao có vùng cắt ngược).
            var c2 = ctx
            c2.clip(to: Path(ellipseIn: moon.offsetBy(dx: 4.5 * u, dy: -2.5 * u)), options: .inverse)
            c2.fill(Path(ellipseIn: moon), with: .color(gold.opacity(0.58)))
        }
        var twig = Path()
        twig.move(to: k.p(110, 30))
        twig.addCurve(to: k.p(58, 40), control1: k.p(96, 33), control2: k.p(78, 37))
        ctx.stroke(twig, with: .color(leafColor), style: StrokeStyle(lineWidth: 0.9 * u, lineCap: .round))
        func leaf(_ x: CGFloat, _ y: CGFloat, _ len: CGFloat, _ ang: Double, _ w: CGFloat = 2.5) {
            let a = ang * .pi / 180
            let dx = CGFloat(cos(a)), dy = CGFloat(sin(a))
            let b = k.p(x, y); let L = len * u; let W = w * u
            let tip = CGPoint(x: b.x + dx * L, y: b.y + dy * L)
            let m1 = CGPoint(x: b.x + dx * L * 0.4 - dy * W, y: b.y + dy * L * 0.4 + dx * W)
            let m2 = CGPoint(x: b.x + dx * L * 0.4 + dy * W, y: b.y + dy * L * 0.4 - dx * W)
            var p = Path()
            p.move(to: b); p.addQuadCurve(to: tip, control: m1); p.addQuadCurve(to: b, control: m2); p.closeSubpath()
            ctx.fill(p, with: .color(leafColor))
        }
        leaf(58, 40, 20, 176)
        leaf(58, 40, 18, 150)
        leaf(58, 40, 14, 205, 2.1)
        leaf(80, 36.5, 17, 128)
        leaf(80, 36.5, 15, 104, 2.2)
        leaf(98, 32.5, 13, 118, 2.1)
    }
}
