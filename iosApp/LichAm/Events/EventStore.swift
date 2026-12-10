import SwiftUI
import WidgetKit
import UserNotifications
import LichAmCore

/// Sự kiện của bạn (EventsViewModel Android): lưu JSON cùng khóa với Android trong UserDefaults "events.items", hẹn thông báo
/// "ev:…" cho 60 ngày tới. Thông báo ngày lễ ("sys:…") do HolidayReminderStore lo; hai bên không xóa của nhau.
final class EventStore: ObservableObject {
    static let shared = EventStore()
    private let d = UserDefaults.standard
    private let key = "events.items"

    @Published private(set) var events: [UserEvent] = []

    private init() {
        events = UserEventsJson.shared.read(raw: d.string(forKey: key), today: AppZone.todayJd())
        // CI chụp màn: qa_events = "demo" nạp vài sự kiện mẫu (không lưu).
        if d.string(forKey: "qa_events") == "demo" { events = Self.demo() }
        shareWithWidget()
    }

    /// Ghi danh sách cho widget (App Group) rồi xin widget vẽ lại: widget hiện giỗ, sinh nhật trong 30 ngày tới.
    private func shareWithWidget() {
        SharedStore.defaults?.set(UserEventsJson.shared.write(events: events), forKey: SharedStore.eventsKey)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func event(id: String) -> UserEvent? { events.first { $0.id == id } }

    func save(_ e: UserEvent) {
        if let i = events.firstIndex(where: { $0.id == e.id }) { events[i] = e } else { events.append(e) }
        persist()
        if !e.reminders.isEmpty { askPermission() } else { sync() }
    }

    /// Thêm các sự kiện chưa có (theo id) từ tệp sao lưu; trả về số sự kiện đã thêm.
    @discardableResult
    func addMissing(_ list: [UserEvent]) -> Int {
        var ids = Set(events.map(\.id))
        var added = 0
        for e in list where events.count < Int(BackupFile.shared.MAX_EVENTS) && ids.insert(e.id).inserted {
            events.append(e); added += 1
        }
        if added > 0 { persist(); sync() }
        return added
    }

    /// Xóa hết sự kiện (Cá nhân, Xóa dữ liệu).
    func deleteAll() {
        events = []
        persist()
        sync()
    }

    func delete(id: String) {
        events.removeAll { $0.id == id }
        persist()
        sync()
    }

    /// Bật / tắt chuông: tắt thì bỏ mọi mốc; bật lại thì dùng mốc mặc định của loại sự kiện.
    func toggleReminder(id: String) {
        guard let e = event(id: id) else { return }
        save(EventText.shared.toggled(e: e))
    }

    private func persist() {
        shareWithWidget()
        if d.string(forKey: "qa_events") == "demo" { return }
        d.set(UserEventsJson.shared.write(events: events), forKey: key)
    }

    func askPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in
            DispatchQueue.main.async { self.sync() }
        }
    }

    /// Hẹn lại thông báo sự kiện: bỏ lịch "ev:" cũ, đặt theo kế hoạch của lõi (bỏ mốc đã qua giờ).
    func sync() {
        let c = UNUserNotificationCenter.current()
        let plans = EventReminders.shared.planOf(events: events, todayJd: AppZone.todayJd(), windowDays: EventReminders.shared.WINDOW_DAYS)
        let vn = EventReminders.shared.vnDayPlans(events: events, todayJd: AppZone.todayJd(), windowDays: EventReminders.shared.WINDOW_DAYS)
        c.getPendingNotificationRequests { pending in
            c.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix("ev:") })
            let now = Date()
            // iOS giữ tối đa 64 thông báo chờ: chia đôi với ngày lễ, lấy 40 mốc gần nhất.
            for p in plans.prefix(40) {
                let s = LunarCalendar.shared.jdToDate(jd: p.notifyJd)
                var dc = DateComponents()
                dc.year = Int(s.year); dc.month = Int(s.month); dc.day = Int(s.day)
                dc.hour = Int(p.minutes) / 60; dc.minute = Int(p.minutes) % 60
                dc.timeZone = AppZone.zone
                guard let when = AppZone.calendar.date(from: dc), when > now else { continue }
                let content = UNMutableNotificationContent()
                content.title = p.title
                content.body = p.text
                content.sound = .default
                c.add(UNNotificationRequest(identifier: p.id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: dc, repeats: false)))
            }
            // Khi Việt Nam sang ngày giỗ (máy chậm hơn Việt Nam): 0 giờ ngày giỗ ở Việt Nam đổi ra giờ máy.
            for p in vn.prefix(8) {
                guard let when = Self.vnStart(jd: p.notifyJd), when > now else { continue }
                let content = UNMutableNotificationContent()
                content.title = p.title
                content.body = p.text
                content.sound = .default
                let dc = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: when)
                c.add(UNNotificationRequest(identifier: p.id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: dc, repeats: false)))
            }
        }
    }

    /// 0 giờ ngày [jd] ở Việt Nam đổi ra giờ máy, kẹp trong 7 giờ sáng đến 9 giờ tối; nil khi máy không chậm hơn Việt Nam.
    static func vnStart(jd: Int32) -> Date? {
        guard let vnZ = TimeZone(identifier: "Asia/Ho_Chi_Minh") else { return nil }
        let s = LunarCalendar.shared.jdToDate(jd: jd)
        var vc = Calendar(identifier: .gregorian); vc.timeZone = vnZ
        guard let t = vc.date(from: DateComponents(year: Int(s.year), month: Int(s.month), day: Int(s.day))) else { return nil }
        let here = TimeZone.current
        guard here.secondsFromGMT(for: t) < vnZ.secondsFromGMT(for: t) else { return nil }
        var lc = Calendar(identifier: .gregorian); lc.timeZone = here
        let h = lc.component(.hour, from: t)
        if h < 7 { return lc.date(bySettingHour: 7, minute: 0, second: 0, of: t) }
        if h >= 22 { return lc.date(bySettingHour: 21, minute: 0, second: 0, of: t) }
        return t
    }

    private static func demo() -> [UserEvent] {
        let t = EventText.shared
        return [
            t.makeEvent(id: "demo1", type: .gio, title: "Giỗ ông nội", lunar: true, year: 2009, month: 11, day: 20, leap: false,
                       rep: .yearly, reminders: ki([1, 7]), remindAt: 7 * 60, timeAt: -1, note: "", eve: true),
            t.makeEvent(id: "demo2", type: .sinhNhat, title: "Sinh nhật mẹ", lunar: false, year: 1962, month: 12, day: 28, leap: false,
                       rep: .yearly, reminders: ki([0]), remindAt: 7 * 60, timeAt: -1, note: "", eve: false),
            t.makeEvent(id: "demo3", type: .kyNiem, title: "Kỷ niệm ngày cưới", lunar: false, year: 2018, month: 1, day: 6, leap: false,
                       rep: .yearly, reminders: ki([1]), remindAt: 7 * 60, timeAt: -1, note: "", eve: false),
        ]
    }
}

/// Mảng số Swift sang danh sách Int của Kotlin.
func ki(_ xs: [Int]) -> [KotlinInt] { xs.map { KotlinInt(int: Int32($0)) } }
