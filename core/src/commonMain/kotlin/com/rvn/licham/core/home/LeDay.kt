package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.day.DayInfo

/**
 * Ngày lễ trên Home (mockup docs/design/home-holiday-v1), chia 3 mức để không ngày nào cũng rực như Tết:
 * 1 = Rằm, Mùng 1 · 2 = lễ tết cổ truyền (thêm chỉ vàng dưới gáy) · 3 = Tết Nguyên Đán, Ông Táo (tông son đỏ sẵn có).
 * Chỉ tính từ ngày âm (không cần mạng, không cần dữ liệu văn khấn); bài khấn ghép thêm ở lớp giao diện.
 */
enum class LeMotif { MOON_FULL, MOON_NEW, LANTERN, LOTUS, CARP, BLOSSOM, INCENSE, CAY_NEU }

data class LeInfo(
    val tier: Int,
    /** Chip vàng đồng thay chip Tiết: "Rằm tháng Mười · Tết Hạ Nguyên". */
    val chip: String,
    val motif: LeMotif,
    /** Dòng ý nghĩa thay câu tục ngữ (chữ thẳng, không ngoặc kép). */
    val meaning: String,
    /** Nhãn thẻ: "CÚNG RẰM" (giao diện thêm "HÔM NAY" khi đúng hôm nay). */
    val label: String,
    val title: String,
    /** Dòng giờ đẹp để cúng; null khi dịp không cần. */
    val hours: String?,
    /** Lễ vật gợi ý (một dòng, cho thẻ hôm trước). */
    val offer: String,
    /** Ghi chú thêm cho dịp (Ông Táo, Vu Lan…). */
    val note: String? = null,
)

object LeDay {
    // Giờ Dần (3h–5h) quá sớm với đa số nhà: giờ sáng tính từ Mão.
    private val MORNING = listOf(Chi.MAO, Chi.THIN, Chi.TI)
    private val EVENING = listOf(Chi.DAU, Chi.TUAT, Chi.HOI)
    private const val OFFER = "hương, hoa, trầu cau, nước, hoa quả"

    /** "Giờ đẹp (không bắt buộc): sáng Mão 5h–7h, Tỵ 9h–11h · tối Tuất 19h–21h" từ giờ hoàng đạo của ngày. */
    fun goodHours(day: DayInfo, morningOnly: Boolean = false, optional: Boolean = true): String? {
        fun fmt(c: Chi) = "${c.label} ${chiHourRange(c)}"
        val am = day.gioHoangDao.filter { it in MORNING }.sortedBy { MORNING.indexOf(it) }.take(2)
        val pm = if (morningOnly) emptyList() else day.gioHoangDao.filter { it in EVENING }.sortedBy { EVENING.indexOf(it) }.take(1)
        if (am.isEmpty() && pm.isEmpty()) return null
        val parts = listOfNotNull(
            am.takeIf { it.isNotEmpty() }?.joinToString(", ", prefix = if (morningOnly) "" else "sáng ") { fmt(it) },
            pm.takeIf { it.isNotEmpty() }?.joinToString(", ", prefix = "tối ") { fmt(it) },
        )
        return (if (optional) "Giờ đẹp (không bắt buộc): " else "Giờ đẹp: ") + parts.joinToString(" · ")
    }

    private fun lastDayOfYear(jd: Int): Boolean {
        val l = LunarCalendar.jdToLunar(jd)
        return !l.isLeap && l.month == 12 && LunarCalendar.jdToLunar(jd + 1).let { it.month == 1 && it.day == 1 }
    }

