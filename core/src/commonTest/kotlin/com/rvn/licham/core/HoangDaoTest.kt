package com.rvn.licham.core

import com.rvn.licham.core.calendar.Can
import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.HoangDao
import com.rvn.licham.core.day.XuatHanhDirections
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull

class HoangDaoTest {
    private fun jd(y: Int, m: Int, d: Int) = LunarCalendar.jdFromDate(d, m, y)

    @Test
    fun knownDays() {
        assertEquals("Thiên Lao", HoangDao.of(DayCalculator.of(jd(2026, 11, 12))).name)
        assertEquals("Kim Quỹ", HoangDao.of(DayCalculator.of(jd(2027, 2, 6))).name) // Mùng 1 Tết
        // 29 Tết tháng Chạp, đã qua Lập Xuân (4/2/2027): tra theo tháng âm (tháng 12) như lịch phổ thông → Kim Đường (tháng tiết khí sẽ ra Chu Tước).
        assertEquals("Kim Đường", HoangDao.of(DayCalculator.of(jd(2027, 2, 5))).name)
        assertEquals("Tư Mệnh", HoangDao.of(DayCalculator.of(jd(2026, 11, 14))).name)
    }

    /** Ở mọi ngày bảng 8 thần của 2.1.6 có giá trị, chu kỳ 12 thần phải trùng khớp. */
    @Test
    fun agreesWithLegacyTable() {
        var checked = 0
        for (j in jd(2020, 1, 1)..jd(2030, 12, 31)) {
            val d = DayCalculator.of(j)
            // Bảng 2.1.6 ghi "Nguyên Vũ / Câu Trần"; hiển thị dùng "Huyền Vũ / Câu Trận" (quyết định chủ sản phẩm 16/11/2026).
            val legacy = (d.deity ?: continue).replace("Nguyên Vũ", "Huyền Vũ").replace("Câu Trần", "Câu Trận")
            assertEquals(legacy, HoangDao.of(d).name, "lệch ở ${d.solar}")
            checked++
        }
        check(checked > 2000)
    }

    /** Nhãn ngày theo lịch Việt phổ thông: 8 thần có nhãn, khớp loại ngày của bảng chấm điểm; 4 thần còn lại là ngày thường. */
    @Test
    fun eightLabeledGods() {
        var thuong = 0
        for (j in jd(2025, 1, 1)..jd(2027, 12, 31)) {
            val d = DayCalculator.of(j)
            val g = HoangDao.of(d)
            val expected = when (d.dayType) {
                com.rvn.licham.core.day.DayType.HOANG_DAO -> HoangDao.Kind.HOANG_DAO
                com.rvn.licham.core.day.DayType.HAC_DAO -> HoangDao.Kind.HAC_DAO
                else -> HoangDao.Kind.THUONG
            }
            assertEquals(expected, g.kind, "lệch ở ${d.solar}")
            if (g.kind == HoangDao.Kind.THUONG) { thuong++; assertNull(g.label); assertEquals("Ngày thường · ${g.name}", g.chip); check(g.note!!.endsWith("tùy nhà.")) } else assertNull(g.note)
        }
        check(thuong in 300..430) // khoảng 1/3 số ngày
        assertEquals(setOf("Kim Quỹ", "Tư Mệnh", "Thiên Hình", "Thiên Lao"), HoangDao.CYCLE.filter { it.kind == HoangDao.Kind.THUONG }.map { it.name }.toSet())
    }

    @Test
    fun directions() {
        val tet = CanChiCalculator.day(jd(2027, 2, 6)) // Bính Thìn
        assertEquals("Tây Nam", XuatHanhDirections.hyThan(tet.can))
        // Bảng Tài Thần của lịch vạn niên Việt (chủ sản phẩm chốt 16/11/2026): Bính Thìn Tài Thần trùng hướng Hạc Thần.
        assertEquals("Chính Đông", XuatHanhDirections.taiThan(tet.can).direction)
        assertEquals("Chính Đông", XuatHanhDirections.hacThan(tet))
        assertEquals("Đông Nam", XuatHanhDirections.taiThan(Can.GIAP).direction)
        assertEquals("Chính Bắc", XuatHanhDirections.taiThan(Can.MAU).direction)
        assertEquals("Chính Nam", XuatHanhDirections.taiThan(Can.KY).direction)
        assertEquals("Tây Nam", XuatHanhDirections.taiThan(Can.CANH).direction)
        assertEquals("Chính Tây", XuatHanhDirections.taiThan(Can.NHAM).direction)
        assertEquals("Tây Bắc", XuatHanhDirections.taiThan(Can.QUY).direction)
        assertNull(XuatHanhDirections.hacThan(CanChiCalculator.day(jd(2027, 2, 6) + 37))) // Quý Tỵ: Hạc Thần lên trời
    }

