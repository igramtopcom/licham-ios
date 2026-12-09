package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.HoangDao
import com.rvn.licham.core.events.Holiday
import com.rvn.licham.core.events.Holidays
import com.rvn.licham.core.score.DayScorer
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.PurposeRules
import kotlin.math.roundToInt

/** Lịch tháng của Trang chủ (MonthView, CalendarStrip.kt Android): tiêu đề, dòng tháng âm, 6 hàng tuần, dải tóm tắt ngày chọn. */
object MonthText {
    /**
     * Dòng tháng âm dưới tiêu đề lịch tháng dương [month]/[year] (F-LT-1 lỗi 1, 2). Duyệt mọi ngày của tháng, nên tháng dương chạm ba
     * tháng âm (5/2049: tháng Ba, Tư, Năm) ghi đủ ba. Gọi tên Giêng, Hai… Chạp như mọi chỗ khác. Tháng có hai năm âm (tháng có Tết)
     * ghi năm cho từng phần: "Tháng Chạp Bính Ngọ – Giêng Đinh Mùi".
     */
    fun lunarSubtitle(year: Int, month: Int): String {
        val first = LunarCalendar.jdFromDate(1, month, year)
        val next = if (month == 12) LunarCalendar.jdFromDate(1, 1, year + 1) else LunarCalendar.jdFromDate(1, month + 1, year)
        val parts = (first until next).map { LunarCalendar.jdToLunar(it) }.map { Triple(it.year, it.month, it.isLeap) }.distinct()
        fun name(m: Int, leap: Boolean) = lunarMonthName(m) + if (leap) " nhuận" else ""
        val years = parts.map { it.first }.distinct()
        if (years.size == 1) {
            return "Tháng ${parts.joinToString(" – ") { name(it.second, it.third) }} âm · ${CanChiCalculator.year(years[0]).label}"
        }
        return "Tháng " + years.joinToString(" – ") { y ->
            parts.filter { it.first == y }.joinToString(" – ") { name(it.second, it.third) } + " " + CanChiCalculator.year(y).label
        }
    }

    /**
     * Ngày mùng 1 Tết của "Tết năm nay" (nút trong bảng chọn tháng): nửa sau năm âm (từ tháng Bảy) là Tết sắp tới, nửa đầu là Tết vừa qua.
     */
    fun tetNear(todayJd: Int): Int {
        val l = LunarCalendar.jdToLunar(todayJd)
        val y = if (l.month >= 7) l.year + 1 else l.year
        return LunarCalendar.lunarMonthStartJd(y, 1, false) ?: Holidays.nextTet(todayJd).jd
    }

    /** Tên và dòng phụ của một ngày lễ (dùng chung cho thẻ "Sắp tới", tab Sự kiện, dải tóm tắt lịch tháng). */
    fun holidayLabel(h: Holiday): Pair<String, String> {
        val l = LunarCalendar.jdToLunar(h.jd)
        return when (h.kind) {
            Holiday.Kind.MUNG_MOT -> "Mùng 1 tháng ${lunarMonthName(l.month)}${if (l.isLeap) " nhuận" else ""}" to "Ngày Sóc"
            Holiday.Kind.RAM -> "Rằm tháng ${lunarMonthName(l.month)}${if (l.isLeap) " nhuận" else ""}" to if (l.month == 10) "Tết Hạ Nguyên" else "Ngày Vọng"
            Holiday.Kind.TET -> when (h.name) {
                "Tết Nguyên Đán" -> "Tết ${CanChiCalculator.year(l.year).label}" to "Tết Nguyên Đán"
                "Mùng 2 Tết" -> h.name to "Tết mẹ"
                "Mùng 3 Tết" -> h.name to "Tết thầy"
                else -> h.name to "Lễ âm lịch"
            }
            Holiday.Kind.LUNAR_FESTIVAL -> when {
                h.name == "Khai hạ" -> "Mùng 7 · Khai hạ" to "Lễ âm lịch"
                h.name == "Vía Thần Tài" -> "Mùng 10 · Vía Thần Tài" to "Lễ âm lịch"
                // Lễ rơi đúng ngày Rằm: gộp tên ("Rằm tháng Giêng · Tết Nguyên Tiêu"), thuộc loạt nhắc Rằm.
                h.monthly == Holiday.Kind.RAM -> "Rằm tháng ${lunarMonthName(l.month)}${if (l.isLeap) " nhuận" else ""} · ${h.name}" to "Lễ âm lịch"
                else -> h.name to "Lễ âm lịch"
            }
            Holiday.Kind.NATIONAL -> h.displayName to if (h.isPublicHoliday) "Nghỉ lễ" else "Ngày kỷ niệm"
            Holiday.Kind.OBSERVANCE -> h.displayName to "Ngày kỷ niệm"
        }
    }

}

