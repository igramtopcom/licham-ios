package com.rvn.licham.core.pick

import com.rvn.licham.core.score.Purpose
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class PickMonthModeTest {
    private val today = 2461384

    @Test
    fun monthModeShowsOnlyThatMonth() {
        val p = Picks.plan(Purpose.KHAI_TRUONG, listOf(Person("", 1990)), today)
        val cells = PickPages.monthCells(p, avoid7 = false, weekendOnly = false)
        assertEquals(p.months.size, cells.size)
        val k = 3
        val m = p.months[k]
        val page = PickPages.page(p, listOf(Person("", 1990)), today, "m:$k", avoid7 = false, weekendOnly = false, full0 = true)
        assertEquals("m:$k", page.span)
        val jds = page.groups.flatMap { g -> (g.rows + g.extra).map { it.jd } }
        assertTrue(jds.all { it in m.firstJd..m.lastJd }, "ngày ngoài tháng")
        assertEquals("Tháng ${m.month}/${m.year}", PickPages.monthLabel(p, "m:$k"))
        assertEquals(cells[k].count, p.inMonth(m).count { it.good && Picks.visible(it, false) })
    }
}
