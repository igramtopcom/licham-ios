import SwiftUI
import LichAmCore

/// Màn chào lần đầu mở app (Android WelcomeScreen, SPEC-028 v8): ba bước, "Để sau" luôn ở góc phải, quay lại từ bước 2,
/// chấm bấm được, vuốt ngang; không hỏi thông tin, không xin quyền. Tờ lịch và các nhãn dùng đúng ngày người dùng mở app.
struct WelcomeView: View {
    let onStart: () -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduce
    /// CI chụp màn: qa_welcome_step mở thẳng bước 2 hay 3.
    @State private var step = min(max(UserDefaults.standard.integer(forKey: "qa_welcome_step"), 0), 2)
    @State private var forward = true

    private static let gold = Color(red: 0xF6 / 255, green: 0xBF / 255, blue: 0x42 / 255)
    private static let goldLM = Color(red: 0x9A / 255, green: 0x70 / 255, blue: 0)
    private static let goldText = Color(red: 0x7D / 255, green: 0x5A / 255, blue: 0)
    static let shadow = Color(red: 0x7A / 255, green: 0x50 / 255, blue: 0x1E / 255)

    private var dark: Bool { scheme == .dark }
    private var goldSmall: Color { dark ? Self.gold : Self.goldText }

    private struct Step { let parts: [(String, Bool)]; let body: String }
    private static let steps: [Step] = [
        Step(parts: [("Lịch âm dương\ncủa ", false), ("người Việt", true)],
             body: "Ngày âm, ngày dương trên cùng một trang, dễ xem như tờ lịch\u{00A0}bloc treo trong nhà."),
        Step(parts: [("Xem ", false), ("ngày lành", true), ("\ntháng tốt", false)],
             body: "Can chi, tiết khí, ngũ hành và giờ\u{00A0}hoàng\u{00A0}đạo của từng ngày, giúp chọn đúng dịp cho việc hệ trọng."),
        Step(parts: [("Giữ trọn những ngày\ncả nhà ", false), ("sum họp", true)],
             body: "Giỗ ông bà, sinh nhật người thân, Rằm, Mùng 1 và lễ Tết đều được nhắc trước, để cả nhà kịp chuẩn bị."),
    ]

