package com.rvn.licham.core.pick

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.home.Grade
import com.rvn.licham.core.home.WEEKDAY_NAMES
import com.rvn.licham.core.score.Purpose

/*
 * Xem ngày tốt cho app iOS: dựng sẵn chữ của màn (ô ngày đẹp nhất, hàng mốc, nhóm ngày, ngày nên tránh) từ cùng bộ tính và cùng
 * hàm chữ với Android (PickDaysScreen, PickDaysTwo). Màn SwiftUI chỉ vẽ. Phần riêng của Android chưa có ở đây: chọn tháng, thẻ năm
 * cưới, năm làm nhà, lịch cả đám, phiếu ngày, so ngày, thẻ cúng sao, thi cử.
 */

/** Một dòng ngày trong danh sách. [verdict]: "Tốt", "Rất tốt", "Dùng được", "Cân nhắc", "Nên tránh". */
data class PickRow(
    val jd: Int, val date: String, val weekday: String, val sunday: Boolean, val year: String?, val lunar: String,
    val tag: String?, val tagGreen: Boolean, val verdict: String, val grade: Grade, val usable: Boolean,
    val line: String, val note: String?, val dim: Boolean,
)

/** Lựa chọn thứ hai dưới ô ngày đẹp nhất. */
data class PickAlt(
    val jd: Int, val caption: String, val date: String, val lunar: String, val verdict: String, val grade: Grade, val usable: Boolean,
    val notes: List<String>,
)

/** Ô ngày đẹp nhất (hoặc ngày gần nhất nên làm). */
data class PickHero(
    val title: String, val jd: Int, val weekday: String, val date: String, val verdict: String, val grade: Grade, val usable: Boolean,
    val lunar: String, val conditions: String?, val hours: String, val direction: String?, val gradeLine: String?,
    val tags: List<String>, val note: String?, val alt: PickAlt?, val closerJd: Int, val closer: String?, val altNote: String?,
)

/** Một ô mốc xem ("1 tháng tới", "12 ngày tốt"). */
data class PickSpanTile(val code: String, val label: String, val count: String, val locked: Boolean)

/**
 * Một nhóm ngày (năm âm hoặc tháng dương, hay 7 ngày tới). [rows] là mọi ngày liệt kê; hiện trước [initial] dòng, còn lại bấm
 * [moreLabel]. [folded]: năm phạm (Kim Lâu, gia chủ phạm năm) thu gọn hẳn, bấm [moreLabel] mới mở. [extra]: ngày dùng được cất sau
 * nút [extraLabel]. [ok]: -1 không nói, 0 năm phạm, 1 năm không phạm.
 */
data class PickGroup(
    val key: String, val title: String, val count: String, val sub: String, val ok: Int,
    val rows: List<PickRow>, val initial: Int, val folded: Boolean, val moreLabel: String?,
    val extra: List<PickRow>, val extraLabel: String?,
)

data class PickPage(
    val title: String,
    val ageNote: String?,
    val funeralNote: String?,
    val hero: PickHero?,
    val spans: List<PickSpanTile>,
    val span: String,
    val summary: String?,
    val trialNote: String?,
    val few: String?,
    val fewLink: String?,
    val fewCode: String?,
    val listTitle: String?,
    val groups: List<PickGroup>,
    val avoidTitle: String?,
    val avoidSub: String?,
    val avoid: List<PickRow>,
    val inviteTitle: String?,
    val inviteBody: String?,
    val foot: String,
    val weekendFilter: Boolean,
)

object PickPages {
    /** Mốc xem của việc: việc xem xa (cưới, động thổ) thêm mốc 1 tháng để luôn có một mốc miễn phí. */
    fun spans(purpose: Purpose): List<Picks.Span> {
        val prof = Picks.profile(purpose)
        return if (purpose !in Picks.FUNERAL && prof.spans.none { it.code == Picks.M1.code }) listOf(Picks.M1) + prof.spans else prof.spans
    }

    /** Việc miễn phí trọn vẹn (SPEC-033): việc tang, thờ cúng. */
    fun freeAlways(purpose: Purpose): Boolean = purpose in Picks.FUNERAL || purpose in Picks.WORSHIP