/** Một ô lịch tháng: [inMonth] false là ngày của tháng kề (vẽ mờ, không chấm). */
data class MonthCell(val cell: WeekCell, val inMonth: Boolean)

/** Dải tóm tắt ngày đang chọn dưới lưới tháng (chưa theo tuổi): "Thứ Tư 9/12 · mùng 1 tháng Mười Một", "Ngày bình thường · Lễ…". */
data class DaySummaryText(val title: String, val lunar: String, val grade: Grade, val holiday: String?) {
    /** Dòng thứ hai khi chưa khai năm sinh. */
    val line: String get() = listOfNotNull("Ngày ${grade.label.lowercase()}", holiday).joinToString(" · ")
}

data class MonthPage(
    val year: Int, val month: Int,
    /** "Tháng 12, 2026". */
    val title: String,
    val subtitle: String,
    /** 42 ô, 6 hàng từ Thứ Hai của tuần chứa ngày 1. */
    val cells: List<MonthCell>,
    /** Hàng [i] (1..5) có ít nhất một ngày trong tháng: kẻ vạch phía trên hàng đó. */
    val ruleAbove: List<Boolean>,
)

object MonthPages {
    fun of(year: Int, month: Int): MonthPage {
        val first = LunarCalendar.jdFromDate(1, month, year)
        val start = WeekCells.weekStart(first)
        val cells = (0 until 6).flatMap { w -> WeekCells.of(start + w * 7) }.map { MonthCell(it, LunarCalendar.jdToDate(it.jd).month == month) }
        return MonthPage(
            year, month, "Tháng $month, $year", MonthText.lunarSubtitle(year, month), cells,
            (0 until 6).map { w -> w > 0 && cells.subList(w * 7, w * 7 + 7).any { it.inMonth } },
        )
    }

    /** Tháng dương trước/sau [year]/[month]: trả về (năm, tháng). */
    fun shift(year: Int, month: Int, by: Int): Pair<Int, Int> {
        val ym = year * 12 + (month - 1) + by
        return ym.floorDiv(12) to ym.mod(12) + 1
    }

    fun summary(jd: Int): DaySummaryText {
        val info = DayCalculator.of(jd)
        val hac = HoangDao.of(info).isHacDao
        val g = gradeOf(PurposeRules.apply(DayScorer.score(info, Purpose.TOT_XAU_CHUNG), info).percentage.roundToInt(), hac)
        val l = info.lunar
        val leap = if (l.isLeap) " nhuận" else ""
        val lunar = when (l.day) {
            1 -> "mùng 1 tháng ${lunarMonthName(l.month)}$leap"
            15 -> "Rằm tháng ${lunarMonthName(l.month)}$leap"
            else -> "${l.day} tháng ${lunarMonthName(l.month)}$leap âm"
        }
        val holiday = Holidays.between(jd, jd)
            .firstOrNull { it.kind != Holiday.Kind.RAM && it.kind != Holiday.Kind.MUNG_MOT }
            ?.let { MonthText.holidayLabel(it).first }
        return DaySummaryText("${WEEKDAY_NAMES[weekdayIndex(jd)]} ${info.solar.day}/${info.solar.month}", lunar, g, holiday)
    }
}
