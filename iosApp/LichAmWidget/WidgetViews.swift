import WidgetKit
import SwiftUI
import LichAmCore

// MARK: - Widget màn hình chính và màn khóa (SPEC-034, widget Android Tờ lịch / Hôm nay)
//
// Tệp này dùng chung cho widget và app (app hiện bản xem trước để chụp màn trên CI).
// Tính ngay trong widget bằng lõi LichAmCore: tờ lịch hôm nay theo đúng luật tờ lịch Home
// (HomeSheets: mức ngày Hắc đạo tối đa "Tốt", giờ hoàng đạo theo giờ máy, âm lịch UTC+7).
// Sự kiện của bạn (giỗ, sinh nhật) đọc từ App Group do app ghi; chưa có thì widget nêu ngày lễ gần nhất.

/// Kho chung giữa app và widget (App Group).
enum SharedStore {
    static let group = "group.com.rvn.licham"
    static let eventsKey = "events.raw"
    static var defaults: UserDefaults? { UserDefaults(suiteName: group) }
    /// "Hiện giỗ, sinh nhật trên widget" (Android Widgets.showMine): tắt thì widget chỉ hiện ngày lễ chung.
    static let showMineKey = "widget.showMine"
    static var showMine: Bool { defaults?.object(forKey: showMineKey) as? Bool ?? true }
}

struct DayEntry: TimelineEntry {
    let date: Date
    let jd: Int32
    let hour: Int32
}

struct DayProvider: TimelineProvider {
    func placeholder(in context: Context) -> DayEntry { entry(Date()) }

    func getSnapshot(in context: Context, completion: @escaping (DayEntry) -> Void) { completion(entry(Date())) }