    /** Mốc mở đầu: mốc mặc định của việc, mốc đó cần phần đầy đủ mà chưa mở thì 1 tháng. */
    fun defaultSpan(purpose: Purpose, full: Boolean): String {
        val d = Picks.profile(purpose).defaultSpan.code
        val open = full || freeAlways(purpose)
        return if (open || !Picks.paidRange(d)) d else Picks.M1.code.takeIf { c -> spans(purpose).any { it.code == c } } ?: spans(purpose).first().code
    }

    /** Kế hoạch (nặng: tới 2 năm ngày), gọi ngoài luồng chính rồi giữ lại; đổi mốc, bộ lọc chỉ dựng lại [page]. */
    fun plan(purpose: Purpose, persons: List<Person>, today: Int, female: Boolean?): PickPlan =
        Picks.plan(purpose, persons, today, female = female)

    /** Như [plan], kèm cách tính tuổi nhà đã chọn (Đông Chí hay Tết, xét Kim Lâu): đặt luôn cho mọi phép tính sau. */
    fun planDc(purpose: Purpose, persons: List<Person>, today: Int, female: Boolean?, dongChi: Boolean): PickPlan {
        AgeReckon.dongChi = dongChi
        return Picks.plan(purpose, persons, today, female = female, dongChiAge = dongChi)
    }

    /** Một năm trên thẻ "Chọn năm cưới". [verdict]: 0 Nên, 1 Được nếu…, 2 Nên tránh. */
    class YearView(
        val lunarYear: Int, val name: String, val title: String, val verdict: Int, val label: String, val span: String,
        val reasons: List<String>, val advice: String, val twoStep: List<String>, val notes: List<String>, val goodDays: Int,
    )

    class YearsBlock(val years: List<YearView>, val foot: String, val ask: String, val hint: String, val twoStepTitle: String)

    class HouseBlock(val heading: String, val years: List<YearView>, val stepsTitle: String?, val steps: List<String>, val foot: String, val huong: String)

    /** Có thẻ chọn năm làm nhà, nhập trạch không (đủ tuổi gia chủ). */
    fun houseYearsOn(purpose: Purpose, persons: List<Person>, today: Int): Boolean =
        purpose in com.rvn.licham.core.tuvi.HouseYears.PURPOSES && persons.isNotEmpty() &&
            com.rvn.licham.core.score.YearAgeChecks.lunarAge(persons.first().year, com.rvn.licham.core.calendar.LunarCalendar.jdToLunar(today).year) >=
            com.rvn.licham.core.tuvi.HouseYears.MIN_AGE

    /**
     * Thẻ chọn năm làm nhà, nhập trạch (HouseYearsCard Android): ba năm âm tới, Kim Lâu, Hoang Ốc, Tam Tai; năm phạm thì cách mượn tuổi.
     * Bản đầy đủ thêm tuổi có thể mượn trong từng năm và các bước mượn tuổi riêng theo gia chủ ([YearView.notes] gộp dòng tuổi mượn).
     */
    fun houseYears(purpose: Purpose, persons: List<Person>, today: Int, female: Boolean?, avoid7: Boolean, full: Boolean): HouseBlock {
        val hy = com.rvn.licham.core.tuvi.HouseYears
        val ys = hy.years(purpose, persons, today, female, avoid7 = avoid7)
        val g = hy.genderNoteYear(ys)
        val focus = hy.focus(ys)
        return HouseBlock(
            hy.heading(purpose),
            ys.map { y ->
                val borrow = if (full && y.verdict != WeddingYears.Verdict.NEN) listOf("Tuổi có thể mượn:") + hy.borrowList(y) else emptyList()
                YearView(
                    y.lunarYear, hy.title(y), hy.title(y), y.verdict.ordinal, y.verdict.label, hy.span(y), hy.reasons(y), hy.advice(y, purpose),
                    borrow, hy.notes(y, y.lunarYear == g), 0,
                )
            },
            focus?.let { y -> if (full) "Các bước mượn tuổi, ${hy.title(y).replaceFirstChar { it.lowercase() }}" else "Cách mượn tuổi" },
            focus?.let { y -> if (full) hy.borrowSteps(y, purpose, persons, null) else hy.borrowBasics(purpose) }.orEmpty(),
            hy.FOOT, hy.HUONG_NOTE,
        )
    }

