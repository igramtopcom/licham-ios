package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.DayInfo
import com.rvn.licham.core.day.XuatHanhDirections
import com.rvn.licham.core.score.AgeCompatibility

/**
 * Lời Thầy dưới thẻ hỏi ở Trang chủ (askQuote Android): nói về giờ xuất hành, giờ khớp Lý Thuần Phong. Hôm nay theo giờ thật: đang trong
 * giờ tốt thì "Đang giờ … hợp để xuất hành", chưa tới thì chọn giờ tốt kế tiếp; từ 21h trở đi khuyên nghỉ ngơi và nói giờ, hướng của
 * ngày mai. Ngày khác: giờ tốt đầu tiên trong khoảng 5h–19h, không có thì tới 21h. Không bao giờ khuyên giờ Tý, Sửu, Dần, Hợi.
 */
object HomeAsk {
    /** Một đoạn lời: [tone] 0 thường, 1 nhấn (nâu đồng đậm), 2 xấu (đỏ đậm). */
    class Part(val text: String, val tone: Int)

    private fun outdoor(c: Chi) = c.ordinal in 3..10

    private fun pickTravel(day: DayInfo, ok: (Chi) -> Boolean): Chi? {
        val (both, ltp) = TetDays.travelTiers(day)
        val order = Chi.entries
        return order.firstOrNull { it in both && ok(it) } ?: order.firstOrNull { it in ltp && ok(it) }
    }

    fun quote(jd: Int, todayJd: Int, hour: Int, birthYear: Int?): List<Part> = buildList {
        val day = DayCalculator.of(jd)
        val isToday = jd == todayJd
        val plain = { t: String -> add(Part(t, 0)) }
        val key = { t: String -> add(Part(t, 1)) }
        val bad = { t: String -> add(Part(t, 2)) }
        if (isToday && hour >= 21) {
            val tmr = DayCalculator.of(jd + 1)
            val can = tmr.canChiDay.can
            val slot = pickTravel(tmr) { outdoor(it) }
            plain("Tối rồi, nên nghỉ ngơi. ")
            if (slot != null) { plain("Mai xuất hành thì chọn "); key("giờ ${slot.label}"); plain(" (${chiHourRange(slot)}), đi hướng ${XuatHanhDirections.hyThan(can)} đón Hỷ Thần") }
            else plain("Mai xuất hành đi hướng ${XuatHanhDirections.hyThan(can)} đón Hỷ Thần")
            val taiT = XuatHanhDirections.taiThan(can).direction
            val hacT = XuatHanhDirections.hacThan(tmr.canChiDay)
            if (hacT != null && XuatHanhDirections.sameDirection(taiT, hacT)) plain(".")
            else { plain("; cầu tài thì hướng "); key(taiT); plain(".") }
            return@buildList
        }
        val can = day.canChiDay.can
        val hy = XuatHanhDirections.hyThan(can)
        val tai = XuatHanhDirections.taiThan(can).direction
        val cur = chiOfHour(hour)
        val slot = if (!isToday) pickTravel(day) { it.ordinal in 3..9 } ?: pickTravel(day) { outdoor(it) }
        else pickTravel(day) { outdoor(it) && it.ordinal >= cur.ordinal }
        val age = birthYear?.let { AgeCompatibility.of(day, it) }?.takeIf { it.chiIsGood || it.chiIsBad }
        if (slot == null) plain(if (isToday) "Giờ tốt để xuất hành hôm nay đã qua. Đi hướng $hy đón Hỷ Thần" else "Xuất hành đi hướng $hy đón Hỷ Thần")
        else if (isToday && slot == cur) {
            plain("Đang "); key("giờ ${slot.label}"); plain(" (${chiHourRange(slot)}), hợp để xuất hành, đi hướng $hy đón Hỷ Thần")
        } else {
            plain(if (isToday && hour < 5) "Sáng nay xuất hành chọn " else "Xuất hành chọn ")
            key("giờ ${slot.label}")
            plain(" (${chiHourRange(slot)}), đi hướng $hy đón Hỷ Thần")
        }
        if (age == null) { plain("; cầu tài thì hướng "); key(tai); plain(".") }
        else {
            plain(". Tuổi ${age.birth.chi.label} ${relVerb(age.chiRelation)} ngày ${day.canChiDay.chi.label}, ")
            if (age.chiIsGood) { key("việc lớn thêm thuận"); plain(".") } else { bad("việc lớn nên chậm lại"); plain(".") }
        }
    }
}
