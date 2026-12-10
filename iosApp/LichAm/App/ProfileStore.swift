import SwiftUI

/// Tuổi người dùng và tuổi đã nhập ở Xem ngày tốt (bản Android: hồ sơ Cá nhân, prefs "tools"). Chưa có màn Cá nhân thì năm sinh
/// nhập lần đầu ở Xem ngày tốt lưu làm năm sinh của bạn; Cá nhân (đợt sau) đọc cùng khóa.
final class ProfileStore: ObservableObject {
    static let shared = ProfileStore()
    private let d = UserDefaults.standard

    @Published var birthYear: Int? { didSet { put(birthYear, "profile.birthYear") } }
    /// Giới tính (nữ không xét Kim Lâu làm nhà); nil là chưa rõ.
    @Published var female: Bool? { didSet { if let f = female { d.set(f, forKey: "profile.female") } else { d.removeObject(forKey: "profile.female") } } }
    /// Tên trong hồ sơ (điền sẵn tên người khấn ở Văn khấn).
    @Published var name: String { didSet { d.set(name, forKey: "profile.name") } }
    @Published var groom: Int? { didSet { put(groom, "pick.groom") } }
    @Published var bride: Int? { didSet { put(bride, "pick.bride") } }

    private init() {
        // CI chụp màn: qa_birth đặt năm sinh, qa_groom / qa_bride đặt tuổi cưới.
        birthYear = Self.int(d, "qa_birth") ?? Self.int(d, "profile.birthYear")
        // qa_gender "m" / "f" đặt giới tính (Xem hướng cần đủ năm sinh và giới tính).
        female = d.string(forKey: "qa_gender").map { $0 == "f" } ?? d.object(forKey: "profile.female") as? Bool
        name = d.string(forKey: "profile.name") ?? ""
        groom = Self.int(d, "qa_groom") ?? Self.int(d, "pick.groom")
        bride = Self.int(d, "qa_bride") ?? Self.int(d, "pick.bride")
    }

    /// -1 chưa rõ, 0 nam, 1 nữ (cách core ProfileFacts nhận giới tính).
    var genderCode: Int { female.map { $0 ? 1 : 0 } ?? -1 }

    private func put(_ v: Int?, _ key: String) {
        if let v { d.set(v, forKey: key) } else { d.removeObject(forKey: key) }
    }

    private static func int(_ d: UserDefaults, _ key: String) -> Int? {
        guard let v = d.object(forKey: key) else { return nil }
        if let i = v as? Int { return i }
        if let s = v as? String { return Int(s) }
        return nil
    }

    /// Phần đầy đủ (Plus, mua lẻ): StoreKit làm ở đợt sau; tới khi đó chỉ mở khi CI đặt qa_full.
    var full: Bool { d.bool(forKey: "qa_full") }
}
