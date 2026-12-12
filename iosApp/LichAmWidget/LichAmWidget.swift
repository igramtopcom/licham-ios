import WidgetKit
import SwiftUI

struct LichAmSheetWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LichAmSheet", provider: DayProvider()) { e in LichAmWidgetView(entry: e, kind: .sheet) }
            .configurationDisplayName("Tờ lịch")
            .description("Ngày dương, ngày âm và mức ngày hôm nay.")
            .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular, .accessoryInline])
            .contentMarginsDisabledIfAvailable()
    }
}

struct LichAmTodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LichAmToday", provider: DayProvider()) { e in LichAmWidgetView(entry: e, kind: .today) }
            .configurationDisplayName("Hôm nay")
            .description("Ngày âm dương, mức ngày, giờ tốt và giỗ, sinh nhật, ngày lễ sắp tới.")
            .supportedFamilies([.systemMedium])
            .contentMarginsDisabledIfAvailable()
    }
}

struct LichAmWeekWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LichAmWeek", provider: DayProvider()) { e in LichAmWidgetView(entry: e, kind: .week) }
            .configurationDisplayName("Tuần")
            .description("Bảy ngày từ hôm qua, ngày âm, ngày hoàng đạo và ngày có lễ.")
            .supportedFamilies([.systemMedium])
            .contentMarginsDisabledIfAvailable()
    }
}

struct LichAmMonthWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LichAmMonth", provider: DayProvider()) { e in LichAmWidgetView(entry: e, kind: .month) }
            .configurationDisplayName("Tháng")
            .description("Lịch tháng âm dương, ngày hoàng đạo, hắc đạo và ngày có lễ, sự kiện.")
            .supportedFamilies([.systemLarge])
            .contentMarginsDisabledIfAvailable()
    }
}

private extension WidgetConfiguration {
    /// Gáy lịch sát mép widget như Android (iOS 17 mặc định chừa lề).
    func contentMarginsDisabledIfAvailable() -> some WidgetConfiguration {
        if #available(iOS 17.0, *) {
            return self.contentMarginsDisabled()
        } else {
            return self
        }
    }
}

@main
struct LichAmWidgets: WidgetBundle {
    var body: some Widget {
        LichAmSheetWidget()
        LichAmTodayWidget()
        LichAmWeekWidget()
        LichAmMonthWidget()
    }
}
