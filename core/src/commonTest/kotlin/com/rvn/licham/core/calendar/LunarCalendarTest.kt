package com.rvn.licham.core.calendar

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

class LunarCalendarTest {

    private fun lunar(y: Int, m: Int, d: Int) = LunarCalendar.solarToLunar(SolarDate(y, m, d))

    @Test
    fun tetDates() {
        // Mùng 1 Tết các năm (giờ Việt Nam).
        assertEquals(LunarDate(2027, 1, 1), lunar(2027, 2, 6))
        assertEquals(LunarDate(2026, 1, 1), lunar(2026, 2, 17))
        assertEquals(LunarDate(2025, 1, 1), lunar(2025, 1, 29))
        assertEquals(LunarDate(2024, 1, 1), lunar(2024, 2, 10))
        // Năm 1985: Tết Việt Nam 21/1 (Trung Quốc 20/2) — khác biệt do múi giờ UTC+7.
        assertEquals(LunarDate(1985, 1, 1), lunar(1985, 1, 21))
    }

    @Test
    fun leapMonths() {
        assertEquals(2, LunarCalendar.leapMonthOf(2023))
        assertEquals(6, LunarCalendar.leapMonthOf(2025))
        assertNull(LunarCalendar.leapMonthOf(2026))
        // Mùng 1 tháng 2 nhuận năm Quý Mão 2023 = 22/3/2023.
        assertEquals(LunarDate(2023, 2, 1, isLeap = true), lunar(2023, 3, 22))
        assertEquals(SolarDate(2023, 3, 22), LunarCalendar.lunarToSolar(LunarDate(2023, 2, 1, isLeap = true)))
        // Mùng 1 tháng 6 nhuận năm Ất Tỵ 2025 = 25/7/2025.
        assertEquals(SolarDate(2025, 7, 25), LunarCalendar.lunarToSolar(LunarDate(2025, 6, 1, isLeap = true)))
    }

    @Test
    fun invalidLunarDatesReturnNull() {
        // 2026 không có tháng nhuận.
        assertNull(LunarCalendar.lunarToSolar(LunarDate(2026, 3, 1, isLeap = true)))
        // Tháng thiếu không có ngày 30.
        val short = (1..12).first { LunarCalendar.lunarMonthLength(2026, it, false) == 29 }
        assertNull(LunarCalendar.lunarToSolar(LunarDate(2026, short, 30)))
    }

    @Test
    fun roundTripEveryDay1900To2100() {
        val start = LunarCalendar.jdFromDate(1, 1, 1900)
        val end = LunarCalendar.jdFromDate(31, 12, 2100)
        for (jd in start..end) {
            val solar = LunarCalendar.jdToDate(jd)
            assertEquals(jd, LunarCalendar.jdFromDate(solar))
            val l = LunarCalendar.jdToLunar(jd)
            assertEquals(solar, LunarCalendar.lunarToSolar(l), "round trip $solar -> $l")
        }
    }

    @Test
    fun canChi() {
        assertEquals("Đinh Mùi", CanChiCalculator.year(2027).label)
        assertEquals("Bính Ngọ", CanChiCalculator.year(2026).label)
        assertEquals("Nhâm Dần", CanChiCalculator.month(2027, 1).label)
        assertEquals("Mậu Ngọ", CanChiCalculator.day(SolarDate(2000, 1, 1)).label)
        val jd = LunarCalendar.jdFromDate(1, 1, 2000) // ngày Mậu → giờ Tý là Nhâm Tý
        assertEquals("Nhâm Tý", CanChiCalculator.hour(jd, 0).label)
        assertEquals("Giáp Dần", CanChiCalculator.hour(jd, 4).label)
    }
}
