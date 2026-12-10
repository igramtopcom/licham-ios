import SwiftUI
import UIKit
import LichAmCore

// Tờ lịch Trang chủ, chép SheetFace / TearableSheet (CalendarSheet.kt, SheetDecor.kt Android): gáy có khoen và nút chia sẻ, giấy có vân,
// họa tiết theo dịp, hai nửa dương / âm, chip, răng cưa xé giấy, can chi, câu tục ngữ (chạm mở lời giải), ô đánh giá ngày liền tờ.

/// Màu gáy, chỉ thếp theo dịp (SheetDecor.bind / thread Android). Chữ, khoen, nút chia sẻ trên gáy luôn trắng.
enum SheetPalette {
    static func bind(_ decor: String?, tone: Tone) -> Color {
        switch decor {
        case nil, "TET", "ONG_TAO", "QUOC_KHANH", "THONG_NHAT", "SINH_NHAT", "SINH_NHAT_AM": return tone.bind
        case "MUNG1", "GIO_NHA": return LAColor.dyn(0x5E4127, 0x4E3624)
        case "GIO_TO": return LAColor.dyn(0x6E5426, 0x5A4520)
        case "DOAN_NGO": return LAColor.dyn(0x5A6A2A, 0x46521F)
        default: return LAColor.dyn(0x85601C, 0x6E5020)
        }
    }

    static func thread(_ decor: String, tone: Tone) -> Color {
        switch decor {
        case "TET", "ONG_TAO": return tone.thread ?? LAColor.gold
        case "QUOC_KHANH", "THONG_NHAT": return LAColor.dyn(0x9A2A22, 0xE0574A)
        default: return LAColor.gold
        }
    }
}

/// Vân giấy: một ô 128 điểm ảnh trộn sẵn màu giấy và hạt nâu (paperTile Android), lát lặp lại.
enum PaperTexture {
    private static var cache: [Bool: UIImage] = [:]

    static func image(dark: Bool) -> UIImage {
        if let i = cache[dark] { return i }
        let size = 128
        let paper: (CGFloat, CGFloat, CGFloat) = dark ? (0x1F, 0x1D, 0x19) : (0xFF, 0xFD, 0xF8)
        let noise: (CGFloat, CGFloat, CGFloat) = (89, 69, 31)
        let strength: CGFloat = dark ? 0.35 : 1
        var rng = SplitMix(seed: 7)
        var px = [UInt8](repeating: 255, count: size * size * 4)
        for i in 0..<(size * size) {
            let a = min(1, rng.next() * rng.next() * 2 * 0.16) * strength
            px[i * 4] = UInt8(paper.0 * (1 - a) + noise.0 * a)
            px[i * 4 + 1] = UInt8(paper.1 * (1 - a) + noise.1 * a)
            px[i * 4 + 2] = UInt8(paper.2 * (1 - a) + noise.2 * a)
        }
        let provider = CGDataProvider(data: Data(px) as CFData)!
        let cg = CGImage(width: size, height: size, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: size * 4,
                         space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                         provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
        let img = UIImage(cgImage: cg, scale: UIScreen.main.scale, orientation: .up)
        cache[dark] = img
        return img
    }

    private struct SplitMix {
        var state: UInt64
        init(seed: UInt64) { state = seed }
        mutating func next() -> CGFloat {
            state &+= 0x9E3779B97F4A7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
            z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
            z ^= z >> 31
            return CGFloat(z >> 11) / CGFloat(1 << 53)
        }
    }
}

/// Tờ lịch có thể xé: kéo sang trái quá 30% bề ngang (hoặc vuốt nhanh) sang ngày sau, rung nhẹ; kéo sang phải về hôm trước.
/// Bật "Giảm chuyển động" thì chỉ mờ dần, không xoay.
struct TearableSheet: View {
    let sheet: HomeSheet
    let onPrev: () -> Void
    let onNext: () -> Void
    /// Chạm ô đánh giá (hoặc ô ngày Tết): mở Chi tiết ngày.
    var onDetail: () -> Void = {}
    @State private var drag: CGFloat = 0
    @State private var width: CGFloat = 360
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let frac = min(abs(drag) / max(width, 1), 1)
        SheetFace(sheet: sheet, onPrev: onPrev, onNext: onNext, onDetail: onDetail)
            .background(GeometryReader { g in Color.clear.onAppear { width = g.size.width } })
            .offset(x: reduceMotion ? 0 : drag, y: reduceMotion ? 0 : 30 * frac * (drag < 0 ? 1 : 0))
            .rotationEffect(.degrees(reduceMotion || drag >= 0 ? 0 : -14 * frac), anchor: .topTrailing)
            .opacity(reduceMotion ? 1 - frac : 1)
            .simultaneousGesture(
                DragGesture(minimumDistance: 24)
                    .onChanged { v in
                        guard abs(v.translation.width) > abs(v.translation.height) else { return }
                        drag = v.translation.width
                    }
                    .onEnded { v in
                        let fast = abs(v.predictedEndTranslation.width - v.translation.width) > 160
                        let commit = drag != 0 && (abs(drag) > width * 0.3 || fast)
                        if commit {
                            let forward = drag < 0
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            withAnimation(.easeOut(duration: reduceMotion ? 0.12 : 0.22)) { drag = forward ? -width * 1.2 : width }
                            DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0.12 : 0.22)) {
                                if forward { onNext() } else { onPrev() }
                                drag = 0
                            }
                        } else {
                            withAnimation(.easeOut(duration: 0.2)) { drag = 0 }
                        }
                    }
            )
            .accessibilityAction(named: "Ngày trước", onPrev)
            .accessibilityAction(named: "Ngày sau", onNext)
    }
}

