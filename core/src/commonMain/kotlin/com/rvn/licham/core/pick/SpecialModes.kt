package com.rvn.licham.core.pick

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.LunarDate
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.XuatHanhDirections
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.YearAgeChecks
import com.rvn.licham.core.tuvi.SAO_REF
import com.rvn.licham.core.tuvi.Sao
import com.rvn.licham.core.tuvi.SaoHan
import com.rvn.licham.core.tuvi.SaoNature

/*
 * Ba chế độ riêng của Xem ngày tốt (docs/design/good-days-v6): những việc không "chọn ngày trong một khoảng".
 * - Cúng sao giải hạn: sao hạn của năm theo tuổi mụ và giới tính, ngày cúng hằng tháng theo sao, dâng sao đầu năm.
 * - Xuất hành đầu năm: mùng 1–3 Tết, giờ xuất hành, hướng Hỷ Thần / Tài Thần.
 * - Thi cử – Phỏng vấn: ngày do người khác định, nên "kiểm tra ngày" (so tới 3 ngày) và gợi ý ngày đi lễ trước đó.
 */

/** Một ngày Tết để xuất hành: mùng 1–3, kết luận theo tuổi, giờ xuất hành, hướng Hỷ Thần / Tài Thần. */
data class TetDay(
    val label: String, val day: PickDay, val hyThan: String, val taiThan: String,
    /** Hướng nên tránh (Hạc Thần); null = ngày không phải tránh hướng nào. */
    val avoidDir: String?,
    /** Giờ vừa hoàng đạo vừa tốt theo Lý Thuần Phong: "đẹp nhất". */
    val bestHours: List<Chi>,
) {
    /** Tài Thần trùng hướng nên tránh: khuyên đi hướng Hỷ Thần. */
    val taiClash: Boolean get() = avoidDir != null && sameDir(taiThan, avoidDir)
}

/** "Chính Đông" và "Đông" là một hướng. */
fun sameDir(a: String, b: String) = XuatHanhDirections.sameDirection(a, b)

object TetTravel {
    /** Năm âm của Tết sắp tới nếu hôm nay trong khoảng 100 ngày trước Tết đến hết mùng 7; ngoài khoảng thì null. */
    fun upcoming(today: Int): Int? {
        val l = LunarCalendar.jdToLunar(today)
        if (l.month == 1 && !l.isLeap && l.day <= 7) return l.year
        val next = Picks.lunarNewYear(l.year + 1) ?: return null
        return if (next - today in 1..100) l.year + 1 else null
    }

    /** Mùng 1–3 Tết năm âm [lunarYear]; giờ: Lý Thuần Phong tốt, cả sáng sớm (từ giờ Tý) đến chiều, bỏ giờ xung tuổi. */
    fun days(lunarYear: Int, persons: List<Person>, today: Int): List<TetDay> {
        val start = Picks.lunarNewYear(lunarYear) ?: return emptyList()
        val prof = Picks.profile(Purpose.XUAT_HANH).copy(window = listOf(Chi.TY, Chi.SUU, Chi.DAN, Chi.MAO, Chi.THIN, Chi.TI, Chi.NGO, Chi.MUI, Chi.THAN))
        return (0..2).map { k ->
            val info = DayCalculator.of(start + k)
            val d = Picks.day(info, Purpose.XUAT_HANH, prof, persons, start + k - today, null)
            TetDay(
                "Mùng ${k + 1} Tết", d, XuatHanhDirections.hyThan(info.canChiDay.can), XuatHanhDirections.taiThan(info.canChiDay.can).direction,
                XuatHanhDirections.hacThan(info.canChiDay), d.hours.filter { it in info.gioHoangDao },
            )
        }
    }
}

/** Thi cử – phỏng vấn: kết luận cho ngày đã định, hướng xuất hành, và ngày đi lễ cầu thi trước đó. */
data class ExamCheck(val day: PickDay, val hyThan: String, val avoidDir: String?, val prayDay: PickDay?)

object Exams {
    fun check(jd: Int, persons: List<Person>, today: Int): ExamCheck {
        val info = DayCalculator.of(jd)
        val prof = Picks.profile(Purpose.THI_CU)
        val d = Picks.day(info, Purpose.THI_CU, prof, persons, jd - today, null)
        // Ngày đi lễ cầu thi: trong 10 ngày trước ngày thi (từ ngày mai), ngày tốt nhất cho Cầu an, gần ngày thi hơn nếu bằng nhau.
        val cp = Picks.profile(Purpose.CUU_MANG)
        val pray = (maxOf(today + 1, jd - 10) until jd).map { Picks.day(DayCalculator.of(it), Purpose.CUU_MANG, cp, persons, it - today, null) }
            .filter { !it.avoid }.maxWithOrNull(compareBy<PickDay> { it.grade.ordinal }.thenBy { it.jd })
        return ExamCheck(d, XuatHanhDirections.hyThan(info.canChiDay.can), XuatHanhDirections.hacThan(info.canChiDay), pray)
    }

    fun canChiDay(jd: Int): String = CanChiCalculator.day(jd).label
}