    private struct Day {
        let solar: Int32, header: String, weekday: String, lunar: String, canChi: String, term: String, element: String
    }
    private static let months = ["MỘT", "HAI", "BA", "TƯ", "NĂM", "SÁU", "BẢY", "TÁM", "CHÍN", "MƯỜI", "MƯỜI MỘT", "MƯỜI HAI"]
    private let day: Day = {
        let jd = AppZone.todayJd()
        let d = DayCalculator.shared.of(jd: jd)
        let s = LunarCalendar.shared.jdToDate(jd: jd)
        let l = d.lunar
        return Day(solar: s.day, header: "THÁNG \(months[Int(s.month) - 1])", weekday: HomeTextKt.WEEKDAY_NAMES[Int(HomeTextKt.weekdayIndex(jd: jd))],
                   lunar: "\(l.day) / \(l.month)\(l.isLeap ? " nhuận" : "") âm lịch", canChi: d.canChiDay.label, term: d.solarTerm.label,
                   element: d.napAm.element)
    }()

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { go(step - 1) } label: {
                    Image(systemName: "arrow.left").font(.system(size: 20, weight: .medium)).foregroundColor(LAColor.ink2)
                        .frame(width: 48, height: 48)
                }
                .buttonStyle(.plain).opacity(step > 0 ? 1 : 0).disabled(step == 0).accessibilityLabel("Quay lại bước trước")
                Spacer()
                Button(action: onStart) {
                    Text("Để sau").font(LAType.secondary).foregroundColor(LAColor.ink2).padding(.horizontal, 14).frame(minHeight: 48)
                }
                .buttonStyle(.plain).accessibilityHint("Bỏ qua phần giới thiệu")
            }
            .padding(.horizontal, 12).padding(.top, 8)

            ZStack {
                stage(step).id(step)
                    .transition(.asymmetric(insertion: .opacity.combined(with: .offset(x: forward ? 24 : -24)), removal: .opacity))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 20).onEnded { g in
                if g.translation.width < -50 { next() } else if g.translation.width > 50 { go(step - 1) }
            })

            VStack(spacing: 16) {
                HStack(spacing: 0) {
                    ForEach(0..<3, id: \.self) { i in
                        Button { go(i) } label: {
                            Capsule().fill(i == step ? LAColor.accFill : (dark ? Color(red: 0.42, green: 0.39, blue: 0.35) : Color(red: 0.70, green: 0.65, blue: 0.54)))
                                .frame(width: i == step ? 24 : 8, height: 8)
                                .frame(width: i == step ? 40 : 28, height: 32)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Bước \(i + 1)").accessibilityAddTraits(i == step ? .isSelected : [])
                    }
                }
                .animation(.easeOut(duration: 0.25), value: step)
                Button(action: next) {
                    HStack(spacing: 9) {
                        Text(step < 2 ? "Tiếp tục" : "Bắt đầu xem lịch").font(LAType.bodyStrong)
                        Image(systemName: "paperplane.fill").font(.system(size: 14))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: 340, minHeight: 54)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(LAColor.accFill))
                    .shadow(color: LAColor.accFill.opacity(0.35), radius: 8, y: 3)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 28).padding(.vertical, 24)
        }
        .background(LAColor.bg.ignoresSafeArea())
    }

    private func go(_ n: Int) {
        guard (0...2).contains(n), n != step else { return }
        forward = n > step
        withAnimation(.easeOut(duration: 0.4)) { step = n }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private func next() {
        if step < 2 { go(step + 1) } else { UIImpactFeedbackGenerator(style: .medium).impactOccurred(); onStart() }
    }

    @ViewBuilder private func stage(_ n: Int) -> some View {
        VStack(spacing: 0) {
            GeometryReader { geo in
                let k = max(0.4, min(1, (geo.size.height - 24) / 300, geo.size.width / 340))
                ZStack {
                    switch n {
                    case 0: heroCalendar
                    case 1: heroDay
                    default: heroTree
                    }
                }
                .frame(width: 340, height: 300)
                .scaleEffect(k)
                .frame(width: geo.size.width, height: geo.size.height)
                .offset(y: 10 * k)
            }
            headline(Self.steps[n].parts).padding(.top, 16)
            Text(Self.steps[n].body + "\n\n")
                .font(LAType.body).foregroundColor(LAColor.ink2).multilineTextAlignment(.center)
                .lineLimit(3, reservesSpace: true)
                .frame(maxWidth: 300).padding(.top, 12)
        }
        .padding(.horizontal, 28)
    }

    private func headline(_ parts: [(String, Bool)]) -> some View {
        var t = Text("")
        for (s, em) in parts {
            t = t + (em ? Text(s).italic().foregroundColor(dark ? Self.gold : Self.goldLM) : Text(s))
        }
        return t.font(.custom("PlayfairDisplay-Bold", size: 30, relativeTo: .title)).foregroundColor(LAColor.ink)
            .multilineTextAlignment(.center).lineSpacing(4).frame(maxWidth: 340)
            .accessibilityAddTraits(.isHeader)
    }

    // MARK: Hình minh họa

    private func glow(_ strength: Double, cy: CGFloat = 0.47) -> some View {
        let k = (dark ? 0.7 : 1) * 0.7
        return RadialGradient(stops: [
            .init(color: Self.gold.opacity(strength * k), location: 0),
            .init(color: Self.gold.opacity(strength * 0.45 * k), location: 0.35),
            .init(color: Self.gold.opacity(strength * 0.12 * k), location: 0.6),
            .init(color: .clear, location: 0.8),
        ], center: UnitPoint(x: 0.5, y: cy), startRadius: 0, endRadius: 150)
        .frame(width: 300, height: 300)
    }

    private var heroCalendar: some View {
        let paper: [Color] = dark
            ? [Color(red: 0.23, green: 0.18, blue: 0.12), Color(red: 0.18, green: 0.14, blue: 0.09), Color(red: 0.13, green: 0.11, blue: 0.07)]
            : [Color(red: 1, green: 1, blue: 0.97), Color(red: 1, green: 0.96, blue: 0.87), Color(red: 0.95, green: 0.89, blue: 0.74)]
        let sheet = dark ? Color(red: 0.16, green: 0.13, blue: 0.09) : Color(red: 0.95, green: 0.89, blue: 0.77)
        let edge = Self.shadow.opacity(dark ? 0.45 : 0.18)
        return ZStack {
            glow(0.4)
            ZStack(alignment: .topLeading) {
                ForEach([8.0, 4.0], id: \.self) { o in
                    RoundedRectangle(cornerRadius: 8).fill(sheet).overlay(RoundedRectangle(cornerRadius: 8).stroke(edge, lineWidth: 1))
                        .frame(width: 208, height: 268).offset(x: o, y: o)
                }
                VStack(spacing: 0) {
                    ZStack {
                        LinearGradient(colors: [LAColor.accFill.opacity(0.82), LAColor.accFill], startPoint: .top, endPoint: .bottom)
                        Text(day.header).font(LAType.labelStrong).tracking(2).foregroundColor(.white).lineLimit(1)
                    }
                    .frame(height: 46)
                    VStack(spacing: 2) {
                        Text("\(day.solar)").font(LAType.dayNumber(112)).foregroundColor(dark ? LAColor.ink : Color(red: 0.1, green: 0.1, blue: 0.1))
                            .lineLimit(1).minimumScaleFactor(0.5)
                        Text(day.weekday).font(LAType.secondaryMedium).foregroundColor(dark ? LAColor.ink2 : Color(red: 0.24, green: 0.27, blue: 0.25))
                        Text(day.lunar).font(.custom("PlayfairDisplay-Bold", size: 19)).italic().foregroundColor(goldSmall).padding(.top, 2)
                    }
                    .frame(maxHeight: .infinity).offset(y: -10)
                }
                .frame(width: 208, height: 268)
                .background(LinearGradient(stops: [.init(color: paper[0], location: 0), .init(color: paper[1], location: 0.6), .init(color: paper[2], location: 1)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(edge, lineWidth: 1))
                .shadow(color: Self.shadow.opacity(0.3), radius: 6, y: 3)
            }
            .frame(width: 218, height: 278)
            .rotationEffect(.degrees(-1.5))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tờ lịch hôm nay: \(day.weekday), ngày \(day.solar), \(day.lunar)")
    }

    private var heroDay: some View {
        let ring = dark ? Self.gold : Self.goldLM
        return ZStack {
            glow(0.32, cy: 0.48)
            Circle().trim(from: 0, to: 290.0 / 360).rotation(.degrees(125))
                .stroke(ring.opacity(dark ? 0.4 : 0.36), style: StrokeStyle(lineWidth: 1.2, dash: [5, 5]))
                .frame(width: 288, height: 288).offset(y: -4)
            VStack(spacing: 0) {
                Text("\(day.solar)").font(LAType.dayNumber(84)).foregroundColor(LAColor.ink).lineLimit(1).minimumScaleFactor(0.5)
                Text(day.lunar).font(.custom("PlayfairDisplay-Bold", size: 15)).italic().foregroundColor(goldSmall)
            }
            .padding(.bottom, 20)
            .frame(width: 160, height: 160)
            .background(Circle().fill(LAColor.paper))
            .overlay(Circle().stroke(ring.opacity(dark ? 0.45 : 0.35), lineWidth: 1.2))
            .shadow(color: Self.shadow.opacity(0.3), radius: 6, y: 3)
            .offset(y: -4)
            WelcomePills(day: (day.canChi, day.term, day.element), gold: goldSmall, reduce: reduce)
        }
        .frame(width: 340, height: 300)
    }

    private var heroTree: some View {
        let gio = dark ? Color(red: 0.75, green: 0.54, blue: 0.29) : Color(red: 0.54, green: 0.35, blue: 0.11)
        let tet = dark ? Color(red: 0.88, green: 0.48, blue: 0.42) : Color(red: 0.70, green: 0.23, blue: 0.18)
        return ZStack {
            glow(0.38)
            Canvas { ctx, size in
                let sx = size.width / 260, sy = size.height / 220
                let wood: [Color] = dark ? [Color(red: 0.54, green: 0.45, blue: 0.32), Color(red: 0.48, green: 0.39, blue: 0.28)]
                                         : [Color(red: 0.55, green: 0.44, blue: 0.25), Color(red: 0.37, green: 0.29, blue: 0.16)]
                func q(_ p: [CGFloat]) -> Path {
                    var path = Path()
                    path.move(to: CGPoint(x: p[0] * sx, y: p[1] * sy))
                    var i = 2
                    while i + 3 < p.count {
                        path.addQuadCurve(to: CGPoint(x: p[i + 2] * sx, y: p[i + 3] * sy), control: CGPoint(x: p[i] * sx, y: p[i + 1] * sy))
                        i += 4
                    }
                    return path
                }
                let trunk = GraphicsContext.Shading.linearGradient(Gradient(stops: [.init(color: wood[0], location: 0), .init(color: wood[1], location: 0.75), .init(color: wood[1].opacity(0), location: 1)]),
                                                                   startPoint: CGPoint(x: 0, y: 40 * sy), endPoint: CGPoint(x: 0, y: 214 * sy))
                ctx.stroke(q([130, 214, 128, 165, 131, 125, 135, 85, 130, 34]), with: trunk, style: StrokeStyle(lineWidth: 6.5 * sx, lineCap: .round))
                let br = GraphicsContext.Shading.linearGradient(Gradient(colors: wood), startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height))
                for p in [[131, 96, 110, 80, 82, 60], [131, 120, 160, 112, 186, 104], [130, 150, 108, 160, 82, 168]] as [[CGFloat]] {
                    ctx.stroke(q(p), with: br, style: StrokeStyle(lineWidth: 3.5 * sx, lineCap: .round))
                }
                var c2 = ctx
                c2.opacity = 0.65
                c2.stroke(q([133, 70, 141, 66, 149, 60]), with: br, style: StrokeStyle(lineWidth: 2 * sx, lineCap: .round))
                c2.stroke(q([130, 186, 134, 182, 138, 177]), with: br, style: StrokeStyle(lineWidth: 2 * sx, lineCap: .round))
            }
            .frame(width: 340, height: 300)
            WelcomeLeaf(icon: "flame.fill", tint: gio, key: "Giỗ", name: "Ông ngoại", date: "Hằng năm âm lịch", pointer: 2, delay: 0.2, reduce: reduce)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).offset(y: 20)
            WelcomeLeaf(icon: "gift.fill", tint: LAColor.acc, key: "Sinh nhật", name: "Mẹ", date: "Hằng năm dương lịch", pointer: 3, delay: 0.7, reduce: reduce)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing).offset(y: 4)
            WelcomeLeaf(icon: "sparkles", tint: tet, key: "Lễ Tết", name: "Tết Nguyên Đán", date: "Mùng 1 tháng Giêng", pointer: 1, delay: 1.2, reduce: reduce)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading).offset(y: -14)
        }
        .frame(width: 340, height: 300)
    }
}

