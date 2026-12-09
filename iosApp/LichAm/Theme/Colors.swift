import SwiftUI
import UIKit

/// Màu Home v13, chép đúng `LichAmColors` (androidApp ui/theme/Theme.kt). Xanh lá #1B6A3E (tối #7CC796) là màu chủ đạo;
/// nâu đồng (`lunar`) chỉ cho âm lịch, thờ cúng. Màu điểm 40/60 chỉ tô dấu, không dùng cho chữ.
enum LAColor {
    static let bg = dyn(0xF6F1E7, 0x161512)
    static let paper = dyn(0xFFFDF8, 0x1F1D19)
    static let paper2 = dyn(0xF3EDE1, 0x26231E)
    static let chip = dyn(0xF1EADC, 0x34302A)
    static let line = dyn(0xE6DCC8, 0x38342C)
    static let ink = dyn(0x1C2620, 0xEEE8DC)
    static let ink2 = dyn(0x3E453F, 0xCFCABE)
    static let ink3 = dyn(0x4A514B, 0xBDB8AC)
    static let acc = dyn(0x1B6A3E, 0x7CC796)
    static let accFill = dyn(0x1B6A3E, 0x227A47)
    static let accContainer = dyn(0xE0EBDB, 0x28332A)
    static let control = dyn(0x8F877A, 0x77716A)
    static let solar = dyn(0x1B6A3E, 0x7CC796)
    static let lunar = dyn(0x945700, 0xF0BE5C)
    static let gold = dyn(0xC9962C, 0xD3A447)
    static let hac = dyn(0x6F756E, 0xA3A89F)
    static let red = dyn(0xA3302A, 0xF29A8D)
    static let son = dyn(0xA8352A, 0xE0574A)
    static let gridRule = dyn(0xE1D6C0, 0x2A2722)
    static let goldEdge = dyn(0x7A5812, 0xF0D49A)
    static let accLine = dyn(0x6A9A78, 0x5F8468)
    static let line2 = dyn(0xEFE8DA, 0x2E2B25)
    static let chipBorder = Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: 0x45403A) : .clear })
    static let nextBorder = dyn(0xA07A26, 0xC9A04A)
    static let track = dyn(0xD9CDB4, 0x45403A)
    /// Nền cột biểu đồ Ngày tốt 2 tuần tới.
    static let bar = dyn(0xE6DDCB, 0x3A362F)
    /// Nền ô giờ hắc đạo đang là hiện tại (tetContainer Android).
    static let redContainer = dyn(0xFBEAE6, 0x3A221E)
    static let perf = dyn(0xD8CBB1, 0x4A453C)
    static let stack1 = dyn(0xEDE5D4, 0x26231E)
    static let stack2 = dyn(0xF4EDDF, 0x2B2822)
    static let curl1 = dyn(0xE3D6BD, 0x3A362F)
    static let curl2 = dyn(0xFFFDF8, 0x2B2822)
    /// Gáy tờ lịch ngày thường (xanh chủ đạo).
    static let bind = dyn(0x1B6A3E, 0x1E5A38)

    static let scoreGood = Color(hex: 0x03C438)
    static let scoreAverage = Color(hex: 0xD2C106)
    static let scoreBad = Color(hex: 0xF05D07)

    /// Màu theo mức chữ (Grade.ordinal 0..4), giữ quy tắc 40/60: Tốt, Rất tốt xanh; Bình thường vàng; Cân nhắc, Nên tránh cam.
    static func grade(_ level: Int32) -> Color {
        switch level {
        case 3, 4: return scoreGood
        case 2: return scoreAverage
        default: return scoreBad
        }
    }

    static func dyn(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

extension Color {
    init(hex: UInt32) { self.init(UIColor(hex: hex)) }
}

/// Màu nhấn theo dịp: thường là xanh lá; tông Tết (từ 23 tháng Chạp, `isTetPeriod`) là son,
/// chép `LichAmColors.tet()` (Theme.kt). Chỉ đổi màu nhấn và số dương lịch, giữ nguyên nền giấy.
struct Tone {
    let acc: Color
    let accFill: Color
    let accContainer: Color
    let solar: Color
    /// Gáy tờ lịch và chỉ thếp dưới gáy (tông Tết: son và vàng thếp; thường: xanh, không chỉ).
    let bind: Color
    let thread: Color?

    static let normal = Tone(acc: LAColor.acc, accFill: LAColor.accFill, accContainer: LAColor.accContainer, solar: LAColor.solar,
                             bind: LAColor.bind, thread: nil)
    static let tet = Tone(acc: LAColor.dyn(0x8E2A20, 0xF08A7C), accFill: LAColor.dyn(0xA8352A, 0xB5473B),
                          accContainer: LAColor.dyn(0xF6E3DC, 0x3A2A26), solar: LAColor.dyn(0xA8352A, 0xE8695C),
                          bind: LAColor.dyn(0xA8352A, 0x8E2E25), thread: LAColor.dyn(0xD9A441, 0xC9963C))
}

private struct ToneKey: EnvironmentKey { static let defaultValue = Tone.normal }

extension EnvironmentValues {
    var tone: Tone {
        get { self[ToneKey.self] }
        set { self[ToneKey.self] = newValue }
    }
}
