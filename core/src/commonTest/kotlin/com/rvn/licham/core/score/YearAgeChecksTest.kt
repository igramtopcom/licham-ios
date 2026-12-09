package com.rvn.licham.core.score

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

/** Đối chiếu với kết quả app 2.x (màn Xem ngày kết hôn) và công thức feng_shui_extension.dart. */
class YearAgeChecksTest {
    @Test fun kimLauTheoTuoiMu() {
        assertEquals(37, YearAgeChecks.lunarAge(1990, 2026))
        assertEquals(YearAgeChecks.KimLau.THAN, YearAgeChecks.kimLau(37)) // Canh Ngọ, năm Bính Ngọ
        assertEquals(YearAgeChecks.KimLau.THAN, YearAgeChecks.kimLau(28)) // Kỷ Mão 1999 — app 2.x: "Phạm Kim Lâu"
        assertEquals(YearAgeChecks.KimLau.LUC_SUC, YearAgeChecks.kimLau(35)) // Nhâm Thân 1992
        assertEquals(YearAgeChecks.KimLau.THE, YearAgeChecks.kimLau(30))
        assertEquals(YearAgeChecks.KimLau.TU, YearAgeChecks.kimLau(33))
        assertNull(YearAgeChecks.kimLau(36)) // Nhâm Thân sang năm Đinh Mùi
    }

    @Test fun hoangOc() {
        assertEquals("Tứ Tấn Tài", YearAgeChecks.hoangOc(37)!!.name)
        assertEquals("Tứ Tấn Tài", YearAgeChecks.hoangOc(28)!!.name) // app 2.x: "Không phạm Hoang Ốc"
        assertEquals("Nhì Nghi", YearAgeChecks.hoangOc(35)!!.name)
        assertEquals("Ngũ Thọ Tử", YearAgeChecks.hoangOc(38)!!.name)
        assertEquals("Nhất Cát", YearAgeChecks.hoangOc(10)!!.name)
    }

    @Test fun tamTai() {
        assertEquals(2, YearAgeChecks.tamTai(1999, 2026)) // Mão gặp năm Ngọ — app 2.x: "Phạm Tam Tai"
        assertNull(YearAgeChecks.tamTai(1990, 2026)) // Ngọ: Tam Tai năm Thân, Dậu, Tuất
        assertNull(YearAgeChecks.tamTai(1992, 2026))
        assertEquals(1, YearAgeChecks.tamTai(1990, 2028)) // Mậu Thân
    }
}
