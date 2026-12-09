package com.rvn.licham.core.score

import com.rvn.licham.core.calendar.Chi
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class PersonalFactsTest {
    @Test fun cungPhiTheoBangQuenDung() {
        assertEquals("Khảm", PersonalFacts.cungPhi(1990, male = true).name)
        assertEquals("Đông Nam", PersonalFacts.cungPhi(1990, male = true).goodDirection)
        assertEquals("Đoài", PersonalFacts.cungPhi(1992, male = false).name)
        assertEquals("Khôn", PersonalFacts.cungPhi(1980, male = true).name)
        assertEquals("Tốn", PersonalFacts.cungPhi(1980, male = false).name)
        assertEquals("Ly", PersonalFacts.cungPhi(2000, male = true).name)
        assertEquals("Càn", PersonalFacts.cungPhi(2000, male = false).name)
        // Số 5: nam Khôn, nữ Cấn (nam 1986: 1+9+8+6=24 → 6 → 11−6=5).
        assertEquals("Khôn", PersonalFacts.cungPhi(1986, male = true).name)
        assertEquals("Cấn", PersonalFacts.cungPhi(1990, male = false).name) // nữ 1990: 4 + 1 = 5 → Cấn
    }

    @Test fun tuoiHopNgoVaThan() {
        val (hop, ky) = PersonalFacts.tuoiHop(Chi.NGO)
        assertEquals(setOf(Chi.DAN, Chi.TUAT, Chi.MUI), hop.toSet())
        assertEquals(setOf(Chi.TY, Chi.MAO, Chi.DAU), ky.toSet())
        // Thân – Tỵ vừa lục hợp vừa thuộc nhóm xung → bỏ khỏi cả hai.
        val (hop2, ky2) = PersonalFacts.tuoiHop(Chi.THAN)
        assertEquals(setOf(Chi.TY, Chi.THIN), hop2.toSet())
        assertEquals(setOf(Chi.DAN, Chi.HOI), ky2.toSet())
    }

    @Test fun lucHopCungNhomXung_ghiTuyNha_khongDoiKetQuaTuoiHop() {
        // Hợi: hợp Mão, Mùi; Dần lục hợp nhưng cùng nhóm xung nên đứng riêng, không vào hợp cũng không vào kỵ.
        val (hop, ky) = PersonalFacts.tuoiHop(Chi.HOI)
        assertEquals(listOf(Chi.MAO, Chi.MUI), hop)
        assertEquals(setOf(Chi.TI, Chi.THAN), ky.toSet())
        assertEquals(Chi.DAN, PersonalFacts.lucHopTuyNha(Chi.HOI))
        assertEquals(Chi.HOI, PersonalFacts.lucHopTuyNha(Chi.DAN))
        assertEquals(Chi.TI, PersonalFacts.lucHopTuyNha(Chi.THAN))
        assertEquals(Chi.THAN, PersonalFacts.lucHopTuyNha(Chi.TI))
        // Chi khác: lục hợp đã nằm trong danh sách hợp, không có ghi chú.
        for (c in Chi.entries.filter { it !in setOf(Chi.DAN, Chi.HOI, Chi.TI, Chi.THAN) }) {
            assertEquals(null, PersonalFacts.lucHopTuyNha(c), c.label)
        }
    }

    @Test fun napAmCoNghiaNganDu30() {
        val names = com.rvn.licham.core.data.Tables.napAm.values.map { it.name }.toSet()
        assertEquals(30, names.size)
        for (n in names) assertTrue(PersonalFacts.napAmNghia(n)?.isNotBlank() == true, "thiếu nghĩa: $n")
        assertEquals("lửa đỉnh núi", PersonalFacts.napAmNghia("Sơn Đầu Hỏa"))
    }

    @Test fun haiTuoi() {
        assertTrue(PersonalFacts.pairCompat(1990, 1994).good == true, "Ngọ – Tuất tam hợp")
        assertTrue(PersonalFacts.pairCompat(1990, 1984).good != true, "Ngọ – Tý lục xung")
    }
}
