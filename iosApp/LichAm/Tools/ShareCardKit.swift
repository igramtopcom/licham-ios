import SwiftUI
import LichAmCore

/// Thẻ ảnh chia sẻ dọc 9:16 (1080×1920) của nhóm Chiêm tinh (ShareCard Android): nền sơn mài xanh tím than, sao mờ, khung chỉ vàng
/// có hạt thoi; chữ kem, nhãn vàng. Chỉ phần miễn phí, không in ngày giờ hay nơi sinh. Dựng ở khung 360×640 rồi xuất ảnh gấp 3.
enum ShareInk {
    static let navy = Color(hex: 0x1F2A55)
    static let cream = Color(hex: 0xFFF3D6)
    static let cream2 = Color(hex: 0xFFF3D6).opacity(0.8)
    static let gold = Color(hex: 0xE8BE5A)
    static let seal = Color(hex: 0x353F66)
    /// Cỡ chữ cố định của ảnh (ảnh không đổi theo cỡ chữ máy).
    static func font(_ size: CGFloat, _ w: Font.Weight = .regular) -> Font {
        .custom(w == .bold ? "BeVietnamPro-Bold" : w == .medium ? "BeVietnamPro-Medium" : "BeVietnamPro-Regular", fixedSize: LAType.textScale * (size))
    }
}

struct ShareCardFrame<C: View>: View {
    let eyebrow: String
    let footer: String
    @ViewBuilder let content: () -> C

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x2F3963), ShareInk.navy, Color(hex: 0x192246)], startPoint: .top, endPoint: .bottom)
            Canvas { ctx, size in
                // Hai vòng quỹ đạo mờ, sao rải cố định.
                let c = CGPoint(x: size.width * 0.5, y: size.height * 0.42)
                for r in [size.width * 0.62, size.width * 0.86] {
                    ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)), with: .color(ShareInk.gold.opacity(0.08)), lineWidth: 0.8)
                }
                var seed: UInt64 = 20261210
                for _ in 0..<70 {
                    seed = seed &* 6364136223846793005 &+ 1442695040888963407
                    let x = CGFloat(seed >> 33 % 1000) / 1000 * size.width
                    seed = seed &* 6364136223846793005 &+ 1442695040888963407
                    let y = CGFloat(seed >> 33 % 1000) / 1000 * size.height
                    let r: CGFloat = (seed >> 20) % 5 == 0 ? 1.1 : 0.6
                    ctx.fill(Path(ellipseIn: CGRect(x: x.truncatingRemainder(dividingBy: size.width), y: y.truncatingRemainder(dividingBy: size.height), width: r * 2, height: r * 2)),
                             with: .color(ShareInk.cream.opacity(0.35)))
                }
                // Khung chỉ vàng, hạt thoi giữa bốn cạnh.
                let f = CGRect(x: 13, y: 13, width: size.width - 26, height: size.height - 26)
                ctx.stroke(Path(roundedRect: f, cornerRadius: 6), with: .color(ShareInk.gold.opacity(0.55)), lineWidth: 0.8)
                for p in [CGPoint(x: f.midX, y: f.minY), CGPoint(x: f.midX, y: f.maxY), CGPoint(x: f.minX, y: f.midY), CGPoint(x: f.maxX, y: f.midY)] {
                    var d = Path()
                    d.move(to: CGPoint(x: p.x, y: p.y - 4)); d.addLine(to: CGPoint(x: p.x + 4, y: p.y))
                    d.addLine(to: CGPoint(x: p.x, y: p.y + 4)); d.addLine(to: CGPoint(x: p.x - 4, y: p.y)); d.closeSubpath()
                    ctx.fill(d, with: .color(ShareInk.gold))
                }
            }
            VStack(spacing: 0) {
                Text(eyebrow.uppercased()).font(ShareInk.font(10, .medium)).kerning(1.6).foregroundColor(ShareInk.gold).padding(.top, 42)
                Spacer(minLength: 12)
                VStack(spacing: 0, content: content).multilineTextAlignment(.center)
                Spacer(minLength: 12)
                Text(footer).font(ShareInk.font(10, .medium)).foregroundColor(ShareInk.cream2).frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 38)
            }
            .padding(.horizontal, 35)
        }
        .frame(width: 360, height: 640)
        .environment(\.colorScheme, .dark)
    }
}

