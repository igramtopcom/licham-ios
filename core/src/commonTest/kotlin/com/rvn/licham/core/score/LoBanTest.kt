package com.rvn.licham.core.score

import com.rvn.licham.core.score.LoBan.Ruler
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.math.roundToInt
import kotlin.test.assertTrue

class LoBanTest {
    @Test fun soCungVaCungNho() {
        assertEquals(8, LoBan.CUNG.getValue(Ruler.THONG_THUY).size)
        assertTrue(LoBan.CUNG.getValue(Ruler.THONG_THUY).all { it.subs.size == 5 })
        assertEquals(8, LoBan.CUNG.getValue(Ruler.DUONG_TRACH).size)
        assertTrue(LoBan.CUNG.getValue(Ruler.DUONG_TRACH).all { it.subs.size == 4 })
        assertEquals(10, LoBan.CUNG.getValue(Ruler.AM_PHAN).size)
        assertTrue(LoBan.CUNG.getValue(Ruler.AM_PHAN).all { it.subs.size == 4 })
        // 4 tốt / 4 xấu; âm phần 6 tốt / 4 xấu.
        assertEquals(4, LoBan.CUNG.getValue(Ruler.THONG_THUY).count { it.good })
        assertEquals(4, LoBan.CUNG.getValue(Ruler.DUONG_TRACH).count { it.good })
        assertEquals(6, LoBan.CUNG.getValue(Ruler.AM_PHAN).count { it.good })
    }

    @Test fun traKichThuocQuenDung() {
        // Cửa 81 cm (52,2): còn 28,8 → cung thứ 5 Nhân lộc.
        assertEquals("Nhân lộc", LoBan.read(81.0, Ruler.THONG_THUY).cung.name)
        // Bếp 81 cm (42,9): còn 38,1 → cung Bản.
        assertEquals("Bản", LoBan.read(81.0, Ruler.DUONG_TRACH).cung.name)
        // Bàn thờ 107 cm (38,8): còn 29,4 → cung Hưng; 127 cm → còn 10,6 → Vượng.
        assertEquals("Hưng", LoBan.read(107.0, Ruler.AM_PHAN).cung.name)
        assertEquals("Vượng", LoBan.read(127.0, Ruler.AM_PHAN).cung.name)
        // Đầu thước: cung đầu, cung nhỏ đầu, sát ranh giới.
        val z = LoBan.read(0.05, Ruler.DUONG_TRACH)
        assertEquals(0, z.cungIndex); assertEquals(0, z.subIndex); assertTrue(z.nearEdge)
        // Đúng giữa cung nhỏ đầu của 42,9 (≈ 0,67 cm): không sát ranh giới.
        assertFalse(LoBan.read(0.67, Ruler.DUONG_TRACH).nearEdge)
    }

    @Test fun goiYSoDep() {
        for (r in Ruler.entries) for (x in listOf(50.0, 85.0, 120.0, 175.0, 210.0)) {
            val (lo, hi) = LoBan.nearestGood(x, r)
            assertNotNull(lo, "$r $x"); assertNotNull(hi, "$r $x")
            assertTrue(lo < x && hi > x)
            listOf(lo, hi).forEach { v -> LoBan.read(v, r).let { assertTrue(it.good && minOf(it.toLower, it.toUpper) >= LoBan.SAFE, "$r $v") } }
        }
    }

    @Test fun satMepVaCungDoGanNhat() {
        // Bếp 90 cm (42,9): còn 1,2 cm tới cung Bệnh → không sát mép.
        val b = LoBan.read(90.0, Ruler.DUONG_TRACH)
        assertEquals("Tài", b.cung.name); assertFalse(b.nearEdge)
        assertEquals(1.2, (b.toUpper * 10).let { kotlin.math.round(it) / 10 })
        // Cửa 85 cm (52,2): Cô độc, chỉ cách Nhân lộc ≈ 0,2 cm phía dưới → bớt 0,2 + 0,5 = 0,7 cm.
        val (d, cung) = LoBan.nearestGoodCung(85.0, Ruler.THONG_THUY)!!
        assertEquals("Nhân lộc", cung.name); assertEquals(-0.7, d, 1e-9)
        // Cỡ hay dùng: đều là cung đỏ, cách mép ít nhất 1 cm (cùng ngưỡng "Số đẹp gần nhất").
        for (p in LoBan.Part.entries) {
            val l = LoBan.commonGood(p)
            assertEquals(p.sizes, l, "$p: danh sách cỡ hay dùng phải tự đạt ngưỡng, không để bộ lọc bỏ ngầm")
            assertTrue(l.isNotEmpty() && l.all { LoBan.read(it, p.ruler).let { r -> r.good && minOf(r.toLower, r.toUpper) >= LoBan.SAFE } }, "$p")
        }
        // Cỡ sát mép không được gợi ý: cửa 156 cm (cách 6 mm), bếp 81 cm trên 42,9 (cách 5,6 mm).
        assertFalse(LoBan.read(156.0, Ruler.THONG_THUY).safe)
        assertFalse(LoBan.read(81.0, Ruler.DUONG_TRACH).safe)
    }

