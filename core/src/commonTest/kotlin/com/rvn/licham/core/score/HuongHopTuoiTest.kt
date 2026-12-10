package com.rvn.licham.core.score

import com.rvn.licham.core.score.BatTrach.Star
import com.rvn.licham.core.score.HuongHopTuoi.KitchenSeat
import com.rvn.licham.core.score.HuongHopTuoi.Room
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class HuongHopTuoiTest {
    private val B = BatTrach.DIRECTIONS

    @Test fun huongTotNhatTheoViecNhuMockup() {
        // Bạn nam 1990 → Khảm
        assertEquals("Đông Nam", B[HuongHopTuoi.best("Khảm", Room.NHA).first])
        assertEquals("Đông", B[HuongHopTuoi.best("Khảm", Room.GIUONG).first])
        assertEquals("Bắc", B[HuongHopTuoi.best("Khảm", Room.BAN_THO).first])
        assertEquals("Nam", B[HuongHopTuoi.best("Khảm", Room.BEP).first])
        assertEquals("Đông Nam", B[HuongHopTuoi.best("Khảm", Room.BAN_LAM_VIEC).first])
        // Thu Hà nữ 1992 → Đoài
        assertEquals("Tây Bắc", B[HuongHopTuoi.best("Đoài", Room.NHA).first])
        assertEquals("Đông Bắc", B[HuongHopTuoi.best("Đoài", Room.BEP).first])
        assertEquals("Tây Nam", B[HuongHopTuoi.best("Đoài", Room.GIUONG).first])
    }

    @Test fun moiViecDu4HuongTot() {
        BatTrach.TRIGRAMS.forEach { c ->
            Room.entries.forEach { r ->
                val g = HuongHopTuoi.goodDirs(c, r)
                assertEquals(4, g.map { it.first }.toSet().size, "$c $r")
                assertTrue(g.all { BatTrach.star(c, it.first).good }, "$c $r")
            }
            assertEquals(listOf(Star.HOA_HAI, Star.LUC_SAT, Star.NGU_QUY, Star.TUYET_MENH), HuongHopTuoi.badDirs(c).map { BatTrach.star(c, it) })
        }
    }

    @Test fun dungHoaVoChongKhacNhom() {
        // Giường: riêng Bạn là Đông, nhưng Đông là Tuyệt Mệnh của Thu Hà → dung hòa Bắc (Bạn Phục Vị, Thu Hà Họa Hại).
        assertEquals(Star.TUYET_MENH, BatTrach.star("Đoài", 2))
        val d = HuongHopTuoi.dungHoa("Khảm", listOf("Đoài"), Room.GIUONG)
        assertEquals("Bắc", B[d])
        assertEquals(Star.HOA_HAI, BatTrach.star("Đoài", d))
        // Bếp theo Thu Hà, xét chủ nhà Bạn → Tây (Thu Hà Phục Vị, Bạn Họa Hại).
        assertEquals("Tây", B[HuongHopTuoi.dungHoa("Đoài", listOf("Khảm"), Room.BEP)])
        // Cửa chính theo Bạn, xét Thu Hà + Bố → Bắc.
        assertEquals("Bắc", B[HuongHopTuoi.dungHoa("Khảm", listOf("Đoài", "Tốn"), Room.NHA)])
    }

    @Test fun haiNguoiKhacNhomLuonCoHoaHai() {
        val dong = listOf("Khảm", "Chấn", "Tốn", "Ly"); val tay = listOf("Khôn", "Càn", "Đoài", "Cấn")
        for (a in dong + tay) for (b in (if (a in dong) tay else dong)) for (r in Room.entries) {
            assertEquals(Star.HOA_HAI, BatTrach.star(b, HuongHopTuoi.dungHoa(a, listOf(b), r)), "$a $b $r")
        }
    }

    @Test fun cungNhomCoHuongChung() {
        assertEquals(setOf(0, 2, 3, 4), HuongHopTuoi.commonGood(listOf("Khảm", "Tốn", "Ly")).toSet())
        assertTrue(HuongHopTuoi.commonGood(listOf("Khảm", "Đoài")).isEmpty())
        // Cùng nhóm: dung hòa chính là hướng tốt nhất (không ai bị chưa hợp).
        assertEquals(HuongHopTuoi.best("Khảm", Room.NHA).first, HuongHopTuoi.dungHoa("Khảm", listOf("Tốn"), Room.NHA))
        assertTrue(HuongHopTuoi.isDong("Ly")); assertTrue(!HuongHopTuoi.isDong("Cấn"))
    }

    @Test fun keTheoTuongVaDoTaiCho() {
        // Bếp sát tường Bắc → miệng bếp Nam; giường tựa tường Bắc → đỉnh đầu Bắc; ghế tựa tường Bắc → mặt nhìn Nam.
        assertEquals(4, HuongHopTuoi.dirFromWall(Room.BEP, 0))
        assertEquals(0, HuongHopTuoi.dirFromWall(Room.GIUONG, 0))
        assertEquals(4, HuongHopTuoi.dirFromWall(Room.BAN_LAM_VIEC, 0))
        assertEquals(0, HuongHopTuoi.wallFor(Room.BEP, 4))
        // Đo: nhìn vào bếp về Đông (90°) → miệng bếp Tây (270°); giường đo thẳng.
        assertEquals(270f, HuongHopTuoi.dirFromHeading(Room.BEP, 90f))
        assertEquals(10f, HuongHopTuoi.dirFromHeading(Room.BAN_THO, 190f))
        assertEquals(90f, HuongHopTuoi.dirFromHeading(Room.GIUONG, 90f))
        // Hạng: hướng tốt theo ưu tiên của việc, rồi chưa hợp nhẹ đến nặng.
        assertEquals(0, HuongHopTuoi.rank("Khảm", Room.BEP, 4)) // Nam = Diên Niên, đứng đầu việc bếp
        assertEquals(7, HuongHopTuoi.rank("Khảm", Room.BEP, 5)) // Tây Nam = Tuyệt Mệnh
        // Xoay trong 4 tường: từ Tây (Họa Hại) sang Nam; từ Tây Nam (nhà xéo góc) sang Đông Nam.
        assertEquals(4, HuongHopTuoi.bestTurn("Khảm", Room.BEP, 6))
        assertEquals(3, HuongHopTuoi.bestTurn("Khảm", Room.BEP, 5))
        // Hướng tốt chung của hai người cùng nhóm; khác nhóm thì không có.
        val d = HuongHopTuoi.bestCommon("Khôn", "Đoài", Room.GIUONG)!!
        assertTrue(BatTrach.star("Khôn", d).good && BatTrach.star("Đoài", d).good)
        assertEquals(null, HuongHopTuoi.bestCommon("Khảm", "Đoài", Room.GIUONG))
    }

    @Test fun nghiaSaoKhongDungChuDoa() {
        Star.entries.forEach { s -> listOf("tai họa", "tổn hại", "chết").forEach { assertTrue(it !in s.meaning, "${s.label}: ${s.meaning}") } }
    }

    @Test fun soDo9OXoayTheoHuongNha() {
        // Nhà hướng Nam (cửa ở cạnh dưới): trên là Bắc (tọa), phải là Đông, trái là Tây, như bản đồ thường.
        assertEquals(0, HuongHopTuoi.cellDir(4, 1)); assertEquals(4, HuongHopTuoi.cellDir(4, 7))
        assertEquals(2, HuongHopTuoi.cellDir(4, 5)); assertEquals(6, HuongHopTuoi.cellDir(4, 3))
        assertEquals(7, HuongHopTuoi.cellDir(4, 0)); assertEquals(3, HuongHopTuoi.cellDir(4, 8))
        assertEquals(null, HuongHopTuoi.cellDir(4, HuongHopTuoi.CENTER))
        // Nhà hướng Đông: đứng ngoài cửa nhìn vào (mặt về Tây) thì tay phải là Bắc.
        assertEquals(2, HuongHopTuoi.cellDir(2, 7)); assertEquals(6, HuongHopTuoi.cellDir(2, 1))
        assertEquals(0, HuongHopTuoi.cellDir(2, 5)); assertEquals(4, HuongHopTuoi.cellDir(2, 3))
        // Nhà xéo góc hướng Đông Nam: góc trước bên phải là Đông, góc trước bên trái là Nam.
        assertEquals(3, HuongHopTuoi.cellDir(3, 7)); assertEquals(2, HuongHopTuoi.cellDir(3, 8)); assertEquals(4, HuongHopTuoi.cellDir(3, 6))
        // Mỗi hướng nhà: 8 ô quanh trung cung phủ đủ 8 phương, ngược lại đúng.
        for (h in 0..7) {
            assertEquals((0..7).toSet(), (0..8).mapNotNull { HuongHopTuoi.cellDir(h, it) }.toSet())
            for (d in 0..7) assertEquals(d, HuongHopTuoi.cellDir(h, HuongHopTuoi.cellOf(h, d)))
            assertEquals(h, HuongHopTuoi.cellDir(h, 7)) // ô giữa phía trước luôn là hướng nhà
        }
        // Mũi tên Bắc: nhà hướng Nam thì Bắc ở trên (0°), nhà hướng Bắc thì Bắc ở dưới (180°), nhà hướng Đông thì Bắc bên phải (90°).
        assertEquals(0f, HuongHopTuoi.northAngle(4)); assertEquals(180f, HuongHopTuoi.northAngle(0)); assertEquals(90f, HuongHopTuoi.northAngle(2))
        // Tường ngoài: nhà hướng Nam, góc trong cùng bên trái có tường sau (Bắc) và tường hông trái (Tây); ô giữa phía trước có mặt tiền (Nam).
        assertEquals(listOf(0, 6), HuongHopTuoi.cellWalls(4, 0)); assertEquals(listOf(4), HuongHopTuoi.cellWalls(4, 7))
        assertEquals(listOf(2, 4), HuongHopTuoi.cellWalls(4, 8)); assertEquals(emptyList<Int>(), HuongHopTuoi.cellWalls(4, 4))
        // Nhà hướng Đông Nam: tường theo trục xéo (Tây Bắc sau, Đông Nam trước).
        assertEquals(listOf(7), HuongHopTuoi.cellWalls(3, 1))
        // Trạch quái theo tọa: nhà hướng Nam tọa Bắc là Khảm trạch; nhà hướng Đông Bắc tọa Tây Nam là Khôn trạch.
        assertEquals("Khảm", HuongHopTuoi.trachQuai(4)); assertEquals("Khôn", HuongHopTuoi.trachQuai(1))
    }

    @Test fun choDatBepToaHungHuongCat() {
        // Chủ nhà Canh Ngọ nam 1990 (Khảm), người nấu Nhâm Thân nữ 1992 (Đoài). Bếp ở phía Đông: Thiên Y của chủ nhà, cung tốt → nên dời khi tiện.
        val east = HuongHopTuoi.kitchenPlacementVerdict("Khảm", "Tuổi Canh Ngọ", 2, "Đoài", "Tuổi Nhâm Thân")
        assertEquals(KitchenSeat.MOVE, east.seat); assertEquals(Star.THIEN_Y, east.seatStar); assertTrue(!east.seat.keep)
        assertTrue("cung Thiên Y theo tuổi chủ nhà (Canh Ngọ)" in east.reason, east.reason)
        assertTrue("bếp nên đặt ở cung xấu để đè cái xấu, miệng bếp quay về hướng tốt" in east.reason, east.reason)
        // Miệng bếp theo tuổi người nấu: Đoài tốt nhất Đông Bắc (Diên Niên).
        assertEquals("Đông Bắc", B[east.mouthDir]); assertEquals(Star.DIEN_NIEN, east.mouthStar)
        assertTrue("theo tuổi người nấu (Nhâm Thân)" in east.mouth && "theo tuổi chủ nhà (Canh Ngọ)" in east.mouth, east.mouth)
        // Tây Nam là Tuyệt Mệnh của Khảm: đúng luật nhất. Tây Bắc là Lục Sát: dùng được. Giữa nhà: nên dời.
        assertEquals(KitchenSeat.BEST, HuongHopTuoi.kitchenPlacementVerdict("Khảm", "Bạn", 5).seat)
        assertEquals(KitchenSeat.OK, HuongHopTuoi.kitchenPlacementVerdict("Khảm", "Bạn", 7).seat)
        val mid = HuongHopTuoi.kitchenPlacementVerdict("Khảm", "Bạn", null)
        assertEquals(KitchenSeat.CENTER, mid.seat); assertTrue("giữa nhà" in mid.reason, mid.reason)
        // Người nấu là chủ nhà: không nhắc hai tuổi.
        assertTrue("Chỗ đặt bếp" !in HuongHopTuoi.kitchenPlacementVerdict("Khảm", "Bạn", 5).mouth)
        // Mọi cung, mọi phía: cung tốt của chủ nhà → nên dời; cung xấu → giữ được; không câu nào dùng gạch ngang dài.
        BatTrach.TRIGRAMS.forEach { c ->
            (0..7).forEach { d ->
                val v = HuongHopTuoi.kitchenPlacementVerdict(c, "Bạn", d)
                assertEquals(BatTrach.star(c, d).good, v.seat == KitchenSeat.MOVE, "$c $d")
                assertTrue('—' !in v.reason + v.mouth)
            }
        }
    }
}