    /** Nhãn thần ngày thống nhất (F-CTXH-a): Hoàng đạo / Hắc đạo / Ngày thường, không có chữ "trực"; Câu Trận. */
    @Test
    fun deityLabels() {
        val chips = HoangDao.CYCLE.map { it.chip }
        assertEquals("Hoàng đạo · Thanh Long", chips[0])
        assertEquals("Hắc đạo · Bạch Hổ", chips[6])
        assertEquals("Ngày thường · Kim Quỹ", chips[4])
        assertEquals("Hắc đạo · Câu Trận", chips[11])
        check(chips.none { "trực" in it })
        assertEquals("Sách cổ xếp Kim Quỹ vào hoàng đạo, lịch phổ thông không tính; tùy nhà.", HoangDao.CYCLE[4].note)
        assertEquals("Sách cổ xếp Thiên Lao vào hắc đạo, lịch phổ thông không tính; tùy nhà.", HoangDao.CYCLE[8].note)
        // Giờ: Câu Trận vẫn là giờ hắc đạo.
        assertEquals("Câu Trận", HoangDao.ofHour(com.rvn.licham.core.calendar.Chi.TY, com.rvn.licham.core.calendar.Chi.MUI).name)
    }

    /** Hướng thần tốt trùng Hạc Thần: không còn câu vừa bảo tránh vừa bảo đi một hướng. */
    @Test
    fun clashingDirections() {
        // Bính Thìn (mùng 1 Tết 2027): Tài Thần trùng Hạc Thần (Chính Đông), đi hướng Hỷ Thần.
        val tet = XuatHanhDirections.dirs(CanChiCalculator.day(jd(2027, 2, 6)))
        assertEquals("Tây Nam", tet.go)
        assertEquals(listOf("Hỷ Thần"), tet.goGods)
        assertEquals(listOf("Tây Nam" to listOf("Hỷ Thần")), tet.good)
        check(tet.note!!.startsWith("Tài Thần trùng hướng Hạc Thần"))
        // 23/12/2026 Tân Mùi: Hỷ Thần, Tài Thần, Hạc Thần cùng ở Tây Nam.
        val d23 = CanChiCalculator.day(jd(2026, 12, 23))
        assertEquals("Tân Mùi", d23.label)
        val all = XuatHanhDirections.dirs(d23)
        assertNull(all.go)
        assertEquals("Hỷ Thần, Tài Thần, Hạc Thần cùng ở Tây Nam; tùy nhà, muốn cẩn thận thì chọn giờ hoàng đạo.", all.note)
        check("đi hướng Tây Nam" !in all.note!!)
        // Bính Tý: Hỷ Thần trùng Hạc Thần (Tây Nam), đi hướng Tài Thần.
        val bt = (0 until 60).map { CanChiCalculator.day(jd(2026, 12, 1) + it) }.first { it.label == "Bính Tý" }
        val hy = XuatHanhDirections.dirs(bt)
        assertEquals("Chính Đông", hy.go)
        assertEquals("Hỷ Thần trùng hướng Hạc Thần (nên tránh): nên đi hướng Chính Đông đón Tài Thần.", hy.note)
        // Hỷ Thần, Tài Thần cùng hướng, không trùng Hạc Thần: gộp một dòng (Tân Dậu: Tây Nam, Hạc Thần Đông Nam).
        val td = (0 until 60).map { CanChiCalculator.day(jd(2026, 12, 1) + it) }.first { it.label == "Tân Dậu" }
        assertEquals(listOf("Tây Nam" to listOf("Hỷ Thần", "Tài Thần")), XuatHanhDirections.dirs(td).good)
    }