/// Bước 2: ba nhãn Can chi, Tiết khí, Ngũ hành hiện lần lượt rồi lặp lại (máy giảm chuyển động: hiện cả ba).
private struct WelcomePills: View {
    let day: (String, String, String)
    let gold: Color
    let reduce: Bool
    @State private var shown = 0

    var body: some View {
        ZStack {
            pill("circle.lefthalf.filled", "Can chi", day.0, gold, on: shown >= 1).frame(maxHeight: .infinity, alignment: .top)
            pill("leaf.fill", "Tiết khí", day.1, LAColor.acc, on: shown >= 2).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            pill(Self.elementIcon(day.2), "Ngũ hành", "Hành \(day.2)", Self.elementColor(day.2), on: shown >= 3)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        }
        .task {
            if reduce { shown = 3; return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 200_000_000); withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) { shown = 1 }
                try? await Task.sleep(nanoseconds: 1_200_000_000); withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) { shown = 2 }
                try? await Task.sleep(nanoseconds: 1_400_000_000); withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) { shown = 3 }
                try? await Task.sleep(nanoseconds: 3_200_000_000); withAnimation(.easeOut(duration: 0.5)) { shown = 0 }
            }
        }
    }

    private func pill(_ icon: String, _ key: String, _ value: String, _ tint: Color, on: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).font(.system(size: 16, weight: .semibold)).foregroundColor(tint)
                .frame(width: 34, height: 34).background(Circle().fill(tint.opacity(0.14)))
            VStack(alignment: .leading, spacing: 0) {
                Text(key).font(LAType.metaStrong).foregroundColor(LAColor.ink2)
                Text(value).font(.custom("PlayfairDisplay-Bold", size: 17)).foregroundColor(tint).lineLimit(1).fixedSize()
            }
        }
        .padding(.horizontal, 12)
        .frame(width: 158, height: 56)
        .background(Capsule().fill(LAColor.paper))
        .overlay(Capsule().stroke(tint.opacity(0.35), lineWidth: 1.2))
        .shadow(color: WelcomeView.shadow.opacity(0.25), radius: 4, y: 2)
        .opacity(on ? 1 : 0).scaleEffect(on ? 1 : 0.8)
    }

    static func elementIcon(_ e: String) -> String {
        switch e {
        case "Thủy": return "drop.fill"
        case "Hỏa": return "flame.fill"
        case "Mộc": return "leaf.fill"
        case "Kim": return "circle.hexagongrid.fill"
        default: return "mountain.2.fill"
        }
    }

    /// Màu theo hành (cùng bảng với Xem tuổi Android: dịu, đủ tương phản trên nền giấy).
    static func elementColor(_ e: String) -> Color {
        switch e {
        case "Kim": return LAColor.dyn(0x766654, 0xC8BBA8)
        case "Mộc": return LAColor.dyn(0x4E8A5B, 0x7DBA88)
        case "Thủy": return LAColor.dyn(0x3E6E9E, 0x7FA8D4)
        case "Hỏa": return LAColor.dyn(0xC0533F, 0xE38A76)
        default: return LAColor.dyn(0x9A7038, 0xD2A86A)
        }
    }
}

