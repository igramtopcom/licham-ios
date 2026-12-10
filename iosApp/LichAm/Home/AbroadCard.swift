import SwiftUI
import LichAmCore

/// Thẻ một lần "Bạn đang ở ngoài Việt Nam" (AbroadCard Android): ngày âm theo lịch Việt Nam, hôm nay và giờ nhắc theo đồng hồ ở đây;
/// giờ Việt Nam bây giờ cập nhật mỗi phút. "Đã hiểu" thì ẩn đến khi sang múi giờ khác.
struct AbroadCardView: View {
    let onDismiss: () -> Void

    static func vnTodayJd(_ at: Date = Date()) -> Int32 {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh") ?? .current
        let d = c.dateComponents([.year, .month, .day], from: at)
        return LunarCalendar.shared.jdFromDate(day: Int32(d.day!), month: Int32(d.month!), year: Int32(d.year!))
    }

    static func vnParts(_ at: Date) -> DateComponents {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh") ?? .current
        return c.dateComponents([.year, .month, .day, .hour, .minute], from: at)
    }

    var body: some View {
        TimelineView(.everyMinute) { ctx in
            let tz = TimeZone.current
            let v = Self.vnParts(ctx.date)
            VStack(alignment: .leading, spacing: 8) {
                Text("Bạn đang ở ngoài Việt Nam").font(LAType.title).foregroundColor(LAColor.ink).accessibilityAddTraits(.isHeader)
                Text(AbroadText.shared.body(zoneId: tz.identifier, offsetSec: Int32(tz.secondsFromGMT(for: ctx.date))))
                    .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                Text(AbroadText.shared.vnNowLine(day: Int32(v.day!), month: Int32(v.month!), year: Int32(v.year!), hour: Int32(v.hour!), minute: Int32(v.minute!)))
                    .font(LAType.secondary).foregroundColor(LAColor.ink2).fixedSize(horizontal: false, vertical: true)
                Text(AbroadText.shared.SETTINGS_HINT).font(LAType.label).foregroundColor(LAColor.ink3).fixedSize(horizontal: false, vertical: true)
                Button(action: onDismiss) {
                    Text("Đã hiểu").font(LAType.secondaryStrong).foregroundColor(LAColor.acc)
                        .frame(maxWidth: .infinity, minHeight: 48).background(Capsule().fill(LAColor.accContainer))
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
    }
}
