package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.LunarCalendar
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class WidgetUiTest {
    private val jd = LunarCalendar.jdFromDate(7, 12, 2026)

    @Test fun weekRollsFromYesterday() {
        val w = WidgetUi.week(jd, null)
        assertEquals(7, w.size)
        assertEquals(jd - 1, w[0].jd)
        assertTrue(w[1].today)
        assertEquals("T2", w[1].dow)
    }

    @Test fun monthHasWholeWeeks() {
        val m = WidgetUi.month(jd, 0, null)
        assertEquals("Tháng 12, 2026", m.title)
        assertTrue(m.weeks in 4..6)
        assertEquals("T2", m.cells.first().dow)
        assertEquals(1, m.cells.count { it.today })
        assertEquals(31, m.cells.count { !it.outside })
        assertEquals("Tháng 1, 2027", WidgetUi.month(jd, 1, null).title)
        assertEquals("Tháng 11, 2026", WidgetUi.month(jd, -1, null).title)
    }

    @Test fun hourLineFollowsClock() {
        val t = WidgetUi.today(jd, 3)
        assertTrue(t.goodHours.startsWith("Giờ tốt: "))
        assertTrue(t.lunarYear.startsWith("Năm "))
        assertTrue(t.hourLine.startsWith("Đang giờ tốt, tới") || t.hourLine.startsWith("Giờ tốt kế") || t.hourLine == "Hết giờ tốt hôm nay")
    }

    @Test fun chipShortNames() {
        assertEquals("Ông Táo", WidgetUi.chipShort("Ông Công Ông Táo"))
        assertEquals("Mùng 1", WidgetUi.chipShort("Mùng 1 tháng Mười Một"))
        assertEquals("Nguyên Tiêu", WidgetUi.chipShort("Rằm tháng Giêng · Tết Nguyên Tiêu"))
        assertEquals("Giỗ Tổ", WidgetUi.chipShort("Giỗ Tổ Hùng Vương"))
    }

    @Test fun monthLabelWraps() {
        assertEquals("Tháng Mười", WidgetUi.lunarMonthLabel("Mười", 10, false))
        assertEquals("Tháng\nMười Một", WidgetUi.lunarMonthLabel("Mười Một", 11, false))
        assertEquals("Tháng\n11 nhuận", WidgetUi.lunarMonthLabel("Mười Một nhuận", 11, true))
    }
}
