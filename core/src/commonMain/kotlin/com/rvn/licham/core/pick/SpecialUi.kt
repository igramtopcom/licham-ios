package com.rvn.licham.core.pick

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.day.XuatHanhDirections
import com.rvn.licham.core.home.Grade
import com.rvn.licham.core.home.WEEKDAY_NAMES
import com.rvn.licham.core.score.YearAgeChecks
import com.rvn.licham.core.tuvi.SAO_REF
import com.rvn.licham.core.tuvi.SaoHan
import com.rvn.licham.core.tuvi.SaoNature

/**
 * Chữ dựng sẵn cho ba chế độ riêng của Xem ngày tốt trên iOS (PickDaysSpecial Android): Cúng sao giải hạn, Xuất hành đầu năm,
 * Thi cử – Phỏng vấn. Giao diện chỉ việc xếp chữ, cùng câu chữ với Android.
 */
object SpecialUi {
    /** "Thứ Bảy 12/12/2026 (ngày mai)". */
    fun dayTitle(jd: Int, today: Int): String = LunarCalendar.jdToDate(jd).let { s ->
        val rel = when (jd - today) { 0 -> " (hôm nay)"; 1 -> " (ngày mai)"; else -> "" }
        "${WEEKDAY_NAMES[((jd % 7) + 7) % 7]} ${s.day}/${s.month}/${s.year}$rel"
    }

    fun lunarLine(jd: Int): String = lunarWords(LunarCalendar.jdToLunar(jd))

    // ───────── Cúng sao giải hạn ─────────

    /**
     * [state]: 0 cần thêm tuổi, 1 cần chọn nam / nữ, 2 đủ. [tone]: 0 sao tốt, 1 trung bình, 2 cần lưu ý.
     * [gieng]: ngày dâng sao đầu năm (null nếu đã có trong [monthly]); [giengTitle], [giengText], [giengNote] đi kèm.
     */
    class Star(
        val kicker: String, val state: Int, val intro: String,
        val title: String, val nature: String, val tone: Int, val who: String, val monthlyLine: String,
        val monthly: List<Int>, val monthlyEmpty: String?,
        val gieng: Int?, val giengTitle: String, val giengText: String, val giengNote: String?,
        val ref: String?, val switchLabel: String,
    )

    fun star(birthYear: Int?, female: Boolean?, today: Int): Star {
        val ly = LunarCalendar.jdToLunar(today).year
        val kicker = "SAO HẠN NĂM ${CanChiCalculator.year(ly).label.uppercase()}"
        if (birthYear == null || birthYear <= 0) return Star(kicker, 0, "Thêm tuổi để biết năm nay bạn gặp sao nào và ngày cúng hằng tháng.",
            "", "", 0, "", "", emptyList(), null, null, "", "", null, null, "")
        if (female == null) return Star(kicker, 1, "Sao hạn tính theo tuổi và giới tính. Bạn xem cho nam hay nữ?",
            "", "", 0, "", "", emptyList(), null, null, "", "", null, null, "")
        val sao = SaoHan.of(birthYear, ly, female)
        val nat = sao.natureFor(female)
        val age = YearAgeChecks.lunarAge(birthYear, ly)
        val monthly = SaoHan.nextDates(birthYear, female, today, 2).filter { it.second == sao }.map { it.first }
        val ny = if ((SaoHan.ramGieng(ly) ?: 0) > today) ly else ly + 1
        val s2 = SaoHan.of(birthYear, ny, female)
        val gj = SaoHan.dayInGieng(s2, ny)?.takeIf { it !in monthly }
        val nyName = CanChiCalculator.year(ny).label
        var note: String? = null
        if (gj != null) {
            val ram = SaoHan.ramGieng(ny)
            val inFestival = LunarCalendar.jdToLunar(gj).day in 8..15
            if (ram != null) {
                val a = LunarCalendar.jdToDate(ram - 7); val b = LunarCalendar.jdToDate(ram)
                note = (if (inFestival) "Ngày này đúng dịp lễ chung ở chùa" else "Hoặc dự lễ chung ở chùa") +
                    ": mùng 8 – Rằm tháng Giêng (${a.day}/${a.month} – ${b.day}/${b.month}/${b.year})."
            }
        }
        val ref = SAO_REF[sao]?.let { (dir, candles, color) ->
            "Hướng ${dir.lowercase()}, $candles ngọn nến, bài vị màu $color. Mỗi nơi có thể khác, nên hỏi nhà chùa hoặc người lớn."
        }
        return Star(
            kicker, 2, "", "Sao ${sao.label}", nat.label, when (nat) { SaoNature.TOT -> 0; SaoNature.VUA -> 1; SaoNature.CAN -> 2 },
            "${CanChiCalculator.year(birthYear).label} $birthYear · ${if (female) "nữ" else "nam"} · $age tuổi mụ",
            "Cúng hằng tháng: tối ${if (sao.day <= 10) "mùng " else ""}${sao.day} âm lịch",
            monthly, if (monthly.isEmpty()) "Năm ${CanChiCalculator.year(ly).label} không còn ngày cúng của sao ${sao.label}." else null,
            gj, "Dâng sao đầu năm $nyName",
            if (s2 != sao) "Năm $nyName bạn gặp sao ${s2.label}. Ngày dâng sao:" else "Ngày dâng sao trong tháng Giêng:", note,
            ref, "Đổi sang ${if (female) "nam" else "nữ"}",
        )
    }

