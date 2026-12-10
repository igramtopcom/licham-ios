package com.rvn.licham.core.pick

import com.rvn.licham.core.tuvi.HouseYears
import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.PurposeRules
import com.rvn.licham.core.score.YearAgeChecks

/**
 * Phiếu ngày (PLAN-8-DIEM CN5): một tờ dọc để gửi Zalo hoặc in, mang đi hỏi thầy, gửi nhà gái.
 * Gồm: tên việc, tuổi được xét (chỉ can chi và năm sinh âm, không tên, không địa chỉ), 3 ngày nên chọn trong mốc đang xem
 * (ngày dương, ngày âm, thứ, mức, lý do ngắn, giờ tốt), các năm âm của những ngày đó (cưới, làm nhà), lịch cả đám khi đã chọn
 * ngày cưới, những gì app đã xét và chưa xét, câu "để tham khảo".
 *
 * Chọn ngày giống màn: ngày đầu là ngày ở ô gợi ý ([Picks.picks] cho việc trọng đại, [Picks.nearestPicks] cho việc khác),
 * rồi các ngày tốt kế tiếp theo cùng thứ tự; các ngày cách nhau ít nhất [GAP] ngày để là lựa chọn thật (mốc 7 ngày thì nới).
 * Chữ dùng chung cho ảnh ([DaySlipImage]), chữ gửi kèm và mẫu đầu ra.
 */
object DaySlip {
    /** Hai ngày lựa chọn cách nhau ít nhất (ngày). */
    const val GAP = 3

    data class Day(
        val rank: Int, val jd: Int,
        /** "Thứ Bảy 12/12/2026". */
        val date: String,
        /** "Mùng 3 tháng Mười Một, năm Bính Ngọ". */
        val lunar: String,
        /** "Rất tốt", "Tốt", "Dùng được". */
        val grade: String,
        /** "Hoàng đạo Minh Đường · trực Thành · tam hợp tuổi cô dâu". */
        val why: String,
        /** "Đón dâu: 7h–9h (giờ Thìn), 11h–13h (giờ Ngọ)". */
        val hours: String,
        val notes: List<String>,
    )

    /** Một dòng lịch cả đám: việc, ngày giờ. */
    data class Line(val title: String, val detail: String)

    data class Slip(
        val purpose: Purpose,
        /** "Cưới hỏi". */
        val title: String,
        /** "Chú rể: Giáp Tuất 1994". */
        val ages: List<String>,
        /** "12 tháng tới (3/12/2026 – 2/12/2027)". */
        val span: String,
        val days: List<Day>,
        /** Không có ngày nào để đưa lên phiếu. */
        val empty: String?,
        /** Các năm âm của những ngày trên phiếu: Kim Lâu, năm xung tuổi, Tam Tai (cưới); Kim Lâu, Hoang Ốc, Tam Tai (làm nhà). */
        val years: List<String>,
        val checked: List<String>,
        val unchecked: List<String>,
        /** Lịch cả đám (cưới hỏi, đã chọn ngày cưới) hoặc lịch ngày làm nhà (CN7, đã chọn ngày); rỗng nếu không có. */
        val family: List<Line>,
        /** Tiêu đề phần [family]: "Lịch cả đám", "Lịch ngày động thổ". */
        val planTitle: String = "Lịch cả đám",
        /** Làm nhà, năm phạm (CN7): tuổi có thể mượn theo từng năm, cách làm; rỗng nếu không phạm. */
        val borrow: List<Line> = emptyList(),
    )

    const val HEAD = "PHIẾU CHỌN NGÀY"
    const val FOOT = "Để tham khảo. Nên hỏi thêm người lớn trong nhà hoặc thầy xem ngày."

    private fun monthOf(p: PickPlan, range: String): PickMonth? =
        range.takeIf { it.startsWith("m:") }?.removePrefix("m:")?.toIntOrNull()?.let { p.months.getOrNull(it) }