    /** Ví dụ trong báo cáo chuyên gia: cửa 200 cm trên 52,2 là Thiên tặc; thêm ít nhất 2,8 cm (lên 202,8), nên dùng 204. */
    @Test fun themBotViDu200() {
        val f = LoBan.nearestGoodCung(200.0, Ruler.THONG_THUY)!!
        assertEquals("Tể tướng", f.cung.name)
        assertEquals(2.8, f.delta, 1e-9); assertEquals(202.8, f.target, 1e-9); assertEquals(204.0, f.suggest)
        // 42,9: 200 là Kiếp; bớt sang Quan (198,4 trước đây chỉ cách mép 0,12 mm).
        val g = LoBan.nearestGoodCung(200.0, Ruler.DUONG_TRACH)!!
        assertEquals("Quan", g.cung.name); assertEquals(-2.1, g.delta, 1e-9)
        // Cung tốt thì không có lời thêm / bớt.
        assertNull(LoBan.nearestGoodCung(81.0, Ruler.THONG_THUY))
    }

    /**
     * Quét mọi số đo cách nhau 0,5 cm từ 50 đến 300 cm trên cả 3 thước: làm đúng lời app
     * ("Thêm / Bớt X cm") phải ra cung đỏ, cách mép ít nhất 5 mm; X không bao giờ là 0.
     */
    @Test fun themBotQuetToanDai() {
        var checked = 0
        for (r in Ruler.entries) for (t in 100..600) {
            val cm = t / 2.0
            val rd = LoBan.read(cm, r)
            val f = LoBan.nearestGoodCung(cm, r)
            if (rd.good) { assertNull(f, "$r $cm"); continue }
            assertNotNull(f, "$r $cm")
            // Lời app hiện số theo 1 chữ số thập phân (cm) hoặc số nguyên (mm): delta phải đúng bội 1 mm.
            val mm = (f.delta * 10).roundToInt()
            assertEquals(mm / 10.0, f.delta, 1e-9, "$r $cm")
            assertTrue(mm != 0, "$r $cm: không được hiện 0 cm")
            // Làm đúng lời: cộng / trừ số đã hiện.
            val after = LoBan.read(((cm * 10).roundToInt() + mm) / 10.0, r)
            assertTrue(after.good, "$r $cm → ${f.delta}: vẫn cung đen ${after.cung.name}")
            assertEquals(f.cung, after.cung, "$r $cm")
            assertTrue(minOf(after.toLower, after.toUpper) >= LoBan.EDGE - 1e-9, "$r $cm → ${f.delta}: chỉ cách mép ${minOf(after.toLower, after.toUpper)}")
            assertFalse(after.nearEdge, "$r $cm")
            // Số "nên dùng" (nếu có) cùng phía, cùng cung, cách mép ≥ 1 cm.
            f.suggest?.let { s ->
                assertTrue(if (f.delta < 0) s < cm else s > cm, "$r $cm suggest $s")
                assertTrue(LoBan.read(s, r).safe && LoBan.read(s, r).cung == f.cung, "$r $cm suggest $s")
            }
            checked++
        }
        assertTrue(checked > 500)
    }

    /** Cửa đi cao 196 đến 202 cm rơi vào Thiên tặc (52,2); 204, 210 đến 213 cm đẹp (lời "Đo thế nào" dựa vào đây). */
    @Test fun chieuCaoCua() {
        for (h in 196..202) assertEquals("Thiên tặc", LoBan.read(h.toDouble(), Ruler.THONG_THUY).cung.name, "$h")
        for (h in listOf(204.0, 210.0, 212.0, 213.0)) assertTrue(LoBan.read(h, Ruler.THONG_THUY).safe, "$h")
        assertTrue(LoBan.commonGood(LoBan.Part.DOOR_H).containsAll(listOf(210.0, 212.0, 213.0)))
    }