    // ───────── Xuất hành đầu năm ─────────

    /** Một ngày Tết: [hours] các dòng giờ (chữ, đậm hay không). */
    class Tet(
        val jd: Int, val label: String, val title: String, val verdict: String, val grade: Grade, val usable: Boolean, val why: String?,
        val hours: List<String>, val hoursStrong: List<Boolean>, val good: String?, val avoid: String?,
    )

    class TetBlock(val kicker: String, val intro: String, val sameAvoid: String?, val days: List<Tet>)

    /** Null khi ngoài dịp (100 ngày trước Tết đến mùng 7). */
    fun tet(persons: List<Person>, today: Int): TetBlock? {
        val ly = TetTravel.upcoming(today) ?: return null
        val days = TetTravel.days(ly, persons, today)
        val sameAvoid = days.map { it.avoidDir }.distinct().singleOrNull()
        return TetBlock(
            "XUẤT HÀNH ĐẦU NĂM ${CanChiCalculator.year(ly).label.uppercase()}",
            "Chọn giờ đẹp và hướng tốt để ra khỏi nhà lần đầu trong năm. Mùng 1 tính từ giờ Tý đêm giao thừa (23h).",
            sameAvoid?.let { "Cả ${days.size} ngày nên tránh hướng $it." },
            days.map { t ->
                val d = t.day
                val (v, why) = verdictOf(d)
                val lines = mutableListOf<Pair<String, Boolean>>()
                val ordered = t.bestHours + (d.hours - t.bestHours.toSet())
                when {
                    d.hours.isEmpty() -> lines += "Giờ tốt: không có giờ hợp tuổi" to false
                    why != null -> lines += ("Nếu phải đi, chọn giờ: " + clockHours(ordered)) to false
                    else -> {
                        val rest = d.hours - t.bestHours.toSet()
                        if (t.bestHours.isNotEmpty()) lines += ("Giờ tốt nhất: " + clockHours(t.bestHours)) to true
                        if (rest.isNotEmpty()) lines += ((if (t.bestHours.isEmpty()) "Giờ tốt: " else "Giờ tốt khác: ") + clockHours(rest)) to false
                    }
                }
                val good = listOf("Hỷ Thần" to t.hyThan, "Tài Thần" to t.taiThan)
                    .filter { (_, dir) -> t.avoidDir == null || !XuatHanhDirections.sameDirection(dir, t.avoidDir) }
                Tet(
                    d.jd, t.label, dayTitle(d.jd, today), v, d.grade, d.usable, why?.let { "Lý do: $it" },
                    lines.map { it.first }, lines.map { it.second },
                    good.takeIf { it.isNotEmpty() }?.let { g -> "Hướng tốt: " + g.joinToString(", ") { (n, dir) -> "$dir ($n)" } },
                    if (sameAvoid == null) t.avoidDir?.let { "Nên tránh hướng: $it" } else null,
                )
            },
        )
    }

    // ───────── Thi cử – Phỏng vấn ─────────

    class Exam(
        val jd: Int, val title: String, val lunar: String, val verdict: String, val grade: Grade, val usable: Boolean, val why: String?,
        val hours: String, val good: String, val avoid: String?, val prayJd: Int?,
    )

    fun exams(jds: List<Int>, persons: List<Person>, today: Int): List<Exam> = jds.map { jd ->
        val ck = Exams.check(jd, persons, today)
        val d = ck.day
        val (v, why) = verdictOf(d)
        Exam(
            d.jd, dayTitle(d.jd, today), lunarWords(d.lunar) + " · ngày ${Exams.canChiDay(d.jd)}", v, d.grade, d.usable,
            why?.let { "Lý do: $it" },
            if (d.hours.isEmpty()) "Giờ đi: không có giờ hợp tuổi trong giờ hành chính" else "Giờ đi: " + clockHours(d.hours),
            "Hướng tốt: ${ck.hyThan} (Hỷ Thần)", ck.avoidDir?.let { "Nên tránh hướng: $it" }, ck.prayDay?.jd,
        )
    }
}