    /** Các ngày trong mốc đang xem, đúng bộ lọc đang bật (tháng 7 âm, chỉ cuối tuần), bỏ Thứ Bảy, Chủ nhật với việc ở cơ quan. */
    fun scope(p: PickPlan, range: String, today: Int, avoid7: Boolean, weekendOnly: Boolean): List<PickDay> {
        val limit = Picks.span(range)?.days?.let { today + it } ?: Int.MAX_VALUE
        return (monthOf(p, range)?.let { p.inMonth(it) } ?: p.days.filter { it.jd <= limit })
            .filter { Picks.visible(it, avoid7) && (!weekendOnly || it.weekend) && !(p.profile.officeDays && it.weekend) }
    }

    /** Tối đa [count] ngày nên chọn, theo thứ tự app đề xuất. */
    fun choose(
        p: PickPlan, range: String, today: Int, avoid7: Boolean, weekendOnly: Boolean, count: Int = 3,
        parents: List<WeddingHours.Parent> = emptyList(),
    ): List<PickDay> {
        val prof = p.profile
        val sc = scope(p, range, today, avoid7, weekendOnly)
        if (sc.isEmpty()) return emptyList()
        val ranked = Picks.picks(p.copy(days = sc), avoid7, Int.MAX_VALUE, parents)
        val lead = if (prof.tier == Picks.Tier.MAJOR) ranked.take(1) else Picks.nearestPicks(sc, avoid7, prof.officeDays)
        // Ít ngày Tốt: việc vừa, việc thường kèm ngày Bình thường dùng được (như danh sách trên màn); việc trọng đại thì không.
        val usable = if (prof.usableListed(ranked.size)) sc.filter { it.usable && !it.good } else emptyList()
        val pool = (lead + ranked + usable).distinctBy { it.jd }
        val out = mutableListOf<PickDay>()
        for (d in pool) { if (out.size >= count) break; if (out.none { kotlin.math.abs(it.jd - d.jd) < GAP }) out += d }
        // Mốc ngắn không đủ ngày cách xa: lấy thêm theo thứ tự.
        for (d in pool) { if (out.size >= count) break; if (out.none { it.jd == d.jd }) out += d }
        return out
    }

    private fun yearName(y: Int) = CanChiCalculator.year(y).label

    /** [yearNote]: ghi năm phạm ở từng ngày (bỏ khi mọi ngày cùng phạm: phần Năm âm đã nói một lần). */
    private fun day(rank: Int, d: PickDay, p: PickPlan, avoid7: Boolean, yearNote: Boolean): Day {
        val prof = p.profile
        val per = d.personGrades.takeIf { g -> g.size == 2 && g[0].grade != g[1].grade }
            ?.joinToString(", ") { "${it.role.lowercase()} ${it.grade.label}" }
        val hours = if (d.hours.isEmpty()) "${prof.hoursLabel}: " + (if (d.hoursPha) noHoursFor(d, prof) else "chưa có giờ hợp tuổi trong khung ${prof.windowText}, nên hỏi thêm")
        else "${prof.hoursLabel}: ${clockHours(d.hours)}" + (hoursAside(d, prof)?.let { ", $it" } ?: "")
        // Cách tính tuổi (Tết hay Đông Chí) nói một lần ở dòng "Đã xét", không lặp ở từng ngày (CN-c).
        val notes = buildList {
            d.conditions.forEach { add("Dùng được nếu $it") }
            d.yearTag?.takeIf { yearNote }?.let { add(if (p.purpose == Purpose.CUOI_HOI) "Năm Kim Lâu của cô dâu" else "$it của ${if (d.leader != null) "người đứng lễ" else "gia chủ"}") }
            if (d.nearTet) add("Sát Tết, nên đặt nhà hàng sớm")
            if (!avoid7 && prof.month7Filter && d.month7) add("Tháng 7 âm, nhiều nhà kiêng")
        }
        return Day(
            rank, d.jd, WeddingSchedule.dateText(d.jd), "${lunarWords(d.lunar)}, năm ${yearName(d.lunar.year)}",
            verdictOf(d).first, listOfNotNull(d.reason, per).joinToString(" · "), hours, notes,
        )
    }