    /** Thẻ chọn năm cưới (YearsCard Android): ba năm âm tới, Kim Lâu, năm xung tuổi, Tam Tai, kế hoạch hai bước. */
    fun weddingYears(persons: List<Person>, today: Int, avoid7: Boolean, dongChi: Boolean, showDay: Boolean): YearsBlock {
        val ys = WeddingYears.years(persons, today, avoid7 = avoid7, dongChiAge = dongChi)
        return YearsBlock(
            ys.map { y ->
                YearView(
                    y.lunarYear, y.name, WeddingYears.title(y), y.verdict.ordinal, WeddingYears.label(y), WeddingYears.span(y),
                    WeddingYears.reasons(y), WeddingYears.advice(y, showDay), WeddingYears.twoStep(y, showDay), WeddingYears.notes(y), y.goodDays,
                )
            },
            WeddingYears.foot(ys), WeddingYears.AGE_ASK, WeddingYears.AGE_HINT, WeddingYears.TWO_STEP_TITLE,
        )
    }

    /** Có lọc tháng 7 âm mặc định không (việc cưới, nhà cửa…). */
    fun avoid7Default(purpose: Purpose): Boolean = Picks.profile(purpose).month7Filter

    /** Một ô của bảng "Chọn một tháng" (RangeSheet Android): chỉ số tháng trong kế hoạch, số ngày tốt, tháng 7 âm, có Tết. */
    data class MonthCell(val index: Int, val year: Int, val month: Int, val count: Int, val dim: Boolean, val tet: Boolean)

    /** Các ô tháng cho bảng chọn tháng; [header]: "12 tháng tới · 40 ngày tốt". Lưới chia theo năm dương khi kế hoạch qua hai năm. */
    fun monthCells(p: PickPlan, avoid7: Boolean, weekendOnly: Boolean): List<MonthCell> {
        val ok: (PickDay) -> Boolean = { it.good && Picks.visible(it, avoid7) && (!weekendOnly || it.weekend) }
        return p.months.mapIndexed { i, mm ->
            val tet = p.years.any { y -> Picks.lunarNewYear(y.lunarYear)?.let { it in mm.firstJd..mm.lastJd && it > p.days.first().jd } == true }
            MonthCell(i, mm.year, mm.month, p.inMonth(mm).count(ok), avoid7 && p.mostlyMonth7(mm), tet)
        }
    }

    fun monthHeader(p: PickPlan, avoid7: Boolean, weekendOnly: Boolean): String {
        val ok: (PickDay) -> Boolean = { it.good && Picks.visible(it, avoid7) && (!weekendOnly || it.weekend) }
        return "${p.months.size} tháng tới · ${p.days.count(ok)} ${if (weekendOnly) "cuối tuần tốt" else "ngày tốt"}"
    }

    /** Có lối "Chọn tháng bất kỳ" (việc nhỏ không có). */
    fun monthsOffered(p: PickPlan): Boolean = p.profile.tier != Picks.Tier.MINOR

    /** Nhãn chip tháng đang xem ("Tháng 3/2027") khi [range] là "m:<chỉ số>", không thì null. */
    fun monthLabel(p: PickPlan, range: String): String? =
        range.takeIf { it.startsWith("m:") }?.removePrefix("m:")?.toIntOrNull()?.let { p.months.getOrNull(it) }?.let { "Tháng ${it.month}/${it.year}" }

