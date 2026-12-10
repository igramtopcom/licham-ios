package com.rvn.licham.core.home

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class DayDetailPersonalTest {
    private val start = 2461384 // 9/12/2026

    @Test
    fun everyDayAndAgeHasReasonAndThreeLines() {
        for (jd in start until start + 60) for (y in listOf(1950, 1966, 1984, 1990, 2001, 2012)) {
            val p = DayDetailPersonals.of(jd, start, y)
            assertEquals(3, p.lines.size)
            assertTrue(p.reason.isNotBlank(), "jd $jd tuổi $y")
            assertTrue(p.score in 0..100)
            assertTrue(p.lines[0].title.startsWith("Thiên can") && p.lines[2].title.startsWith("Nạp âm"))
        }
    }

    @Test
    fun lucXungCapsAtCanNhac() {
        for (jd in start until start + 60) {
            val p = DayDetailPersonals.of(jd, start, 1990)
            if (p.travelClash) assertTrue(p.grade.ordinal <= Grade.KHONG_TOT.ordinal, "jd $jd ${p.grade}")
        }
    }
}
