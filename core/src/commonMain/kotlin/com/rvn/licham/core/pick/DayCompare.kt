package com.rvn.licham.core.pick

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.home.WEEKDAY_NAMES

/**
 * So 2–5 ngày dự định (PLAN-8-DIEM CN6): các ngày nhà đã có (lời gợi ý theo việc, [hint]) xếp hạng theo việc và tuổi đang xét,
 * mỗi ngày một mức và lý do, ngày xung tuổi ghi rõ và xếp cuối, kèm một câu kết "Nên chọn ngày …, vì …".
 *
 * Thứ tự nhóm (cùng luật chấm với danh sách ngày, [Explain] và [Picks.day]):
 * 1. Ngày Tốt trở lên, năm không phạm tuổi;
 * 2. Ngày dùng được (Bình thường sạch, hoặc dùng được nếu làm theo điều kiện), năm không phạm;
 * 3. Ngày Tốt hoặc dùng được nhưng rơi vào năm phạm tuổi (Kim Lâu cô dâu; gia chủ phạm Kim Lâu, Hoang Ốc, Tam Tai);
 * 4. Ngày cần cân nhắc (bị hạ mức, có lưu ý, ít sao tốt; việc ở cơ quan mà rơi vào Thứ Bảy, Chủ nhật);
 * 5. Ngày phạm ngày kỵ của việc;
 * 6. Ngày xung tuổi (lục xung, bảng tuổi xung): luôn xếp cuối trong các ngày chưa qua;
 * 7. Ngày đã qua.
 * Trong một nhóm: mức cao hơn, hợp tuổi từng người hơn, ít lưu ý hơn, có giờ tốt trong khung, cuối tuần (việc đông khách), sớm hơn.
 * Câu kết nói đúng tiêu chí đầu tiên làm ngày nhất hơn ngày nhì; hai ngày ngang hẳn thì nói ngang nhau, không phán bừa.
 */
object DayCompare {
    const val MAX = 5

    /**
     * CN-f: dòng giải thích dưới tiêu đề bảng so, lời theo việc (trước đây lời của việc cưới dùng cho mọi việc).
     * Cưới: ngày nhà gái đề xuất, nhà hàng còn trống; việc nhà: ngày nhà mình dự định, ngày thợ hẹn…
     */
    fun hint(purpose: Purpose): String = when (purpose) {
        Purpose.CUOI_HOI -> "Ngày nhà gái đề xuất, ngày nhà hàng còn trống…"
        Purpose.DINH_HON -> "Ngày hai nhà bàn, ngày họ hàng tiện đến…"
        Purpose.DONG_THO -> "Ngày nhà mình dự định, ngày thợ hẹn khởi công…"
        Purpose.NHAP_TRACH -> "Ngày nhà mình dự định, ngày nhà mới xong…"
        Purpose.MUA_NHA_DAT -> "Ngày nhà mình dự định, ngày bên bán hẹn ký…"
        Purpose.KHAI_TRUONG -> "Ngày cửa hàng dự định mở, ngày khách quen tiện đến…"
        Purpose.KY_HOP_DONG -> "Ngày hai bên hẹn ký…"
        Purpose.MUA_XE -> "Ngày bên bán hẹn giao xe…"
        Purpose.NHAN_CONG -> "Ngày nơi làm hẹn nhận việc…"
        Purpose.DANG_KY_GIAY_TO -> "Ngày bạn định đi làm giấy tờ…"
        Purpose.XUAT_HANH -> "Ngày bạn định lên đường…"
        Purpose.SANG_CAT -> "Ngày gia đình dự định, ngày thầy hoặc thợ hẹn…"
        Purpose.DAT_BEP -> "Ngày nhà mình dự định, ngày thợ hẹn sửa bếp…"
        Purpose.KE_GIUONG -> "Ngày nhà mình dự định, ngày giường mới về…"
        Purpose.LAP_BAN_THO, Purpose.DOI_BAN_THO, Purpose.CUNG_SAO_GIAI_HAN, Purpose.CUU_MANG, Purpose.YEM_TRAN -> "Ngày nhà mình dự định làm lễ…"
        else -> "Ngày nhà mình dự định…"
    }