    /** Một dòng cho mỗi năm âm của các ngày trên phiếu (cưới, làm nhà); nói cả điều không phạm để người xem yên tâm. */
    fun yearLines(p: PickPlan, persons: List<Person>, days: List<PickDay>, female: Boolean?): List<String> {
        if (persons.isEmpty()) return emptyList()
        return days.map { it.ageYear }.distinct().sorted().mapNotNull { ly ->
            val name = "Năm ${yearName(ly)} $ly"
            when {
                p.purpose == Purpose.CUOI_HOI -> {
                    val bride = persons.firstOrNull { it.role == "Cô dâu" }
                    val parts = buildList {
                        val py = p.years.firstOrNull { it.lunarYear == ly }
                        if (bride != null) add(
                            if (py?.isBad == true) "cô dâu phạm Kim Lâu (${py.age} tuổi mụ), nhiều nhà vẫn cưới và làm lễ hóa giải"
                            else "cô dâu không phạm Kim Lâu",
                        )
                        val cl = WeddingYears.clashes(persons, ly)
                        if (cl.isEmpty()) add("không xung tuổi hai người")
                        cl.forEach { c ->
                            add((if (c.heavy) "thiên khắc địa xung tuổi " else "năm xung tuổi ") + "${c.person.role.lowercase()} (${yearName(c.person.year)})")
                        }
                        persons.forEach { pp ->
                            YearAgeChecks.tamTai(pp.year, ly)?.let { n -> add("${pp.role.lowercase()} vào Tam Tai năm thứ ${listOf("nhất", "hai", "ba")[(n - 1).coerceIn(0, 2)]} (tùy nhà có xét)") }
                        }
                    }
                    "$name: " + parts.joinToString("; ") + "."
                }
                p.purpose in Picks.HOUSE -> {
                    val py = p.years.firstOrNull { it.lunarYear == ly }?.takeIf { it.age != null } ?: return@mapNotNull null
                    val bad = py.bad.joinToString(", ")
                    val ok = py.ok.joinToString(", ")
                    "$name: ${py.subjectWord} ${py.age} tuổi mụ" +
                        (if (bad.isNotEmpty()) (if (py.leader != null) ", vướng $bad, nên chọn tuổi khác" else ", phạm $bad, dân gian thường mượn tuổi người khác đứng ra làm") else "") +
                        (if (ok.isNotEmpty()) "; không phạm $ok" else "") +
                        // F-CN-e: Tam Tai, Thái Tuế là lưu ý khi gia chủ vẫn tự đứng tên.
                        (py.noteLine?.takeIf { bad.isEmpty() }?.let { "; $it" } ?: "") +
                        (if (female == true && !p.leader) "; gia chủ nữ không xét Kim Lâu" else "") + "."
                }
                else -> null
            }
        }
    }

    /** Những gì app đã xét cho việc này (theo tuổi, theo việc, bộ lọc đang bật). */
    fun checked(purpose: Purpose, persons: List<Person>, avoid7: Boolean, female: Boolean?, dongChiAge: Boolean = false): List<String> {
        val prof = Picks.profile(purpose)
        val taboos = PurposeRules.of(purpose).avoidTaboos.map { it.label }.take(3)
        val who = when {
            persons.size == 2 && purpose in Picks.WEDDING -> "chú rể, cô dâu"
            persons.size == 2 -> persons.joinToString(", ") { it.role.lowercase() }
            persons.size == 1 -> persons.first().role.takeIf { it.isNotEmpty() }?.lowercase() ?: yearName(persons.first().year)
            else -> ""
        }
        return buildList {
            add("hoàng đạo, hắc đạo")
            add("sao tốt xấu (Ngọc Hạp)")
            add("12 trực, 28 sao")
            if (taboos.isNotEmpty()) add("ngày kỵ (${taboos.joinToString(", ")})")
            if (persons.isNotEmpty()) { add("ngày xung tuổi $who"); add("giờ xung tuổi") }
            if (purpose == Purpose.CUOI_HOI && persons.any { it.role == "Cô dâu" }) {
                add("Kim Lâu cô dâu"); add("tuổi tính từ ${if (dongChiAge) "Đông Chí" else "Tết"} (theo nhà đã chọn)"); add("năm xung tuổi")
            }
            if (purpose in Picks.HOUSE && persons.any { it.role == DUNG_LE }) add("Kim Lâu, Hoang Ốc, Tam Tai người đứng lễ")
            else if (purpose in Picks.HOUSE && persons.isNotEmpty()) add(if (female == true) "Hoang Ốc, Tam Tai gia chủ" else "Kim Lâu, Hoang Ốc, Tam Tai gia chủ")
            if (prof.lyThuanPhong) add("giờ Lý Thuần Phong, hướng Hỷ Thần")
            if (prof.taiThan) add("hướng Tài Thần")
            if (prof.month7Filter && avoid7) add("bỏ tháng 7 âm")
            if (prof.officeDays) add("bỏ Thứ Bảy, Chủ nhật")
        }
    }