/// Bước 3: một chiếc lá (thẻ bo 24, góc hướng vào cành bo 6), huy hiệu tròn nhô trên mép.
private struct WelcomeLeaf: View {
    let icon: String
    let tint: Color
    let key: String
    let name: String
    let date: String
    let pointer: Int
    let delay: Double
    let reduce: Bool
    @Environment(\.colorScheme) private var scheme
    @State private var k: CGFloat = 0

    var body: some View {
        let dark = scheme == .dark
        let fill: [Color] = dark ? [Color(red: 0.16, green: 0.15, blue: 0.13), Color(red: 0.14, green: 0.13, blue: 0.11)]
                                 : [Color(red: 1, green: 0.99, blue: 0.96), Color(red: 0.97, green: 0.93, blue: 0.82)]
        let outline = (dark ? Color(red: 0.79, green: 0.63, blue: 0.29) : Color(red: 0.60, green: 0.44, blue: 0)).opacity(dark ? 0.5 : 0.6)
        let shape = LeafShape(pointer: pointer)
        return ZStack(alignment: .top) {
            VStack(spacing: 0) {
                Text(key).font(LAType.metaStrong).foregroundColor(tint)
                Text(name).font(.custom("PlayfairDisplay-Bold", size: 17)).foregroundColor(LAColor.ink).lineLimit(1).fixedSize()
                Text(date).font(LAType.meta).foregroundColor(LAColor.ink2).lineLimit(1).fixedSize()
            }
            .padding(.top, 20).padding(.horizontal, 8)
            .frame(width: 150, height: 96, alignment: .top)
            .background(shape.fill(LinearGradient(colors: fill, startPoint: .top, endPoint: .bottom)))
            .overlay(shape.stroke(outline, lineWidth: 1.5))
            .shadow(color: WelcomeView.shadow.opacity(0.25), radius: 4, y: 2)
            .padding(.top, 16)
            Image(systemName: icon).font(.system(size: 15, weight: .semibold)).foregroundColor(.white)
                .frame(width: 34, height: 34)
                .background(Circle().fill(tint))
                .overlay(Circle().stroke(LAColor.paper, lineWidth: 2.5))
                .shadow(color: tint.opacity(0.4), radius: 3, y: 1)
        }
        .frame(width: 150, height: 112)
        .opacity(Double(min(max(k, 0), 1)))
        .scaleEffect(0.6 + 0.4 * k)
        .rotationEffect(.degrees(-6 * (1 - Double(k))))
        .onAppear {
            if reduce { k = 1; return }
            withAnimation(.spring(response: 0.7, dampingFraction: 0.6).delay(delay)) { k = 1 }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct LeafShape: Shape {
    let pointer: Int
    func path(in r: CGRect) -> Path {
        let big: CGFloat = 24, small: CGFloat = 6
        let tl = pointer == 0 ? small : big, tr = pointer == 1 ? small : big, br = pointer == 2 ? small : big, bl = pointer == 3 ? small : big
        var p = Path()
        p.move(to: CGPoint(x: r.minX + tl, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - tr, y: r.minY))
        p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.minY), tangent2End: CGPoint(x: r.maxX, y: r.minY + tr), radius: tr)
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - br))
        p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.maxY), tangent2End: CGPoint(x: r.maxX - br, y: r.maxY), radius: br)
        p.addLine(to: CGPoint(x: r.minX + bl, y: r.maxY))
        p.addArc(tangent1End: CGPoint(x: r.minX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.maxY - bl), radius: bl)
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + tl))
        p.addArc(tangent1End: CGPoint(x: r.minX, y: r.minY), tangent2End: CGPoint(x: r.minX + tl, y: r.minY), radius: tl)
        p.closeSubpath()
        return p
    }
}
