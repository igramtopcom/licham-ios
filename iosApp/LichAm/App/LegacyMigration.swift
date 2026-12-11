import Foundation
import UserNotifications
import LichAmCore

/// Chuyển dữ liệu app Flutter 2.x (cùng bundle id com.rvn.licham) sang bản native, đúng một lần sau khi cập nhật
/// (như Android LegacyMigrator; luật đổi ở lõi LegacyIos, có test).
/// - Sự kiện của bạn: hộp Hive `Documents/events_box_v1.hive` (bản 2.x chỉ lưu trên máy).
/// - Hồ sơ: `flutter.user` trong UserDefaults (shared_preferences) hoặc `user` trong `Documents/GetStorage.gs`: năm sinh, giới tính, tên,
///   chỉ điền chỗ bản mới còn trống.
/// - Người thân: `family_members` trong GetStorage (hoặc `familyMembers` của `user`), chỉ thêm người chưa có.
/// - Lá số tử vi: `laso_list` trong GetStorage thành lá ở Lá số; lá đã trả tiền mở mãi; gói lá số (`flutter.premium_status_v2_*`):
///   vô hạn thành Plus trọn đời, số lá còn lại thành lượt mở lá số (Android LegacyPremium, SPEC-033 §6).
/// - Hủy nhắc cũ của flutter_local_notifications (mã số thuần), bản mới tự hẹn lại.
/// KHÔNG xóa tệp nào của bản cũ.
enum LegacyMigration {
    /// Ngày giờ máy (ms) thành yyyymmdd theo lịch máy (bản cũ lưu ngày theo giờ máy).
    private static func ymd(_ ms: KotlinLong) -> KotlinInt {
        let date = Date(timeIntervalSince1970: Double(ms.int64Value) / 1000)
        let c: DateComponents = Calendar.current.dateComponents([.year, .month, .day], from: date)
        let y: Int = c.year ?? 2000, m: Int = c.month ?? 1, dd: Int = c.day ?? 1
        return KotlinInt(int: Int32(y * 10000 + m * 100 + dd))
    }

    static func run() {
        let d = UserDefaults.standard
        if d.bool(forKey: "migration.v2") || d.string(forKey: "qa_date") != nil { return }
        // Đánh dấu trước: lỗi cũng không vấp lại mỗi lần mở.
        d.set(true, forKey: "migration.v2")
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        var report: [String] = []

        if let url = docs?.appendingPathComponent("events_box_v1.hive"), let data = try? Data(contentsOf: url), !data.isEmpty {
            let bytes = KotlinByteArray(size: Int32(data.count))
            for (i, b) in data.enumerated() { bytes.set(index: Int32(i), value: Int8(bitPattern: b)) }
            let r = LegacyIos.shared.events(hive: bytes, categoriesJson: d.string(forKey: "flutter.event_categories_v2"), localYmd: Self.ymd)
            let added = EventStore.shared.addMissing(r.events)
            report.append("\(added) sự kiện (trùng \(r.duplicates), đổi kiểu lặp \(r.lossy), bỏ qua \(r.skipped))")
        }

        var user = d.string(forKey: "flutter.user")
        var storage: String? = nil
        if let docs {
            for name in ["GetStorage.gs", "GetStorage.bak"] {
                if let raw = try? String(contentsOf: docs.appendingPathComponent(name), encoding: .utf8), !raw.isEmpty { storage = raw; break }
            }
        }
        if user == nil, let raw = storage { user = LegacyIos.shared.userFromGetStorage(raw: raw) }
        if let p = LegacyIos.shared.profile(userJson: user, skippedForm: d.bool(forKey: "flutter.user_skipped_form")) {
            let store = ProfileStore.shared
            if store.birthYear == nil, p.birthYear > 0 { store.birthYear = Int(p.birthYear); report.append("năm sinh") }
            if store.female == nil, p.female >= 0 { store.female = p.female == 1 }
            if store.name.trimmingCharacters(in: .whitespaces).isEmpty, !p.name.isEmpty { store.name = p.name; report.append("tên") }
        }

        let fam = LegacyIos.shared.family(getStorageRaw: storage, userJson: user)
        if !fam.isEmpty {
            let n = FamilyStore.shared.addMissing(fam)
            if n > 0 { report.append("\(n) người thân") }
        }

        let lasos = LegacyIos.shared.lasoList(getStorageRaw: storage)
        let addedLaso = LSStore.shared.importLegacy(lasos)
        if addedLaso > 0 { report.append("\(addedLaso) lá số") }
        let paid = lasos.filter { $0.paid }.map { $0.key }
        for k in paid where !Premium.shared.owns(k) { Premium.shared.grant(k) }
        let rawSlots = (d.object(forKey: "flutter.premium_status_v2_totalSlots") as? NSNumber).map { KotlinInt(int: $0.int32Value) }
        let slots = Int(LegacyIos.shared.premiumSlots(isPremium: d.bool(forKey: "flutter.premium_status_v2_isPremium"), slots: rawSlots))
        if slots < 0 {
            if Premium.shared.plus?.forever != true { Premium.shared.setPlus(.legacy) }
            report.append("vô hạn lá số thành Plus trọn đời")
        } else if slots > 0, Premium.shared.addCredit(StoreID.laso, order: "legacy-slots", count: slots) {
            report.append("\(slots) lượt mở lá số")
        }

        // flutter_local_notifications trên iOS đặt mã nhắc là số; nhắc của bản mới có tiền tố (ev:, gq:, tet:…).
        let c = UNUserNotificationCenter.current()
        c.getPendingNotificationRequests { reqs in
            let old = reqs.map(\.identifier).filter { !$0.isEmpty && $0.allSatisfy(\.isNumber) }
            if !old.isEmpty { c.removePendingNotificationRequests(withIdentifiers: old) }
        }
        d.set(report.isEmpty ? "không có gì" : report.joined(separator: ", "), forKey: "migration.v2report")
    }
}