    /** Dòng "Nên đi" ngày 4/12/2026 (Nhâm Tý, 26/10 âm) và 5/12/2026 (Quý Sửu, 27/10 âm), xem ngày khác hôm nay. */
    @Test
    fun travelAdvice() {
        val d4 = DayCalculator.of(jd(2026, 12, 4))
        val a4 = com.rvn.licham.core.day.TravelAdvice.of(d4)
        assertEquals(
            "Đi lúc 15h–17h (Đại An, Thanh Long) hoặc 5h–7h (Tốc Hỷ, Ngọc Đường), hướng Chính Nam (Hỷ Thần); tránh hướng Đông Bắc (Hạc Thần).",
            com.rvn.licham.core.day.TravelAdvice.text(a4),
        )
        val d5 = DayCalculator.of(jd(2026, 12, 5))
        assertEquals(
            "Đi lúc 15h–17h (Tốc Hỷ, Tư Mệnh) hoặc 9h–11h (Tiểu Cát, Ngọc Đường), hướng Đông Nam (Hỷ Thần); tránh hướng Đông Bắc (Hạc Thần).",
            com.rvn.licham.core.day.TravelAdvice.text(com.rvn.licham.core.day.TravelAdvice.of(d5)),
        )
        // Mọi giờ gợi ý vừa tốt theo Lý Thuần Phong vừa hoàng đạo.
        a4.hours.forEach { h -> check(h.chi in d4.gioHoangDao && h.hoangDao) }
        // Xem hôm nay lúc giờ Tuất: giờ ban ngày đã qua, vẫn nói hướng.
        val late = com.rvn.licham.core.day.TravelAdvice.of(d4, com.rvn.licham.core.calendar.Chi.TUAT)
        check(late.allPast)
        assertEquals(
            "Giờ đẹp ban ngày hôm nay đã qua; nếu cần đi, chọn hướng Chính Nam (Hỷ Thần); tránh hướng Đông Bắc (Hạc Thần).",
            com.rvn.licham.core.day.TravelAdvice.text(late, "hôm nay"),
        )
        // Lúc giờ Mùi: chỉ còn giờ Thân (Đại An, Thanh Long) và Dậu.
        val pm = com.rvn.licham.core.day.TravelAdvice.of(d4, com.rvn.licham.core.calendar.Chi.MUI)
        assertEquals(com.rvn.licham.core.calendar.Chi.THAN, pm.hours.first().chi)
    }

    /**
     * F-CTXH-b (soát F-XH-2, F-CT-2): dòng Nên đi xếp theo mức hiển thị (Đại An "Rất tốt", Tốc Hỷ "Tốt", Tiểu Cát "Khá"); giờ Tốc Hỷ
     * có câu "bảng khác gọi là Lưu Liên"; giờ đang diễn ra còn dưới 30 phút ghi "còn N phút"; ngày gần nhất đi được.
     */
    @Test
    fun travelAdviceRankAndTime() {
        val T = com.rvn.licham.core.day.TravelAdvice
        val ratings = mapOf("Đại An" to "Rất tốt", "Tốc Hỷ" to "Tốt", "Tiểu Cát" to "Khá")
        val order = listOf("Rất tốt", "Tốt", "Khá")
        (0 until 60).forEach { k ->
            val a = T.of(DayCalculator.of(jd(2026, 12, 1) + k))
            val ranks = a.hours.map { order.indexOf(ratings.getValue(it.ltp)) }
            assertEquals(ranks.sorted(), ranks)
        }
        val d4 = DayCalculator.of(jd(2026, 12, 4))
        check(T.note(T.of(d4))!!.contains("Lưu Liên"))
        // 18h50 ngày 4/12: chỉ còn giờ Dậu (Tốc Hỷ), còn 10 phút; không còn giờ nào sau đó.
        val late = T.of(d4, com.rvn.licham.core.calendar.Chi.DAU, 18 * 60 + 50)
        assertEquals(10, late.endsIn)
        check(late.noTimeLeft)
        val txt = T.text(late, "hôm nay")
        check(txt.startsWith("Giờ 17h–19h chỉ còn 10 phút (Tốc Hỷ, Minh Đường); nếu kịp thì đi ngay")) { txt }
        // 17h10: còn 110 phút, không ghi.
        assertNull(T.of(d4, com.rvn.licham.core.calendar.Chi.DAU, 17 * 60 + 10).endsIn)
        // Giờ đang diễn ra sắp hết mà còn giờ khác: giờ kế lên trước.
        assertEquals(5, T.minutesLeft(com.rvn.licham.core.calendar.Chi.TY, 55))
        assertEquals(20, T.minutesLeft(com.rvn.licham.core.calendar.Chi.HOI, 22 * 60 + 40))
        // Hết giờ đẹp: không nói "đi đúng giờ trên".
        val past = T.text(T.of(DayCalculator.of(jd(2026, 12, 23)), com.rvn.licham.core.calendar.Chi.TUAT), "hôm nay")
        check("đi đúng giờ trên" !in past) { past }
        // Ngày gần nhất đi được sau 4/12 (Khổng Minh không xấu, có giờ vừa tốt vừa hoàng đạo), bỏ ngày xung tuổi Ngọ (ngày Tý).
        val n = T.nextGood(jd(2026, 12, 4), com.rvn.licham.core.calendar.Chi.TY)!!
        val nd = DayCalculator.of(n.first)
        check(com.rvn.licham.core.day.Traditions.xuatHanh(nd.xuatHanh)?.rating != "Xấu")
        check(nd.canChiDay.chi != com.rvn.licham.core.calendar.Chi.TY)
        check(n.second.both && n.second.hours.isNotEmpty())
        check(T.brief(n.second).contains("h–"))
    }
}
