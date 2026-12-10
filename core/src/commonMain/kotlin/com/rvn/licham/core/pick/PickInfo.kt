package com.rvn.licham.core.pick

import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.PurposeRules

/** Bảng "Cách xem ngày …" của Xem ngày tốt (InfoSheet Android): tiêu đề và các ý, cùng chữ với Android. */
object PickInfo {
    fun title(purpose: Purpose): String = "Cách xem ngày ${PurposeCatalog.label(purpose).lowercase()}"

    fun lines(purpose: Purpose, hasAge: Boolean): List<String> {
        val prof = Picks.profile(purpose)
    val what = PurposeCatalog.label(purpose).lowercase()
    val rule = PurposeRules.of(purpose)
    val avoid = rule.avoidTaboos.map { it.label } + rule.avoidStars.map { "sao ${it.substringBefore(" (")}" }
    val cap = rule.capTaboos.map { it.label } + rule.capStars.map { "sao ${it.substringBefore(" (")}" } + (if (rule.capKhongMinh) listOf("ngày Khổng Minh xấu") else emptyList()) +
        (if (purpose in Picks.CHORES) rule.capTruc.map { "trực ${it.label}" } else emptyList()) +
        listOfNotNull(rule.banhTo?.let { b -> "ngày ${b.can?.label ?: b.chi?.label} (${b.text})" })
        return listOfNotNull(
                "Chấm theo Hoàng đạo, sao tốt xấu (Ngọc Hạp), 28 sao và 12 trực của từng ngày, có trọng số riêng cho việc $what. Ngày Hắc đạo tối đa là Tốt.",
                when {
                    purpose in Picks.WEDDING -> "Ngày tốt phải hợp cả hai tuổi: không xung tuổi chú rể, không xung tuổi cô dâu."
                    hasAge -> "Theo tuổi: bỏ ngày xung tuổi; ngày tam hợp, lục hợp với tuổi được cộng điểm."
                    else -> "Chưa tính tuổi: thêm tuổi để bỏ ngày xung tuổi."
                },
                when (purpose) {
                    Purpose.CUOI_HOI -> "Kim Lâu xét theo tuổi mụ của cô dâu. Tuổi đổi vào Tết âm lịch, hoặc từ Đông Chí nếu nhà chọn như vậy ở thẻ Chọn năm cưới. Năm Kim Lâu nhiều nhà chọn cưới năm khác, hoặc vẫn cưới và làm lễ hóa giải; cách làm tùy vùng."
                    Purpose.DINH_HON -> "Dạm ngõ, ăn hỏi không xét Kim Lâu (Kim Lâu chỉ xét khi cưới)."
                    in Picks.HOUSE -> "Năm làm nhà xét Kim Lâu, Hoang Ốc, Tam Tai theo tuổi mụ của gia chủ (nữ không xét Kim Lâu). Năm phạm, dân gian thường mượn tuổi người khác đứng ra làm."
                    Purpose.DAT_BEP -> "Việc nhỏ: không xét Kim Lâu, Hoang Ốc, không cần mượn tuổi. Bếp xem theo tuổi người nấu chính; chỗ đặt, hướng bếp xem ở Xem hướng."
                    Purpose.KE_GIUONG -> "Việc nhỏ: không xét Kim Lâu, Hoang Ốc, không cần mượn tuổi. Giường đôi tránh ngày xung tuổi cả hai người; hướng đầu giường xem ở Xem hướng."
                    else -> null
                },
                avoid.takeIf { it.isNotEmpty() }?.let { "Không chọn: ${it.joinToString(", ")}." },
                cap.takeIf { it.isNotEmpty() }?.let { "Tối đa Bình thường: ${it.joinToString(", ")}." },
                "${prof.hoursLabel}: " + (if (prof.lyThuanPhong) "giờ Đại An, Tốc Hỷ, Tiểu Cát (Lý Thuần Phong)" else "giờ hoàng đạo") +
                    " trong khung ${prof.windowText}, bỏ giờ xung hoặc tự hình với tuổi.",
                if (purpose in Picks.WEDDING) "Giờ Nhật Phá (giờ xung với ngày, có nơi kiêng) không làm giờ chính. Trong khung chỉ còn giờ đó thì gợi ý giờ hoàng đạo gần nhất ngoài khung; không còn giờ nào khác thì ghi rõ, và ngày đó xếp sau khi chọn ngày đẹp nhất." else null,
                if (purpose in Picks.FUNERAL) "Nên hỏi ý nhà chùa hoặc người lo việc tang ở địa phương." else null,
                if (prof.month7Filter) "Nhiều nhà kiêng ${if (purpose in Picks.WEDDING) "cưới" else "làm việc lớn"} trong tháng 7 âm; có thể tắt lọc trong bảng khoảng xem." else null,
                "Mỗi lịch, mỗi vùng có thể khác nhau; nên hỏi thêm người lớn trong nhà.",
            )
    }
}