    fun page(p: PickPlan, persons: List<Person>, today: Int, range: String, avoid7: Boolean, weekendOnly: Boolean, full0: Boolean): PickPage {
        // Xem một tháng ("m:<chỉ số>"): chỉ các ngày trong tháng đó; hàng mốc giữ số đếm của cả kế hoạch, không mốc nào được chọn.
        if (range.startsWith("m:")) {
            val m = range.removePrefix("m:").toIntOrNull()?.let { p.months.getOrNull(it) }
            if (m != null && p.inMonth(m).isNotEmpty()) {
                val inner = page(p.copy(days = p.inMonth(m)), persons, today, "", avoid7, weekendOnly, full0)
                val outer = page(p, persons, today, defaultSpan(p.purpose, full0), avoid7, weekendOnly, full0)
                return inner.copy(spans = outer.spans, span = range)
            }
        }
        val purpose = p.purpose
        val prof = p.profile
        val full = full0 || freeAlways(purpose)
        val spans = spans(purpose)
        val span = Picks.span(range)
        val limit = span?.days?.let { today + it } ?: Int.MAX_VALUE
        val vis: (PickDay) -> Boolean = { Picks.visible(it, avoid7) && (!weekendOnly || it.weekend) && it.jd <= limit }
        val inRange = p.days.filter { it.jd <= limit }
        val tier = prof.tier
        val skipBad = tier == Picks.Tier.MAJOR && p.hasYearChecks
        val goodCounted: (PickDay) -> Boolean = { it.good && !(skipBad && it.yearBad) }
        val badCounted: (PickDay) -> Boolean = { skipBad && it.good && it.yearBad }
        val heroPersons = if (purpose == Purpose.CUOI_HOI) persons else emptyList()
        val paid: (String) -> Boolean = { !full && Picks.paidRange(it) }
        val lockedSpans = spans.filter { Picks.paidRange(it.code) }

        // Ô ngày đẹp nhất (CN-f) hoặc ngày tốt gần nhất ngoài mốc miễn phí.
        val hp = Picks.heroPick(p, limit, today, avoid7, weekendOnly)
        var hero: PickHero? = null
        if (hp != null) {
            val note0 = if (tier != Picks.Tier.MAJOR) null else Picks.picksNote(p, listOfNotNull(hp.hero, hp.alt), avoid7)
                ?.takeIf { !it.startsWith("Hai ngày gợi ý") && !it.startsWith("Ngày gợi ý ở") }
                ?.replace(" Sát Tết nhà hàng kín lịch, nên đặt sớm.", "")?.replace("Sát Tết nhà hàng kín lịch, nên đặt sớm.", "")?.trim()?.ifEmpty { null }
            val soon = Picks.soonNote(purpose, hp.hero, today, twoStep = false)
            val skipNote = Picks.heroNote(hp, span?.label)
                ?: hp.skipped?.let { "Bỏ qua ${it.solar.day}/${it.solar.month}/${it.solar.year} vì ${Picks.skipReason(it)}; ngày đó vẫn có trong danh sách, kèm lưu ý." }
            hero = hero(
                p, hp.hero, hp.alt, listOfNotNull(soon, note0).joinToString(" ").ifEmpty { null }, today,
                when { hp.onlyFlagged -> "NGÀY TỐT, CÓ LƯU Ý"; hp.outside -> "NGÀY TỐT GẦN NHẤT"; else -> null },
                hp.closer, skipNote, heroPersons,
            )
        }
        val near = if (hp != null || full) null else Picks.nearestOutside(p, limit, avoid7, weekendOnly)
        if (near != null) hero = hero(
            p, near.hero, null,
            "${span?.label ?: "Khoảng này"} chưa có ngày tốt cho ${PurposeCatalog.label(purpose).lowercase()}. Đây là ngày tốt gần nhất, ngoài khoảng đang xem.",
            today, "NGÀY TỐT GẦN NHẤT", near.closer, null, heroPersons,
        )
        val nearest = near?.hero

        // Hàng mốc: số ngày tốt mỗi mốc, câu đủ ý dưới hàng.
        val goodInSpan = inRange.filter { it.good && vis(it) }
        val fewShown = span?.days != 7 && tier == Picks.Tier.MAJOR && goodInSpan.count(goodCounted) < 3 && nearest == null
        val spanDays = spans.map { sp -> p.days.filter { d -> sp.days.let { n -> n == null || d.jd <= today + n } }.filter { Picks.visible(it, avoid7) && (!weekendOnly || it.weekend) } }
        val (counts, tilesNote) = spanTiles(p, spanDays)
        val summary0 = if (fewShown) null else tilesNote ?: span?.let { sp -> spanSummary(p, sp.label, spanDays[spans.indexOfFirst { it.code == sp.code }]) }
        val summary = listOfNotNull(summary0, spanLegend(p, counts, summary0), freeHouseNote(p, full)).joinToString(" ").ifEmpty { null }
        val tiles = spans.mapIndexed { i, sp -> PickSpanTile(sp.code, sp.label, counts[i], paid(sp.code)) }

        val anyOk = inRange.any { (it.good || (tier != Picks.Tier.MAJOR && it.usable)) && vis(it) }
        val lastYear = if (!p.hasYearChecks) null else p.years.lastOrNull { y -> inRange.any { it.ageYear == y.lunarYear } }
        val showInvite = !full && anyOk && lastYear?.isBad != true && lockedSpans.isNotEmpty()

        val groups = mutableListOf<PickGroup>()
        var few: String? = null
        var fewLink: String? = null
        var fewCode: String? = null
        var listTitle: String? = null
        val good = inRange.filter { it.good && vis(it) }
        val goodInRange = good.size
        val usableMode = when {
            tier == Picks.Tier.MINOR -> UsableMode.INLINE
            tier == Picks.Tier.MEDIUM && goodInRange < 3 -> UsableMode.INLINE
            tier == Picks.Tier.MEDIUM -> UsableMode.COLLAPSED
            else -> UsableMode.NONE
        }
        if (span?.days == 7) {
            val g = inRange.count { it.good }
            val u = inRange.count { it.usable }
            groups += PickGroup(
                "week", "7 ngày tới", countLabel(g, u, false),
                if (tier == Picks.Tier.MINOR) "Việc này không cần ngày thật đẹp: ngày Dùng được (không xung tuổi, không phạm ngày kỵ) vẫn làm được." else "",
                -1, inRange.map { weekRow(it, prof) }, 7, false, null, emptyList(), null,
            )
        } else {
            val goodN = good.count(goodCounted)
            val badN = good.count(badCounted)
            if (tier == Picks.Tier.MAJOR && goodN < 3 && nearest == null) {
                val next = spans.getOrNull(spans.indexOfFirst { it.code == range } + 1)?.takeIf { !paid(it.code) }
                val nextCount = next?.let { sp -> p.days.count { d -> sp.days.let { n -> n == null || d.jd <= today + n } && goodCounted(d) && Picks.visible(d, avoid7) && (!weekendOnly || d.weekend) } }
                few = fewText(p, span?.label ?: "Khoảng này", goodN, badN)
                if (next != null && nextCount != null && nextCount > goodN) { fewLink = "Xem ${next.label} ($nextCount ngày tốt)"; fewCode = next.code }
            }
            val anyListed = good.isNotEmpty() || (usableMode == UsableMode.INLINE && inRange.any { it.usable && vis(it) })
            if (anyListed) listTitle = if (usableMode == UsableMode.INLINE) "Tất cả ngày nên chọn" else "Tất cả ngày tốt"
            val heroJd = hero?.jd
            if (p.hasYearChecks) p.years.forEachIndexed { i, y ->
                if (inRange.none { it.ageYear == y.lunarYear }) return@forEachIndexed
                yearGroup(p, i, y, vis, weekendOnly, heroJd, usableMode, limit, span?.label)?.let { groups += it }
            } else p.months.forEachIndexed { k, m ->
                val ds = p.inMonth(m).filter { it.jd <= limit }
                if (ds.isEmpty() || ds.none { (it.good || it.conditions.isNotEmpty() || (usableMode != UsableMode.NONE && it.usable)) && vis(it) }) return@forEachIndexed
                groups += monthGroup(p, k, m, ds, vis, weekendOnly, heroJd, usableMode)
            }
        }
        val avoid = if (span?.days == 7) emptyList() else inRange.filter { it.avoid }
        val avoidFirst = avoid.firstOrNull()

        val name = if (purpose == Purpose.CUNG_SAO_GIAI_HAN) "Cúng sao" else PurposeCatalog.label(purpose)
        val farYear = lockedSpans.any { it.days.let { n -> n == null || n >= 365 } }
        val removed = inRange.count { it.avoid }
        val two = purpose in Picks.WEDDING
        return PickPage(
            title = PurposeCatalog.screenTitle(purpose),
            ageNote = p.ageNote,
            funeralNote = if (purpose in Picks.FUNERAL) "Nên hỏi ý nhà chùa hoặc người lo việc tang ở địa phương." else null,
            hero = hero,
            spans = tiles,
            span = range,
            summary = summary,
            trialNote = null,
            few = few, fewLink = fewLink, fewCode = fewCode,
            listTitle = listTitle,
            groups = groups,
            avoidTitle = avoidFirst?.let { "${avoid.size} ngày nên tránh trong ${span?.label?.lowercase() ?: "khoảng này"}" },
            avoidSub = avoidFirst?.let { "Gần nhất: ${WEEKDAY_NAMES[it.weekday]} ${it.solar.day}/${it.solar.month} (${lunarWords(it.lunar)})" },
            avoid = avoid.map { avoidRow(it) },
            inviteTitle = if (showInvite) (if (farYear) "Xem trước cả năm" else "Xem trước 3 tháng") else null,
            inviteBody = if (!showInvite) null else when {
                purpose in Picks.WEDDING -> "Ngày tốt ở các mốc xa hơn, để kịp sắp xếp, đặt chỗ. Mở một lần cho trọn việc cưới: dạm ngõ, ăn hỏi, cưới."
                purpose in HOUSE_GROUP -> "Ngày tốt ở các mốc xa hơn, để kịp sắp xếp thợ, dọn nhà. Mở một lần cho trọn việc làm nhà: động thổ, nhập trạch, trấn trạch."
                else -> "Ngày tốt cho ${if (name.startsWith("Việc")) "" else "việc "}${name.lowercase()} ở các mốc xa hơn, để kịp sắp xếp, đặt chỗ."
            },
            foot = "Đã xét ${inRange.size} ngày, loại $removed ngày xung tuổi${if (two) " hai người" else ""} hoặc kỵ ${PurposeCatalog.label(purpose).lowercase()}.",
            weekendFilter = prof.weekendFilter && span?.days != 7,
        )
    }

