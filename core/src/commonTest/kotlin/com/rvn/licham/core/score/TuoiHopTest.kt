package com.rvn.licham.core.score

import com.rvn.licham.core.calendar.Can
import com.rvn.licham.core.score.TuoiHop.Level
import com.rvn.licham.core.score.TuoiHop.Person
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class TuoiHopTest {
    @Test fun thienCanDuNamCapHopVaBonCapXung() {
        val hop = listOf(Can.GIAP to Can.KY, Can.AT to Can.CANH, Can.BINH to Can.TAN, Can.DINH to Can.NHAM, Can.MAU to Can.QUY)
        hop.forEach { (a, b) ->
            assertEquals(Level.HOP, TuoiHop.canCriterion(a, b).level, "$a-$b")
            assertEquals(Level.HOP, TuoiHop.canCriterion(b, a).level, "$b-$a")
        }
        listOf(Can.GIAP to Can.CANH, Can.AT to Can.TAN, Can.BINH to Can.NHAM, Can.DINH to Can.QUY).forEach { (a, b) ->
            assertEquals(Level.KHAC, TuoiHop.canCriterion(a, b).level)
            assertEquals(Level.KHAC, TuoiHop.canCriterion(b, a).level)
        }
        assertEquals(Level.BINH, TuoiHop.canCriterion(Can.CANH, Can.QUY).level)
    }

    /** F-XT-a: sáu cặp can khắc ngoài 4 cặp xung là chỗ các phái khác nhau (Bính khắc Canh); app vẫn xếp bình hòa. */
    @Test fun canKhacNgoaiBonCapXung() {
        val six = listOf(Can.GIAP to Can.MAU, Can.AT to Can.KY, Can.BINH to Can.CANH, Can.DINH to Can.TAN, Can.MAU to Can.NHAM, Can.KY to Can.QUY)
        six.forEach { (a, b) ->
            assertEquals(a to b, TuoiHop.canKhac(a, b), "$a-$b")
            assertEquals(a to b, TuoiHop.canKhac(b, a), "$b-$a")
            assertEquals(Level.BINH, TuoiHop.canCriterion(a, b).level)
        }
        // Cặp hợp, cặp xung, cùng can, cặp sinh: không phải chỗ khác phái.
        assertEquals(null, TuoiHop.canKhac(Can.AT, Can.CANH))
        assertEquals(null, TuoiHop.canKhac(Can.GIAP, Can.CANH))
        assertEquals(null, TuoiHop.canKhac(Can.CANH, Can.CANH))
        assertEquals(null, TuoiHop.canKhac(Can.CANH, Can.QUY))
        val n = Can.entries.sumOf { a -> Can.entries.count { b -> TuoiHop.canKhac(a, b) != null } }
        assertEquals(12, n)
    }

    @Test fun haiChieuNhuNhau() {
        // Đổi chỗ hai người: cùng mức, cùng từng tiêu chí.
        for (a in 1960..2000 step 3) for (b in 1962..2002 step 5) {
            val x = TuoiHop.pair(Person(a, true), Person(b, false))
            val y = TuoiHop.pair(Person(b, false), Person(a, true))
            assertEquals(x.grade, y.grade, "$a/$b")
            assertEquals(x.criteria.map { it.level }, y.criteria.map { it.level }, "$a/$b")
        }
    }

    @Test fun vợChồngCanhNgoQuyDau() {
        // Nam Canh Ngọ 1990 (Lộ Bàng Thổ, cung Khảm – Thủy), nữ Quý Dậu 1993 (Kiếm Phong Kim, cung Cấn – Thổ).
        val r = TuoiHop.pair(Person(1990, true), Person(1993, false))
        assertEquals(listOf(Level.HOP, Level.BINH, Level.BINH, Level.KHAC, Level.KHAC), r.criteria.map { it.level })
        assertEquals("Thổ sinh Kim", r.criteria[0].relation)
        assertEquals("Ngũ Quỷ", r.criteria[3].relation.substringBefore(" ("))
        assertEquals(TuoiHop.Grade.IT_HOP, r.grade)
    }

    @Test fun vợChồngBằngTuổi1990() {
        // Cùng mệnh Thổ: lưỡng Thổ thành sơn (hợp); Ngọ – Ngọ tự hình; nam Khảm, nữ Cấn: Ngũ Quỷ; Thủy – Thổ khắc.
        val r = TuoiHop.pair(Person(1990, true), Person(1990, false))
        assertEquals(listOf(Level.HOP, Level.BINH, Level.KHAC, Level.KHAC, Level.KHAC), r.criteria.map { it.level })
        assertEquals("Cùng hành Thổ (lưỡng Thổ thành sơn)", r.criteria[0].relation)
        assertEquals(TuoiHop.Grade.IT_HOP, r.grade)
        // Cùng hành Kim / Hỏa: chưa hợp.
        assertEquals(Level.KHAC, TuoiHop.elementCriterion("Mệnh", "", "Kim", "Kim").level)
        assertEquals(Level.KHAC, TuoiHop.elementCriterion("Mệnh", "", "Hỏa", "Hỏa").level)
        assertEquals(Level.HOP, TuoiHop.elementCriterion("Mệnh", "", "Thủy", "Thủy").level)
    }

    @Test fun xongDatGiaChuCanhNgoNamDinhMui() {
        val list = TuoiHop.xongCandidates(1990, 2027)
        assertEquals(53, list.size) // tuổi mụ 18–70
        // Tuổi Tý (xung Ngọ của gia chủ) và tuổi Sửu (xung Mùi của năm) luôn nên tránh.
        list.filter { it.canChi.chi.label == "Tý" || it.canChi.chi.label == "Sửu" }.forEach {
            assertEquals(TuoiHop.XongGrade.NEN_TRANH, it.grade, "${it.year}")
        }
        // Rất hợp phải hợp chi với gia chủ.
        list.filter { it.grade == TuoiHop.XongGrade.RAT_HOP }.forEach { assertEquals(Level.HOP, it.withHost[2].level) }
        // Gia chủ Thổ sinh người xông Kim (1992): chỉ bình hòa, lời ghi đúng chiều.
        val k = TuoiHop.xong(1992, 1990, 2027).withHost[0]
        assertEquals(Level.BINH, k.level)
        assertEquals("Mệnh gia chủ (Thổ) sinh mệnh người xông (Kim)", k.relation)
        // Người xông Hỏa (1986, Lư Trung Hỏa) sinh gia chủ Thổ: hợp.
        assertEquals(Level.HOP, TuoiHop.xong(1986, 1990, 2027).withHost[0].level)
        assertTrue(list.first().grade.ordinal <= TuoiHop.XongGrade.HOP.ordinal)
    }

    @Test fun xongDatHopGiaChuLaChinh() {
        // F-TET-a: gia chủ Canh Ngọ 1990, Tết Đinh Mùi. Kỷ Mùi 1979 (lục hợp, Hỏa sinh Thổ gia chủ) đứng trên Nhâm Thân 1992
        // (chỉ bình hòa với gia chủ, hợp năm), dù Kỷ Mùi là người năm tuổi (tùy sách, lùi một bậc).
        val list = TuoiHop.xongCandidates(1990, 2027)
        val i1979 = list.indexOfFirst { it.year == 1979 }; val i1992 = list.indexOfFirst { it.year == 1992 }
        assertTrue(i1979 < i1992, "Kỷ Mùi $i1979, Nhâm Thân $i1992")
        val kyMui = list[i1979]; val nhamThan = list[i1992]
        assertEquals(TuoiHop.XongGrade.HOP, kyMui.grade)
        assertTrue(nhamThan.grade.ordinal > TuoiHop.XongGrade.HOP.ordinal, "Nhâm Thân chỉ 3/6 với gia chủ thì không xếp Hợp")
        assertEquals("Lục hợp tuổi Ngọ của gia chủ", TuoiHop.xongReasons(kyMui).first())
        assertTrue(kyMui.tuySach.single().contains("năm tuổi"))
        // Mậu Dần 1998: thẻ ghi tam hợp với gia chủ; Ất Hợi 1995: can hợp, lời dễ hiểu.
        assertTrue(TuoiHop.xongReasons(TuoiHop.xong(1998, 1990, 2027)).first().startsWith("Tam hợp"))
        assertEquals("Can Ất hợp can Canh của gia chủ", TuoiHop.xongReasons(TuoiHop.xong(1995, 1990, 2027)).first())
        // Bính Dần 1986: can Bính khắc can Canh của gia chủ là chỗ tùy sách, xếp sau Mậu Dần cùng tam hợp.
        val binhDan = TuoiHop.xong(1986, 1990, 2027)
        assertTrue(binhDan.tuySach.single().startsWith("Can Bính khắc can Canh của gia chủ"))
        assertTrue(binhDan.score < TuoiHop.xong(1998, 1990, 2027).score)
        // Người có hợp với gia chủ không ghi câu chung "không xung".
        list.filter { r -> r.withHost.any { it.level == Level.HOP } }.forEach { assertTrue(TuoiHop.xongReasons(it).first().endsWith("gia chủ"), "${it.year}") }
    }

    @Test fun xongDatTuySachXepSauTrongCungMuc() {
        // F-TET-b: gia chủ Canh Ngọ 1990, Tết Đinh Mùi, nhóm 36–55 tuổi. Đinh Tỵ 1977 (Hợp, không vướng gì) đứng trước
        // Bính Dần 1986 (can Bính khắc Canh), Tân Mùi 1991 và Kỷ Mùi 1979 (năm tuổi), dù ba tuổi này điểm cao hơn.
        val band = TuoiHop.xongCandidates(1990, 2027).filter { it.ageMu in 36..55 && it.grade != TuoiHop.XongGrade.NEN_TRANH }
        val dinhTy = band.indexOfFirst { it.year == 1977 }
        assertEquals(TuoiHop.XongGrade.HOP, band[dinhTy].grade)
        assertEquals(null, TuoiHop.xongTuySachTag(band[dinhTy]))
        listOf(1986, 1991, 1979).forEach { y ->
            val i = band.indexOfFirst { it.year == y }
            assertEquals(TuoiHop.XongGrade.HOP, band[i].grade, "$y")
            assertTrue(dinhTy < i, "Đinh Tỵ $dinhTy, $y ở $i")
        }
        assertEquals(1977, band.first().year)
        // Dòng nhỏ trên thẻ.
        assertEquals("Can Bính khắc Canh, tùy sách", TuoiHop.xongTuySachTag(TuoiHop.xong(1986, 1990, 2027)))
        assertEquals("Năm tuổi, tùy sách", TuoiHop.xongTuySachTag(TuoiHop.xong(1991, 1990, 2027)))
        // Mọi gia chủ, mọi năm: trong cùng mức, không tuổi vướng tùy sách nào đứng trước tuổi không vướng (lời dặn khớp thứ tự).
        for (host in listOf(1960, 1975, 1986, 1990, 1999)) for (year in 2027..2032) {
            TuoiHop.xongCandidates(host, year).groupBy { it.grade }.values.forEach { g ->
                val firstTuy = g.indexOfFirst { it.tuySach.isNotEmpty() }
                if (firstTuy >= 0) assertTrue(g.drop(firstTuy).all { it.tuySach.isNotEmpty() }, "$host/$year")
                g.forEach { assertEquals(it.tuySach.isEmpty(), TuoiHop.xongTuySachTag(it) == null, "$host/$year/${it.year}") }
            }
        }
    }
}
