import SwiftUI
import LichAmCore

/// Ảnh dài "Báo cáo thần số" (TS5, ThanSoReportLayout Android): tờ giấy sáng, gáy sơn mài xanh tím than của nhóm Chiêm tinh,
/// chỉ vàng; ngang 360 điểm, xuất ảnh gấp 3 (1080 px), cao theo nội dung. Nội dung ở `core` (ThanSoReport), không in ngày sinh.
/// Cỡ chữ cố định của ảnh: nội dung và nhãn 14, tên 22, số trong vòng 18, số trong ấn 28 (như Android chia 3).
private enum RP {
    static let bg = Color(hex: 0xF6F1E7)
    static let paper = Color(hex: 0xFFFDF8)
    static let ink = Color(hex: 0x1C2620)
    static let ink2 = Color(hex: 0x3E453F)
    static let ink3 = Color(hex: 0x5F655F)
    static let line = Color(hex: 0xE6DCC8)
    static let navy = Color(hex: 0x1F2A55)
    static let gold = Color(hex: 0xE8BE5A)
    static let cream = Color(hex: 0xFFF3D6)
    static let green = Color(hex: 0x1B6A3E)
    static let navyTint = Color(hex: 0xE8E8EA)
    static let seal = Color(hex: 0x353F66)
    static let cream2 = Color(hex: 0xFFF3D6).opacity(0.82)
    static let left: CGFloat = 28
    static let width: CGFloat = 360 - 2 * 28
    /// Cao tối đa (điểm) trước khi rút lời: 4000 px của Android.
    static let maxH: CGFloat = 4000 / 3
    static func f(_ size: CGFloat, _ bold: Bool = false) -> Font { ShareInk.font(size, bold ? .bold : .regular) }
}

/// Đoạn chữ có phần đậm.
private func runsText(_ runs: [ThanSoReport.Run], color: Color, bold: Color, size: CGFloat = 14) -> Text {
    runs.reduce(Text("")) { t, r in
        t + Text(r.text).font(RP.f(size, r.bold)).foregroundColor(r.bold ? bold : color)
    }
}