    fun of(day: DayInfo): LeInfo? {
        val l = day.lunar
        val jd = day.jd
        val m = l.month
        val d = l.day
        val leap = if (l.isLeap) " nhuận" else ""
        val month = "tháng ${lunarMonthName(m)}$leap"
        if (lastDayOfYear(jd)) return LeInfo(
            3, "Giao thừa", LeMotif.BLOSSOM, "Tiễn năm cũ, đón năm mới: cúng tất niên, cúng giao thừa trong nhà và ngoài trời.",
            "CÚNG GIAO THỪA", "Tất niên, giao thừa", "Lễ giao thừa vào khoảng 0 giờ, lúc chuyển sang năm mới",
            "hương, hoa, mâm ngũ quả, bánh chưng hoặc bánh tét, gà luộc, xôi",
        )
        if (!l.isLeap) when {
            m == 1 && d in 1..3 -> return LeInfo(
                3, if (d == 1) "Mùng 1 Tết" else "Mùng $d Tết", LeMotif.BLOSSOM,
                if (d == 1) "Ngày đầu năm: cúng Thần linh, Gia tiên, chúc Tết ông bà, cha mẹ." else "Những ngày Tết: thắp hương Gia tiên sáng, tối; đi chúc Tết họ hàng.",
                "CÚNG MÙNG $d TẾT", "Mùng $d Tết", goodHours(day), "hương, hoa, mâm ngũ quả, bánh chưng hoặc bánh tét, mứt",
            )
            m == 12 && d == 23 -> return LeInfo(
                3, "Ông Công Ông Táo", LeMotif.CARP, "Tiễn Táo Quân về trời, báo việc nhà một năm.",
                "CÚNG ÔNG CÔNG ÔNG TÁO", "Tiễn Táo Quân về trời",
                goodHours(day, morningOnly = true, optional = false)?.let { "$it · ngày 23 nên cúng xong trước 12 giờ trưa" } ?: "Ngày 23 nên cúng xong trước 12 giờ trưa",
                "mũ ông Công, áo, hia, cá chép, hương, hoa, trầu cau",
                "Có thể cúng từ 20 đến 23 tháng Chạp. Thả cá ở ao hồ sạch, mang túi nilon về.",
            )
            m == 1 && d == 10 -> return LeInfo(2, "Vía Thần Tài", LeMotif.INCENSE, "Vía Thần Tài: nhà buôn bán cúng cầu một năm làm ăn thuận lợi.",
                "CÚNG VÍA THẦN TÀI", "Vía Thần Tài", goodHours(day), "hoa, hương, trái cây, heo quay hoặc thịt luộc, vàng mã")
            m == 1 && d == 15 -> return LeInfo(2, "Rằm tháng Giêng · Tết Nguyên Tiêu", LeMotif.MOON_FULL, "Rằm tháng Giêng: cầu bình an cả năm, nhiều nhà lên chùa lễ Phật.",
                "CÚNG RẰM THÁNG GIÊNG", "Rằm tháng Giêng", goodHours(day), "$OFFER; có thể thêm xôi, chè, gà luộc")
            m == 3 && d == 3 -> return LeInfo(2, "Tết Hàn Thực", LeMotif.INCENSE, "Tết Hàn thực: dâng bánh trôi, bánh chay lên tổ tiên.",
                "TẾT HÀN THỰC", "Tết Hàn Thực", goodHours(day), "bánh trôi, bánh chay, $OFFER")
            m == 3 && d == 10 -> return LeInfo(2, "Giỗ Tổ Hùng Vương", LeMotif.INCENSE, "Giỗ Tổ Hùng Vương: nhớ ơn các Vua Hùng dựng nước.",
                "GIỖ TỔ HÙNG VƯƠNG", "Giỗ Tổ Hùng Vương", null, OFFER)
            m == 4 && d == 15 -> return LeInfo(2, "Rằm tháng Tư · Lễ Phật Đản", LeMotif.LOTUS, "Lễ Phật Đản: mừng ngày Đức Phật ra đời, nhiều nhà lên chùa.",
                "CÚNG RẰM THÁNG TƯ", "Rằm tháng Tư", goodHours(day), OFFER)
            m == 5 && d == 5 -> return LeInfo(2, "Tết Đoan Ngọ", LeMotif.INCENSE, "Tết Đoan Ngọ: ăn rượu nếp, hoa quả đầu mùa để diệt sâu bọ.",
                "TẾT ĐOAN NGỌ", "Tết Đoan Ngọ", "Nhiều nơi cúng vào giờ Ngọ (11h–13h)", "rượu nếp, bánh tro, hoa quả, $OFFER")
            m == 7 && d == 15 -> return LeInfo(2, "Rằm tháng Bảy · Lễ Vu Lan", LeMotif.LOTUS, "Mùa Vu Lan báo hiếu, nhớ ơn cha mẹ, ông bà.",
                "CÚNG RẰM THÁNG BẢY", "Rằm tháng Bảy", goodHours(day), "$OFFER; mâm cơm chay hoặc mặn",
                "Cúng chúng sinh thường làm chiều tối, ngoài trời.")
            m == 8 && d == 15 -> return LeInfo(2, "Tết Trung Thu", LeMotif.LANTERN, "Tết Đoàn viên: cúng trăng, rước đèn, phá cỗ cùng con trẻ.",
                "TẾT TRUNG THU", "Rằm tháng Tám", "Sáng cúng Rằm như mọi tháng · tối cúng trăng khi trăng lên (khoảng 19h–21h)",
                "bánh nướng, bánh dẻo, bưởi, hồng, ngũ quả, trà, đèn lồng")
            m == 10 && d == 10 -> return LeInfo(2, "Tết Thường Tân", LeMotif.INCENSE, "Tết Thường Tân: dâng cơm gạo mới lên tổ tiên.",
                "TẾT THƯỜNG TÂN", "Tết Thường Tân", goodHours(day), "cơm gạo mới, $OFFER")
        }
        return when (d) {
            15 -> LeInfo(
                1, if (m == 10 && !l.isLeap) "Rằm tháng Mười · Tết Hạ Nguyên" else "Rằm $month", LeMotif.MOON_FULL,
                if (m == 10 && !l.isLeap) "Rằm tháng Mười, ở nhiều nơi là Tết cơm mới: dâng cơm gạo mới tạ ơn trời đất, tổ tiên."
                else "Ngày Rằm: nhiều nhà thắp hương, cúng Thần linh, Gia tiên.",
                "CÚNG RẰM", "Rằm $month", goodHours(day), OFFER,
            )
            1 -> LeInfo(
                1, "Mùng 1 $month", LeMotif.MOON_NEW, "Đầu tháng thắp nén hương, cầu một tháng bình an.",
                "CÚNG MÙNG 1", "Mùng 1 $month", goodHours(day), OFFER,
            )
            else -> null
        }
    }
}
