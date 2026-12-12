import SwiftUI
import UserNotifications

/// Bấm thông báo mở đúng màn (Android DeepLink): sự kiện của bạn mở chi tiết sự kiện, nhắc xin quẻ mở Gieo quẻ, việc Tết mở Sổ Tết,
/// ngày lễ mở Trang chủ. App đang mở thì thông báo vẫn hiện thành băng trên đầu màn.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let req = response.notification.request
        let tool = req.content.userInfo["tool"] as? String
        // Mở từ lúc app chưa chạy: chờ bốn tab dựng xong rồi mới chuyển.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { NotifyRoute.open(id: req.identifier, tool: tool) }
        completionHandler()
    }
}

enum NotifyRoute {
    static func open(id: String, tool: String?) {
        let nc = NotificationCenter.default
        if id.hasPrefix("ev:") {
            var rest = String(id.dropFirst(3))
            if let at = rest.lastIndex(of: "@") { rest = String(rest[..<at]) }
            nc.post(name: .openTab, object: 1)
            nc.post(name: .openEvent, object: rest)
        } else if tool == "gieoque" || id.hasPrefix("gq:") {
            nc.post(name: .openTab, object: 2)
            nc.post(name: .openTool, object: "gieoque")
        } else if tool == "sotet" || id.hasPrefix("tet:") {
            nc.post(name: .openTab, object: 2)
            nc.post(name: .openTool, object: "sotet")
        } else {
            nc.post(name: .openTab, object: 0)
        }
    }
}

extension Notification.Name {
    /// Mở chi tiết một sự kiện của bạn ở tab Sự kiện (object: id sự kiện).
    static let openEvent = Notification.Name("lichAm.openEvent")
    /// Mở một công cụ ở tab Tiện ích (object: mã đường đi, như "gieoque").
    static let openTool = Notification.Name("lichAm.openTool")
    /// Mở Chi tiết ngày trên Trang chủ (object: jd Int32), từ ô ngày của widget Tuần, Tháng, Hôm nay.
    static let openDay = Notification.Name("lichAm.openDay")
    /// Mở lịch tháng trên Trang chủ (chạm tiêu đề widget Tháng).
    static let openMonth = Notification.Name("lichAm.openMonth")
}