    /** Bàn thờ: 107 cm có trong gợi ý chiều sâu; 127 cm đẹp trên cả 38,8 và 42,9 (lời "tùy nhà"). */
    @Test fun banTho() {
        assertTrue(107.0 in LoBan.commonGood(LoBan.Part.ALTAR_D))
        assertTrue(LoBan.read(127.0, Ruler.AM_PHAN).safe && LoBan.read(127.0, Ruler.DUONG_TRACH).safe)
    }

    /** Tên cung nhỏ theo chữ in trên thước thép; một chữ Hán chỉ một cách đọc. */
    @Test fun tenCungNho() {
        val all = LoBan.CUNG.values.flatten().flatMap { it.subs }.map { it.name }.toSet()
        assertTrue("Trường khố" in all && "Cập đệ" in all && "Bệnh lâm" in all && "Tiến bảo" in all && "Hoạnh tài" in all)
        for (bad in listOf("Đỗ đạt", "Lâm bệnh", "Tiến bửu", "Hoạch tài")) assertFalse(bad in all, bad)
        assertEquals("Trường khố", LoBan.CUNG.getValue(Ruler.DUONG_TRACH).first { it.name == "Ly" }.subs[0].name)
        // Lời nghĩa không có chữ "—".
        assertTrue(LoBan.CUNG.values.flatten().flatMap { it.subs }.none { '—' in it.meaning })
    }

    /** Khung cửa phủ bì: rộng + 2 × bề dày, cao + 1 × bề dày (ví dụ chuyên gia: cửa 81 × 212, khung 5 cm). */
    @Test fun khungPhuBi() {
        assertEquals(LoBan.Frame(91.0, 217.0), LoBan.frameOuter(81.0, 212.0, LoBan.FRAME_DEFAULT))
        assertEquals(LoBan.Frame(90.0, 216.5), LoBan.frameOuter(81.0, 212.0, 4.5))
        // Số lẻ mm: làm tròn tới 1 mm, không sinh 91,00000001.
        assertEquals(LoBan.Frame(88.8, 215.8), LoBan.frameOuter(80.4, 211.6, 4.2))
        // Số khung khác số lọt lòng: không được chép nguyên số lọt lòng sang thước 42,9.
        val f = LoBan.frameOuter(81.0, 212.0, 5.0)
        assertTrue(f.width > 81.0 && f.height > 212.0)
    }

    /** Bàn thờ: "Số đẹp gần nhất" ưu tiên số đẹp trên cả 38,8 và 42,9 (cách mép từ 1 cm trên cả hai thước). */
    @Test fun soDepGanNhatBanThoHaiThuoc() {
        // 81 cm: phía trên 87 đẹp cả hai thước (trước đây chỉ xét 38,8); phía dưới không có số đẹp cả hai trong 10 cm
        // nên giữ 80 (đẹp riêng 38,8; màn ghi "Chỉ đẹp trên thước 38,8").
        val (lo, hi) = LoBan.nearestGoodBoth(81.0, Ruler.AM_PHAN, Ruler.DUONG_TRACH)
        assertEquals(80.0, lo); assertEquals(87.0, hi)
        assertTrue(LoBan.read(87.0, Ruler.DUONG_TRACH).safe)
        assertFalse(LoBan.read(80.0, Ruler.DUONG_TRACH).good)
        // 213 cm: 212 và 216 đẹp cả hai (215 chỉ đẹp trên 38,8).
        assertEquals(212.0 to 216.0, LoBan.nearestGoodBoth(213.0, Ruler.AM_PHAN, Ruler.DUONG_TRACH))
        assertFalse(LoBan.read(215.0, Ruler.DUONG_TRACH).safe)
        // Quét 50 đến 250 cm: mọi số gợi ý đẹp trên 38,8 (≥ 1 cm); phía nào có số đẹp cả hai trong 10 cm thì phải lấy số đó;
        // khi màn hiện mục này thì luôn có ít nhất một ô đẹp cả hai thước.
        for (t in 100..500) {
            val cm = t / 2.0
            val (a, b) = LoBan.nearestGoodBoth(cm, Ruler.AM_PHAN, Ruler.DUONG_TRACH)
            val ba = bothOnly(cm, -1); val bb = bothOnly(cm, 1)
            assertNotNull(a, "$cm"); assertNotNull(b, "$cm")
            assertTrue(a < cm && b > cm, "$cm")
            listOf(a, b).forEach { assertTrue(LoBan.read(it, Ruler.AM_PHAN).safe, "$cm → $it") }
            if (ba != null) assertTrue(LoBan.read(a, Ruler.DUONG_TRACH).safe && cm - a <= 10.5, "$cm dưới: $a, có $ba")
            if (bb != null) assertTrue(LoBan.read(b, Ruler.DUONG_TRACH).safe && b - cm <= 10.5, "$cm trên: $b, có $bb")
            // Màn chỉ hiện "Số đẹp gần nhất" khi số đang đo là cung đen hoặc sát mép.
            val rd = LoBan.read(cm, Ruler.AM_PHAN)
            if (!rd.good || rd.nearEdge) assertTrue(listOf(a, b).any { LoBan.read(it, Ruler.DUONG_TRACH).safe }, "$cm: không ô nào đẹp cả hai thước")
        }
    }