struct ThanSoReportImage: View {
    let r: ThanSoReport.Report

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            band
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(r.sections.enumerated()), id: \.offset) { i, s in
                    if i > 0 { Rectangle().fill(RP.line).frame(height: 0.7).padding(.top, 5).padding(.bottom, 12) }
                    Text(s.title.uppercased()).font(RP.f(14, true)).foregroundColor(RP.navy).padding(.bottom, 5)
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(ThanSoReportIos.shared.items(s: s).enumerated()), id: \.offset) { _, it in block(it) }
                    }
                }
                Rectangle().fill(RP.line).frame(height: 0.7).padding(.top, 15).padding(.bottom, 12)
                foot
            }
            .padding(.horizontal, RP.left - 9.3).padding(.top, 21).padding(.bottom, 17)
        }
        .frame(width: 360 - 18.6)
        .background(RoundedRectangle(cornerRadius: 13).fill(RP.paper).shadow(color: .black.opacity(0.07), radius: 0, y: 2.7))
        .clipShape(RoundedRectangle(cornerRadius: 13))
        .padding(9.3)
        .frame(width: 360)
        .background(RP.bg)
        .environment(\.colorScheme, .light)
    }

    private var band: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(r.eyebrow).font(RP.f(14, true)).foregroundColor(RP.gold)
                Text(r.title).font(RP.f(22, true)).foregroundColor(RP.cream).fixedSize(horizontal: false, vertical: true)
                ForEach(r.sub, id: \.self) { Text($0).font(RP.f(14)).foregroundColor(RP.cream2) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let s = r.seal {
                ZStack {
                    Circle().fill(RP.seal)
                    Circle().strokeBorder(RP.gold, lineWidth: 2)
                    Circle().strokeBorder(RP.gold.opacity(0.5), lineWidth: 0.7).padding(5)
                    Text(s).font(RP.f(s.count > 2 ? 18 : 28, true)).foregroundColor(RP.cream)
                }
                .frame(width: 64, height: 64)
            }
        }
        .padding(.horizontal, RP.left - 9.3).padding(.top, 19).padding(.bottom, 17)
        .background(RP.navy)
        .overlay(alignment: .bottom) {
            VStack(spacing: 2) {
                Rectangle().fill(RP.gold).frame(height: 1.3)
                Rectangle().fill(RP.gold).frame(height: 0.7)
            }
            .offset(y: 4)
        }
        .padding(.bottom, 4)
    }

    private var foot: some View {
        HStack(spacing: 5) {
            ZStack(alignment: .topLeading) {
                Circle().fill(Color(hex: 0xEAD293)).frame(width: 10, height: 10)
                Circle().fill(Color(hex: 0xD6BA6E)).frame(width: 2.4, height: 2.4).offset(x: 2.3, y: 2.6)
            }
            (Text("Lịch Âm").font(RP.f(14, true)).foregroundColor(RP.green)
             + Text(String(ThanSoReport.shared.FOOT.dropFirst("Lịch Âm".count))).font(RP.f(14)).foregroundColor(RP.ink3))
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder private func block(_ b: ThanSoReportIos.Item) -> some View {
        switch b.kind {
        case "para":
            if b.accent { runsText(b.runs.map { ThanSoReport.Run(text: $0.text, bold: true) }, color: RP.navy, bold: RP.navy).fixedSize(horizontal: false, vertical: true) }
            else if b.muted { runsText(b.runs, color: RP.ink3, bold: RP.ink2).fixedSize(horizontal: false, vertical: true) }
            else { runsText(b.runs, color: RP.ink2, bold: RP.ink).fixedSize(horizontal: false, vertical: true) }
        case "num":
            HStack(alignment: .top, spacing: 9) {
                ring(b.number, 32)
                (Text(b.head + ".").font(RP.f(14, true)).foregroundColor(RP.ink) + Text(" " + b.text).font(RP.f(14)).foregroundColor(RP.ink2))
                    .fixedSize(horizontal: false, vertical: true)
            }
        case "grid":
            tray(legend: nil) { d in
                let n = Int(truncating: b.counts[d - 1])
                let arrow = b.arrowCells.contains { Int(truncating: $0) == d }
                ZStack {
                    RoundedRectangle(cornerRadius: 8.7).fill(n > 0 || arrow ? RP.seal : Color.clear)
                    RoundedRectangle(cornerRadius: 8.7).strokeBorder(arrow ? RP.gold : RP.cream.opacity(n > 0 ? 0.22 : 0.16), lineWidth: arrow ? 1.3 : 0.7)
                    if n > 0 {
                        Text(String(repeating: String(d), count: min(n, 4))).font(RP.f(n > 2 ? 14 : 22, true)).foregroundColor(arrow ? RP.gold : RP.cream)
                    } else {
                        Text(String(d)).font(RP.f(14, true)).foregroundColor(RP.cream.opacity(0.34))
                    }
                }
            }
        case "pairHead":
            HStack(spacing: 0) {
                Spacer(minLength: 0)
                Text(b.nameA).font(RP.f(14, true)).foregroundColor(RP.ink).multilineTextAlignment(.center).frame(width: 58.7)
                Text(b.nameB).font(RP.f(14, true)).foregroundColor(RP.ink).multilineTextAlignment(.center).frame(width: 58.7)
            }
        case "pairRow":
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 0) {
                    (Text(b.label).font(RP.f(14, true)).foregroundColor(RP.navy) + Text(b.same ? " · cùng số" : "").font(RP.f(14)).foregroundColor(RP.ink))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ring(b.numA, 29).frame(width: 58.7)
                    ring(b.numB, 29).frame(width: 58.7)
                }
                Text(b.text).font(RP.f(14)).foregroundColor(RP.ink2).fixedSize(horizontal: false, vertical: true)
            }
        case "pairGrid":
            tray(legend: (b.nameA, b.nameB)) { d in
                let ha = Int(truncating: b.a[d - 1]) > 0, hb = Int(truncating: b.b[d - 1]) > 0
                ZStack {
                    RoundedRectangle(cornerRadius: 8.7).fill(ha || hb ? RP.seal : Color.clear)
                    RoundedRectangle(cornerRadius: 8.7).strokeBorder(RP.cream.opacity(ha || hb ? 0.22 : 0.16), lineWidth: 0.7)
                    VStack(spacing: 4) {
                        Text(String(d)).font(RP.f(ha || hb ? 22 : 14, true)).foregroundColor(ha || hb ? RP.cream : RP.cream.opacity(0.34))
                        HStack(spacing: 6) { dot(RP.cream, ha); dot(RP.gold, hb) }
                    }
                }
            }
        default:
            EmptyView()
        }
    }

    private func ring(_ t: String, _ d: CGFloat) -> some View {
        let size: CGFloat = t.count > 2 ? 14 : 18
        let w = max(d, CGFloat(t.count) * size * 0.62 + 9)
        return ZStack {
            Circle().fill(RP.navyTint)
            Circle().strokeBorder(RP.navy, lineWidth: 1.7)
            Text(t).font(RP.f(size, true)).foregroundColor(RP.navy)
        }
        .frame(width: w, height: w)
    }

    private func dot(_ c: Color, _ on: Bool) -> some View {
        Group {
            if on { Circle().fill(c) } else { Circle().strokeBorder(c.opacity(0.5), lineWidth: 0.8) }
        }
        .frame(width: 7, height: 7)
    }

    /// Khay sơn mài 3×3: nhãn hàng bên trái (Trí tuệ 3-6-9, Cảm xúc 2-5-8, Thể chất 1-4-7); [legend]: hai tên kèm chấm.
    private func tray<C: View>(legend: (String, String)?, @ViewBuilder cell: @escaping (Int) -> C) -> some View {
        VStack(alignment: .leading, spacing: 4.7) {
            if let lg = legend {
                HStack(spacing: 6) {
                    Spacer().frame(width: 63)
                    dot(RP.cream, true); Text(lg.0).font(RP.f(14)).foregroundColor(RP.cream2)
                    dot(RP.gold, true).padding(.leading, 8); Text(lg.1).font(RP.f(14)).foregroundColor(RP.cream2)
                }
                .padding(.bottom, 4)
            }
            ForEach(Array([("Trí tuệ", [3, 6, 9]), ("Cảm xúc", [2, 5, 8]), ("Thể chất", [1, 4, 7])].enumerated()), id: \.offset) { _, row in
                HStack(spacing: 4.7) {
                    Text(row.0).font(RP.f(14)).foregroundColor(RP.cream2).frame(width: 63, alignment: .leading)
                    ForEach(row.1, id: \.self) { d in cell(d).frame(width: 40, height: 40) }
                }
            }
        }
        .padding(9.3)
        .background(RoundedRectangle(cornerRadius: 12).fill(RP.navy))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(RP.gold.opacity(0.35), lineWidth: 0.7).padding(2.7))
        .frame(maxWidth: .infinity)
    }
}

