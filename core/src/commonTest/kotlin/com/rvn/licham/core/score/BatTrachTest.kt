package com.rvn.licham.core.score

import com.rvn.licham.core.score.BatTrach.Star
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class BatTrachTest {
    private val cungs = BatTrach.TRIGRAMS

    @Test fun moiCungLaMotHoanVi8Huong() {
        cungs.forEach { c -> assertEquals((0..7).toSet(), BatTrach.directionsOf(c).map { it.first }.toSet(), c) }
    }

    @Test fun phucViLaChinhHuongCuaCung() {
        cungs.forEachIndexed { i, c -> assertEquals(Star.PHUC_VI, BatTrach.star(c, i), c) }
    }

    @Test fun capDoiXung() {
        // Tuyệt Mệnh và Sinh Khí luôn đi theo cặp: A thấy B là sao X thì B thấy A cũng là X.
        cungs.forEachIndexed { a, ca ->
            cungs.forEachIndexed { b, cb -> assertEquals(BatTrach.star(ca, b), BatTrach.star(cb, a), "$ca–$cb") }
        }
    }

    @Test fun dongTayTuMenh() {
        val dong = setOf(0, 2, 3, 4) // Bắc, Đông, Đông Nam, Nam
        listOf("Khảm", "Chấn", "Tốn", "Ly").forEach { c ->
            assertEquals(dong, BatTrach.directionsOf(c).filter { it.second.good }.map { it.first }.toSet(), c)
        }
        listOf("Khôn", "Càn", "Đoài", "Cấn").forEach { c ->
            assertEquals((0..7).toSet() - dong, BatTrach.directionsOf(c).filter { it.second.good }.map { it.first }.toSet(), c)
        }
    }

    @Test fun khopHuongSinhKhiCuaPersonalFacts() {
        listOf(1990 to true, 1992 to false, 1980 to true, 1980 to false, 2000 to true, 2000 to false, 1986 to true, 1960 to true).forEach { (y, m) ->
            val cp = PersonalFacts.cungPhi(y, m)
            val sk = BatTrach.directionsOf(cp.name).first { it.second == Star.SINH_KHI }.first
            assertEquals(cp.goodDirection, BatTrach.DIRECTIONS[sk], "$y $m")
        }
    }

    @Test fun khamVaDoaiNhuMockup() {
        assertEquals(Star.SINH_KHI, BatTrach.star("Khảm", 3))
        assertEquals(Star.TUYET_MENH, BatTrach.star("Khảm", 5))
        assertEquals(Star.LUC_SAT, BatTrach.star("Đoài", 3))
        assertEquals(Star.SINH_KHI, BatTrach.star("Đoài", 7))
    }

    @Test fun ranhGioiHuongVaSon() {
        assertEquals(0, BatTrach.directionIndex(359f))
        assertEquals(0, BatTrach.directionIndex(22.4f))
        assertEquals(1, BatTrach.directionIndex(22.5f))
        assertEquals(3, BatTrach.directionIndex(132f))
        assertEquals(7, BatTrach.directionIndex(-30f))
        assertEquals("Tý", BatTrach.MOUNTAINS[BatTrach.mountainIndex(352.6f)])
        assertEquals("Nhâm", BatTrach.MOUNTAINS[BatTrach.mountainIndex(352.4f)])
        assertEquals("Tốn", BatTrach.MOUNTAINS[BatTrach.mountainIndex(132f)])
        assertEquals("Thìn", BatTrach.MOUNTAINS[BatTrach.mountainIndex(127f)])
        // Sơn chính giữa mỗi hướng là quẻ của hướng đó ở 4 góc (Cấn, Tốn, Khôn, Càn).
        listOf(1, 3, 5, 7).forEach { assertEquals(BatTrach.TRIGRAMS[it], BatTrach.MOUNTAINS[it * 3]) }
    }

    @Test fun tenHuongXuatHanh() {
        assertEquals(4, BatTrach.directionOfName("Chính Nam"))
        assertEquals(3, BatTrach.directionOfName("Đông Nam"))
        assertEquals(0, BatTrach.directionOfName("Chính Bắc"))
        assertTrue(BatTrach.directionOfName("Lên trời") == null)
    }
}
