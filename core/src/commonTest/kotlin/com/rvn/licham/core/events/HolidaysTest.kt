package com.rvn.licham.core.events

import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.SolarDate
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class HolidaysTest {
    private fun jd(y: Int, m: Int, d: Int) = LunarCalendar.jdFromDate(d, m, y)

    @Test
    fun nextTetFromToday() {
        val tet = Holidays.nextTet(jd(2026, 11, 12))
        assertEquals(SolarDate(2027, 2, 6), tet.solar)
        assertEquals(86, tet.jd - jd(2026, 11, 12))
    }

    @Test
    fun festivalsAround2027Tet() {
        val list = Holidays.between(jd(2027, 1, 25), jd(2027, 2, 8))
        val names = list.associate { it.name to it.solar }
        assertEquals(SolarDate(2027, 1, 30), names["Ông Công Ông Táo"])
        assertEquals(SolarDate(2027, 2, 5), names["Giao thừa"])
        assertEquals(SolarDate(2027, 2, 6), names["Tết Nguyên Đán"])
        // Mùng 1 Tết không bị nhân đôi thành "Mùng 1 tháng 1".
        assertTrue(list.none { it.name == "Mùng 1 tháng 1" })
    }

    @Test
    fun monthlyMungMotAndRam() {
        val list = Holidays.between(jd(2026, 11, 1), jd(2026, 11, 30))
        assertTrue(list.any { it.kind == Holiday.Kind.RAM && it.solar == SolarDate(2026, 11, 23) })
        assertTrue(list.any { it.name == "Nhà giáo Việt Nam" })
    }

    /** Ngày Văn hóa Việt Nam 24/11: nghỉ lễ từ năm 2026 (Nghị quyết 28/2026/QH16), các năm trước không có. */
    @Test
    fun vanHoaVietNam() {
        val d = Holidays.between(jd(2026, 11, 24), jd(2026, 11, 24)).single { it.name == "Văn hóa Việt Nam" }
        assertTrue(d.isPublicHoliday)
        assertTrue(Holidays.between(jd(2027, 11, 24), jd(2027, 11, 24)).any { it.name == "Văn hóa Việt Nam" })
        assertTrue(Holidays.between(jd(2025, 11, 24), jd(2025, 11, 24)).none { it.name == "Văn hóa Việt Nam" })
        assertTrue(HolidayText.of(d) != null)
    }

    /** 27/7 Thương binh – Liệt sĩ: luôn là ngày kỷ niệm, thành ngày nghỉ lễ từ 2027 (luật sửa đổi Bộ luật Lao động, hiệu lực 1/3/2027). */
    @Test
    fun thuongBinhLietSiNghiTu2027() {
        fun on(y: Int) = Holidays.between(jd(y, 7, 27), jd(y, 7, 27)).single { it.name == "Thương binh Liệt sĩ" }
        assertTrue(!on(2026).isPublicHoliday)
        assertTrue(on(2027).isPublicHoliday)
        assertTrue(Holidays.isDayOff(jd(2027, 7, 27)) && !Holidays.isDayOff(jd(2026, 7, 27)))
        assertTrue(Holidays.isDayOff(jd(2026, 9, 2)) && Holidays.isDayOff(jd(2026, 11, 24)))
    }

    @Test
    fun newFestivalsAndSundays() {
        val names = Holidays.between(jd(2026, 5, 1), jd(2026, 12, 31)).associate { it.name to it.solar }
        // Chủ nhật thứ hai tháng 5/2026 là 10/5; Chủ nhật thứ ba tháng 6/2026 là 21/6.
        assertEquals(SolarDate(2026, 5, 10), names["Ngày của Mẹ"])
        assertEquals(SolarDate(2026, 6, 21), names["Ngày của Cha"])
        // 7/7 âm năm Bính Ngọ: 19/8/2026; 9/9 âm: 18/10/2026.
        assertEquals(SolarDate(2026, 8, 19), names["Lễ Thất Tịch"])
        assertEquals(SolarDate(2026, 10, 18), names["Tết Trùng Cửu"])
        val y27 = Holidays.between(jd(2027, 5, 1), jd(2027, 6, 30)).associate { it.name to it.solar }
        assertEquals(SolarDate(2027, 5, 9), y27["Ngày của Mẹ"])
        assertEquals(SolarDate(2027, 6, 20), y27["Ngày của Cha"])
    }

    /** Mùng 1 tháng Hai năm Đinh Mùi nhằm 8/3/2027: giữ cả hai dòng, không để ngày lễ dương nuốt mất Mùng 1. */
    @Test
    fun mungMotTrungNgayLeDuongGiuCaHai() {
        val day = Holidays.between(jd(2027, 3, 8), jd(2027, 3, 8))
        assertTrue(day.any { it.name == "Quốc tế Phụ nữ" })
        assertTrue(day.any { it.kind == Holiday.Kind.MUNG_MOT && it.name == "Mùng 1 tháng 2" })
        assertEquals(2, day.size)
    }

    /** Rằm trùng lễ âm (Nguyên Tiêu, Phật Đản, Vu Lan, Trung Thu): một dòng lễ mang dấu Rằm, không thêm dòng "Rằm tháng …" thứ hai. */
    @Test
    fun ramTrungLeAmGopMotDong() {
        val y = Holidays.between(jd(2027, 1, 1), jd(2027, 12, 31))
        for (name in listOf("Tết Nguyên Tiêu", "Lễ Phật Đản", "Lễ Vu Lan", "Tết Trung Thu")) {
            val h = y.single { it.name == name }
            assertEquals(Holiday.Kind.RAM, h.monthly, name)
            assertTrue(h.isRam && h.isMonthly, name)
            assertEquals(1, y.count { it.jd == h.jd }, "$name chỉ một dòng")
        }
        // Rằm tháng Giêng 2027 nhằm 20/2; Mùng 1 Tết là dòng Tết, mang dấu Mùng 1.
        assertEquals(SolarDate(2027, 2, 20), y.single { it.name == "Tết Nguyên Tiêu" }.solar)
        assertEquals(Holiday.Kind.MUNG_MOT, y.single { it.name == "Tết Nguyên Đán" }.monthly)
        assertTrue(y.none { it.name == "Rằm tháng 1" || it.name == "Mùng 1 tháng 1" })
    }

    /** Đủ Rằm và Mùng 1 của mọi tháng âm, mỗi ngày đúng một dòng thuộc loạt hằng tháng. */
    @Test
    fun duRamMungMotMoiThang() {
        val from = jd(2027, 2, 6) // Mùng 1 Tết Đinh Mùi
        val to = jd(2028, 1, 25) // trước Tết Mậu Thân
        val list = Holidays.between(from, to)
        var d = from
        var ram = 0
        var m1 = 0
        while (d <= to) {
            val l = LunarCalendar.jdToLunar(d)
            if (l.day == 1 || l.day == 15) {
                assertEquals(1, list.count { it.jd == d && it.isMonthly }, "ngày ${l.day}/${l.month} âm")
                if (l.day == 15) ram++ else m1++
            }
            d++
        }
        assertEquals(ram, list.count { it.isRam })
        assertTrue(ram >= 12 && m1 >= 12)
    }

    /** Câu tục ngữ ở trang Tết viết hoa giống Sổ Tết: chỉ chữ đầu câu. */
    @Test
    fun tetSayingLowercase() {
        val tet = Holidays.between(jd(2027, 2, 6), jd(2027, 2, 6)).single { it.name == "Tết Nguyên Đán" }
        val text = HolidayText.of(tet)!!.sections.flatMap { it.paragraphs }.joinToString(" ")
        assertTrue(text.contains("“Mùng một Tết cha, mùng hai Tết mẹ, mùng ba Tết thầy”"))
    }
}