    private val HOUSE_GROUP = setOf(Purpose.DONG_THO, Purpose.NHAP_TRACH, Purpose.YEM_TRAN)

    private fun date(d: PickDay) = "${d.solar.day}/${d.solar.month}"

    private fun hero(
        p: PickPlan, d: PickDay, alt: PickDay?, note: String?, today: Int, title0: String?, closer: PickDay?, altNote: String?, persons: List<Person>,
    ): PickHero {
        val prof = p.profile
        val title = title0 ?: when {
            prof.tier != Picks.Tier.MAJOR -> "NGÀY GẦN NHẤT NÊN LÀM"
            prof.weekendFilter && d.weekend && alt != null && alt.grade.ordinal > d.grade.ordinal -> "NGÀY CUỐI TUẦN ĐẸP NHẤT"
            else -> "NGÀY ĐẸP NHẤT"
        }
        val rel = when (d.jd - today) { 0 -> " · hôm nay"; 1 -> " · ngày mai"; 2 -> " · ngày kia"; else -> "" }
        val usable = d.usable && !d.good
        val tags = buildList {
            if (d.nearTet) add("Sát Tết: nên đặt nhà hàng sớm")
            if (d.yearBad) add(if (p.purpose in Picks.HOUSE) (if (d.leader != null) "${d.yearTag} của người đứng lễ" else "Cần mượn tuổi") else d.yearTag.orEmpty())
            if (d.monthClash) add(Picks.MONTH_CLASH)
            d.warns.take(1).forEach { add("Lưu ý: $it") }
        }
        val a = alt?.let { a ->
            val caption = when {
                prof.tier != Picks.Tier.MAJOR -> if (a.grade.ordinal > d.grade.ordinal) "Hoặc ngày tốt hơn" else "Ngày khác gần nhất"
                a.jd < d.jd - 14 && Picks.rankGrade(a) >= Picks.rankGrade(d) -> "Hoặc ngày sớm hơn, cùng mức"
                !prof.weekendFilter -> if (a.jd < d.jd) "Hoặc ngày sớm hơn" else "Hoặc ngày khác"
                a.weekend && !d.weekend -> "Hoặc ngày cuối tuần"
                !a.weekend && d.weekend -> "Hoặc ngày trong tuần"
                a.jd < d.jd -> "Hoặc ngày sớm hơn"
                else -> "Hoặc ngày khác"
            }
            val au = a.usable && !a.good
            PickAlt(
                a.jd, caption, "${WEEKDAY_NAMES[a.weekday]} ${a.solar.day}/${a.solar.month}/${a.solar.year}", lunarWords(a.lunar),
                if (au) usableLabel(a) else a.grade.label, a.grade, au,
                listOfNotNull(haiAltLine(a, persons), Picks.MONTH_CLASH.takeIf { a.monthClash && !d.monthClash }),
            )
        }
        return PickHero(
            title = title, jd = d.jd, weekday = WEEKDAY_NAMES[d.weekday] + rel, date = "${d.solar.day}/${d.solar.month}/${d.solar.year}",
            verdict = if (usable) usableLabel(d) else d.grade.label, grade = d.grade, usable = usable,
            lunar = "${lunarWords(d.lunar)}, năm ${CanChiCalculator.year(d.lunar.year).label}",
            conditions = if (d.conditions.isEmpty()) null else "Dùng được nếu " + d.conditions.joinToString("; ") + ".",
            hours = if (d.hours.isEmpty()) "${prof.hoursLabel}: ${noHoursFor(d, prof)}" else hoursLine(prof.hoursLabel, d, prof),
            direction = d.reason.split(" · ").firstOrNull { it.startsWith("hướng ") }?.let { h -> h.replaceFirstChar { it.uppercase() }.replaceFirst(" Thần ", " Thần: ") },
            gradeLine = gradeLine(d, persons),
            tags = tags,
            note = listOfNotNull(note, haiNote(d, persons)).joinToString(" ").ifEmpty { null },
            alt = a,
            closerJd = closer?.jd ?: 0, closer = closer?.let { Picks.closerText(it) },
            altNote = altNote,
        )
    }