    /** CN-f: câu kết khi các ngày ngang nhau, theo việc (cưới: tiện cho nhà hàng, khách mời). */
    fun tieTail(purpose: Purpose): String = when (purpose) {
        Purpose.CUOI_HOI -> "Chọn ngày nào tiện cho nhà hàng, khách mời."
        Purpose.DINH_HON -> "Chọn ngày nào tiện cho hai nhà."
        Purpose.KHAI_TRUONG -> "Chọn ngày nào tiện cho cửa hàng, khách quen."
        Purpose.KY_HOP_DONG, Purpose.NHAN_CONG, Purpose.DANG_KY_GIAY_TO, Purpose.MUA_XE -> "Chọn ngày nào tiện cho công việc."
        Purpose.XUAT_HANH -> "Chọn ngày nào tiện cho chuyến đi."
        else -> "Chọn ngày nào tiện cho nhà mình."
    }

    /** CN-f: vì sao ngày trong tuần kém hơn (việc đông người): cưới, khai trương có khách; việc khác là người nhà khó thu xếp. */
    private fun weekdayWhy(purpose: Purpose): String = when (purpose) {
        Purpose.CUOI_HOI, Purpose.DINH_HON, Purpose.KHAI_TRUONG, Purpose.NHAP_TRACH -> "khách khó đến hơn"
        else -> "người nhà khó thu xếp hơn"
    }

    enum class Group { GOOD, USABLE, YEAR, WEAK, TABOO, CLASH, PAST }

    data class Row(
        val e: DayExplain,
        val group: Group,
        /** "Xung tuổi cô dâu (Tý–Ngọ)"; null nếu không xung. */
        val clash: String?,
        /** Lý do ngắn hiện dưới mức. */
        val why: String,
        /** "Đón dâu: 7h–9h (giờ Thìn)"; null nếu ngày nên tránh. */
        val hours: String?,
    ) {
        val day: PickDay get() = e.day
    }

    data class Result(val purpose: Purpose, val rows: List<Row>, /** Câu kết; null khi chưa đủ 2 ngày. */ val verdict: String?)

    private fun clashOf(d: PickDay): String? = d.avoidReason?.split(", ")?.firstOrNull { isAgeClash(it) }

    /** "xung tuổi" hay "khắc tuổi" (bảng tuổi xung có tuổi bị can khắc mà không lục xung). */
    private fun clashWord(r: Row): String = if (r.clash?.startsWith("Xung") == true) "xung tuổi" else "khắc tuổi"

    private fun groupOf(d: PickDay, today: Int, prof: Picks.Profile): Group = when {
        d.jd <= today -> Group.PAST
        clashOf(d) != null -> Group.CLASH
        d.avoid -> Group.TABOO
        prof.officeDays && d.weekend -> Group.WEAK
        (d.good || d.usable) && d.yearBad -> Group.YEAR
        d.good -> Group.GOOD
        d.usable -> Group.USABLE
        else -> Group.WEAK
    }

    private fun hoursOk(d: PickDay) = d.hours.isNotEmpty() && !d.hoursOutside && d.tamHopFor == null
    private fun personSum(d: PickDay) = d.personGrades.sumOf { it.grade.ordinal }

    /**
     * Tiêu chí trong một nhóm, theo thứ tự; giá trị nhỏ hơn đứng trước. Ngày phải làm theo điều kiện (trùng tuổi: chọn giờ tam hợp,
     * thường rơi vào giờ khó làm lễ) đứng sau ngày không cần điều kiện.
     */
    private fun keys(d: PickDay, prof: Picks.Profile): List<Int> = listOf(
        if (d.conditions.isNotEmpty()) 1 else 0,
        // Ngày chỉ dùng được giờ Nhật Phá hạ một bậc như ô gợi ý ([Picks.rankGrade], CN-c). Kim Lâu theo cách tính tuổi nhà đã chọn
        // nằm ở nhóm YEAR (năm phạm), không còn tiêu chí riêng cho Đông Chí.
        -Picks.rankGrade(d),
        -personSum(d),
        if (d.hoursPha) 1 else 0,
        d.warns.size + (if (d.demoted) 1 else 0),
        if (hoursOk(d)) 0 else 1,
        if (prof.weekendFilter && !prof.officeDays && !d.weekend) 1 else 0,
    )

