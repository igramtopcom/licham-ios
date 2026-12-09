package com.rvn.licham.core.events

import com.rvn.licham.core.calendar.LunarCalendar
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertTrue

class HolidayTextTest {
    private fun jd(y: Int, m: Int, d: Int) = LunarCalendar.jdFromDate(d, m, y)

    private fun allText(a: HolidayArticle): List<String> =
        listOf(a.title, a.kicker, a.lead, a.homeLine, a.appLine) + a.sections.flatMap { listOf(it.heading) + it.paragraphs } +
            a.greetings.flatMap { listOf(it.to, it.text) } + a.monthLines.values

    @Test
    fun everyHolidayHasAnArticle() {
        val list = Holidays.between(jd(2026, 1, 1), jd(2028, 12, 31))
        val missing = list.filter { HolidayText.of(it) == null }.map { it.name }.distinct()
        assertTrue(missing.isEmpty(), "Thiếu bài: $missing")
        // Không có bài thừa (khóa lạ không ứng với ngày lễ nào).
        val used = list.map { HolidayText.keyOf(it) }.toSet()
        assertEquals(emptySet(), HolidayText.keys - used)
    }

    @Test
    fun shapeOfEachArticle() {
        for (k in HolidayText.keys) {
            val a = assertNotNull(HolidayText.of(k))
            // Ngày có lời chúc: ít nhất 3 lời, mỗi lời có người nhận; ngày khác không có lời chúc.
            if (a.send) {
                assertTrue(a.greetings.size >= 3 && a.greetings.all { it.to.isNotBlank() && it.to.length <= 24 }, k)
                assertTrue(a.greetings.map { it.to }.distinct().size >= 2, "$k: cần ít nhất 2 nhóm người nhận")
            } else assertTrue(a.greetings.isEmpty(), k)
            if (a.homeCard) assertTrue(a.appLine.isNotBlank() && a.appLine != a.homeLine, "$k thiếu lời app")
            assertTrue(a.sections.size in 2..4, "$k: ${a.sections.size} mục")
            assertTrue(a.lead.isNotBlank() && a.homeLine.isNotBlank(), k)
            if (k == "ram" || k == "mung1") assertEquals((1..12).toSet(), a.monthLines.keys, k)
            // Bài viết không dùng dấu chấm than (lời chúc được phép).
            assertTrue(a.sections.flatMap { it.paragraphs }.none { '!' in it } && '!' !in a.lead, "$k có dấu chấm than")
        }
    }

    @Test
    fun noFearWordsNoYearsNewToneMarks() {
        val fear = listOf("tai họa", "xui xẻo", "vận hạn", "ma quỷ", "đen đủi", "sụp đổ", "Lịch Âm", "ứng dụng")
        val fearWord = Regex("""(?i)(?<![\p{L}])(chết|quỷ|(?<![đĐ]ồng )nghiệp|hung)(?![\p{L}])""") // "đồng nghiệp" (nhãn người nhận) thì được
        val oldTone = Regex("""(?i)(?<![\p{L}])(hoá|hoà|hoả|khoẻ|thuỷ|tuỳ|huỷ|xoá)(?![\p{L}])""")
        // Từ năm ra bản (2026) trở đi không được ghi cứng; năm lịch sử, năm ban hành luật thì được.
        val year = Regex("""\b20(2[6-9]|[3-9]\d)\b""")
        for (k in HolidayText.keys) {
            val a = HolidayText.of(k)!!
            for (t in allText(a)) {
                assertTrue(fear.none { t.contains(it, ignoreCase = true) } && !fearWord.containsMatchIn(t), "$k: $t")
                assertTrue(!oldTone.containsMatchIn(t), "$k dấu kiểu cũ [${oldTone.find(t)?.value}]: $t")
                assertTrue(!year.containsMatchIn(t), "$k ghi cứng năm: $t")
            }
        }
    }

    @Test
    fun lunarYearPlaceholder() {
        for (k in HolidayText.keys) {
            val a = HolidayText.of(k)!!
            val uses = allText(a).any { "{nam_am}" in it }
            if (uses) assertTrue(k == "Giao thừa" || k == "Tết Nguyên Đán", "$k dùng {nam_am}")
            assertTrue(HolidayText.greetings(a, "Đinh Mùi").none { '{' in it.text || '}' in it.text }, k)
            assertTrue('{' !in HolidayText.appLine(a, "Đinh Mùi"), k)
        }
    }

    @Test
    fun sendGroupAsAgreed() {
        // Chủ sản phẩm 24/11/2026: ngày nghiêm trang hoặc giữa Tết chỉ giới thiệu ý nghĩa, không có lời chúc để gửi.
        val info = listOf("Mùng 2 Tết", "Mùng 3 Tết", "Giỗ Tổ Hùng Vương", "Lễ Phật Đản", "Ngày Thống nhất", "Quốc tế Lao động",
            "Thương binh Liệt sĩ", "Quốc khánh", "Văn hóa Việt Nam", "Quân đội Nhân dân Việt Nam")
        info.forEach { assertTrue(!HolidayText.of(it)!!.send, it) }
        val send = listOf("Tết Nguyên Đán", "Giao thừa", "Tết Dương lịch", "Quốc tế Phụ nữ", "Nhà giáo Việt Nam", "Tết Trung Thu", "Lễ Vu Lan")
        send.forEach { assertTrue(HolidayText.of(it)!!.send, it) }
    }

    @Test
    fun monthlyDaysShareOneArticle() {
        val ram = Holidays.between(jd(2026, 11, 1), jd(2026, 11, 30)).first { it.kind == Holiday.Kind.RAM }
        assertEquals("ram", HolidayText.keyOf(ram))
        assertNotNull(HolidayText.of(ram)?.monthLines?.get(10))
    }
}
