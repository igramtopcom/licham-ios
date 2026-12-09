package com.rvn.licham.core.data

/**
 * Tên sao Ngọc Hạp để hiển thị. Dữ liệu gốc (chép từ app 2.x, test vàng so từng chữ) có vài tên viết sai Hán Việt;
 * khóa trong bảng điểm vẫn dùng tên gốc, chỉ đổi lúc hiển thị (soát thuật ngữ 20/11/2026).
 */
object StarNames {
    private val FIX = mapOf(
        "Ngũ Quỹ" to "Ngũ Quỷ",
        "Hoạt Điệu" to "Hoạt Diệu",
        "Thổ Cẩm" to "Thổ Cấm",
        "Đại Hao (Tử khí, quan phú)" to "Đại Hao (Tử Khí, Quan Phù)",
        "Thiên Cương (hay Diệt Môn)" to "Thiên Cương (Diệt Môn)",
        "Băng Tiêu Ngọa Hãm" to "Băng Tiêu Ngõa Hãm",
        // Đứng cạnh sao Thiên Quý, phần trong ngoặc làm người đọc tưởng bị lặp (soát F-CT-1).
        "Yếu Yên (Thiên Quý)" to "Yếu Yên",
    )

    fun display(raw: String): String = FIX[raw] ?: raw
}