    fun rank(purpose: Purpose, persons: List<Person>, jds: List<Int>, today: Int, female: Boolean? = null): Result {
        val prof = Picks.profile(purpose)
        val rows = jds.distinct().map { jd ->
            val e = Explain.of(purpose, persons, jd, today, female)
            val d = e.day
            val g = groupOf(d, today, prof)
            Row(e, g, clashOf(d), why(e, g, prof), hoursText(d, prof, g))
        }.sortedWith(
            compareBy<Row> { it.group.ordinal }.thenComparator { a, b ->
                keys(a.day, prof).zip(keys(b.day, prof)).firstOrNull { (x, y) -> x != y }?.let { (x, y) -> x.compareTo(y) } ?: 0
            }.thenBy { it.day.jd },
        )
        return Result(purpose, rows, if (rows.size < 2) null else verdict(purpose, persons, rows, prof))
    }

    private fun hoursText(d: PickDay, prof: Picks.Profile, g: Group): String? = when {
        g == Group.PAST || g == Group.CLASH || g == Group.TABOO -> null
        d.hours.isEmpty() -> "${prof.hoursLabel}: " + (if (d.hoursPha) noHoursFor(d, prof) else "chưa có giờ hợp tuổi trong khung ${prof.windowText}")
        else -> "${prof.hoursLabel}: ${clockHours(d.hours)}" + (hoursAside(d, prof)?.let { ", $it" } ?: "")
    }

    /** Điều làm ngày chỉ ở mức cân nhắc, nói ngắn: "chỉ xếp Bình thường vì trực Bế, sao Dực (28 tú)". */
    private fun weakText(d: PickDay, prof: Picks.Profile): String = when {
        prof.officeDays && d.weekend -> "Thứ Bảy, Chủ nhật cơ quan nghỉ"
        d.capNote != null -> "chỉ xếp Bình thường vì ${d.capNote!!.replaceFirstChar { it.lowercase() }}"
        d.warns.isNotEmpty() -> "có điều cần lưu ý: ${d.warns.first()}"
        else -> "ngày ít sao tốt"
    }

    private fun why(e: DayExplain, g: Group, prof: Picks.Profile): String {
        val d = e.day
        val per = d.personGrades.takeIf { it.size == 2 && it[0].grade != it[1].grade }?.joinToString(", ") { "${it.role.lowercase()} ${it.grade.label}" }
        return when (g) {
            Group.PAST -> "Ngày này đã qua"
            Group.CLASH -> listOfNotNull(clashOf(d), d.avoidReason?.split(", ")?.filter { !isAgeClash(it) }?.takeIf { it.isNotEmpty() }?.joinToString(", "))
                .joinToString(", ") + ". Nên bỏ ngày này"
            Group.TABOO -> e.bads.first()
            Group.WEAK -> weakText(d, prof).replaceFirstChar { it.uppercase() }
            Group.YEAR -> listOfNotNull(d.reason, yearText(e)).joinToString(" · ")
            Group.USABLE -> if (d.conditions.isNotEmpty()) "Dùng được nếu ${d.conditions.joinToString("; ")}" else "Không xung tuổi, không phạm ngày kỵ"
            Group.GOOD -> listOfNotNull(d.reason, per).joinToString(" · ")
        }
    }

    /** "năm Kim Lâu của cô dâu" / "năm Hoang Ốc của gia chủ" (mượn tuổi: "của người đứng lễ"). */
    private fun yearText(e: DayExplain): String =
        if (e.purpose == Purpose.CUOI_HOI) "năm Kim Lâu của cô dâu"
        else "${e.day.yearTag?.replaceFirstChar { it.lowercase() }} của ${if (e.day.leader != null) "người đứng lễ" else "gia chủ"}"

