import WidgetKit
import SwiftUI

struct LichAmSheetWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LichAmSheet", provider: DayProvider()) { e in LichAmWidgetView(entry: e) }
            .configurationDisplayName("Tờ lịch hôm nay")
            .description("Ngày dương, ngày âm, mức ngày và giờ hoàng đạo hôm nay.")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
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
    var body: some Widget { LichAmSheetWidget() }
}
