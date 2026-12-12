import SwiftUI
import UIKit
import CoreText

/// Thang chữ `Type.*` (docs/design/TYPOGRAPHY.md), cỡ gốc tính bằng điểm ở cỡ chữ mặc định, phóng theo Dynamic Type.
/// Chỉ dùng các token này; cần cỡ khác thì đề xuất token mới cho chủ sản phẩm duyệt.
enum LAType {
    static let greeting = gilroy(22, bold: true)
    static let title = gilroy(19, bold: true)
    static let emphasis = gilroy(17, bold: true)
    static let body = gilroy(16)
    static let bodyStrong = gilroy(16, bold: true)
    /// Nội dung chính: giờ, hướng, lý do, câu giải thích.
    static let secondary = gilroy(15)
    static let secondaryStrong = gilroy(15, bold: true)
    /// Chữ phụ: chú thích, ngày âm trong danh sách.
    static let label = gilroy(14)
    static let labelStrong = gilroy(14, bold: true)
    /// Chỉ nhãn nhỏ dạng chip.
    static let chip = gilroy(12, bold: true)
    static let stripDay = gilroy(20, bold: true)
    /// Số ngày, tháng, năm trong ô nhập Đổi ngày (ngày to tối đa 28).
    static let dateField = gilroy(26, bold: true)
    /// Chữ nhỏ của dải tuần (thứ, số âm): 13, như `Meta` ở CalendarStrip.kt.
    static let meta = gilroy(13)
    static let metaStrong = gilroy(13, bold: true)
    static let proverb = gilroy(16).italic()
    /// Tiêu đề mức đánh giá ("Ngày bình thường"), ô ngày Tết: 18 đậm như `Type.scoreLabel`.
    static let scoreLabel = gilroy(18, bold: true)
    /// Nhãn chữ hoa nhỏ ("ĐÁNH GIÁ NGÀY"): 12 đậm, giãn chữ 0,6.
    static let caps = gilroy(12, bold: true)
    /// Hướng tốt nhất trên đầu sơn mài Xem hướng (Android Type.greeting cỡ 34), ngoại lệ như số ngày to.
    static let heroWord = gilroy(34, bold: true)
    /// Tên năm trên bìa Sổ Tết ("Xuân Đinh Mùi", Android Type.greeting cỡ 28), trong giới hạn chữ to 28.
    static let coverTitle = gilroy(28, bold: true)
    /// Chữ vừa (độ đậm Medium) cho nhãn "Dương lịch / Âm lịch", chip thường.
    static let secondaryMedium = Font.custom("BeVietnamPro-Medium", size: 15 * textScale, relativeTo: .body)

    /// Chữ chính là Be Vietnam Pro (SIL OFL, iosApp/Fonts), thay SVN-Gilroy (bản không có giấy phép) từ 12/12/2026.
    /// Be Vietnam Pro cao và rộng hơn Gilroy ~6%: vẽ ở 94% cỡ danh nghĩa thì chiều cao chữ thường bằng Gilroy (498/500)
    /// và độ rộng gần như cũ, nên cỡ token giữ nguyên số như TYPOGRAPHY.md. Chủ sản phẩm chốt 94%.
    /// Mọi chỗ dùng font chữ chính trực tiếp (`.custom("BeVietnamPro-…")`) phải nhân với hệ số này.
    static let textScale: CGFloat = 0.94

    /// Số ngày to trên tờ lịch: Playfair (bản cắt "LichAm Display" độ đậm 800), ngoại lệ đã duyệt.
    /// Playfair mặc định dùng chữ số kiểu cổ (3, 4, 5, 7, 9 thòng xuống dưới dòng kẻ ~15% cỡ chữ),
    /// dễ bị cắt đuôi trong khung chật. Bật số thẳng hàng (lnum) như Android `fontFeatureSettings = "lnum"`.
    /// `scaled: false` cho widget: cỡ cố định, không phóng theo cỡ chữ hệ thống ngoài khung widget.
    static func dayNumber(_ size: CGFloat, scaled: Bool = true) -> Font {
        lining("LichAmDisplay-ExtraBold", size, scaled: scaled)
    }

    /// Playfair đậm (chữ có dấu, số) với chữ số thẳng hàng; chỉ dùng trong app (widget không nạp Playfair Bold).
    static func serif(_ size: CGFloat, scaled: Bool = true) -> Font {
        lining("PlayfairDisplay-Bold", size, scaled: scaled)
    }

    private static func lining(_ name: String, _ size: CGFloat, scaled: Bool) -> Font {
        guard let base = UIFont(name: name, size: size) else {
            return scaled ? .custom(name, size: size, relativeTo: .largeTitle) : .custom(name, fixedSize: size)
        }
        let lnum: [UIFontDescriptor.FeatureKey: Int] = [.type: kNumberCaseType, .selector: kUpperCaseNumbersSelector]
        let font = UIFont(descriptor: base.fontDescriptor.addingAttributes([.featureSettings: [lnum]]), size: size)
        return Font(scaled ? UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: font) : font)
    }

    /// Chiều cao dòng 1,4 lần cỡ chữ như Android: thêm khoảng cách dòng 0,4 lần cỡ.
    static func spacing(_ size: CGFloat) -> CGFloat { size * 0.4 }

    private static func gilroy(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "BeVietnamPro-Bold" : "BeVietnamPro-Regular", size: size * textScale, relativeTo: .body)
    }
}
