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

    init(_ e: DayEntry) {
        event = HomeExtras.shared.widgetEvent(raw: SharedStore.showMine ? SharedStore.defaults?.string(forKey: SharedStore.eventsKey) : nil, todayJd: e.jd)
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

/// Tờ lịch cỡ nhỏ (Android w_sheet_small): số dương to, thứ, ngày âm, mức ngày.
struct SheetSmall: View {
    let d: WDay
    var body: some View {
        VStack(spacing: 0) {
            WBind(color: d.bind)
            VStack(spacing: 2) {
                Text("\(d.sheet.solarDay)").font(LAType.dayNumber(46)).foregroundColor(d.solar)
                    .minimumScaleFactor(0.6).lineLimit(1)
                Text(d.sheet.weekday).font(LAType.secondaryStrong).foregroundColor(d.solar).lineLimit(1).minimumScaleFactor(0.8)
                Text(d.lunarShort).font(LAType.secondaryStrong).foregroundColor(LAColor.lunar).lineLimit(1).minimumScaleFactor(0.8)
                WGrade(d: d).padding(.top, 4)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 8)
        }
    }
}

/// Tờ lịch cỡ vừa: tờ nhỏ bên trái, bên phải ngày âm, lễ, giờ hoàng đạo.
struct SheetMedium: View {
    let d: WDay
    var body: some View {
        VStack(spacing: 0) {
            WBind(color: d.bind)
            HStack(spacing: 12) {
                VStack(spacing: 2) {
                    Text("\(d.sheet.solarDay)").font(LAType.dayNumber(46)).foregroundColor(d.solar).minimumScaleFactor(0.6).lineLimit(1)
                    Text(d.sheet.weekday).font(LAType.secondaryStrong).foregroundColor(d.solar).lineLimit(1).minimumScaleFactor(0.8)
                    Text(d.sheet.solarMonthLine).font(LAType.meta).foregroundColor(LAColor.ink2).lineLimit(1).minimumScaleFactor(0.8)
                }
                .frame(width: 104)
                Rectangle().fill(LAColor.line).frame(width: 1).padding(.vertical, 12)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(d.lunarShort).font(LAType.bodyStrong).foregroundColor(LAColor.lunar).lineLimit(1)
                        Text(d.sheet.lunarYearLine).font(LAType.meta).foregroundColor(LAColor.ink2).lineLimit(1)
                    }
                    .minimumScaleFactor(0.8)
                    if let c = d.chip {
                        Text(c).font(LAType.metaStrong).foregroundColor(d.ram || d.tet ? LAColor.lunar : LAColor.acc).lineLimit(1)
                    } else {
                        Text(d.sheet.canChiItems.first ?? "").font(LAType.meta).foregroundColor(LAColor.ink2).lineLimit(1)
                    }
                    WGrade(d: d)
                    HStack(spacing: 4) {
                        ForEach(Array(d.good.prefix(4).enumerated()), id: \.offset) { _, h in
                            Text(h.name).font(LAType.chip)
                                .foregroundColor(h.strong ? .white : LAColor.acc)
                                .padding(.horizontal, 7).padding(.vertical, 3)
                                .background(Capsule().fill(h.strong ? LAColor.acc : LAColor.accContainer))
                        }
                    }
                    if let ev = d.event {
                        HStack(spacing: 5) {
                            Circle().fill(ev[3].isEmpty ? LAColor.acc : LAColor.lunar).frame(width: 6, height: 6)
                            (Text(ev[0]).foregroundColor(LAColor.ink) + Text(" · " + ev[1]).foregroundColor(LAColor.ink2))
                                .font(LAType.metaStrong).lineLimit(1).minimumScaleFactor(0.8)
                        }
                        .accessibilityElement(children: .combine)
                    } else {
                        Text(d.sheet.hoursNote).font(LAType.meta).foregroundColor(LAColor.ink2).lineLimit(1).minimumScaleFactor(0.8)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 12)
            .frame(maxHeight: .infinity)
        }
    }
}

struct LichAmWidgetView: View {
    let entry: DayEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let d = WDay(entry)
        Group {
            switch family {
            case .systemMedium: SheetMedium(d: d)
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: -2) {
                        Text("\(LunarCalendar.shared.jdToLunar(dayNumber: entry.jd, timeZone: 7.0).day)").font(LAType.title)
                        Text("âm").font(LAType.chip)
                    }
                }
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(d.sheet.weekday) \(d.sheet.solarDay)").font(LAType.labelStrong).lineLimit(1)
                    Text(d.lunarShort).font(LAType.label).lineLimit(1)
                    Text(d.chip ?? "Ngày \(d.sheet.gradeLabel.lowercased())").font(LAType.label).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            case .accessoryInline:
                Text("\(d.lunarShort) · \(d.sheet.lunarYearLine)")
            default: SheetSmall(d: d)
            }
        }
        .modifier(WBackground(paper: family == .systemSmall || family == .systemMedium))
        // Chạm widget: có sự kiện của bạn (ô vừa) thì mở chi tiết sự kiện, còn lại mở Trang chủ.
        .widgetURL(URL(string: family == .systemMedium && !(d.event?[3].isEmpty ?? true) ? "licham://event/\(d.event![3])" : "licham://today"))
    }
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