struct SheetFace: View {
    let sheet: HomeSheet
    let onPrev: () -> Void
    let onNext: () -> Void
    var onDetail: () -> Void = {}
    @Environment(\.tone) private var tone
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var dts
    /// Phần mở thêm dưới câu tục ngữ: 0 đóng, 1 lời giải nghĩa, 2 về tiết khí.
    @State private var note = 0
    @State private var showGradeInfo = false

    var body: some View {
        let large = dts >= .xxxLarge
        let dark = scheme == .dark
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        VStack(spacing: 4) {
            VStack(spacing: 0) {
                binding
                threadLine
                Group {
                    if sheet.isTetDay {
                        datesBlock(large).overlay(TetFrameCorners(skipTopEnd: !sheet.motifs.isEmpty && !large).allowsHitTesting(false))
                            .padding(.top, 6).padding(.bottom, 10)
                    } else {
                        datesBlock(large)
                    }
                }
                Perforation()
                CanChiLines(items: sheet.canChiItems)
                proverb
                if let t = sheet.tetDay { TetDayRow(tet: t, onDetail: onDetail) } else { ScoreRow(sheet: sheet, onInfo: { showGradeInfo = true }, onDetail: onDetail) }
            }
            .background(paperBackground(dark: dark, large: large))
            .clipShape(shape)
            .shadow(color: dark ? .black.opacity(0.45) : Color(hex: 0x4A3414).opacity(0.13), radius: 12, y: 6)
            .background(alignment: .bottom) { stackEdges }
            .padding(.bottom, 10)
            if large {
                HStack {
                    TextNav(label: "Hôm qua", back: true, action: onPrev)
                    Spacer()
                    TextNav(label: "Ngày mai", back: false, action: onNext)
                }
                .padding(.horizontal, 4)
            }
        }
        .onChange(of: sheet.jd) { _ in note = 0 }
        .sheet(isPresented: $showGradeInfo) {
            GradeInfoSheet(onExplain: { showGradeInfo = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onDetail() } })
        }
    }

    // MARK: gáy

    private var binding: some View {
        let bind = SheetPalette.bind(sheet.decorBind, tone: tone)
        return ZStack {
            Rectangle().fill(bind)
            if sheet.decorBind != nil {
                LinearGradient(colors: [.white.opacity(0.10), .clear, .black.opacity(0.14)], startPoint: .top, endPoint: .bottom)
            }
            HStack(spacing: 76) { BindHole(); BindHole() }
            HStack {
                Spacer()
                ShareLink(item: shareText) {
                    Image(systemName: "square.and.arrow.up").font(.system(size: 17, weight: .medium)).foregroundColor(.white)
                        .frame(width: 48, height: 40)
                }
                .accessibilityLabel("Chia sẻ tờ lịch")
                .padding(.trailing, 2)
            }
        }
        .frame(height: 40)
    }

    @ViewBuilder private var threadLine: some View {
        if let d = sheet.decorBind {
            let t = SheetPalette.thread(d, tone: tone)
            Canvas { ctx, size in
                if sheet.decorNational {
                    ctx.fill(Path(CGRect(x: 0, y: 0, width: size.width, height: 2)), with: .color(t))
                    ctx.fill(Path(CGRect(x: 0, y: 3.5, width: size.width, height: 0.75)), with: .color(LAColor.gold.opacity(0.85)))
                } else {
                    let g = GraphicsContext.Shading.linearGradient(Gradient(colors: [t, t.opacity(0.65), t]),
                                                                  startPoint: .zero, endPoint: CGPoint(x: size.width, y: 0))
                    ctx.fill(Path(CGRect(x: 0, y: 0, width: size.width, height: 1.5)), with: g)
                    ctx.opacity = 0.8
                    ctx.fill(Path(CGRect(x: 0, y: 3, width: size.width, height: 0.75)), with: g)
                }
            }
            .frame(height: 4.5)
        } else if sheet.leTier == 2 {
            LinearGradient(colors: [LAColor.gold, LAColor.gold.opacity(0.6), LAColor.gold], startPoint: .leading, endPoint: .trailing)
                .frame(height: 4)
        }
    }

    // MARK: giấy, họa tiết, xấp lịch

    private func paperBackground(dark: Bool, large: Bool) -> some View {
        ZStack(alignment: .topLeading) {
            Image(uiImage: PaperTexture.image(dark: dark)).resizable(resizingMode: .tile)
            if let d = sheet.decorBind {
                SheetPalette.thread(d, tone: tone).opacity(dark ? 0.03 : (d == "TET" ? 0.05 : 0.04))
            }
            if !large && !sheet.motifs.isEmpty {
                Canvas { ctx, size in
                    for m in sheet.motifs {
                        var c = ctx
                        if m.solar {
                            c.translateBy(x: size.width, y: 0)
                            c.scaleBy(x: -1, y: 1)
                        }
                        SheetMotifs.draw(m.decor, in: &c, size: size, dark: dark)
                    }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
    }

    /// Mép hai tờ phía sau lộ ra dưới đáy tờ lịch.
    private var stackEdges: some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LAColor.stack1)
                .padding(.horizontal, 10).frame(height: 40).offset(y: 10)
            RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LAColor.stack2)
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(LAColor.line, lineWidth: 1))
                .padding(.horizontal, 5).frame(height: 40).offset(y: 5)
        }
        .padding(.bottom, 10)
        .accessibilityHidden(true)
    }

    // MARK: phần ngày

    @ViewBuilder private func datesBlock(_ large: Bool) -> some View {
        VStack(spacing: 0) {
            if large {
                VStack(spacing: 0) {
                    SheetHalf(caption: "Dương lịch", number: sheet.solarDay, line1: sheet.weekday, line2: sheet.solarMonthLine, tail: nil,
                              color: sheet.dayOff ? LAColor.red : tone.solar, stacked: true)
                    Rectangle().fill(LAColor.line).frame(height: 1)
                    SheetHalf(caption: "Âm lịch", number: sheet.lunarDay, line1: sheet.lunarMonthName, line2: sheet.lunarYearLine,
                              tail: sheet.lunarMonthLength, color: LAColor.lunar, stacked: true)
                }
                .padding(.vertical, 8)
            } else {
                HStack(alignment: .center, spacing: 0) {
                    SheetNavButton(symbol: "chevron.left", label: "Hôm qua", action: onPrev)
                    HStack(alignment: .top, spacing: 0) {
                        SheetHalf(caption: "Dương lịch", number: sheet.solarDay, line1: sheet.weekday, line2: sheet.solarMonthLine, tail: nil,
                                  color: sheet.dayOff ? LAColor.red : tone.solar, stacked: false)
                        SheetHalf(caption: "Âm lịch", number: sheet.lunarDay, line1: sheet.lunarMonthName, line2: sheet.lunarYearLine,
                                  tail: sheet.lunarMonthLength, color: LAColor.lunar, stacked: false)
                            .overlay(alignment: .leading) { Rectangle().fill(LAColor.line).frame(width: 1).padding(.vertical, 4) }
                    }
                    SheetNavButton(symbol: "chevron.right", label: "Ngày mai", action: onNext)
                }
                .padding(.horizontal, 2).padding(.top, 8).padding(.bottom, 4)
            }
            SheetChips(chips: sheet.chips, onTerm: { withAnimation(.easeInOut(duration: 0.2)) { note = note == 2 ? 0 : 2 } })
        }
    }

    // MARK: câu tục ngữ

    private var proverb: some View {
        let tap = Int(sheet.proverbTap)
        let open = tap != 0 && note == tap
        var text = Text(sheet.proverbQuoted ? "“\(sheet.proverb)”" : sheet.proverb)
        if tap != 0 { text = text + Text(" ") + Text(Image(systemName: open ? "chevron.up" : "chevron.down")).font(.system(size: 12, weight: .semibold)) }
        return VStack(spacing: 0) {
            Button {
                guard tap != 0 else { return }
                withAnimation(.easeInOut(duration: 0.2)) { note = open ? 0 : tap }
            } label: {
                text.font(sheet.proverbQuoted ? LAType.proverb : LAType.secondary)
                    .foregroundColor(sheet.proverbQuoted ? LAColor.ink3 : LAColor.ink2)
                    .multilineTextAlignment(.center)
                    .lineSpacing(LAType.spacing(15))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
            // Không dùng .disabled: iOS làm mờ chữ của nút tắt, câu tục ngữ sẽ nhạt hơn Android.
            .allowsHitTesting(tap != 0)
            .accessibilityHint(tap == 0 ? "" : (open ? "Thu lời giải nghĩa" : "Xem nghĩa câu này"))
            if note == 1, let m = sheet.proverbMeaning {
                NotePanel { Text(m).font(LAType.secondary).foregroundColor(LAColor.ink2) }
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
            if note == 2, let t = sheet.termNote {
                NotePanel {
                    if let f = t.sayingMeaningFirst {
                        Text(f).font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.bottom, 6)
                    }
                    Text(t.title).font(LAType.labelStrong).foregroundColor(LAColor.ink)
                    if let m = t.moment { Text(m).font(LAType.label).foregroundColor(LAColor.ink3) }
                    Text(t.meaning).font(LAType.label).foregroundColor(LAColor.ink3)
                    Text(t.note).font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.top, 4)
                    if let s = t.saying {
                        Text("“\(s)”").font(LAType.proverb).foregroundColor(LAColor.ink3).padding(.top, 6)
                        if let sm = t.sayingMeaning { Text(sm).font(LAType.label).foregroundColor(LAColor.ink3) }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.horizontal, 24).padding(.top, 2).padding(.bottom, 10)
    }

    private var shareText: String {
        "\(sheet.weekday), \(sheet.solarDay)/\(sheet.solarMonthLine.replacingOccurrences(of: "Tháng ", with: "").replacingOccurrences(of: ", ", with: "/"))"
            + " · Âm lịch \(sheet.lunarDay) \(sheet.lunarMonthName.lowercasedFirst), \(sheet.lunarYearLine.lowercasedFirst)"
            + "\n\(sheet.canChiItems.prefix(2).joined(separator: " · "))"
            + "\n\(sheet.proverbQuoted ? "“\(sheet.proverb)”" : sheet.proverb)\nLịch Âm"
    }
}

extension String {
    var lowercasedFirst: String { prefix(1).lowercased() + dropFirst() }
}

/// Khoen treo trên gáy: lỗ màu nền, vành sáng, bóng cong phía trên.
struct BindHole: View {
    var body: some View {
        Canvas { ctx, size in
            let r = size.width / 2
            let c = CGPoint(x: r, y: r)
            ctx.fill(Path(ellipseIn: CGRect(x: -2, y: -2, width: size.width + 4, height: size.height + 4)), with: .color(.white.opacity(0.28)))
            ctx.fill(Path(ellipseIn: CGRect(origin: .zero, size: size)), with: .color(LAColor.bg))
            var arc = Path()
            arc.addArc(center: c, radius: r - 1, startAngle: .degrees(200), endAngle: .degrees(340), clockwise: false)
            ctx.stroke(arc, with: .color(.black.opacity(0.4)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
        .frame(width: 12, height: 12)
        .accessibilityHidden(true)
    }
}

/// Nút ‹ › hai bên phần ngày: vùng chạm 48, hình tròn 40 nền giấy viền mảnh.
struct SheetNavButton: View {
    let symbol: String
    let label: String
    let action: () -> Void
    @Environment(\.tone) private var tone
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 16, weight: .semibold)).foregroundColor(tone.acc)
                .frame(width: 40, height: 40)
                .background(Circle().fill(LAColor.paper))
                .overlay(Circle().stroke(LAColor.line, lineWidth: 1))
                .frame(width: 48, height: 48)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// Nút chữ "Hôm qua / Ngày mai" dưới tờ lịch khi chữ lớn.
struct TextNav: View {
    let label: String
    let back: Bool
    let action: () -> Void
    @Environment(\.tone) private var tone
    var body: some View {
        Button(action: action) {
            HStack(spacing: 2) {
                if back { Image(systemName: "chevron.left") }
                Text(label).font(LAType.secondaryStrong)
                if !back { Image(systemName: "chevron.right") }
            }
            .foregroundColor(tone.acc)
            .frame(minHeight: 44)
            .padding(.horizontal, 8)
        }
        .buttonStyle(.plain)
    }
}

/// Một nửa tờ lịch: nhãn, số to (Playfair đậm), tên thứ hoặc tháng âm, dòng tháng năm, dòng đủ/thiếu.
struct SheetHalf: View {
    let caption: String
    let number: Int32
    let line1: String
    let line2: String
    let tail: String?
    let color: Color
    let stacked: Bool
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 62

    var body: some View {
        let size = min(numberSize, 96)
        let num = Text("\(number)").font(LAType.dayNumber(size)).foregroundColor(color)
            .lineLimit(1).fixedSize()
            // Playfair có khoảng trống phía trên chữ số rất lớn: bớt khoảng đệm để nhịp dọc khớp Android.
            .padding(.top, -size * 0.16).padding(.bottom, -size * 0.08)
        if stacked {
            HStack(alignment: .center, spacing: 16) {
                num
                VStack(alignment: .leading, spacing: 1) {
                    Text(caption).font(LAType.secondaryMedium).foregroundColor(LAColor.ink3)
                    Text(tail.map { "\(line1) (\($0 == "Tháng đủ" ? "đủ" : "thiếu"))" } ?? line1).font(LAType.emphasis).foregroundColor(color)
                    Text(line2).font(LAType.secondary).foregroundColor(LAColor.ink3)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20).padding(.vertical, 6)
        } else {
            VStack(spacing: 2) {
                Text(caption).font(LAType.secondaryMedium).foregroundColor(LAColor.ink3)
                num.padding(.vertical, 2)
                VStack(spacing: 2) {
                    // Tên tháng dài ("Tháng Mười Một nhuận") lùi cỡ chữ cho vừa, không chạm vạch giữa hai nửa.
                    ViewThatFits(in: .horizontal) {
                        Text(line1).font(LAType.emphasis).lineLimit(1)
                        Text(line1).font(LAType.bodyStrong).lineLimit(1)
                        Text(line1).font(LAType.secondaryStrong).multilineTextAlignment(.center)
                    }
                    .foregroundColor(color)
                    Text(line2).font(LAType.secondary).foregroundColor(LAColor.ink3).lineLimit(1).minimumScaleFactor(0.85)
                    if let t = tail { Text(t).font(LAType.secondary).foregroundColor(LAColor.ink3).lineLimit(1) }
                }
                .padding(.horizontal, 6)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

/// Chip đầu tờ lịch: chip trang trọng (lễ âm lịch vàng, lễ nghỉ chính thức son) đứng riêng một dòng; chip tiết khí chạm mở phần về tiết.
struct SheetChips: View {
    let chips: [SheetChip]
    let onTerm: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            if let first = chips.first, first.strong {
                chip(first)
                FlowLayout(hSpacing: 8, vSpacing: 8) { ForEach(Array(chips.dropFirst()), id: \.label) { chip($0) } }
            } else {
                FlowLayout(hSpacing: 8, vSpacing: 8) { ForEach(chips, id: \.label) { chip($0) } }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 12).padding(.top, 8).padding(.bottom, 4)
    }

    @ViewBuilder private func chip(_ c: SheetChip) -> some View {
        let label = SheetChipLabel(chip: c)
        if c.kind == 3 {
            Button(action: onTerm) { label }.buttonStyle(.plain).accessibilityHint("Xem về tiết khí")
        } else {
            label
        }
    }
}

struct SheetChipLabel: View {
    let chip: SheetChip
    @Environment(\.tone) private var tone
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        let son = dark ? LAColor.son : Color(hex: 0x9A2A22)
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        let (bg, line): (Color, Color) = {
            switch chip.kind {
            case 1: return (LAColor.gold.opacity(dark ? 0.22 : 0.2), LAColor.gold.opacity(0.6))
            case 2: return (son.opacity(dark ? 0.2 : 0.08), son.opacity(dark ? 0.5 : 0.55))
            default: return (LAColor.chip, LAColor.chipBorder)
            }
        }()
        HStack(spacing: 6) {
            if chip.kind == 1, let m = chip.motif {
                Image(systemName: leSymbol(m)).font(.system(size: 15)).foregroundColor(LAColor.nextBorder)
            }
            if chip.kind == 2 { Image(systemName: "calendar").font(.system(size: 13)).foregroundColor(son) }
            if chip.kind == 3, let t = chip.term {
                Image(systemName: termSymbol(t)).font(.system(size: 14)).foregroundColor(LAColor.ink2)
            }
            if chip.tone != 0 {
                Circle()
                    .strokeBorder(chip.tone > 0 ? LAColor.goldEdge : LAColor.hac, lineWidth: chip.tone > 0 ? 1.2 : 1.6)
                    .background(Circle().fill(chip.tone > 0 ? LAColor.gold : Color.clear))
                    .frame(width: 9, height: 9)
            }
            Text(chip.label).font(chip.strong ? LAType.secondaryStrong : LAType.secondaryMedium)
                .foregroundColor(chip.strong ? LAColor.ink : LAColor.ink2)
                .multilineTextAlignment(.center)
            if chip.holiday != nil {
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
                    .foregroundColor(chip.kind == 1 ? LAColor.nextBorder : (chip.kind == 2 ? son : tone.acc))
            }
            if chip.kind == 3 { Image(systemName: "chevron.down").font(.system(size: 12, weight: .semibold)).foregroundColor(LAColor.ink3) }
        }
        .padding(.leading, chip.strong || chip.kind == 3 ? 8 : 10)
        .padding(.trailing, chip.holiday != nil || chip.kind == 3 ? 6 : (chip.strong ? 12 : 10))
        .padding(.vertical, 5)
        .background(shape.fill(bg))
        .overlay(shape.strokeBorder(line, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    /// Biểu tượng tiết khí tạm theo mùa (Android vẽ riêng 24 hình nét mảnh, TermIcons.kt).
    private func termSymbol(_ term: String) -> String {
        switch term {
        case "LAP_XUAN", "VU_THUY", "KINH_TRAP", "XUAN_PHAN", "THANH_MINH", "COC_VU": return "leaf"
        case "LAP_HA", "TIEU_MAN", "MANG_CHUNG", "HA_CHI", "TIEU_THU", "DAI_THU": return "sun.max"
        case "LAP_THU", "XU_THU", "BACH_LO", "THU_PHAN", "HAN_LO", "SUONG_GIANG": return "wind"
        default: return "snowflake"
        }
    }
}

/// Góc gãy chỉ son quanh phần ngày (mùng 1–3 Tết), kiểu góc khung câu đối.
struct TetFrameCorners: View {
    let skipTopEnd: Bool
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        Canvas { ctx, size in
            let ink = (scheme == .dark ? Color(hex: 0xC9963C) : Color(hex: 0xA8352A)).opacity(0.55)
            let i: CGFloat = 7, l: CGFloat = 18
            func corner(_ x: CGFloat, _ y: CGFloat, _ dx: CGFloat, _ dy: CGFloat) {
                var p = Path()
                p.move(to: CGPoint(x: x + dx * l, y: y)); p.addLine(to: CGPoint(x: x, y: y)); p.addLine(to: CGPoint(x: x, y: y + dy * l))
                p.move(to: CGPoint(x: x + dx * 3, y: y + dy * 3)); p.addLine(to: CGPoint(x: x + dx * 6, y: y + dy * 3))
                ctx.stroke(p, with: .color(ink), style: StrokeStyle(lineWidth: 1.3, lineCap: .square))
            }
            corner(i, i, 1, 1)
            if !skipTopEnd { corner(size.width - i, i, -1, 1) }
            corner(i, size.height - i, 1, -1)
            corner(size.width - i, size.height - i, -1, -1)
        }
        .padding(.top, -6).padding(.bottom, -10)
        .accessibilityHidden(true)
    }
}

/// Đường răng cưa xé giấy, hai đầu khoét nửa vòng màu nền.
struct Perforation: View {
    var body: some View {
        Canvas { ctx, size in
            let r = size.height / 2
            ctx.fill(Path(ellipseIn: CGRect(x: -r, y: 0, width: 2 * r, height: 2 * r)), with: .color(LAColor.bg))
            ctx.fill(Path(ellipseIn: CGRect(x: size.width - r, y: 0, width: 2 * r, height: 2 * r)), with: .color(LAColor.bg))
            var p = Path()
            var x = r + 6
            p.move(to: CGPoint(x: x, y: r))
            var up = true
            while x < size.width - r - 6 {
                x += 5
                p.addLine(to: CGPoint(x: x, y: up ? r - 4 : r))
                up.toggle()
            }
            ctx.stroke(p, with: .color(LAColor.perf), style: StrokeStyle(lineWidth: 1.5, lineJoin: .round))
        }
        .frame(height: 22)
        .accessibilityHidden(true)
    }
}

/// Can chi dưới đường xé: dòng trên "Ngày … · Tháng …", dòng dưới "Trực … · Sao …" nhạt hơn. Không vừa một dòng thì mỗi mục một dòng.
struct CanChiLines: View {
    let items: [String]
    var body: some View {
        VStack(spacing: 2) {
            group(Array(items.prefix(2)), LAColor.ink2)
            if items.count > 2 { group(Array(items.dropFirst(2)), LAColor.ink3) }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20).padding(.vertical, 4)
    }

    private func group(_ g: [String], _ color: Color) -> some View {
        ViewThatFits(in: .horizontal) {
            Text(g.joined(separator: "  ·  ")).lineLimit(1)
            VStack(spacing: 2) { ForEach(g, id: \.self) { Text($0) } }
        }
        .font(LAType.secondary).foregroundColor(color).multilineTextAlignment(.center)
    }
}

struct NotePanel<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        VStack(spacing: 2) { content }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 12).fill(LAColor.paper2))
            .padding(.top, 8)
    }
}

/// Vòng đánh giá 5 đoạn: tô số đoạn theo mức bằng màu của mức, còn lại màu rãnh. Không có số.
struct GradeRing: View {
    let segments: Int
    let level: Int32
    let size: CGFloat
    var body: some View {
        Canvas { ctx, sz in
            let stroke = max(sz.width * 0.11, 2)
            let inset = stroke / 2 + sz.width * 0.06
            let rect = CGRect(x: inset, y: inset, width: sz.width - inset * 2, height: sz.height - inset * 2)
            let gap = 24.0
            for i in 0..<5 {
                var p = Path()
                let start = -90 + Double(i) * 72 + gap / 2
                p.addArc(center: CGPoint(x: rect.midX, y: rect.midY), radius: rect.width / 2,
                         startAngle: .degrees(start), endAngle: .degrees(start + 72 - gap), clockwise: false)
                ctx.stroke(p, with: .color(i < segments ? LAColor.grade(level) : LAColor.track),
                           style: StrokeStyle(lineWidth: stroke, lineCap: .round))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Ô "ĐÁNH GIÁ NGÀY" liền đáy tờ lịch: vòng 5 đoạn, tiêu đề mức, lý do, lời khuyên; góc dưới phải gấp nếp.
struct ScoreRow: View {
    let sheet: HomeSheet
    let onInfo: () -> Void
    var onDetail: () -> Void = {}
    @Environment(\.tone) private var tone
    @ScaledMetric(relativeTo: .body) private var ring: CGFloat = 40

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 0) {
                Text("ĐÁNH GIÁ NGÀY").font(LAType.caps).kerning(0.6).foregroundColor(LAColor.ink3)
                Button(action: onInfo) {
                    Image(systemName: "info.circle").font(.system(size: 16)).foregroundColor(tone.acc).frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Về đánh giá ngày")
                Spacer()
                HStack(spacing: 2) {
                    Text("Chi tiết").font(LAType.labelStrong)
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold))
                }
                .foregroundColor(tone.acc)
            }
            HStack(spacing: 12) {
                GradeRing(segments: Int(sheet.gradeSegments), level: sheet.gradeLevel, size: min(ring, 64))
                Text(sheet.gradeTitle).font(LAType.scoreLabel).foregroundColor(LAColor.ink)
            }
            Text(sheet.reason).font(LAType.secondary).foregroundColor(LAColor.ink2)
                .lineSpacing(LAType.spacing(15) * 0.6).fixedSize(horizontal: false, vertical: true).padding(.top, 2)
            Text(sheet.advice).font(LAType.label.italic()).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.leading, 16).padding(.trailing, 10).padding(.top, 6).padding(.bottom, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LAColor.paper2)
        .overlay(alignment: .top) { Rectangle().fill(LAColor.line2).frame(height: 1) }
        .overlay(alignment: .bottomTrailing) { PageCurl().frame(width: 22, height: 22) }
        .contentShape(Rectangle())
        .onTapGesture(perform: onDetail)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Đánh giá ngày: \(sheet.gradeTitle). \(sheet.reason). \(sheet.advice)")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(named: "Xem chi tiết ngày", onDetail)
    }
}

/// Ô ngày Tết thay ô đánh giá (ngày cuối năm, mùng 1–3): lời ấm, mùng 1–3 thêm giờ và hướng xuất hành.
struct TetDayRow: View {
    let tet: SheetTetDay
    var onDetail: () -> Void = {}
    @Environment(\.tone) private var tone
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(tet.label).font(LAType.caps).kerning(0.6).foregroundColor(LAColor.ink3)
                Spacer()
                HStack(spacing: 2) {
                    Text("Chi tiết").font(LAType.labelStrong)
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold))
                }
                .foregroundColor(tone.acc)
            }
            Text(tet.title).font(LAType.scoreLabel).foregroundColor(LAColor.ink)
            Text(tet.line).font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            if let lead = tet.travelLead, let rest = tet.travel {
                (Text(lead).font(LAType.secondaryStrong).foregroundColor(LAColor.ink) + Text(rest).font(LAType.secondary).foregroundColor(LAColor.ink2))
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 2)
            }
        }
        .padding(.leading, 16).padding(.trailing, 10).padding(.top, 10).padding(.bottom, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LAColor.paper2)
        .overlay(alignment: .top) { Rectangle().fill(LAColor.line2).frame(height: 1) }
        .contentShape(Rectangle())
        .onTapGesture(perform: onDetail)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(named: "Xem chi tiết ngày", onDetail)
    }
}