    private fun row(d: PickDay, prof: Picks.Profile, heroJd: Int?, years: Boolean): PickRow {
        val usable = d.usable && !d.good
        val (tag, green) = when {
            d.jd == heroJd -> "Gợi ý" to true
            d.weekend && prof.officeDays -> "Cơ quan nghỉ" to false
            d.weekend && prof.weekendFilter -> "Cuối tuần" to true
            else -> null to false
        }
        return PickRow(
            d.jd, date(d), WEEKDAY_NAMES[d.weekday], d.weekday == 6, if (years) "${d.solar.year}" else null, lunarWords(d.lunar),
            tag, green, if (usable) "Dùng được" else d.grade.label, d.grade, usable, listLine(d, prof),
            d.conditions.firstOrNull()?.let { "Nếu $it" } ?: d.warns.firstOrNull()?.let { "Lưu ý: $it" } ?: Picks.MONTH_CLASH.takeIf { d.monthClash },
            false,
        )
    }

    private fun weekRow(d: PickDay, prof: Picks.Profile): PickRow {
        val (v, why) = verdictOf(d)
        val office = if (prof.officeDays && d.weekend) "Cơ quan nghỉ" else null
        val line = listOfNotNull(why, office).joinToString(" · ").ifEmpty { null }
            ?: if (d.hours.isEmpty()) noHoursFor(d, prof, short = true).replaceFirstChar { it.uppercase() } else "Giờ tốt " + shortHours(d.hours)
        val warn = d.warns.firstOrNull()?.takeIf { (d.good || d.usable) && !d.avoid }?.let { "Lưu ý: $it" }
        return PickRow(d.jd, date(d), WEEKDAY_NAMES[d.weekday], d.weekday == 6, null, lunarWords(d.lunar), null, false, v, d.grade, v == "Dùng được", line, warn, d.avoid)
    }