    /** "Thứ Bảy 12/12/2026 (Mùng 3 tháng Mười Một)". */
    fun dayName(d: PickDay): String = "${WeddingSchedule.dateText(d.jd)} (${lunarWords(d.lunar)})"

    /** "ngày 12/12". */
    private fun short(d: PickDay): String = "ngày ${d.solar.day}/${d.solar.month}"

    private fun grades(d: PickDay) = d.personGrades.joinToString(", ") { "${it.role.lowercase()} ${it.grade.label}" }

    /** Điều làm ngày [b] kém hơn ngày [a] (cùng hay khác nhóm). */
    private fun lack(a: Row, b: Row, prof: Picks.Profile): String? {
        val purpose = a.e.purpose
        val x = a.day; val y = b.day
        if (a.group != b.group) return when (b.group) {
            Group.CLASH -> "${short(y)} ${b.clash!!.replaceFirstChar { it.lowercase() }}"
            Group.TABOO -> "${short(y)} phạm ${y.avoidReason}"
            Group.PAST -> "${short(y)} đã qua"
            Group.YEAR -> "${short(y)} rơi vào ${yearText(b.e)}"
            Group.WEAK -> if (prof.officeDays && y.weekend) "${short(y)} là ngày cơ quan nghỉ" else "${short(y)} ${weakText(y, prof)}"
            Group.USABLE -> "${short(y)} chỉ ở mức ${b.e.verdict}"
            Group.GOOD -> null
        }
        val kx = keys(x, prof); val ky = keys(y, prof)
        return when (kx.zip(ky).indexOfFirst { (p, q) -> p != q }) {
            0 -> "${short(y)} chỉ dùng được nếu ${y.conditions.joinToString("; ")}"
            1 -> if (y.hoursPha && y.grade == x.grade) "${short(y)} chưa có giờ hợp tuổi (giờ ${y.phaOnly?.label} xung với ngày)" else "${short(y)} chỉ ${y.grade.label}"
            2 -> "${short(y)} hợp tuổi kém hơn (${grades(y)}; ${short(x)}: ${grades(x)})"
            3 -> "${short(y)} chưa có giờ hợp tuổi (giờ ${y.phaOnly?.label} xung với ngày)"
            4 -> "${short(y)} ${weakText(y, prof)}"
            5 -> if (y.hours.isEmpty()) "${short(y)} không có giờ hợp tuổi trong khung ${prof.windowText}" else "${short(y)} chỉ có giờ ngoài khung ${prof.windowText}"
            6 -> "${short(y)} là ${WEEKDAY_NAMES[y.weekday]}, ${weekdayWhy(purpose)}"
            else -> null
        }
    }

    /** "có giờ đón dâu", "có giờ tốt", "có giờ nhập trạch". */
    private fun hourWord(prof: Picks.Profile) = "có giờ " + prof.hoursLabel.lowercase().removePrefix("giờ ").trim()

    /** Điểm mạnh của ngày nhất, nói ngắn: mức, quan hệ tuổi, giờ; cuối tuần chỉ nói khi có ngày khác không phải cuối tuần. */
    private fun strength(r: Row, rows: List<Row>, persons: List<Person>, prof: Picks.Profile): String {
        val d = r.day
        return buildList {
            add("ngày ${if (r.group == Group.GOOD) d.grade.label else r.e.verdict}")
            if (persons.isNotEmpty()) add(if (persons.size == 2) "không xung tuổi hai người" else "không xung tuổi ${CanChiCalculator.year(persons.first().year).label}")
            if (r.group == Group.USABLE && prof.tier == Picks.Tier.MAJOR) add("không phạm ngày kỵ")
            if (hoursOk(d)) add("${hourWord(prof)} ${hr(d.hours.first())}")
            if (prof.weekendFilter && !prof.officeDays && d.weekend && rows.any { !it.day.weekend }) add("rơi vào cuối tuần")
        }.joinToString(", ")
    }

