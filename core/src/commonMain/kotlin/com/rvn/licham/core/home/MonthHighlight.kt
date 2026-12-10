package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import kotlin.math.roundToInt

/** Ngày tô của tháng dương [month]/[year]: [days] tối đa 5 ngày Tốt (từ hôm nay), [past] khi cả tháng đã qua. */
data class MonthMarks(val days: Set<Int>, val past: Boolean)

/**
 * "Tô ngày tốt" trên lịch tháng và dòng theo tuổi ở dải tóm tắt (Android CalendarStrip.kt): dùng chung với iOS.
 */
object MonthHighlight {
    /** (tên chip, mã việc): việc người lớn tuổi hay xem ngày. Tên chip khớp tên màn Xem ngày mở ra. */
    val PURPOSES: List<List<String>> = listOf(listOf("Đi lễ, cầu an", "CUU_MANG"), listOf("Cúng sao", "CUNG_SAO_GIAI_HAN"), listOf("Xuất hành", "XUAT_HANH"))

    fun purpose(code: String): com.rvn.licham.core.score.Purpose = com.rvn.licham.core.score.Purpose.ofCode(code)

    /** Việc thờ cúng (đi lễ, cúng sao): ô tô và chip theo tông nâu đồng. */
    fun isWorship(code: String): Boolean = purpose(code) in com.rvn.licham.core.pick.Picks.WORSHIP

    fun marks(year: Int, month: Int, code: String, birthYear: Int, today: Int): MonthMarks =
        monthMarks(year, month, purpose(code), birthYear.takeIf { it > 0 }, today)

    fun has(m: MonthMarks, jd: Int): Boolean = jd in m.days
    fun sortedDays(m: MonthMarks): List<Int> = m.days.sorted()

    /** Dòng dưới hàng chip. [label] tên chip đang tô. */
    fun message(m: MonthMarks, label: String, code: String, birthYear: Int): String {
        val who = if (birthYear > 0) ", không xung tuổi ${CanChiCalculator.year(birthYear).label}" else ""
        val tint = if (isWorship(code)) "Ô nền vàng" else "Ô nền xanh"
        return when {
            m.past -> "Tháng này đã qua. Sang tháng sau để xem ngày tốt cho ${label.lowercase()}."
            m.days.isEmpty() -> "Từ hôm nay tới hết tháng chưa có ngày Tốt cho ${label.lowercase()}$who."
            else -> "$tint: ${m.days.size} ngày Tốt nhất cho ${label.lowercase()}$who, từ hôm nay tới hết tháng."
        }
    }

    /** Dòng của dải tóm tắt: "Ngày tốt · tuổi Ngọ: cân nhắc (ngày Tý xung Ngọ) · lễ · tốt cho đi lễ, cầu an". */
    fun summaryLine(jd: Int, birthYear: Int, markLabel: String?): String {
        val base = MonthPages.summary(jd)
        val ageLine = if (birthYear > 0) {
            val info = com.rvn.licham.core.day.DayCalculator.of(jd)
            val hac = com.rvn.licham.core.day.HoangDao.of(info).isHacDao
            val p = com.rvn.licham.core.score.Purpose.TOT_XAU_CHUNG
            val b = com.rvn.licham.core.calendar.SolarDate(birthYear, 7, 1)
            val ag = gradeOf(com.rvn.licham.core.score.PurposeRules.applyAge(com.rvn.licham.core.score.PurposeRules.apply(com.rvn.licham.core.score.DayScorer.score(info, p, b), info), info, b).percentage.roundToInt(), hac)
            "tuổi ${CanChiCalculator.year(birthYear).label}: ${ageWhy(info, birthYear, ag)}"
        } else null
        return listOfNotNull("Ngày ${base.grade.label.lowercase()}", ageLine, base.holiday, markLabel?.let { "tốt cho ${it.lowercase()}" }).joinToString(" · ")
    }

    /**
     * Thẻ "Ngày tô trên lịch tháng" ở màn Xem ngày: [monthMode] màn đang xem đúng tháng đó; [viewYear] tuổi màn đang xét (0 là không theo tuổi).
     */
    fun fromMonthBody(code: String, year: Int, month: Int, days: List<Int>, label: String, birthYear: Int, today: Int, monthMode: Boolean, viewYear: Int): String {
        val p = purpose(code)
        val who = if (birthYear > 0) ", không xung tuổi ${CanChiCalculator.year(birthYear).label}" else ""
        val far = days.filter { it > today + com.rvn.licham.core.pick.Picks.M1.days!! }
        val t = LunarCalendar.jdToDate(today)
        val span = if (t.year == year && t.month == month) "từ hôm nay tới hết tháng $month" else "trong tháng $month/$year"
        return listOfNotNull(
            "Đây là những ngày Tốt nhất cho ${label.lowercase()}$who, $span.",
            if (monthMode) "Danh sách bên dưới có đủ ngày tốt của tháng $month."
            else if (p == com.rvn.licham.core.score.Purpose.CUNG_SAO_GIAI_HAN || p == com.rvn.licham.core.score.Purpose.THI_CU) null
            else "Thẻ \"Ngày gần nhất nên làm\" chọn ngày gần nhất nên làm, không phải ngày tốt nhất, nên có thể khác ngày tô.",
            if (far.isNotEmpty() && !monthMode) "Ngày sau mốc 1 tháng tới: chạm ngày để xem." else null,
            when {
                birthYear > 0 && viewYear <= 0 -> "Màn này đang xem không theo tuổi, lịch tháng tô theo tuổi ${CanChiCalculator.year(birthYear).label}."
                birthYear > 0 && viewYear != birthYear -> "Màn này đang xem theo tuổi ${CanChiCalculator.year(viewYear).label}, lịch tháng tô theo tuổi ${CanChiCalculator.year(birthYear).label}."
                else -> null
            },
        ).joinToString(" ")
    }