    /// Mốc đổi: đầu mỗi giờ chi (giờ lẻ: 23h, 1h, 3h…) để ô giờ tốt đúng lúc, gồm cả nửa đêm (đổi ngày) trong 26 giờ tới.
    func getTimeline(in context: Context, completion: @escaping (Timeline<DayEntry>) -> Void) {
        let now = Date()
        let cal = Calendar.current
        var entries = [entry(now)]
        var t = cal.date(bySetting: .minute, value: 0, of: now) ?? now
        if t <= now { t = cal.date(byAdding: .hour, value: 1, to: t) ?? now }
        while entries.count < 30, t.timeIntervalSince(now) < 26 * 3600 {
            let h = cal.component(.hour, from: t)
            if h % 2 == 1 || h == 0 { entries.append(entry(t)) }
            t = cal.date(byAdding: .hour, value: 1, to: t) ?? t.addingTimeInterval(3600)
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private func entry(_ d: Date) -> DayEntry { DayEntry(date: d, jd: AppZone.todayJd(now: d), hour: AppZone.hour(now: d)) }
}

/// Dữ kiện một tờ lịch cho widget.
struct WDay {
    let sheet: HomeSheet
    let lunarShort: String
    let lunarMonth: Int32
    let tet: Bool
    let ram: Bool
    let chip: String?
    /// Dải sự kiện: [tên, khi nào, jd, id sự kiện hoặc ""] (HomeExtras.widgetEvent).
    let event: [String]?

    /// Chữ riêng của widget Hôm nay (dòng giờ tốt theo đồng hồ, tên tháng âm, năm).
    let today: WidgetToday
    /// Sự kiện của bạn dạng JSON (công tắc "Hiện giỗ, sinh nhật trên widget" tắt thì nil): cho ô tuần, ô tháng.
    let raw: String?
    let jd: Int32

    init(_ e: DayEntry) {
        jd = e.jd
        raw = SharedStore.showMine ? SharedStore.defaults?.string(forKey: SharedStore.eventsKey) : nil
        today = WidgetUi.shared.today(jd: e.jd, hour: e.hour)
        event = HomeExtras.shared.widgetEvent(raw: raw, todayJd: e.jd)
        sheet = HomeSheets.shared.of(jd: e.jd, todayJd: e.jd, hour: e.hour)
        let l = LunarCalendar.shared.jdToLunar(dayNumber: e.jd, timeZone: 7.0)
        lunarMonth = l.month
        lunarShort = "\(l.day)/\(l.month)\(l.isLeap ? " nhuận" : "") âm"
        tet = sheet.tetMode
        ram = l.day == 15 || l.day == 1
        chip = sheet.chips.first(where: { $0.strong })?.label ?? sheet.chips.first?.label
    }

    /// Gáy tờ lịch: xanh lá mặc định, đỏ dịp Tết, nâu đồng ngày rằm, mùng 1 (quy ước màu thờ cúng).
    var bind: Color { tet ? LAColor.red : ram ? LAColor.lunar : LAColor.acc }
    var solar: Color { tet ? LAColor.red : sheet.dayOff ? LAColor.red : LAColor.acc }
    var good: [SheetHour] { sheet.hours.filter { $0.state >= 0 } }
    /// Tên dịp ngắn cho cỡ nhỏ ("Mùng 1", "Nguyên Tiêu"); nil ngày thường.
    var chipShort: String? { chip.map { WidgetUi.shared.chipShort(chip: $0) } }
    /// Lời đọc cho VoiceOver: "Thứ Hai 7 tháng 12, ngày 29 tháng Mười âm, Bình thường".
    var spoken: String {
        "\(sheet.weekday) \(sheet.solarDay) \(sheet.solarMonthLine.lowercased()), ngày \(sheet.lunarDay) tháng \(sheet.lunarMonthName) âm, \(chip ?? sheet.gradeLabel)"
    }
    /// Sự kiện của bạn mở chi tiết sự kiện; ngày lễ mở Chi tiết ngày của lễ.
    var eventURL: URL? {
        guard let ev = event else { return nil }
        return ev[3].isEmpty ? Int32(ev[2]).map(WDay.dayURL) : URL(string: "licham://event/\(ev[3])")
    }
    static func dayURL(_ jd: Int32) -> URL { URL(string: "licham://day/\(jd)")! }
}

/// Gáy lịch: dải màu với hai lỗ đóng gáy.
private struct WBind: View {
    let color: Color
    var body: some View {
        ZStack {
            color
            HStack(spacing: 0) {
                Spacer()
                Circle().fill(LAColor.paper).frame(width: 7, height: 7)
                Spacer(); Spacer()
                Circle().fill(LAColor.paper).frame(width: 7, height: 7)
                Spacer()
            }
        }
        .frame(height: 12)
    }
}

/// Vòng 5 đoạn như ô Đánh giá ngày của tờ lịch.
private struct WRing: View {
    let segments: Int
    let level: Int32
    let size: CGFloat
    var body: some View {
        Canvas { ctx, sz in
            let stroke = max(sz.width * 0.13, 2)
            let inset = stroke / 2 + 1
            let rect = CGRect(x: inset, y: inset, width: sz.width - inset * 2, height: sz.height - inset * 2)
            for i in 0..<5 {
                var p = Path()
                let start = -90 + Double(i) * 72 + 12
                p.addArc(center: CGPoint(x: rect.midX, y: rect.midY), radius: rect.width / 2,
                         startAngle: .degrees(start), endAngle: .degrees(start + 48), clockwise: false)
                ctx.stroke(p, with: .color(i < segments ? LAColor.grade(level) : LAColor.track), style: StrokeStyle(lineWidth: stroke, lineCap: .round))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

private struct WGrade: View {
    let d: WDay
    var body: some View {
        HStack(spacing: 6) {
            WRing(segments: Int(d.sheet.gradeSegments), level: d.sheet.gradeLevel, size: 18)
            Text(d.sheet.gradeLabel).font(LAType.labelStrong).foregroundColor(LAColor.ink).lineLimit(1)
        }
    }
}

/// Tờ lịch cỡ nhỏ (Android w_sheet 2x2): số dương và số âm to cạnh nhau, thứ và tháng âm dưới số; dòng cuối là tên dịp (ngày có dịp)
/// hoặc mức ngày.
struct SheetSmall: View {
    let d: WDay
    var body: some View {
        VStack(spacing: 0) {
            WBind(color: d.bind)
            Spacer(minLength: 4)
            HStack(alignment: .top, spacing: 0) {
                WNumber(value: Int(d.sheet.solarDay), name: d.sheet.weekday, color: d.solar, size: 50)
                Rectangle().fill(LAColor.line).frame(width: 1, height: 54).padding(.top, 10)
                WNumber(value: Int(d.sheet.lunarDay), name: d.today.lunarMonthLabel, color: LAColor.lunar, size: 50)
            }
            .padding(.horizontal, 4)
            Spacer(minLength: 4)
            Group {
                if let c = d.chipShort {
                    Text(c).font(LAType.labelStrong).foregroundColor(d.ram || d.tet ? LAColor.lunar : LAColor.acc).lineLimit(1)
                } else {
                    WGrade(d: d)
                }
            }
            .minimumScaleFactor(0.8)
            .padding(.bottom, 12)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(d.spoken)
    }
}

/// Số ngày to với tên bên dưới (thứ, tháng âm), canh giữa trong cột.
private struct WNumber: View {
    let value: Int
    let name: String
    let color: Color
    let size: CGFloat
    var caption: String? = nil
    var body: some View {
        VStack(spacing: 0) {
            if let c = caption { Text(c).font(LAType.meta).foregroundColor(LAColor.ink2).lineLimit(1) }
            Text("\(value)").font(LAType.dayNumber(size, scaled: false)).foregroundColor(color).lineLimit(1).minimumScaleFactor(0.6)
            Text(name).font(LAType.labelStrong).foregroundColor(color).multilineTextAlignment(.center)
                .lineLimit(2).minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Widget Hôm nay (Android w_today 4x2): bên trái số dương, số âm to; bên phải mức ngày, giờ tốt, sự kiện sắp tới.
struct TodayMedium: View {
    let d: WDay
    var body: some View {
        VStack(spacing: 0) {
            WBind(color: d.bind)
            HStack(alignment: .top, spacing: 0) {
                VStack(spacing: 0) {
                    HStack(alignment: .top, spacing: 0) {
                        WNumber(value: Int(d.sheet.solarDay), name: d.sheet.weekday, color: d.solar, size: 46, caption: "Dương lịch")
                        Rectangle().fill(LAColor.line).frame(width: 1, height: 60).padding(.top, 22)
                        WNumber(value: Int(d.sheet.lunarDay), name: d.today.lunarMonthLabel, color: LAColor.lunar, size: 46, caption: "Âm lịch")
                    }
                    Spacer(minLength: 2)
                    // Ngày có dịp: tên dịp thay dòng năm (như Android 4x2).
                    Text(d.chip ?? d.today.lunarYear)
                        .font(d.chip == nil ? LAType.meta : LAType.metaStrong)
                        .foregroundColor(d.chip == nil ? LAColor.ink2 : (d.ram || d.tet ? LAColor.lunar : LAColor.acc))
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
                .frame(width: 140)
                .padding(.vertical, 8)
                Rectangle().fill(LAColor.line).frame(width: 1).padding(.vertical, 10)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 7) {
                        WRing(segments: Int(d.sheet.gradeSegments), level: d.sheet.gradeLevel, size: 22)
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Hôm nay").font(LAType.meta).foregroundColor(LAColor.ink2)
                            Text(d.sheet.gradeLabel).font(LAType.labelStrong).foregroundColor(LAColor.ink)
                        }
                        .lineLimit(1)
                    }
                    Text(d.today.hourLine).font(LAType.meta).foregroundColor(d.today.nowGood ? LAColor.acc : LAColor.ink)
                        .lineLimit(1).minimumScaleFactor(0.8)
                    Text(d.today.goodHours).font(LAType.meta).foregroundColor(LAColor.ink2)
                        .lineLimit(d.event == nil ? 3 : 2).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    if let ev = d.event {
                        Link(destination: d.eventURL ?? WDay.dayURL(d.jd)) {
                            HStack(spacing: 6) {
                                Circle().fill(ev[3].isEmpty ? LAColor.acc : LAColor.lunar).frame(width: 7, height: 7)
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(ev[0]).font(LAType.metaStrong).foregroundColor(LAColor.ink).lineLimit(1)
                                    Text(ev[1]).font(LAType.meta).foregroundColor(LAColor.ink2).lineLimit(1)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundColor(LAColor.ink3)
                            }
                        }
                        .accessibilityLabel("\(ev[0]), \(ev[1]). Chạm để xem")
                    } else {
                        Text(d.sheet.canChiItems.first ?? "").font(LAType.meta).foregroundColor(LAColor.ink3).lineLimit(1).minimumScaleFactor(0.8)
                    }
                }
                .padding(.leading, 12).padding(.trailing, 10).padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.leading, 4)
        }
    }
}

/// Một ô ngày của widget Tuần, Tháng (Android WidgetRender.cell): vạch đỏ khi có lễ hay sự kiện, số dương, số âm và chấm Hoàng đạo
/// (vàng) / Hắc đạo (xám đặc). Ô hôm nay nền xanh, chữ trắng. Chạm mở Chi tiết ngày.
private struct WCellView: View {
    let c: WidgetCell
    let tet: Bool
    var dow = false
    var solarFont: Font = LAType.stripDay
    var body: some View {
        let today = c.today
        let solarColor: Color = today ? .white : c.outside ? LAColor.control : c.red ? LAColor.red : LAColor.ink
        let lunarColor: Color = today ? .white.opacity(0.85) : c.outside ? LAColor.control : c.lunarBold ? LAColor.lunar : LAColor.ink3
        Link(destination: WDay.dayURL(c.jd)) {
            VStack(spacing: 1) {
                if dow {
                    Text(c.dow).font(LAType.chip).foregroundColor(today ? .white : c.red ? LAColor.red : LAColor.ink3)
                }
                Capsule().fill(c.event ? (today ? Color.white : LAColor.red) : .clear).frame(width: 12, height: 2.5)
                Text("\(c.solarDay)").font(solarFont).foregroundColor(solarColor).lineLimit(1).minimumScaleFactor(0.7)
                HStack(spacing: 2) {
                    Text(c.lunarLabel).font(c.lunarBold ? LAType.metaStrong : LAType.meta).foregroundColor(lunarColor)
                        .lineLimit(1).minimumScaleFactor(0.7)
                    if c.tone != 0 && !c.outside {
                        Circle().fill(dotColor).frame(width: 5, height: 5)
                    }
                }
            }
            .padding(.vertical, 3)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(today ? (tet ? LAColor.son : LAColor.accFill) : .clear))
        }
        .accessibilityLabel(spoken)
    }

    private var dotColor: Color {
        if c.today { return c.tone > 0 ? Color(red: 1, green: 0.84, blue: 0.45) : Color.white.opacity(0.6) }
        return c.tone > 0 ? LAColor.gold : LAColor.hac
    }

    private var spoken: String {
        let s = LunarCalendar.shared.jdToDate(jd: c.jd)
        var t = "\(c.dow) \(s.day)/\(s.month), \(c.lunarLabel.split(separator: "/").first ?? "") âm"
        if c.today { t += ", hôm nay" }
        if c.tone > 0 { t += ", hoàng đạo" } else if c.tone < 0 { t += ", hắc đạo" }
        if c.event { t += ", có sự kiện" }
        return t
    }
}

/// Dòng hôm nay dưới lịch: vòng mức ngày, "Hôm nay: Bình thường · Đang giờ tốt, tới 7h".
private struct WTodayFoot: View {
    let d: WDay
    var body: some View {
        Link(destination: WDay.dayURL(d.jd)) {
            HStack(spacing: 6) {
                WRing(segments: Int(d.sheet.gradeSegments), level: d.sheet.gradeLevel, size: 16)
                (Text("Hôm nay: \(d.sheet.gradeLabel)").foregroundColor(LAColor.ink) + Text(" · \(d.today.hourLine)").foregroundColor(LAColor.ink2))
                    .font(LAType.meta).lineLimit(1).minimumScaleFactor(0.8)
            }
        }
    }
}

/// Widget Tuần (Android w_week_tall 4x2): tháng dương, tháng âm; bảy ngày từ hôm qua; dòng hôm nay.
struct WeekMedium: View {
    let d: WDay
    var body: some View {
        let cells = WidgetUi.shared.week(todayJd: d.jd, raw: d.raw)
        VStack(spacing: 0) {
            WBind(color: d.bind)
            HStack(alignment: .firstTextBaseline) {
                Text(d.sheet.solarMonthLine).font(LAType.labelStrong).foregroundColor(LAColor.ink)
                Text("Tháng \(d.sheet.lunarMonthName) âm").font(LAType.meta).foregroundColor(LAColor.lunar)
                Spacer(minLength: 0)
            }
            .lineLimit(1).minimumScaleFactor(0.8)
            .padding(.horizontal, 14).padding(.top, 8)
            HStack(spacing: 2) {
                ForEach(cells, id: \.jd) { c in WCellView(c: c, tet: d.tet, dow: true) }
            }
            .padding(.horizontal, 8).padding(.vertical, 4)
            WTodayFoot(d: d).padding(.horizontal, 14).padding(.bottom, 10)
        }
    }
}

/// Widget Tháng (Android w_month): tháng dương, tháng âm, lưới 4 đến 6 tuần từ Thứ Hai, dòng hôm nay (tháng tối đa 5 tuần), chú thích.
/// iPhone chưa có nút ‹ › trên widget iOS 16: chạm tiêu đề mở lịch tháng trong app.
struct MonthLarge: View {
    let d: WDay
    var body: some View {
        let m = WidgetUi.shared.month(todayJd: d.jd, offset: 0, raw: d.raw)
        let weeks = Int(m.weeks)
        VStack(spacing: 0) {
            WBind(color: d.bind)
            Link(destination: URL(string: "licham://month")!) {
                VStack(spacing: 0) {
                    Text(m.title).font(LAType.secondaryStrong).foregroundColor(LAColor.ink)
                    Text(m.subtitle).font(LAType.meta).foregroundColor(LAColor.lunar)
                }
                .lineLimit(1).minimumScaleFactor(0.8)
            }
            .padding(.top, 6)
            HStack(spacing: 0) {
                ForEach(Array(["T2", "T3", "T4", "T5", "T6", "T7", "CN"].enumerated()), id: \.offset) { i, n in
                    Text(n).font(LAType.chip).foregroundColor(i == 6 ? LAColor.red : LAColor.ink3).frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 8).padding(.top, 6)
            VStack(spacing: 1) {
                ForEach(0..<weeks, id: \.self) { r in
                    HStack(spacing: 1) {
                        ForEach(0..<7, id: \.self) { i in
                            WCellView(c: m.cells[r * 7 + i], tet: d.tet, solarFont: LAType.emphasis)
                        }
                    }
                }
            }
            .padding(.horizontal, 8).padding(.top, 2)
            if weeks <= 5 { WTodayFoot(d: d).padding(.horizontal, 14).padding(.top, 4) }
            HStack(spacing: 12) {
                legend(Circle().fill(LAColor.gold).frame(width: 6, height: 6), "Hoàng đạo")
                legend(Circle().fill(LAColor.hac).frame(width: 6, height: 6), "Hắc đạo")
                legend(Capsule().fill(LAColor.red).frame(width: 12, height: 2.5), "Lễ, sự kiện")
            }
            .padding(.top, 4).padding(.bottom, 10)
        }
    }

    private func legend<V: View>(_ mark: V, _ text: String) -> some View {
        HStack(spacing: 4) { mark; Text(text).font(LAType.meta).foregroundColor(LAColor.ink2) }
    }
}

/// Bốn widget như Android (SPEC-034): Tờ lịch (nhỏ, màn khóa), Hôm nay (vừa), Tuần (vừa), Tháng (lớn).
enum WKind: String { case sheet, today, week, month }

struct LichAmWidgetView: View {
    let entry: DayEntry
    var kind: WKind = .sheet
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let d = WDay(entry)
        Group {
            switch (kind, family) {
            case (.today, _): TodayMedium(d: d)
            case (.week, _): WeekMedium(d: d)
            case (.month, _): MonthLarge(d: d)
            case (_, .accessoryCircular):
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: -2) {
                        Text("\(d.sheet.lunarDay)").font(LAType.title)
                        Text("âm").font(LAType.chip)
                    }
                }
            case (_, .accessoryRectangular):
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(d.sheet.weekday) \(d.sheet.solarDay)").font(LAType.labelStrong).lineLimit(1)
                    Text(d.lunarShort).font(LAType.label).lineLimit(1)
                    Text(d.chip ?? "Ngày \(d.sheet.gradeLabel.lowercased())").font(LAType.label).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            case (_, .accessoryInline):
                Text("\(d.lunarShort) · \(d.sheet.lunarYearLine)")
            default: SheetSmall(d: d)
            }
        }
        // Chữ máy rất lớn: giữ cỡ tối đa xLarge để lưới tuần, tháng không vỡ (Android cũng ghim cỡ ô từ chữ 1,3).
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .modifier(WBackground(paper: !family.isAccessory))
        // Chạm chỗ trống: mở Chi tiết ngày hôm nay (Hôm nay, Tuần, Tháng) hay Trang chủ (Tờ lịch, như Android).
        .widgetURL(kind == .sheet ? URL(string: "licham://today") : WDay.dayURL(entry.jd))
    }
}

private extension WidgetFamily {
    var isAccessory: Bool { self == .accessoryCircular || self == .accessoryRectangular || self == .accessoryInline }
}

/// iOS 17 cần nền khai báo qua containerBackground; iOS 16 tô nền thường.
private struct WBackground: ViewModifier {
    let paper: Bool
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.containerBackground(for: .widget) { paper ? LAColor.paper : Color.clear }
        } else {
            content.background(paper ? LAColor.paper : Color.clear)
        }
    }
}

