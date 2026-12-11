import Foundation
import Security

/// Mã cài đặt (32 ký tự hex) gửi Worker Thầy (x-licham-install), Worker đếm lượt hỏi theo mã này.
/// Lưu trong Keychain chỉ trên máy này (ThisDeviceOnly): gỡ app cài lại vẫn giữ mã, nên không lấy thêm lượt được;
/// khôi phục sang máy mới thì có mã mới, không dùng chung lượt với máy cũ (Android LaoDaiApi.installId loại khỏi sao lưu).
/// Keychain lỗi (vd bản build không ký trên CI) thì dùng UserDefaults.
enum InstallId {
    private static let service = "com.rvn.licham.thay"
    private static let account = "install"
    private static let legacyKey = "thay.install"

    /// Đọc Keychain một lần mỗi lần chạy app.
    static let value: String = {
        if let v = read(), valid(v) { return v }
        let d = UserDefaults.standard
        let v = d.string(forKey: legacyKey).flatMap { valid($0) ? $0 : nil } ?? UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
        if write(v) { d.removeObject(forKey: legacyKey) } else { d.set(v, forKey: legacyKey) }
        return v
    }()

    private static func valid(_ s: String) -> Bool { s.count == 32 && s.allSatisfy { $0.isHexDigit } }

    private static func base() -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: account]
    }

    private static func read() -> String? {
        var q = base()
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let data = out as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func write(_ v: String) -> Bool {
        SecItemDelete(base() as CFDictionary)
        var q = base()
        q[kSecValueData as String] = Data(v.utf8)
        q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(q as CFDictionary, nil) == errSecSuccess
    }
}
