package com.rvn.licham.core.day

import com.rvn.licham.core.calendar.Can
import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarCalendar
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** Đối chiếu với app Flutter 2.x cho ngày 13/11/2026 (Tân Mão, 5/10 âm). */
class TraditionsTest {
    private val jd = LunarCalendar.jdFromDate(13, 11, 2026)
    private val info = DayCalculator.of(jd)

    @Test fun lucDieu() = assertEquals("Lưu Liên", Traditions.lucDieu(info.lunar).name)

    @Test fun lucDieuMung1() {
        // Mùng 1 tháng 10 âm khởi Xích Khẩu.
        assertEquals("Xích Khẩu", Traditions.lucDieu(info.lunar.copy(day = 1)).name)
    }

    @Test fun lyThuanPhong() {
        val good = Traditions.lyThuanPhong(info.lunar).filter { it.good }.map { it.chi }
        assertEquals(listOf(Chi.TY, Chi.MAO, Chi.TI, Chi.NGO, Chi.DAU, Chi.HOI), good)
        assertEquals("Đại An", Traditions.lyThuanPhong(info.lunar).first { it.chi == Chi.TI }.lore.name)
        assertEquals("Không Vong", Traditions.lyThuanPhong(info.lunar).first { it.chi == Chi.THIN }.lore.name)
    }

    @Test fun banhTo() {
        val (can, chi) = Traditions.banhTo(info.canChiDay)
        assertTrue("làm tương" in can, can)
        assertTrue("đào giếng" in chi, chi)
    }

    @Test fun xuatHanh() {
        assertEquals("Đạo Tặc", info.xuatHanh)
        assertEquals("Xấu", Traditions.xuatHanh(info.xuatHanh)?.rating)
    }

    @Test fun truc() {
        val t = Traditions.truc(info.truc)!!
        assertEquals("Định", t.name)
        assertTrue("buôn bán" in t.description, t.description)
    }

    @Test fun hourCanChi() {
        assertEquals("Mậu Tý", Traditions.hourCanChi(jd, Chi.TY).label)
        assertEquals("Giáp Ngọ", Traditions.hourCanChi(jd, Chi.NGO).label)
        assertEquals("Kỷ Hợi", Traditions.hourCanChi(jd, Chi.HOI).label)
    }

    @Test fun hopChi() {
        val (tam, luc) = Traditions.hopChi(Chi.MAO)
        assertEquals(setOf(Chi.HOI, Chi.MUI), tam.toSet())
        assertEquals(Chi.TUAT, luc)
    }

    @Test fun napAmTuoi() = assertEquals("Lộ Bàng Thổ", Traditions.napAm(CanChiCalculator.year(1990)).name)

    @Test fun canRelation() {
        assertEquals(Traditions.CanRelation.CUNG_HANH, Traditions.canRelation(Can.TAN, Can.CANH))
        assertEquals(Traditions.CanRelation.HOP, Traditions.canRelation(Can.KY, Can.GIAP))
        assertEquals(Traditions.CanRelation.XUNG, Traditions.canRelation(Can.CANH, Can.GIAP))
        assertEquals(Traditions.CanRelation.SINH_TUOI, Traditions.canRelation(Can.NHAM, Can.GIAP)) // Thủy sinh Mộc
        assertEquals(Traditions.CanRelation.KHAC_TUOI, Traditions.canRelation(Can.GIAP, Can.MAU)) // Mộc khắc Thổ
    }
}