/// Đường chỉ vàng ngăn khối, hạt thoi ở giữa.
struct ShareDivider: View {
    var body: some View {
        HStack(spacing: 6) {
            Rectangle().fill(ShareInk.gold.opacity(0.45)).frame(height: 0.8)
            Rectangle().fill(ShareInk.gold).frame(width: 5, height: 5).rotationEffect(.degrees(45))
            Rectangle().fill(ShareInk.gold.opacity(0.45)).frame(height: 0.8)
        }
        .padding(.horizontal, 40).padding(.vertical, 18)
    }
}

/// Ấn tròn có ký hiệu cung (-1: dấu hỏi).
struct ShareSignSeal: View {
    let sign: Int
    let size: CGFloat
    var body: some View {
        ZStack {
            Circle().fill(ShareInk.seal)
            Circle().strokeBorder(ShareInk.gold.opacity(0.7), lineWidth: 0.8)
            Circle().strokeBorder(ShareInk.gold.opacity(0.35), lineWidth: 0.6).padding(3)
            if sign >= 0 {
                Canvas { ctx, sz in ZGlyphs.draw(&ctx, sign, at: CGPoint(x: sz.width / 2, y: sz.height / 2), size: sz.width, color: ShareInk.cream) }
                    .frame(width: size * 0.5, height: size * 0.5)
            } else {
                Text("?").font(ShareInk.font(size * 0.4, .bold)).foregroundColor(ShareInk.cream2)
            }
        }
        .frame(width: size, height: size)
    }
}

enum ShareRender {
    /// Xuất ảnh 1080×1920 từ thẻ 360×640.
    @MainActor static func image<V: View>(_ v: V) -> Image? {
        let r = ImageRenderer(content: v)
        r.scale = 3
        return r.uiImage.map { Image(uiImage: $0) }
    }
}

/// Nút chia sẻ ảnh kèm chữ; ảnh dựng khi hiện nút.
struct ShareImageButton<V: View>: View {
    let label: String
    let title: String
    let text: String
    let card: () -> V
    @State private var img: Image?

    var body: some View {
        Group {
            if let img {
                ShareLink(item: img, message: Text(text), preview: SharePreview(title, image: img)) { lbl }
            } else {
                lbl.opacity(0.5)
            }
        }
        .task { img = ShareRender.image(card()) }
        // CI: qa_share_card = nhãn nút, mở thẻ ảnh toàn màn để chụp.
        .fullScreenCover(isPresented: .constant(UserDefaults.standard.string(forKey: "qa_share_card") == label)) {
            GeometryReader { g in
                card().scaleEffect(min(g.size.width / 360, g.size.height / 640)).frame(width: g.size.width, height: g.size.height)
            }
            .background(Color.black.ignoresSafeArea())
        }
    }

    private var lbl: some View {
        HStack(spacing: 8) {
            Image(systemName: "square.and.arrow.up").font(.system(size: 16, weight: .semibold))
            Text(label).font(LAType.bodyStrong)
        }
        .foregroundColor(LAColor.acc)
        .frame(maxWidth: .infinity, minHeight: 48)
        .background(Capsule().strokeBorder(LAColor.acc.opacity(0.5), lineWidth: 1))
    }
}

// MARK: - Thẻ Bản đồ sao, Hợp đôi