    private fun better(a: Row): String =
        a.e.better.take(2).takeIf { it.isNotEmpty() }?.let { l -> " Ngày tốt gần đó: ${l.joinToString(", ") { dayName(it) }}." } ?: " Nên xem thêm danh sách ngày tốt."

    private fun verdict(purpose: Purpose, persons: List<Person>, rows: List<Row>, prof: Picks.Profile): String {
        val a = rows[0]; val b = rows[1]
        val what = PurposeCatalog.label(purpose).lowercase()
        val clashes = rows.filter { it.group == Group.CLASH }
        val clashTail = when {
            clashes.isEmpty() -> ""
            clashes.size == 1 -> " ${short(clashes[0].day).replaceFirstChar { it.uppercase() }} ${clashWord(clashes[0])}, nên bỏ."
            else -> " Các ngày ${clashes.joinToString(", ") { "${it.day.solar.day}/${it.day.solar.month}" }} " +
                (if (clashes.all { clashWord(it) == "xung tuổi" }) "xung tuổi" else "xung, khắc tuổi") + ", nên bỏ."
        }
        val main = when (a.group) {
            Group.GOOD, Group.USABLE -> {
                val l = lack(a, b, prof)
                // Việc trọng đại chỉ gợi ý ngày Tốt: ngày nhất chỉ Bình thường thì nói thật và chỉ thêm ngày Tốt gần đó.
                val weakTop = a.group == Group.USABLE && prof.tier == Picks.Tier.MAJOR
                val head = if (weakTop) "Các ngày này chưa có ngày Tốt. Nếu phải chọn trong số này, nên chọn " else "Nên chọn "
                if (l == null) {
                    // Ngang hẳn ở mọi tiêu chí: không phán, để nhà chọn theo việc khác.
                    val tie = rows.takeWhile { it.group == a.group && lack(a, it, prof) == null }
                    (if (weakTop) "Các ngày này chưa có ngày Tốt. " else "") +
                        "Các ngày ${tie.joinToString(", ") { "${it.day.solar.day}/${it.day.solar.month}" }} ngang nhau (${strength(a, rows, persons, prof)}). " +
                        tieTail(purpose) + (if (weakTop) better(a) else "")
                } else "$head${dayName(a.day)}, vì ${strength(a, rows, persons, prof)}; còn $l." + (if (weakTop) better(a) else "")
            }
            Group.YEAR -> "Nên chọn ${dayName(a.day)} nếu nhà vẫn làm trong năm này: ${yearText(a.e)}, " +
                (if (purpose == Purpose.CUOI_HOI) "nhiều nhà vẫn cưới và làm lễ hóa giải, nên hỏi người lớn." else "dân gian thường mượn tuổi người khác đứng ra làm.") +
                (lack(a, b, prof)?.let { " Còn $it." } ?: "")
            else -> "Chưa có ngày nào thật hợp cho $what trong các ngày này. Đỡ nhất là ${dayName(a.day)}: ${a.why.substringBefore(". Nên bỏ").replaceFirstChar { it.lowercase() }}." + better(a)
        }
        return main + clashTail
    }

    /** Bảng so bằng chữ (gửi cho gia đình, mẫu đầu ra, kiểm thử). */
    fun text(r: Result, persons: List<Person>): String = buildString {
        appendLine("SO CÁC NGÀY DỰ ĐỊNH: ${PurposeCatalog.label(r.purpose).uppercase()}")
        appendLine(DaySlip.ages(persons).joinToString(", "))
        r.rows.forEachIndexed { i, row ->
            appendLine("${i + 1}. ${dayName(row.day)}: ${row.e.verdict}")
            appendLine("   ${row.why}")
            row.hours?.let { appendLine("   $it") }
        }
        r.verdict?.let { appendLine(); appendLine(it) }
        appendLine(DaySlip.FOOT)
        append("Lịch Âm")
    }.replace("⁠", "")
}
