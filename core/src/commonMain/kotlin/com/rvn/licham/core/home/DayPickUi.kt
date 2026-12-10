package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.LunarDate
import com.rvn.licham.core.pick.Person
import com.rvn.licham.core.pick.Picks
import com.rvn.licham.core.score.Purpose

/**
 * Bảng chọn ngày của Chi tiết ngày và "Xem một ngày" (DatePickerSheet Android): lưới tháng dương có ngày âm và chấm theo việc,
 * hoặc nhập ngày âm (ngày, tháng, năm, tháng nhuận).
 */
object DayPickUi {
    private val NAMES = listOf("Giêng", "Hai", "Ba", "Tư", "Năm", "Sáu", "Bảy", "Tám", "Chín", "Mười", "Mười Một", "Chạp")

    fun lunarMonthName(m: Int): String = NAMES.getOrElse(m - 1) { "$m" }

    /** Ô đầu lưới (Thứ Hai của tuần chứa mùng 1 dương). Lưới 6 tuần. */
    fun gridStart(year: Int, month: Int): Int = WeekCells.weekStart(LunarCalendar.jdFromDate(1, month, year))

    /** "Tháng 12, 2026" và dòng âm "Tháng Mười – Mười Một âm". */
    fun monthTitle(year: Int, month: Int): String = "Tháng $month, $year"

    fun monthLunar(year: Int, month: Int): String {
        val first = LunarCalendar.jdFromDate(1, month, year)
        val a = LunarCalendar.jdToLunar(first)
        val b = LunarCalendar.jdToLunar(LunarCalendar.jdFromDate(1, if (month == 12) 1 else month + 1, if (month == 12) year + 1 else year) - 1)
        return if (a.month == b.month) "Tháng ${lunarMonthName(a.month)} âm" else "Tháng ${lunarMonthName(a.month)} – ${lunarMonthName(b.month)} âm"
    }

    /** Chữ âm nhỏ dưới ngày: mùng 1 ghi cả tháng ("1/11"). */
    fun lunarCell(jd: Int): String = LunarCalendar.jdToLunar(jd).let { if (it.day == 1) "${it.day}/${it.month}" else "${it.day}" }

    /**
     * Chấm theo việc cho [count] ngày từ [from]: 1 tốt (xanh), -1 nên tránh (đỏ), 0 không chấm. Cùng tiêu chí với "Ngày gần đó tốt hơn";
     * việc giấy tờ bỏ Thứ Bảy, Chủ nhật.
     */
    fun marks(purposeCode: String, year: Int?, from: Int, count: Int, today: Int): List<Int> {
        val purpose = Purpose.ofCode(purposeCode)
        val persons = listOfNotNull(year?.let { Person("", it) })
        val prof = Picks.profile(purpose)
        return (from until from + count).map { j ->
            val pd = Picks.dayAt(purpose, persons, j, today, null)
            when {
                pd.avoid || pd.grade == Grade.XAU -> -1
                pd.good && !(prof.officeDays && pd.weekend) -> 1
                else -> 0
            }
        }
    }

    fun marksNote(purposeCode: String, year: Int?): String {
        val p = Purpose.ofCode(purposeCode)
        return "Chấm xanh: ngày tốt cho việc ${p.shortName.lowercase()}" + (year?.let { " (theo tuổi ${CanChiCalculator.year(it).label})" } ?: "") + ". Chấm đỏ: nên tránh."
    }

    /** Tháng nhuận của năm âm, 0 nếu không có. */
    fun leapMonth(year: Int): Int = LunarCalendar.leapMonthOf(year) ?: 0

    /** Ngày dương (jd) của ngày âm đã nhập; null khi tháng thiếu không có ngày đó. */
    fun lunarJd(year: Int, month: Int, day: Int, leap: Boolean): Int? =
        LunarCalendar.lunarToSolar(LunarDate(year, month, day, leap && leapMonth(year) == month))?.let { LunarCalendar.jdFromDate(it) }

    /** Dòng dưới ô nhập âm: "= Thứ Hai, 1/2/2027 dương lịch" hoặc báo tháng thiếu. */
    fun lunarLine(year: Int, month: Int, day: Int, leap: Boolean): String =
        lunarJd(year, month, day, leap)?.let { j -> LunarCalendar.jdToDate(j).let { "= ${WEEKDAY_NAMES[weekdayIndex(j)]}, ${it.day}/${it.month}/${it.year} dương lịch" } }
            ?: "Tháng này không có ngày $day (tháng thiếu)."

    fun yearLabel(year: Int): String = "$year ${CanChiCalculator.year(year).label}"
}