struct NatalShareCard: View {
    let c: NatalShareText.Card
    var body: some View {
        ShareCardFrame(eyebrow: "Bản đồ sao", footer: "Lịch Âm · Bản đồ sao") {
            if !c.lead.isEmpty {
                Text(c.lead).font(ShareInk.font(13)).foregroundColor(ShareInk.cream2)
                Text(c.title).font(ShareInk.font(36, .bold)).foregroundColor(ShareInk.cream).lineLimit(1).minimumScaleFactor(0.5).padding(.top, 2)
            } else {
                Text(c.title).font(ShareInk.font(25, .bold)).foregroundColor(ShareInk.cream)
            }
            HStack(alignment: .top, spacing: 4) {
                ForEach(Array(c.seats.enumerated()), id: \.offset) { _, s in
                    VStack(spacing: 3) {
                        ShareSignSeal(sign: Int(s.sign), size: c.seats.count == 3 ? 62 : 72)
                        Text(s.label).font(ShareInk.font(10, .medium)).foregroundColor(ShareInk.cream2).padding(.top, 6)
                        Text(s.value).font(ShareInk.font(14, .bold)).foregroundColor(ShareInk.cream)
                        if let n = s.note { Text(n).font(ShareInk.font(10, .medium)).foregroundColor(ShareInk.gold) }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.top, 24)
            if !c.keys.isEmpty {
                ShareDivider()
                Text("NÉT CHÍNH").font(ShareInk.font(9.5, .medium)).kerning(1.5).foregroundColor(ShareInk.gold)
                ForEach(c.keys, id: \.self) { k in
                    Text(k).font(ShareInk.font(15, .bold)).foregroundColor(ShareInk.cream).padding(.top, 6).fixedSize(horizontal: false, vertical: true)
                }
            }
            if let n = c.themeName, let q = c.quote {
                ShareDivider()
                Text(n).font(ShareInk.font(11, .medium)).foregroundColor(ShareInk.gold)
                Text(q).font(ShareInk.font(14)).foregroundColor(ShareInk.cream).lineSpacing(3).padding(.top, 8).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct NatalPairShareCard: View {
    let c: NatalShareText.PairCard
    var body: some View {
        ShareCardFrame(eyebrow: "Hợp đôi · Bản đồ sao", footer: "Lịch Âm · Bản đồ sao") {
            ZStack(alignment: .top) {
                HStack(spacing: 6) {
                    Rectangle().fill(ShareInk.gold.opacity(0.6)).frame(width: 30, height: 0.8)
                    Rectangle().fill(ShareInk.gold).frame(width: 6, height: 6).rotationEffect(.degrees(45))
                    Rectangle().fill(ShareInk.gold.opacity(0.6)).frame(width: 30, height: 0.8)
                }
                .padding(.top, 41)
                HStack(alignment: .top, spacing: 0) {
                    ForEach(0..<2, id: \.self) { i in
                        VStack(spacing: 3) {
                            ShareSignSeal(sign: Int(truncating: c.signs[i]), size: 82)
                            Text(c.names[i]).font(ShareInk.font(21, .bold)).foregroundColor(ShareInk.cream).lineLimit(1).minimumScaleFactor(0.6).padding(.top, 9)
                            Text("Mặt Trời \(NatalUi.shared.signNames[Int(truncating: c.signs[i])])").font(ShareInk.font(11, .medium)).foregroundColor(ShareInk.cream2)
                            Text(c.elems[i]).font(ShareInk.font(15, .bold)).foregroundColor(ShareInk.gold)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            Text(c.harmony).font(ShareInk.font(25, .bold)).foregroundColor(ShareInk.cream).padding(.top, 26)
            if let l = c.line {
                ShareDivider()
                Text(l).font(ShareInk.font(14)).foregroundColor(ShareInk.cream).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Thẻ Thần số học, Hợp đôi thần số (ThanSoShare Android)

/// Ấn số lớn (số chủ đạo) trên thẻ ảnh.
struct ShareNumberSeal: View {
    let text: String
    let size: CGFloat
    var body: some View {
        ZStack {
            Circle().fill(ShareInk.seal)
            Circle().strokeBorder(ShareInk.gold.opacity(0.7), lineWidth: 0.8)
            Circle().strokeBorder(ShareInk.gold.opacity(0.35), lineWidth: 0.6).padding(3)
            Text(text).font(ShareInk.font(size * (text.count > 2 ? 0.26 : 0.44), .bold)).foregroundColor(ShareInk.cream)
        }
        .frame(width: size, height: size)
    }
}

struct ThanSoShareCard: View {
    let name: String
    let lifePath: Int32
    let personalYear: Int32
    let year: Int
    private var ui: ThanSoUi { ThanSoUi.shared }

    var body: some View {
        let lp = ui.main(n: lifePath)
        let given = name.trimmingCharacters(in: .whitespaces).split(separator: " ").last.map(String.init) ?? name
        ShareCardFrame(eyebrow: "Thần số học", footer: "Lịch Âm · Thần số học") {
            Text("Những con số của").font(ShareInk.font(13)).foregroundColor(ShareInk.cream2)
            Text(given).font(ShareInk.font(36, .bold)).foregroundColor(ShareInk.cream).lineLimit(1).minimumScaleFactor(0.5).padding(.top, 2)
            ShareNumberSeal(text: ui.label(n: lifePath), size: 126).padding(.top, 20)
            Text(ui.isMaster(n: lifePath) ? "SỐ CHỦ ĐẠO · BẬC THẦY" : "SỐ CHỦ ĐẠO").font(ShareInk.font(9.5, .medium)).kerning(1.5)
                .foregroundColor(ShareInk.gold).padding(.top, 17)
            Text(lp?.title ?? "").font(ShareInk.font(28, .bold)).foregroundColor(ShareInk.cream).padding(.top, 5)
            Text((lp?.keywords ?? []).prefix(3).joined(separator: "  ·  ")).font(ShareInk.font(13, .medium)).foregroundColor(ShareInk.gold).padding(.top, 5)
            if let adv = lp?.advice, !adv.isEmpty {
                ShareDivider()
                Text("LỜI KHUYÊN").font(ShareInk.font(9.5, .medium)).kerning(1.5).foregroundColor(ShareInk.gold)
                Text(NatalShareText.shared.fit(list: NatalShareText.shared.sentences(text: adv), max: 160))
                    .font(ShareInk.font(14.5)).foregroundColor(ShareInk.cream).lineSpacing(3).padding(.top, 6).fixedSize(horizontal: false, vertical: true)
            }
            VStack(spacing: 3) {
                Text("Năm cá nhân \(String(year))").font(ShareInk.font(11, .medium)).foregroundColor(ShareInk.cream2)
                Text("Số \(personalYear) · \(ui.yearTheme(n: personalYear))").font(ShareInk.font(16.5, .bold)).foregroundColor(ShareInk.cream)
            }
            .padding(.vertical, 14).frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 11).fill(ShareInk.seal))
            .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(ShareInk.gold.opacity(0.6), lineWidth: 0.8))
            .padding(.horizontal, 13).padding(.top, 21)
        }
    }
}

struct ThanSoPairShareCard: View {
    let na: String, a: Int32, nb: String, b: Int32, kind: String, summary: String
    private var ui: ThanSoUi { ThanSoUi.shared }

    var body: some View {
        ShareCardFrame(eyebrow: "Hợp đôi · Thần số học", footer: "Lịch Âm · Thần số học") {
            ZStack(alignment: .top) {
                HStack(spacing: 6) {
                    Rectangle().fill(ShareInk.gold.opacity(0.6)).frame(width: 24, height: 0.8)
                    Rectangle().fill(ShareInk.gold).frame(width: 6, height: 6).rotationEffect(.degrees(45))
                    Rectangle().fill(ShareInk.gold.opacity(0.6)).frame(width: 24, height: 0.8)
                }
                .padding(.top, 45)
                HStack(alignment: .top, spacing: 0) {
                    ForEach([(na, a), (nb, b)], id: \.0) { n, lp in
                        VStack(spacing: 3) {
                            ShareNumberSeal(text: ui.label(n: lp), size: 90)
                            Text(n).font(ShareInk.font(21, .bold)).foregroundColor(ShareInk.cream).lineLimit(1).minimumScaleFactor(0.6).padding(.top, 9)
                            Text(ui.main(n: lp)?.title ?? "").font(ShareInk.font(11.5, .medium)).foregroundColor(ShareInk.cream2)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            Text(kind).font(ShareInk.font(25, .bold)).foregroundColor(ShareInk.cream).padding(.top, 26)
            ShareDivider()
            Text(NatalShareText.shared.fit(list: NatalShareText.shared.sentences(text: summary), max: 240))
                .font(ShareInk.font(14)).foregroundColor(ShareInk.cream).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Thiệp "Ông bà thích tên nào?" (DatTenShare Android, DT4): ảnh dọc 9:16, nền sơn mài đỏ lì xì của nhóm Gia đình, khung chỉ vàng.
/// Mỗi tên một ô: số thứ tự để ông bà nhắn lại, họ tên, chữ Hán, nghĩa ngắn, dòng lời chốt. Không in ngày sinh, năm sinh, địa chỉ.
/// Nhiều tên thì thu nhỏ cả thiệp, nghĩa giới hạn số dòng để không tràn xuống dòng chân.
struct DatTenShareCard: View {
    let card: NameEngine.Card

    private static let red = Color(hex: 0x9C1C2E)
    private static let panel = Color(hex: 0xA6334A)

    var body: some View {
        let n = card.entries.count
        let k: CGFloat = n <= 2 ? 1 : n == 3 ? 0.92 : n == 4 ? 0.8 : 0.7
        let meanLines = n <= 3 ? 3 : n == 4 ? 2 : 1
        ZStack {
            LinearGradient(colors: [Color(hex: 0xA42E3F), Self.red, Color(hex: 0x761523)], startPoint: .top, endPoint: .bottom)
            Canvas { ctx, size in
                for (c, r, a) in [(CGPoint(x: size.width * 0.98, y: size.height * 0.02), 253.0, 0.10), (CGPoint(x: size.width * 0.98, y: size.height * 0.02), 173.0, 0.07),
                                  (CGPoint(x: size.width * 0.02, y: size.height * 0.99), 200.0, 0.06)] {
                    ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)), with: .color(ShareInk.gold.opacity(a)), lineWidth: 0.8)
                }
                let f = CGRect(x: 13, y: 13, width: size.width - 26, height: size.height - 26)
                ctx.stroke(Path(roundedRect: f, cornerRadius: 13), with: .color(ShareInk.gold.opacity(0.47)), lineWidth: 0.8)
                for p in [CGPoint(x: f.midX, y: f.minY), CGPoint(x: f.midX, y: f.maxY)] {
                    var d = Path()
                    d.move(to: CGPoint(x: p.x, y: p.y - 4)); d.addLine(to: CGPoint(x: p.x + 4, y: p.y))
                    d.addLine(to: CGPoint(x: p.x, y: p.y + 4)); d.addLine(to: CGPoint(x: p.x - 4, y: p.y)); d.closeSubpath()
                    ctx.fill(d, with: .color(ShareInk.gold))
                    for dx in [-9.0, 9.0] { ctx.fill(Path(ellipseIn: CGRect(x: p.x + dx - 1.2, y: p.y - 1.2, width: 2.4, height: 2.4)), with: .color(ShareInk.gold.opacity(0.7))) }
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                Text("ĐẶT TÊN CHO CON").font(ShareInk.font(10, .medium)).kerning(1.6).foregroundColor(ShareInk.gold).padding(.top, 44)
                Spacer(minLength: 8)
                Text("Tên cho bé" + (card.surname.map { " nhà họ \($0)" } ?? "")).font(ShareInk.font(22 * k, .bold)).foregroundColor(ShareInk.cream)
                    .padding(.bottom, 16 * k)
                VStack(spacing: 7 * k) {
                    ForEach(Array(card.entries.enumerated()), id: \.offset) { i, e in entry(i + 1, e, k, meanLines) }
                }
                Text("Ông bà thích tên nào?").font(ShareInk.font(25 * k, .bold)).foregroundColor(ShareInk.cream).padding(.top, 19 * k)
                Text("Ông bà nhắn lại số của tên mình thích nhé").font(ShareInk.font(14 * k)).foregroundColor(ShareInk.cream2).padding(.top, 4 * k)
                Spacer(minLength: 8)
                Text("Lịch Âm · Đặt tên cho con").font(ShareInk.font(10, .medium)).foregroundColor(ShareInk.cream2).padding(.bottom, 39)
            }
            .padding(.horizontal, 32)
        }
        .frame(width: 360, height: 640)
        .environment(\.colorScheme, .dark)
    }

    private func entry(_ n: Int, _ e: NameEngine.CardEntry, _ k: CGFloat, _ meanLines: Int) -> some View {
        HStack(alignment: .top, spacing: 9 * k) {
            Text("\(n)").font(ShareInk.font(12 * k, .bold)).foregroundColor(ShareInk.gold)
                .frame(width: 21 * k, height: 21 * k).overlay(Circle().stroke(ShareInk.gold, lineWidth: 1))
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 9 * k) {
                    Text(e.name).font(ShareInk.font(20 * k, .bold)).foregroundColor(ShareInk.cream).lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    if let h = e.han { Text(h).font(.system(size: 18.7 * k, weight: .bold, design: .serif)).kerning(1.5).foregroundColor(ShareInk.gold) }
                }
                if !e.meaning.isEmpty {
                    Text(e.meaning).font(ShareInk.font(15 * k)).foregroundColor(ShareInk.cream2).lineLimit(meanLines).lineSpacing(2).padding(.top, 4 * k)
                }
                if let note = e.note { Text(note).font(ShareInk.font(14 * k, .medium)).foregroundColor(ShareInk.gold).padding(.top, 3 * k) }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 11 * k)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10).fill(Self.panel))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(ShareInk.gold.opacity(0.43), lineWidth: 0.7))
    }
}
