import SwiftUI
import LichAmCore

/// Xem trước bốn widget (Tờ lịch, Hôm nay, Tuần, Tháng) trong app (CI không chụp được màn hình chính): cùng view với widget, khung đúng cỡ iPhone 6,1 inch.
struct WidgetPreviewView: View {
    @Environment(\.dismiss) private var dismiss
    /// Nạp kho sự kiện trước khi vẽ: kho ghi danh sách vào App Group cho widget (bản xem trước đọc cùng chỗ).
    @ObservedObject private var events = EventStore.shared
    private var entry: DayEntry { DayEntry(date: Date(), jd: AppZone.todayJd(), hour: AppZone.hour()) }

    var body: some View {
        VStack(spacing: 0) {
            TVHeader(title: "Widget") { dismiss() }
            ScrollView {
                VStack(spacing: 20) {
                    // CI: qa_widget 2 chụp Tuần, Tháng (nằm dưới, ngoài khung ảnh đầu).
                    if UserDefaults.standard.string(forKey: "qa_widget") == "2" {
                        frame(WeekMedium(d: WDay(entry)), w: 338)
                        frame(MonthLarge(d: WDay(entry)), w: 338, h: 354)
                    } else {
                    HStack(spacing: 20) {
                        frame(SheetSmall(d: WDay(entry)), w: 158)
                        frame(SheetSmall(d: WDay(DayEntry(date: Date(), jd: entry.jd + 5, hour: 9))), w: 158)
                    }
                    frame(TodayMedium(d: WDay(entry)), w: 338)
                    frame(TodayMedium(d: WDay(DayEntry(date: Date(), jd: entry.jd + 20, hour: 9))), w: 338)
                    frame(WeekMedium(d: WDay(entry)), w: 338)
                    frame(MonthLarge(d: WDay(entry)), w: 338, h: 354)
                    }
                }
                .padding(.vertical, 20)
                .frame(maxWidth: .infinity)
            }
        }
        .background(LAColor.bg.ignoresSafeArea())
        .navigationBarHidden(true)
    }

    private func frame<V: View>(_ v: V, w: CGFloat, h: CGFloat = 158) -> some View {
        v.frame(width: w, height: h)
            .background(LAColor.paper)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
    }
}