    /**
     * Mốc mở màn Xem ngày từ lịch tháng: tháng đó trong kế hoạch ("m:<k>") khi việc này có chọn tháng và đang mở đầy đủ (thờ cúng luôn
     * đầy đủ); không thì mốc 1 tháng tới.
     */
    fun fromMonthRange(code: String, year: Int, month: Int, today: Int, full0: Boolean): String {
        val p = purpose(code)
        val prof = com.rvn.licham.core.pick.Picks.profile(p)
        val full = full0 || com.rvn.licham.core.pick.PickPages.freeAlways(p)
        val t = LunarCalendar.jdToDate(today)
        val k = year * 12 + month - (t.year * 12 + t.month)
        return if (full && prof.tier != com.rvn.licham.core.pick.Picks.Tier.MINOR && k in 0 until prof.planMonths) "m:$k" else com.rvn.licham.core.pick.Picks.M1.code
    }

    fun dayChip(jd: Int, today: Int): String {
        val s = LunarCalendar.jdToDate(jd)
        return (if (jd == today) "Hôm nay" else WEEKDAY_SHORT[weekdayIndex(jd)]) + " ${s.day}/${s.month}"
    }

    fun monthMarks(year: Int, month: Int, purpose: com.rvn.licham.core.score.Purpose, birthYear: Int?, today: Int): MonthMarks {
        val first = LunarCalendar.jdFromDate(1, month, year)
        val next = if (month == 12) LunarCalendar.jdFromDate(1, 1, year + 1) else LunarCalendar.jdFromDate(1, month + 1, year)
        if (next - 1 < today) return MonthMarks(emptySet(), past = true)
        val persons = birthYear?.let { listOf(com.rvn.licham.core.pick.Person("", it)) } ?: emptyList()
        val days = (maxOf(first, today) until next)
            .map { j -> com.rvn.licham.core.day.DayCalculator.of(j).let { info -> com.rvn.licham.core.pick.GoodDays.day(info, purpose, persons, j - today) to info } }
            .filter { (d, _) -> !d.excluded && d.grade.ordinal >= Grade.TOT.ordinal && d.conditions.isEmpty() }
            .sortedWith(compareBy({ (_, info) -> birthYear != null && com.rvn.licham.core.score.AgeCompatibility.of(info, birthYear).chiIsBad }, { (d, _) -> -d.pct }))
            .take(5).map { it.first.jd }.toSet()
        return MonthMarks(days, past = false)
    }

    fun ageWhy(info: com.rvn.licham.core.day.DayInfo, birthYear: Int, grade: Grade): String {
        val g = grade.label.lowercase()
        val c = com.rvn.licham.core.score.AgeCompatibility.of(info, birthYear)
        val d = info.canChiDay.chi.label
        val b = c.birth.chi.label
        val good = grade.ordinal >= Grade.TOT.ordinal
        val low = grade.ordinal <= Grade.KHONG_TOT.ordinal
        val bad = when (c.chiRelation) {
            "Lục xung" -> "ngày $d xung $b"
            "Tương hại" -> "ngày $d hại $b"
            "Tương hình" -> "ngày $d hình $b"
            "Tương phá" -> "ngày $d phá $b"
            "Tự hình" -> "ngày $d tự hình với $b"
            else -> null
        }
        return when {
            c.chiRelation == "Lục xung" -> "$g ($bad)"
            com.rvn.licham.core.score.PurposeRules.tableClash(info, birthYear) -> "$g (nằm trong bảng tuổi xung)"
            bad != null -> if (good) "$g, nhưng $bad" else "$g ($bad)"
            low && c.element == com.rvn.licham.core.score.AgeCompatibility.Element.KHAC_TUOI -> "$g (mệnh ngày khắc mệnh tuổi)"
            low && c.element == com.rvn.licham.core.score.AgeCompatibility.Element.TUOI_KHAC -> "$g (mệnh tuổi khắc mệnh ngày)"
            !low && c.chiRelation == "Tam hợp" -> "$g (ngày $d tam hợp $b)"
            !low && c.chiRelation == "Lục hợp" -> "$g (ngày $d hợp $b)"
            else -> g
        }
    }
}
