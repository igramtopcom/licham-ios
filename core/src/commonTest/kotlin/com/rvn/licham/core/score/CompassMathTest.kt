package com.rvn.licham.core.score

import com.rvn.licham.core.score.BatTrach.Star
import com.rvn.licham.core.score.CompassMath.FieldQuality
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertTrue

class CompassMathTest {
    @Test fun ranhGioi() {
        assertTrue(CompassMath.nearBoundary(156f))   // Đông Nam / Nam ở 157.5
        assertTrue(CompassMath.nearBoundary(20f))
        assertTrue(CompassMath.nearBoundary(-20f))   // 340 gần 337.5
        assertFalse(CompassMath.nearBoundary(132f))
        assertEquals(4, CompassMath.neighbourAcross(156f))
        assertEquals(2, CompassMath.neighbourAcross(115f)) // Đông Nam, ranh với Đông ở 112.5
        assertEquals(1, CompassMath.neighbourAcross(5f))   // Bắc lệch về phía Đông Bắc
        assertEquals(7, CompassMath.neighbourAcross(355f)) // Bắc lệch về phía Tây Bắc
    }

    @Test fun treKhiQuaRanh() {
        // Đang Đông Nam (3), quay qua 157.5 một chút: vẫn giữ Đông Nam.
        assertEquals(3, CompassMath.stickyDirection(158.5f, 3))
        assertEquals(4, CompassMath.stickyDirection(160f, 3))
        // Đang Nam (4), quay ngược về 157.5: qua ranh chưa đủ 2° thì vẫn Nam.
        assertEquals(4, CompassMath.stickyDirection(156.8f, 4))
        assertEquals(4, CompassMath.stickyDirection(156f, 4))
        assertEquals(3, CompassMath.stickyDirection(155f, 4))
        assertEquals(0, CompassMath.stickyDirection(359f, null))
        // Qua 0/360 không lỗi.
        assertEquals(0, CompassMath.stickyDirection(23f, 0))
        assertEquals(1, CompassMath.stickyDirection(25f, 0))
    }

    @Test fun latChuCoTre() {
        assertFalse(CompassMath.keepUpright(95f, flipped = false))
        assertTrue(CompassMath.keepUpright(101f, flipped = false))
        assertTrue(CompassMath.keepUpright(85f, flipped = true))
        assertFalse(CompassMath.keepUpright(79f, flipped = true))
    }

    @Test fun khoaHuongQua0Do() {
        val l = assertNotNull(CompassMath.lockFrom(listOf(358f, 359f, 1f, 2f)))
        assertTrue(CompassMath.diff(l.heading, 0f) < 0.5f)
        assertTrue(l.spread < 2.5f)
        val shaky = assertNotNull(CompassMath.lockFrom(listOf(120f, 132f, 140f)))
        assertTrue(shaky.spread > 4f)
    }

    @Test fun tuTruong() {
        assertEquals(FieldQuality.GOOD, CompassMath.fieldQuality(30f, 10f, -30f))   // ~43 µT
        assertEquals(FieldQuality.POOR, CompassMath.fieldQuality(80f, 10f, 10f))
        assertEquals(FieldQuality.MEDIUM, CompassMath.fieldQuality(30f, 10f, -30f, jump = 6f))
    }

    /** Bảng Bát Trạch phải khớp quy tắc lật hào từ quẻ của chính cung (đối chiếu độc lập với bảng gõ tay). */
    @Test fun batTrachKhopQuyTacLatHao() {
        // (lật hào dưới, giữa, trên) → sao
        val rule = mapOf(
            listOf(false, false, true) to Star.SINH_KHI, listOf(false, true, true) to Star.NGU_QUY, listOf(true, true, true) to Star.DIEN_NIEN,
            listOf(true, false, true) to Star.LUC_SAT, listOf(true, false, false) to Star.HOA_HAI, listOf(true, true, false) to Star.THIEN_Y,
            listOf(false, true, false) to Star.TUYET_MENH, listOf(false, false, false) to Star.PHUC_VI,
        )
        BatTrach.TRIGRAMS.forEach { cung ->
            val me = BatTrach.LINES.getValue(cung)
            BatTrach.TRIGRAMS.forEachIndexed { dir, other ->
                val o = BatTrach.LINES.getValue(other)
                val flips = me.indices.map { me[it] != o[it] }
                assertEquals(rule.getValue(flips), BatTrach.star(cung, dir), "$cung → ${BatTrach.DIRECTIONS[dir]}")
            }
        }
    }
}
