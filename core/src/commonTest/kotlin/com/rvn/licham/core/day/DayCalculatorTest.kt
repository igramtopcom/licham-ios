package com.rvn.licham.core.day

import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.SolarDate
import com.rvn.licham.core.calendar.SolarTerm
import kotlin.test.Test
import kotlin.test.assertEquals

/** Giá trị lấy từ đáp án vàng (app 2.1.6) — chạy được cả khi máy chưa có golden/out. */
class DayCalculatorTest {

    @Test
    fun newYearsDay2026() {
        val d = DayCalculator.of(SolarDate(2026, 1, 1))
        assertEquals("Ất Hợi", d.canChiDay.label)
        assertEquals(SolarTerm.DONG_CHI, d.solarTerm)
        assertEquals(Truc.BE, d.truc)
        assertEquals("Tỉnh", d.star28.name)
        assertEquals(DayType.HAC_DAO, d.dayType)
        assertEquals("Chu Tước", d.deity)
        assertEquals("Thiên Tặc", d.xuatHanh)
        assertEquals("Sơn Đầu Hỏa", d.napAm.name)
        assertEquals(listOf(Chi.SUU, Chi.THIN, Chi.NGO, Chi.MUI, Chi.TUAT, Chi.HOI), d.gioHoangDao)
        assertEquals(listOf("Phúc Hậu"), d.catTinh.map { it.name })
        assertEquals(listOf("Chu Tước Hắc Đạo", "Tội Chỉ"), d.hungSat.map { it.name })
        assertEquals(listOf(TabooDay.TAM_NUONG), d.taboos)
    }

    @Test
    fun hoangDaoDayWithManyStars() {
        val d = DayCalculator.of(SolarDate(2026, 1, 3))
        assertEquals(Truc.TRU, d.truc)
        assertEquals(DayType.HOANG_DAO, d.dayType)
        assertEquals("Kim Đường", d.deity)
        assertEquals(
            listOf("Nguyệt Đức Hợp", "Kim Đường Hoàng Đạo", "Lục Hợp", "Phổ Hộ (Hội Hộ)", "Âm Đức", "Địa Tài"),
            d.catTinh.map { it.name },
        )
        assertEquals(emptyList(), d.taboos)
    }
}