    private fun avoidRow(d: PickDay): PickRow = PickRow(
        d.jd, date(d), WEEKDAY_NAMES[d.weekday], d.weekday == 6, null, lunarWords(d.lunar), null, false, "Nên tránh", d.grade, false,
        d.avoidReason.orEmpty().replaceFirstChar { it.uppercase() }, null, true,
    )

    private fun yearGroup(
        p: PickPlan, i: Int, y: PickYear, vis: (PickDay) -> Boolean, weekendOnly: Boolean, heroJd: Int?, usableMode: UsableMode, limitJd: Int, spanLabel: String?,
    ): PickGroup? {
        val inYear = p.days.filter { it.ageYear == y.lunarYear && it.jd <= limitJd }
        val shownYears = p.years.filter { yy -> p.days.any { it.ageYear == yy.lunarYear && it.jd <= limitJd } }
        val multi = shownYears.size > 1
        val cut = y.endJd > limitJd
        val good = inYear.filter { it.good && vis(it) }
        val usable = inYear.filter { it.usable && vis(it) }
        val cond = inYear.filter { it.conditions.isNotEmpty() && !it.avoid && vis(it) }
        val listed = (if (usableMode == UsableMode.INLINE) (good + usable) else good + cond).distinct().sortedBy { it.jd }
        val usableListed = listed.count { !it.good }
        val turn = if (p.dongChiAge) "Đông Chí" else "Tết"
        val spanTitle = !multi && cut && spanLabel != null
        val title = when {
            spanTitle -> spanLabel!!.replaceFirstChar { it.uppercase() }
            !multi -> "Năm ${y.name}"
            i == 0 -> "Năm ${y.name} (đến $turn)"
            cut -> "Năm ${y.name} (" + (spanLabel?.let { "trong $it" } ?: "đến ${Picks.dmy(limitJd)}") + ")"
            p.dongChiAge -> "Năm ${y.name} (từ Đông Chí ${Picks.dmy(y.startJd)})"
            else -> "Năm ${y.name} (${LunarDateText.year(y.startJd)})"
        }
        val scope = when { spanTitle -> spanLabel!!; !multi -> "năm này"; i == 0 -> "trước $turn"; else -> "năm ${y.name}" }
        val wedding = p.purpose == Purpose.CUOI_HOI
        val who = y.subjectWord.replaceFirstChar { it.uppercase() }
        val sub0 = when {
            y.age == null -> ""
            wedding -> if (y.isBad) "Năm Kim Lâu của cô dâu" else "Cô dâu không phạm Kim Lâu"
            y.isBad -> "$who ${y.age} tuổi mụ, phạm ${y.bad.joinToString(", ")}"
            else -> "$who ${y.age} tuổi mụ, không phạm ${y.ok.joinToString(", ")}"
        } + (y.noteLine?.takeIf { !wedding && y.age != null }?.let { "; $it" } ?: "")
        val sub = if (spanTitle) "Năm ${y.name}" + (if (sub0.isEmpty()) "" else ": ${sub0.replaceFirstChar { it.lowercase() }}") else sub0
        val folded = y.isBad && p.profile.tier == Picks.Tier.MAJOR
        val years = listed.map { it.solar.year }.distinct().size > 1
        val more = when {
            folded && listed.isNotEmpty() -> "Xem ${countLabel(good.size, usableListed, weekendOnly)} " + when {
                wedding -> "(năm Kim Lâu)"
                y.leader != null -> "(người đứng lễ vướng năm)"
                else -> "(cần mượn tuổi)"
            }
            else -> "Xem thêm %d ngày $scope"
        }
        val extra = if (usableMode == UsableMode.COLLAPSED) usable.filter { !it.good } else emptyList()
        return PickGroup(
            "y${y.lunarYear}", title, countLabel(good.size, usableListed, weekendOnly), sub, if (y.age != null) (if (y.isBad) 0 else 1) else -1,
            listed.map { row(it, p.profile, heroJd, years) }, if (i == 0) 6 else 3, folded, more,
            extra.map { row(it, p.profile, heroJd, years) }, if (extra.isEmpty()) null else "Cần thêm ngày? ${extra.size} ngày dùng được",
        )
    }