    /** Những gì app chưa xét: người xem tự hỏi thêm. */
    fun unchecked(purpose: Purpose, persons: List<Person>): List<String> = buildList {
        if (persons.isEmpty()) add("tuổi người làm (chưa nhập năm sinh)") else add("tháng, ngày, giờ sinh (app chỉ dùng năm sinh)")
        when {
            purpose == Purpose.CUOI_HOI -> {
                add("Kim Lâu chú rể (có nơi xét)")
                if (persons.isNotEmpty()) add("bỏ ngày theo Tam Tai (tùy nhà; app chỉ ghi để biết)")
                add("tháng đại lợi theo tuổi cô dâu (có nơi xem; Hiệp Kỷ bác)")
            }
            purpose == Purpose.DINH_HON -> add("Kim Lâu (lễ ăn hỏi thường không xét)")
            purpose in Picks.HOUSE -> { add("hướng nhà, hướng đất"); if (persons.none { it.role == DUNG_LE }) add("ngày giờ theo tuổi người được mượn (nếu mượn tuổi)") }
            purpose == Purpose.SANG_CAT -> add("tuổi những người thân khác trong nhà")
        }
        add("phong tục riêng từng nhà, từng vùng")
    }

    /** Lịch cả đám (cưới hỏi, đã chọn ngày cưới): ngày cưới, ăn hỏi, giờ trong ngày cưới, tuổi tạm tránh, lại mặt. */
    fun family(s: WeddingSchedule.Schedule): List<Line> = buildList {
        add(Line("Ngày cưới", "${WeddingSchedule.dateText(s.weddingJd)} (${lunarWords(DayCalculator.of(s.weddingJd).lunar)})"))
        WeddingSchedule.kimLauNote(s)?.let { add(Line("Kim Lâu", it)) }
        WeddingHours.dayNote(s.hours)?.let { add(Line("Lưu ý", it)) }
        WeddingHours.parentDayNote(s.hours)?.let { add(Line("Chủ hôn", it)) }
        add(
            Line(
                "Dạm ngõ",
                if (s.meet.isEmpty()) WeddingSchedule.meetNote(s)
                else s.meet.joinToString("; ") { e -> "${WeddingSchedule.dateText(e.day.jd)} (${lunarWords(e.day.lunar)}), ${WeddingSchedule.meetHead(e)}" },
            ),
        )
        add(
            Line(
                "Ăn hỏi",
                if (s.engage.isEmpty()) WeddingSchedule.engageNote(s).orEmpty()
                else s.engage.joinToString("; ") { e -> "${WeddingSchedule.dateText(e.day.jd)} (${lunarWords(e.day.lunar)}), ${WeddingSchedule.engageHead(e)}" },
            ),
        )
        // Kê giường cưới, tiệc nhà gái hôm trước (CN-c, tùy nhà, tùy vùng).
        add(
            Line(
                "Kê giường cưới",
                s.bed?.let { b -> "${WeddingSchedule.dateText(b.day.jd)}, ${WeddingSchedule.bedHead(b)}; ${WeddingSchedule.bedHours(b).replaceFirstChar { it.lowercase() }}" }
                    ?: WeddingSchedule.bedNote(s),
            ),
        )
        s.party?.let { pt -> add(Line("Tiệc nhà gái hôm trước", "${WeddingSchedule.dateText(pt.jd)}; ${WeddingSchedule.partyLine(pt).replaceFirstChar { it.lowercase() }}" + (WeddingSchedule.partyTaboo(pt)?.let { ". $it" } ?: ""))) }
        val steps = WeddingHours.steps(s.hours)
        if (steps.isEmpty()) add(Line("Giờ ngày cưới", WeddingHours.noHours(s.hours)))
        steps.forEach { st ->
            val clock = st.clock
            if (clock != null) add(Line(st.title, clock))
            else add(Line(st.title.substringBefore(": "), st.title.substringAfter(": ").replaceFirstChar { it.uppercase() }))
        }
        val p = s.hours
        val avoid = buildList {
            addAll(p.avoidDay)
            p.avoidHour?.let { add("tuổi ${it.label} (xung giờ vào cửa)") }
        }
        if (steps.isNotEmpty() && avoid.isNotEmpty()) add(Line("Tuổi nên tạm tránh lúc cô dâu vào cửa", avoid.joinToString(", ") + ", nếu nhà để ý"))
        WeddingHours.parentLines(p).takeIf { it.isNotEmpty() }?.let { add(Line("Bố mẹ hai bên", it.joinToString(" "))) }
        add(
            Line(
                "Lại mặt",
                s.returnPick?.let { "${WeddingSchedule.dateText(it.jd)} (${it.daysAfter} ngày sau cưới)" }
                    ?: "Ba ngày sau cưới đều có điều nên tránh; nên hỏi người lớn hai bên.",
            ),
        )
    }

