package com.rvn.licham.core.pick

import com.rvn.licham.core.score.Purpose

/**
 * Chữ thẻ việc nhà ở đầu màn Chọn ngày (ChoreCard Android, XH5), miễn phí: xét gì, không xét gì, câu an toàn, cách làm theo lệ
 * phổ biến (tùy nhà). Phần nhắc ngược hướng đã xem ở Xem hướng chưa có trên iOS; thẻ có lối sang Xem hướng.
 */
object ChoreText {
    fun isChore(p: Purpose): Boolean = p in Picks.CHORES

    fun kicker(p: Purpose): String = if (p == Purpose.DAT_BEP) "SỬA BẾP, ĐẶT BẾP" else "KÊ GIƯỜNG MỚI"

    /** Mã phòng của Xem hướng: "bep" hoặc "giuong". */
    fun room(p: Purpose): String = if (p == Purpose.DAT_BEP) "bep" else "giuong"

    fun link(p: Purpose): String = if (p == Purpose.DAT_BEP) "Xem hướng bếp hợp tuổi người nấu" else "Xem hướng giường hợp tuổi"

    fun rules(p: Purpose, persons: Int): String = when (p) {
        Purpose.DAT_BEP -> "Việc nhỏ: không xét Kim Lâu, Hoang Ốc, không cần mượn tuổi. App tránh ngày " +
            (if (persons == 0) "kỵ chung" else "xung tuổi người nấu và ngày kỵ chung") +
            " (Tam Nương, Nguyệt Kỵ, Sát Chủ, sao Độc Hỏa), hạ mức ngày Bính vì Bành Tổ kiêng sửa bếp."
        else -> "Việc nhỏ: không xét Kim Lâu, Hoang Ốc, không cần mượn tuổi. App tránh ngày " +
            (when (persons) { 0 -> "kỵ chung"; 1 -> "xung tuổi người nằm và ngày kỵ chung"; else -> "xung tuổi hai người và ngày kỵ chung" }) +
            " (Tam Nương, Nguyệt Kỵ), hạ mức ngày trực Bế, ngày Thân vì Bành Tổ kiêng kê giường."
    }

    fun howTo(p: Purpose): List<String> = when (p) {
        Purpose.DAT_BEP -> listOf(
            "Trước giờ làm, dọn sạch chỗ đặt bếp, lau kệ và mảng tường quanh bếp.",
            "Nhà có lệ thì thắp nén hương báo Táo quân và gia tiên việc sửa bếp; nhà không có lệ thì bỏ qua.",
            "Vào giờ tốt thì đặt bếp vào chỗ, rồi người nấu chính tự tay đun ấm nước đầu tiên; nhiều nhà gọi là nhóm lửa lấy may.",
        )
        else -> listOf(
            "Trước khi kê, dọn sạch gầm giường, không để đồ cũ, đồ vỡ dưới gầm; lau sàn chỗ kê.",
            "Đầu giường tựa tường chắc; tránh kê ngay dưới xà ngang hay đối thẳng cửa ra vào.",
            "Nhiều nhà giặt phơi chăn gối, trải chiếu mới trước giờ kê; giường cưới thì nhờ người lớn đông con cháu, gia đình hòa thuận trải giúp.",
            "Nhà có lệ thì thắp nén hương báo gia tiên; không có lệ thì bỏ qua.",
        )
    }

    fun safety(p: Purpose): String? = if (p == Purpose.DAT_BEP) "Bếp ga: lắp xong, quét nước xà phòng lên các đầu nối, không thấy sủi bọt mới đun." else null

    const val HOW_FOOT = "Mỗi nhà một lệ, làm theo nếp nhà mình là chính."
}