    private fun monthGroup(
        p: PickPlan, k: Int, m: PickMonth, days: List<PickDay>, vis: (PickDay) -> Boolean, weekendOnly: Boolean, heroJd: Int?, usableMode: UsableMode,
    ): PickGroup {
        val good = days.filter { it.good && vis(it) }
        val usable = days.filter { it.usable && vis(it) }
        val cond = days.filter { it.conditions.isNotEmpty() && !it.avoid && vis(it) }
        val listed = (if (usableMode == UsableMode.INLINE) (good + usable) else good + cond).distinct().sortedBy { it.jd }
        val extra = if (usableMode == UsableMode.COLLAPSED) usable.filter { !it.good } else emptyList()
        return PickGroup(
            "m$k", "Tháng ${m.month}/${m.year}", countLabel(good.size, listed.size - good.size, weekendOnly),
            "${lunarWords(days.first().lunar)} – ${lunarWords(days.last().lunar)}", -1,
            listed.map { row(it, p.profile, heroJd, false) }, if (usableMode == UsableMode.INLINE) 6 else 4, false, "Xem thêm %d ngày tháng ${m.month}",
            extra.map { row(it, p.profile, heroJd, false) }, if (extra.isEmpty()) null else "Cần thêm ngày? ${extra.size} ngày dùng được",
        )
    }
}