    /** Số đẹp cả hai thước gần nhất về một phía, trong vòng 10 cm (dò từng 0,5 cm, để đối chiếu). */
    private fun bothOnly(cm: Double, dir: Int): Double? = (1..20).map { (cm * 2).roundToInt() / 2.0 + dir * it * 0.5 }
        .firstOrNull { it > 0 && LoBan.read(it, Ruler.AM_PHAN).safe && LoBan.read(it, Ruler.DUONG_TRACH).safe }

    /** Bảng cung tra nhanh: mọi khoảng nằm trong 60 đến 250 cm, cả khoảng là cung đỏ cách mép từ 5 mm, không sót chỗ nào. */
    @Test fun bangCungTraNhanh() {
        for (r in Ruler.entries) {
            val table = LoBan.goodRanges(r)
            assertEquals(LoBan.CUNG.getValue(r).filter { it.good }.toSet(), table.map { it.first }.toSet(), "$r")
            val ranges = table.flatMap { (cung, l) -> l.map { cung to it } }
            for ((cung, rg) in ranges) {
                assertTrue(rg.start >= 60.0 && rg.endInclusive <= 250.0 && rg.start < rg.endInclusive, "$r $rg")
                var v = rg.start
                while (v <= rg.endInclusive + 1e-9) {
                    val x = LoBan.read(v, r)
                    assertEquals(cung, x.cung, "$r $v")
                    assertTrue(x.good && minOf(x.toLower, x.toUpper) >= LoBan.EDGE - 1e-9, "$r $v")
                    v = ((v * 10).roundToInt() + 1) / 10.0
                }
            }
            // Không sót: mọi số (theo mm) là cung đỏ cách mép từ 5 mm đều nằm trong một khoảng của bảng.
            for (t in 600..2500) {
                val x = LoBan.read(t / 10.0, r)
                if (x.good && minOf(x.toLower, x.toUpper) >= LoBan.EDGE) assertTrue(ranges.any { t / 10.0 in it.second }, "$r ${t / 10.0} sót")
            }
        }
        // Ví dụ: cửa cao 204 và 210 đến 213 cm (52,2) nằm trong bảng; 196 đến 202 (Thiên tặc) không.
        val door = LoBan.goodRanges(Ruler.THONG_THUY).flatMap { it.second }
        for (h in listOf(204.0, 210.0, 212.0, 213.0)) assertTrue(door.any { h in it }, "$h")
        for (h in 196..202) assertFalse(door.any { h.toDouble() in it }, "$h")
    }

    /** Lời nghĩa không gợi chuyện mất người; công dụng thước ghi kèm tên thước. */
    @Test fun loiNghiaVaCongDung() {
        val tk = LoBan.CUNG.getValue(Ruler.DUONG_TRACH).first { it.name == "Kiếp" }.subs.first { it.name == "Thoái khẩu" }
        assertEquals("Dễ hao tốn, người nhà vất vả", tk.meaning)
        assertTrue(LoBan.CUNG.values.flatten().flatMap { it.subs }.none { "hao người" in it.meaning })
        assertEquals(listOf("lọt lòng", "khung, đồ đặc", "đồ thờ"), Ruler.entries.map { it.tag })
    }
}