/// Nếp gấp góc dưới phải của tờ lịch.
struct PageCurl: View {
    var body: some View {
        Canvas { ctx, s in
            var corner = Path()
            corner.move(to: CGPoint(x: s.width, y: 0)); corner.addLine(to: CGPoint(x: s.width, y: s.height)); corner.addLine(to: CGPoint(x: 0, y: s.height))
            corner.closeSubpath()
            ctx.fill(corner, with: .color(LAColor.bg))
            var fold = Path()
            fold.move(to: CGPoint(x: s.width, y: 0)); fold.addLine(to: CGPoint(x: 0, y: s.height)); fold.addLine(to: CGPoint(x: 0, y: 6))
            fold.addQuadCurve(to: CGPoint(x: 6, y: 0), control: .zero)
            fold.closeSubpath()
            ctx.fill(fold, with: .linearGradient(Gradient(colors: [LAColor.curl2, LAColor.curl1]), startPoint: .zero, endPoint: CGPoint(x: s.width, y: s.height)))
        }
        .accessibilityHidden(true)
    }
}

/// Bảng "Về đánh giá ngày" (GradeInfoSheet, GradeInfo.kt Android): cách tổng hợp riêng của Lịch Âm, 5 mức, phần theo tuổi.
struct GradeInfoSheet: View {
    /// Mở phần giải thích cho đúng ngày đang xem (Trang chủ: Chi tiết ngày; Chi tiết ngày: "Vì sao ngày này…").
    var onExplain: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    private let levels: [(String, Int32)] = [("Rất tốt", 4), ("Tốt", 3), ("Bình thường", 2), ("Cân nhắc", 1), ("Nên tránh", 0)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    (Text("Đánh giá ngày do ") + Text("Lịch Âm tổng hợp").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                        + Text(" từ các yếu tố của lịch truyền thống: Hoàng đạo / Hắc đạo, sao tốt xấu Ngọc Hạp, Nhị thập bát tú, Thập nhị trực và các ngày kỵ (Nguyệt Kỵ, Tam Nương…). Mỗi yếu tố được cân nhắc rồi quy về một trong 5 mức."))
                    Text("Đây là cách tổng hợp riêng của Lịch Âm, không theo riêng một trường phái nào, nên có thể khác với lịch khác.")
                    HStack(alignment: .top, spacing: 0) {
                        ForEach(levels, id: \.0) { l in
                            VStack(spacing: 4) {
                                GradeRing(segments: Int(l.1) + 1, level: l.1, size: 34)
                                Text(l.0).font(LAType.caps).foregroundColor(LAColor.ink2).multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.vertical, 12).padding(.horizontal, 4)
                    .background(RoundedRectangle(cornerRadius: 16).fill(LAColor.paper2))
                    (Text("Theo tuổi: ").font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                        + Text("khi bạn nhập năm sinh, Lịch Âm xét thêm quan hệ giữa tuổi bạn và ngày (thiên can, địa chi, nạp âm). Một ngày có thể “Bình thường” với mọi người nhưng “Cân nhắc” với tuổi bạn."))
                    Text("Đánh giá mang tính tham khảo, giúp bạn sắp xếp việc cho thuận. Việc hệ trọng, bạn nên cân nhắc thêm hoàn cảnh thực tế.")
                    if let explain = onExplain {
                        Button(action: explain) {
                            HStack(spacing: 4) {
                                Text("Xem giải thích cho ngày này").font(LAType.bodyStrong)
                                Image(systemName: "chevron.right").font(.system(size: 14, weight: .bold))
                            }
                            .foregroundColor(LAColor.acc).frame(maxWidth: .infinity, minHeight: 52)
                            .overlay(Capsule().stroke(LAColor.accLine, lineWidth: 1))
                            .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .font(LAType.secondary).foregroundColor(LAColor.ink2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(20)
            }
            .background(LAColor.paper.ignoresSafeArea())
            .navigationTitle("Về đánh giá ngày")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Đóng") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}