    /**
     * Mượn tuổi (CN7): mỗi năm phạm của các ngày trên phiếu (và của ngày làm nhà đã chọn) một dòng tuổi có thể mượn,
     * kèm một dòng cách làm. Chỉ động thổ, nhập trạch có tuổi gia chủ.
     */
    fun borrowLines(purpose: Purpose, persons: List<Person>, lunarYears: List<Int>, female: Boolean?, today: Int): List<Line> {
        if (purpose !in HouseYears.PURPOSES || persons.isEmpty()) return emptyList()
        // Năm xét theo gia chủ (người đứng lễ đã chọn chỉ thay người làm lễ).
        val owner = persons.filter { it.role != DUNG_LE }.take(1).ifEmpty { return emptyList() }
        val leader = persons.firstOrNull { it.role == DUNG_LE }
        val ys = lunarYears.distinct().sorted().mapNotNull { HouseYears.year(owner, it, female, today) }.filter { it.borrow }
        if (ys.isEmpty()) return emptyList()
        return ys.map { y ->
            Line(
                "${HouseYears.title(y)} (gia chủ phạm ${y.bad.joinToString(", ") { it.substringBefore(" (") }})",
                leader?.let { "Đã chọn người đứng lễ tuổi ${CanChiCalculator.year(it.year).label} ${it.year}; ngày giờ trên phiếu theo tuổi người này." }
                    ?: HouseYears.borrowList(y).joinToString(" "),
            )
        } + Line("Cách làm", HouseYears.borrowBasics(purpose).last())
    }

    fun spanText(p: PickPlan, range: String, today: Int, weekendOnly: Boolean): String {
        val month = monthOf(p, range)
        val base = month?.let { "Tháng ${it.month}/${it.year}" } ?: run {
            val sp = Picks.span(range)
            val end = minOf(sp?.days?.let { today + it } ?: Int.MAX_VALUE, p.days.last().jd)
            "${sp?.label ?: "Các tháng tới"} (${Picks.dmy(today + 1)} – ${Picks.dmy(end)})"
        }
        return base + if (weekendOnly) ", chỉ cuối tuần" else ""
    }

    fun ages(persons: List<Person>): List<String> =
        if (persons.isEmpty()) listOf("Không theo tuổi")
        else persons.map { "${it.role.ifEmpty { "Tuổi" }}: ${yearName(it.year)} ${it.year}" }

    fun build(
        p: PickPlan, persons: List<Person>, range: String, today: Int, avoid7: Boolean, weekendOnly: Boolean,
        female: Boolean? = null, schedule: WeddingSchedule.Schedule? = null, house: HouseHours.Plan? = null,
        parents: List<WeddingHours.Parent> = emptyList(),
    ): Slip {
        val picks = choose(p, range, today, avoid7, weekendOnly, parents = parents)
        val span = spanText(p, range, today, weekendOnly)
        val what = PurposeCatalog.label(p.purpose).lowercase()
        return Slip(
            purpose = p.purpose, title = PurposeCatalog.label(p.purpose), ages = ages(persons), span = span,
            days = picks.mapIndexed { i, d -> day(i + 1, d, p, avoid7, yearNote = !picks.all { it.yearBad } || persons.isEmpty()) },
            empty = if (picks.isEmpty()) "Trong mốc này chưa có ngày tốt cho $what. Nên xem mốc xa hơn." else null,
            years = yearLines(p, persons, picks, female),
            checked = checked(p.purpose, persons, avoid7, female, p.dongChiAge),
            unchecked = unchecked(p.purpose, persons),
            family = schedule?.takeIf { p.purpose == Purpose.CUOI_HOI }?.let { family(it) }
                ?: house?.takeIf { it.purpose == p.purpose }?.let { HouseHours.slipLines(it) }.orEmpty(),
            planTitle = house?.takeIf { schedule == null && it.purpose == p.purpose }?.let { HouseHours.title(it.purpose) } ?: "Lịch cả đám",
            borrow = borrowLines(p.purpose, persons, picks.map { it.lunarYear } + listOfNotNull(house?.lunarYear), female, today),
        )
    }

    /** Tiêu đề phần ngày: "3 ngày nên chọn", "2 ngày nên chọn"… */
    fun daysTitle(s: Slip): String = if (s.days.size == 1) "Ngày nên chọn" else "${s.days.size} ngày nên chọn"

    /** Chữ của phiếu (gửi kèm ảnh, mẫu đầu ra, kiểm thử). */
    fun text(s: Slip): String = buildString {
        appendLine("$HEAD: ${s.title.uppercase()}")
        s.ages.forEach { appendLine(it) }
        appendLine("Mốc xem: ${s.span}")
        appendLine()
        s.empty?.let { appendLine(it) }
        if (s.days.isNotEmpty()) appendLine(daysTitle(s).uppercase())
        s.days.forEach { d ->
            appendLine("${d.rank}. ${d.date}")
            appendLine("   ${d.lunar}")
            appendLine("   ${d.grade}: ${d.why}")
            appendLine("   ${d.hours}")
            d.notes.forEach { appendLine("   $it") }
        }
        if (s.years.isNotEmpty()) { appendLine(); appendLine("NĂM ÂM"); s.years.forEach { appendLine(it) } }
        if (s.borrow.isNotEmpty()) { appendLine(); appendLine("MƯỢN TUỔI"); s.borrow.forEach { appendLine("${it.title}: ${it.detail}") } }
        if (s.family.isNotEmpty()) { appendLine(); appendLine(s.planTitle.uppercase()); s.family.forEach { appendLine("${it.title}: ${it.detail}") } }
        appendLine()
        appendLine("Đã xét: ${s.checked.joinToString("; ")}.")
        appendLine("Chưa xét: ${s.unchecked.joinToString("; ")}.")
        appendLine(FOOT)
        append("Lịch Âm")
    }.replace("⁠", "")

    /**
     * Dòng nhỏ của nút "Gửi phiếu ngày" (iOS): null khi mốc đang xem không có ngày nào nên gửi.
     * [extra]: đã chọn ngày cưới / ngày làm nhà, phiếu kèm "lịch cả đám" hoặc "lịch ngày động thổ".
     */
    fun buttonSub(p: PickPlan, range: String, today: Int, avoid7: Boolean, weekendOnly: Boolean, extra: String?): String? {
        if (extra == null && scope(p, range, today, avoid7, weekendOnly).none { it.good || it.usable }) return null
        val where = monthOf(p, range)?.let { "tháng ${it.month}" } ?: Picks.span(range)?.label?.lowercase() ?: "mốc này"
        return "Ngày nên chọn trong $where, giờ tốt" + (extra?.let { ", $it" } ?: "") + ". Gửi Zalo hoặc in."
    }

    /** Có gì để gửi không (có ngày, hoặc có lịch cả đám). */
    fun worth(s: Slip): Boolean = s.days.isNotEmpty() || s.family.isNotEmpty()

}
