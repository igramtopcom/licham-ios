package com.rvn.licham.core.score

import com.rvn.licham.core.calendar.SolarDate
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** Giá trị lấy từ đáp án vàng (app 2.1.6) — chạy được cả khi máy chưa có golden/out. */
class DayScorerTest {
    // Giá trị của app 2.1.6: chạy engine ở chế độ cũ (công thức đã sửa có EngineFixTest).
    @kotlin.test.BeforeTest fun legacyOn() { EngineMode.legacy2x = true }
    @kotlin.test.AfterTest fun legacyOff() { EngineMode.legacy2x = false }

    private val eps = 1e-9

    @Test
    fun generalScore() {
        val s = DayScorer.score(SolarDate(2000, 1, 1), Purpose.TOT_XAU_CHUNG)
        assertEquals(39.5, s.percentage, eps)
        assertEquals(-0.42, s.score, eps)
        assertEquals(0.2, s.vanKhi, eps)
        assertEquals(-1.0857142857142859, s.catHung, eps)
        assertEquals(1.0, s.star28, eps)
        assertEquals(-2.0, s.truc, eps)
        assertEquals(DayRating.XAU, s.rating)
        assertEquals(listOf(IssueLevel.WARN), s.issues.map { it.level })
        assertTrue(s.issues.single().reason.startsWith("Kim Thần Thất Sát: "))
    }

    @Test
    fun personalizedWithThaiTue() {
        // Sinh 1990 (Canh Ngọ), ngày 1/1/2025 là ngày Ngọ → trùng Thái Tuế, Động thổ bị loại.
        val s = DayScorer.score(SolarDate(2025, 1, 1), Purpose.DONG_THO, birthDate = SolarDate(1990, 7, 1))
        assertEquals(39.40340909090909, s.percentage, eps)
        assertEquals(0.02499999999999991, s.vanKhi, eps)
        assertEquals(-0.12121212121212133, s.catHung, eps)
        assertEquals(listOf(ScoreIssue.Source.TABOO, ScoreIssue.Source.THAI_TUE), s.issues.map { it.source })
        assertTrue(s.issues[1].reason.endsWith("(Ngọ)"))
        assertTrue(s.isExcluded)
    }

    @Test
    fun lucXungIssueForWedding() {
        // Ngày Tý gặp tuổi Ngọ (1990) → Lục xung, cưới hỏi bị loại.
        val day = generateSequence(SolarDate(2025, 1, 1)) { d ->
            com.rvn.licham.core.calendar.LunarCalendar.jdToDate(com.rvn.licham.core.calendar.LunarCalendar.jdFromDate(d) + 1)
        }.first { com.rvn.licham.core.calendar.CanChiCalculator.day(it).chi == com.rvn.licham.core.calendar.Chi.TY }
        val s = DayScorer.score(day, Purpose.CUOI_HOI, birthDate = SolarDate(1990, 7, 1))
        val lucXung = s.issues.single { it.source == ScoreIssue.Source.VAN_KHI }
        assertEquals(IssueLevel.EXCLUDE, lucXung.level)
        assertEquals("Lục xung với tuổi (Tý-Ngọ).", lucXung.reason)
    }

    @Test
    fun tetWeddingForBirthBeforeTet() {
        // Sinh 14/2/1985 (sau Tết Ất Sửu 21/1/1985): cưới mùng 1 Tết Bính Ngọ.
        val s = DayScorer.score(SolarDate(2026, 2, 17), Purpose.CUOI_HOI, birthDate = SolarDate(1985, 2, 14))
        assertEquals(49.012499999999996, s.percentage, eps)
        assertEquals(DayRating.TRUNG_BINH, s.rating)
        assertEquals(listOf(IssueLevel.WARN), s.issues.map { it.level })
    }
}