/// Nút "Lưu báo cáo thành ảnh": dựng ảnh ở mức đủ ý nhất mà không quá cao (rút lời theo [build] từ mức 0 tới 3), rồi mở bảng gửi.
struct ThanSoReportButton: View {
    let sub: String
    let text: String
    let key: String
    let build: (Int32) -> ThanSoReport.Report
    @State private var img: Image?

    var body: some View {
        Group {
            if let img {
                ShareLink(item: img, message: Text(text), preview: SharePreview("Báo cáo thần số học", image: img)) { label(busy: false) }
            } else {
                label(busy: true)
            }
        }
        .task(id: key) { img = nil; img = Self.render(build) }
        // CI: qa_share_card = "report" mở ảnh báo cáo toàn màn để chụp.
        .fullScreenCover(isPresented: .constant(UserDefaults.standard.string(forKey: "qa_share_card") == "report")) {
            ScrollView { ThanSoReportImage(r: Self.pick(build)).frame(maxWidth: .infinity) }.background(Color.black.ignoresSafeArea())
        }
    }

    @MainActor private static func pick(_ build: (Int32) -> ThanSoReport.Report) -> ThanSoReport.Report {
        var last = build(0)
        for lv in Int32(0)..<Int32(ThanSoReport.shared.LEVELS) {
            let r = build(lv)
            last = r
            let rd = ImageRenderer(content: ThanSoReportImage(r: r))
            if let h = rd.uiImage?.size.height, h <= RP.maxH { return r }
        }
        return last
    }

    @MainActor private static func render(_ build: (Int32) -> ThanSoReport.Report) -> Image? {
        let rd = ImageRenderer(content: ThanSoReportImage(r: pick(build)))
        rd.scale = 3
        return rd.uiImage.map { Image(uiImage: $0) }
    }

    private func label(busy: Bool) -> some View {
        HStack(spacing: 10) {
            if busy { ProgressView().tint(LAColor.acc) } else { Image(systemName: "square.and.arrow.up").font(.system(size: 18, weight: .semibold)).foregroundColor(LAColor.acc) }
            VStack(alignment: .leading, spacing: 1) {
                Text(busy ? "Đang tạo ảnh…" : "Lưu báo cáo thành ảnh").font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                Text(sub).font(LAType.label).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !busy { Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundColor(LAColor.acc) }
        }
        .padding(.horizontal, 16).padding(.vertical, 8).frame(minHeight: 56)
        .background(RoundedRectangle(cornerRadius: 16).strokeBorder(LAColor.accLine, lineWidth: 1.5))
        .accessibilityElement(children: .combine)
    }
}
