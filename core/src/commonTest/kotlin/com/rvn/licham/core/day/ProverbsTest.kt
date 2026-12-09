package com.rvn.licham.core.day

import com.rvn.licham.core.calendar.LunarCalendar
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class ProverbsTest {
    private val specials = Proverbs.LUNAR_PINS.map { it.text } + Proverbs.SOLAR_PINS.values + Proverbs.SEASONAL.values.flatten()
    private val everything = Proverbs.ALL + specials

    private fun jd(y: Int, m: Int, d: Int) = LunarCalendar.jdFromDate(d, m, y)

    /** Ngày dương của ngày âm d/m năm âm y (tháng thường). */
    private fun lunar(y: Int, m: Int, d: Int): Int = (jd(y, 1, 1)..jd(y + 1, 12, 31)).first {
        LunarCalendar.jdToLunar(it).let { l -> l.year == y && l.month == m && l.day == d && !l.isLeap }
    }

    @Test
    fun enoughForAYearNoDuplicates() {
        assertTrue(Proverbs.ALL.size >= 366, "cần đủ một năm không lặp: ${Proverbs.ALL.size}")
        val norm = everything.map { it.lowercase().filter { c -> c.isLetter() } }
        assertEquals(norm.size, norm.toSet().size, "trùng: ${norm.groupBy { it }.filter { it.value.size > 1 }.keys}")
    }

    @Test
    fun shortCleanNewToneMarks() {
        val fearWord = Regex("""(?i)(?<![\p{L}])(chết|quỷ|ma|hung|tai họa|xui|đen đủi|bệnh)(?![\p{L}])""")
        val oldTone = Regex("""(?i)(?<![\p{L}])(hoá|hoà|hoả|khoẻ|thuỷ|tuỳ|huỷ|xoá)(?![\p{L}])""")
        for (p in everything) {
            assertTrue(p.length <= 80, "dài quá hai dòng: $p")
            assertTrue(p.endsWith("."), "thiếu dấu chấm: $p")
            assertTrue(p == p.trim() && "  " !in p, "khoảng trắng: $p")
            assertTrue(!fearWord.containsMatchIn(p), "từ nặng nề [${fearWord.find(p)?.value}]: $p")
            assertTrue(!oldTone.containsMatchIn(p), "dấu kiểu cũ [${oldTone.find(p)?.value}]: $p")
        }
    }

    /** Câu chung không nhắc ngày, tháng, lễ cụ thể (những câu đó phải nằm ở nhóm ghim hoặc theo mùa). */
    @Test
    fun genericLinesHaveNoDateContext() {
        val dated = Regex("""(?i)(mồng|mùng|giỗ tổ|tháng (giêng|hai|ba|tư|năm|sáu|bảy|tám|chín|mười|chạp)|năm hết tết|đầu năm|mười sáu)""")
        Proverbs.ALL.forEach { assertTrue(!dated.containsMatchIn(it), "câu gắn ngày nằm trong nhóm chung: $it") }
    }

    @Test
    fun pinnedToTheirDays() {
        for (y in 2026..2030) {
            assertEquals("Dù ai đi ngược về xuôi, nhớ ngày giỗ Tổ mùng mười tháng ba.", Proverbs.forDay(lunar(y, 3, 10)))
            assertTrue(Proverbs.special(lunar(y, 3, 10))!!.overLe)
            assertEquals("Mồng một Tết cha, mồng hai Tết mẹ, mồng ba Tết thầy.", Proverbs.forDay(lunar(y, 1, 2)))
            assertEquals("Mười rằm trăng náu, mười sáu trăng treo.", Proverbs.forDay(lunar(y, 8, 16)))
            // Ngày giao tiết đọc câu của tiết (lệ mới: ngày có giờ giao tiết là ngày đầu tiết), nên bỏ qua năm 9/6 âm trùng ngày giao tiết.
            if (!SolarTermNotes.isStart(lunar(y, 9, 6))) assertEquals("Tháng chín mưa rươi, tháng mười mưa mạ.", Proverbs.forDay(lunar(y, 9, 6)))
        }
        assertEquals("Muốn sang thì bắc cầu kiều, muốn con hay chữ thì yêu lấy thầy.", Proverbs.forDay(jd(2026, 11, 20)))
        assertEquals("Không có gì quý hơn độc lập, tự do.", Proverbs.forDay(jd(2027, 9, 2)))
        // Câu giỗ Tổ không bao giờ rơi vào ngày khác.
        val first = jd(2026, 1, 1)
        val gioTo = (first until first + 3 * 366).filter { Proverbs.forDay(it).contains("giỗ Tổ mùng mười") }
        assertEquals(3, gioTo.size)
        gioTo.forEach { assertEquals(3 to 10, LunarCalendar.jdToLunar(it).let { l -> l.month to l.day }) }
    }

    @Test
    fun aFullYearOfDaysNeverRepeats() {
        val start = 2461407 // một ngày bất kỳ
        // Câu chung không lặp trong một năm; câu ghim, câu theo mùa lặp theo năm là đúng ý (mỗi năm một lần).
        val year = (start until start + 366).map { Proverbs.forDay(it) }.filter { it in Proverbs.ALL }
        assertEquals(year.size, year.toSet().size)
        // Hai ngày liền nhau không rơi vào hai câu chung liền nhau trong danh sách (khác nhóm chủ đề).
        val idx = (start until start + 60).map { Proverbs.ALL.indexOf(Proverbs.forDay(it)) }.filter { it >= 0 }
        assertTrue(idx.zipWithNext().none { (a, b) -> kotlin.math.abs(a - b) <= 1 })
    }
}
