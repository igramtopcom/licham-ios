import Foundation
import LichAmCore

/// "Hôm nay" và giờ hiện tại theo giờ máy (như `AppZone` bên Android); âm lịch vẫn tính theo UTC+7 trong lõi.
/// Bản thử có thể đặt ngày, giờ giả qua tham số chạy `-qa_date 2027-02-06 -qa_hour 9` (chụp màn trên CI).
enum AppZone {
    /// Cá nhân > Múi giờ: "Giờ Việt Nam" (đi xa ít ngày, muốn app chạy như ở nhà): hôm nay, giờ hoàng đạo, giờ nhắc theo UTC+7.
    static var vnTime: Bool { UserDefaults.standard.bool(forKey: "settings.vnTime") }
    static let vnZone = TimeZone(secondsFromGMT: 7 * 3600)!
    static var zone: TimeZone { vnTime ? vnZone : .current }
    static var calendar: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = zone; return c }
    /// Máy đang không ở giờ Việt Nam (để hiện lựa chọn Múi giờ).
    static var abroad: Bool { TimeZone.current.secondsFromGMT() != 7 * 3600 }

    static func todayJd(now: Date = Date()) -> Int32 {
        if let qa = UserDefaults.standard.string(forKey: "qa_date") {
            let p = qa.split(separator: "-").compactMap { Int32($0) }
            if p.count == 3 { return LunarCalendar.shared.jdFromDate(day: p[2], month: p[1], year: p[0]) }
        }
        let c = calendar.dateComponents([.year, .month, .day], from: now)
        return LunarCalendar.shared.jdFromDate(day: Int32(c.day!), month: Int32(c.month!), year: Int32(c.year!))
    }

    static func hour(now: Date = Date()) -> Int32 {
        if UserDefaults.standard.object(forKey: "qa_hour") != nil {
            return Int32(UserDefaults.standard.integer(forKey: "qa_hour"))
        }
        return Int32(calendar.component(.hour, from: now))
    }

    /// Phút hiện tại; bản thử đặt qua `-qa_minute` (mặc định 0 khi có `-qa_hour`).
    static func minute(now: Date = Date()) -> Int32 {
        if UserDefaults.standard.object(forKey: "qa_hour") != nil {
            return Int32(UserDefaults.standard.integer(forKey: "qa_minute"))
        }
        return Int32(calendar.component(.minute, from: now))
    }
}
