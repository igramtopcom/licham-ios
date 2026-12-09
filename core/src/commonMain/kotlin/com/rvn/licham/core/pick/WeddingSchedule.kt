package com.rvn.licham.core.pick

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.LunarDate
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.DayInfo
import com.rvn.licham.core.day.TabooDay
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.PurposeRules
import com.rvn.licham.core.home.Grade
import com.rvn.licham.core.home.WEEKDAY_NAMES
import com.rvn.licham.core.home.weekdayIndex

/**
 * Lịch cả đám (PLAN-8-DIEM CN2): chọn xong ngày cưới thì gợi ý ngày ăn hỏi và ngày lại mặt, xét đủ tuổi hai người.
 *
 * Theo lệ phổ biến, tùy nhà:
 * - **Ăn hỏi** trước cưới 1 đến 8 tuần. Dạm, hỏi, cưới tách ngày là thực hành bình thường từ xưa
 *   (research/hoa_giai_cuoi.md mục 2.2); nay nhiều nhà rút gần, có nơi hỏi xong cưới ngay. Ngày chấm theo luật việc
 *   Dạm ngõ, ăn hỏi ([Purpose.DINH_HON]: Hiệp Kỷ quyển 11 "結婚姻, 納采問名" kỵ thêm trực Kiến, Mãn, Ngũ Ly).
 *   Bỏ ngày xung tuổi cô dâu hoặc chú rể (lục xung, bảng tuổi xung), bỏ tháng 7 âm khi nhà tránh tháng 7.
 * - **Lịch giờ ngày cưới** (CN4): xem [WeddingHours].
 * - **Lại mặt** 1 đến 3 ngày sau cưới (thường 2–3 ngày; có nơi ngay trong ngày cưới hoặc hôm sau). Chỉ là tham khảo:
 *   xét không xung tuổi hai người và không phải ngày Quy Kỵ (Hiệp Kỷ quyển 11 xếp Quy Kỵ vào kỵ "đi xa trở về";
 *   research/hoa_giai_cuoi.md mục 22: ngày Quy Kỵ "để lễ lại mặt sang ngày khác").
 *
 * Vòng CN-b3:
 * - Ăn hỏi cách hôm nay ít nhất [ENGAGE_LEAD] ngày (kịp sửa lễ, báo họ hàng). Khoảng xét theo ngày dương nên ngày cưới sau Tết
 *   thì tháng Giêng nằm trong khoảng như mọi tháng.
 * - Trực Kiến, Mãn: Hiệp Kỷ quyển 11 kỵ cho 納采問名 (dạm, hỏi). Có ngày khác thì bỏ; buộc phải dùng thì hạ một mức và ghi
 *   "(theo lễ ăn hỏi, trực …)".
 * - **Dạm ngõ** trước ăn hỏi: 1–2 ngày, chấm theo cùng việc (Dạm ngõ, ăn hỏi), trong 1–8 tuần trước ngày ăn hỏi gợi ý sớm nhất,
 *   cách hôm nay ít nhất [MEET_LEAD] ngày. Tùy nhà, nhiều nơi gộp dạm ngõ với ăn hỏi.
 * - Tuổi chủ hôn (bố mẹ hai bên, tùy chọn): ngày xung tuổi chủ hôn chỉ ghi chú, xếp sau, không loại ngày.
 *
 * Vòng CN-c (nhịp đời thật):
 * - Dạm ngõ cách hôm nay ít nhất [MEET_LEAD] ngày, ưu tiên cuối tuần (hai nhà gặp nhau ngày nghỉ), đưa 2–3 lựa chọn; báo lưu ý của
 *   ngày (Nguyệt Tận…) như các việc khác.
 * - Ăn hỏi: có từ hai ngày giờ đẹp trong khung 7h–13h thì không đưa ngày chỉ có giờ 5h–7h.
 * - Lại mặt có giờ tốt: giờ hoàng đạo hợp tuổi trong 7h–13h, không có thì ban ngày 5h–17h; bỏ giờ Nhật Phá.
 * - Kê giường cưới (an sàng, tùy nhà): chấm theo việc Kê giường mới ([Purpose.KE_GIUONG], XH5) cho hai vợ chồng, trong tuần trước cưới,
 *   ưu tiên sát ngày cưới. Tiệc nhà gái hôm trước (tùy vùng): ngày trước cưới, giờ hoàng đạo buổi chiều tối để khai tiệc.
 */
object WeddingSchedule {
    /** Ăn hỏi sớm nhất / muộn nhất trước ngày cưới (ngày). */
    const val ENGAGE_MAX = 56
    const val ENGAGE_MIN = 7
    /** Ăn hỏi cách hôm nay ít nhất (ngày), để kịp chuẩn bị. */
    const val ENGAGE_LEAD = 14
    /** Dạm ngõ cách hôm nay ít nhất (ngày): một tuần để hai nhà thu xếp. */
    const val MEET_LEAD = 7
    /** Kê giường cưới: xét trong số ngày này trước ngày cưới. */
    const val BED_DAYS = 7
    /** Hai trực Hiệp Kỷ kỵ cho dạm, hỏi (納采問名). */
    private val ENGAGE_TRUC = setOf(com.rvn.licham.core.day.Truc.KIEN, com.rvn.licham.core.day.Truc.MAN)
    /** Lại mặt: số ngày sau cưới được xét. */
    val RETURN_DAYS = 1..3
    /** Thứ tự ưu tiên ngày lại mặt: lệ thường 2–3 ngày sau cưới, rồi hôm sau. */
    private val RETURN_ORDER = listOf(2, 3, 1)

    data class Engage(
        val day: PickDay, val daysBefore: Int, /** Ngày Bình thường dùng được (ít ngày Tốt). */ val fallback: Boolean,
        /** Ngày trực Kiến, Mãn buộc phải dùng: mức hiện hạ một bậc. */
        val trucNote: String? = null,
        /** Ngày xung tuổi chủ hôn (ghi chú nhẹ). */
        val parentNote: String? = null,
    ) {
        /** Mức hiện ở mục ăn hỏi (đã hạ khi trực Kiến, Mãn). */
        val shownGrade: Grade get() = if (trucNote != null) Grade.entries[(day.grade.ordinal - 1).coerceAtLeast(0)] else day.grade
    }

    data class Return(val jd: Int, val daysAfter: Int, val lunar: LunarDate, /** "Xung tuổi cô dâu (Ất Mão)", "Ngày Quy Kỵ…"; null là hợp. */ val issue: String?, val hours: List<Chi>) {
        val ok: Boolean get() = issue == null
    }

    /** Tiệc nhà gái hôm trước (tùy vùng): ngày, xung tuổi ai (ghi chú), giờ khai tiệc buổi chiều tối. */
    data class Party(
        val jd: Int, val lunar: LunarDate, val issue: String?, val hour: Chi?,
        /** CN-h: ngày kỵ chung của hôm tiệc ("Tam Nương", "Nguyệt Kỵ"); null nếu không. Chỉ báo nhẹ, tiệc không phải lễ. */
        val taboo: String? = null,
    )

    /** Kê giường cưới: ngày gợi ý (chấm theo việc Kê giường mới), số ngày trước cưới. */
    data class Bed(val day: PickDay, val daysBefore: Int)

    data class Schedule(
        val weddingJd: Int,
        /** Khoảng xét ăn hỏi (đã cắt từ ngày mai); rỗng khi ngày cưới quá gần. */
        val window: IntRange,
        val engage: List<Engage>,
        /** Số ngày Tốt trong khoảng bị bỏ vì tháng 7 âm (nhà tránh tháng 7). */
        val skipped7: Int,
        val returns: List<Return>,
        val returnPick: Return?,
        /** Lịch giờ trong ngày cưới (CN4). */
        val hours: WeddingHours.Plan,
        /** Dạm ngõ (CN-b3): khoảng xét, ngày gợi ý. */
        val meetWindow: IntRange = IntRange.EMPTY,
        val meet: List<Engage> = emptyList(),
        /** Ngày ăn hỏi dùng làm mốc cho dạm ngõ (ngày ăn hỏi gợi ý sớm nhất, hoặc kế tiếp khi ngày sớm nhất quá gần). */
        val meetAnchor: Int = 0,
        /** Ngày cưới rơi vào năm Kim Lâu của cô dâu theo cách tính tuổi nhà đã chọn ([AgeReckon]). */
        val weddingKimLau: Boolean = false,
        /** Nhà tính tuổi từ Đông Chí (để nói đúng một lần ở thẻ khi ngày cưới rơi vào Kim Lâu). */
        val dongChiAge: Boolean = false,
        /** Kê giường cưới (CN-c); null khi tuần trước cưới không có ngày hợp, hoặc cưới đã sát. */
        val bed: Bed? = null,
        /** Khoảng xét kê giường (đã cắt từ ngày mai); rỗng khi ngày cưới là ngày mai. */
        val bedWindow: IntRange = IntRange.EMPTY,
        /** Tiệc nhà gái hôm trước (tùy vùng); null khi hôm trước đã qua. */
        val party: Party? = null,
    )

    /** Khoảng ngày xét ăn hỏi: 1–8 tuần trước cưới, cách hôm nay ít nhất [ENGAGE_LEAD] ngày. */
    fun engageWindow(weddingJd: Int, today: Int): IntRange = maxOf(weddingJd - ENGAGE_MAX, today + ENGAGE_LEAD)..(weddingJd - ENGAGE_MIN)

    /**
     * Ngày xung, khắc tuổi người nào trong hai người (lục xung, hoặc có trong bảng tuổi xung của ngày); null nếu không.
     * Bảng tuổi xung có cả tuổi bị can khắc mà không lục xung: nói "Khắc tuổi chú rể (Tân khắc Ất, Hợi gặp Hợi)" ([tableClashText]).
     */
    fun clash(info: DayInfo, persons: List<Person>): String? = persons.firstNotNullOfOrNull { p ->
        val who = p.role.lowercase()
        when {
            (info.canChiDay.chi.ordinal - CanChiCalculator.year(p.year).chi.ordinal).mod(12) == 6 -> "Xung tuổi $who (${CanChiCalculator.year(p.year).label})"
            PurposeRules.tableClash(info, p.year) -> tableClashText(info.canChiDay, p.year, who)
            else -> null
        }
    }

    /** Ngày xung tuổi chủ hôn nào (lục xung, bảng tuổi xung): "xung tuổi bố cô dâu (Giáp Ngọ)"; null nếu không. */
    fun parentClash(info: DayInfo, parents: List<WeddingHours.Parent>): String? = parents.filter { par ->
        (info.canChiDay.chi.ordinal - CanChiCalculator.year(par.year).chi.ordinal).mod(12) == 6 || PurposeRules.tableClash(info, par.year)
    }.takeIf { it.isNotEmpty() }?.let { l -> "xung tuổi " + l.joinToString(", ") { "${it.role.lowercase()} (${CanChiCalculator.year(it.year).label})" } }

    /**
     * Chọn tối đa [count] ngày theo việc Dạm ngõ, ăn hỏi trong [window], cách nhau ít nhất 5 ngày. Ngày trực Kiến, Mãn chỉ dùng khi
     * không còn ngày khác; ngày xung tuổi chủ hôn xếp sau. [target]: ngày lý tưởng (cùng mức thì gần ngày này hơn).
     */
    private fun pickDays(
        window: IntRange, target: Int, persons: List<Person>, parents: List<WeddingHours.Parent>, today: Int, avoid7: Boolean, count: Int,
        /** Dạm ngõ: cuối tuần đứng trước mức (hai nhà gặp nhau ngày nghỉ). */
        weekendFirst: Boolean = false,
    ): Pair<List<Engage>, Int> {
        val prof = Picks.profile(Purpose.DINH_HON)
        val anchor = target
        val all = window.map { jd -> DayCalculator.of(jd).let { info -> info to Picks.day(info, Purpose.DINH_HON, prof, persons, jd - today, null) } }
            .filter { (info, d) -> !d.avoid && clash(info, persons) == null }
        val shown = all.filter { Picks.visible(it.second, avoid7) }
        val good = shown.filter { it.second.good }
        // Ít ngày Tốt: thêm ngày Bình thường không lưu ý, không điều kiện (nói rõ là Bình thường).
        // Dạm ngõ: luôn xét thêm ngày cuối tuần dùng được (hai nhà gặp nhau ngày nghỉ), dù đã đủ ngày Tốt ngày thường.
        val usable = shown.filter { !it.second.good && it.second.usable && it.second.conditions.isEmpty() }
        val pool0 = if (weekendFirst) good + usable.filter { it.second.weekend || good.size < 2 } else if (good.size >= 2) good else good + usable
        // Trực Kiến, Mãn (Hiệp Kỷ kỵ cho dạm, hỏi): bỏ nếu còn ngày khác.
        val pool1 = pool0.filter { it.first.truc !in ENGAGE_TRUC }.ifEmpty { pool0 }
        // CN-c: có từ hai ngày có giờ đẹp trong khung 7h–13h thì không đưa ngày chỉ có giờ 5h–7h (giờ Mão) hay giờ Nhật Phá.
        val pool = pool1.filter { Picks.hoursFine(it.second) }.takeIf { it.size >= 2 } ?: pool1
        val ranked = pool.sortedWith(
            // Dạm ngõ (buổi gặp nhỏ hai nhà): ngày cuối tuần dùng được đứng trước ngày thường mức Tốt.
            compareBy<Pair<DayInfo, PickDay>> { weekendFirst && !it.second.weekend }
                .thenByDescending { it.second.good }
                .thenBy { it.first.truc in ENGAGE_TRUC }
                // Giờ ngoài khung, giờ Nhật Phá hạ một bậc khi so mức.
                .thenByDescending { it.second.grade.ordinal - (if (Picks.hoursFine(it.second) || it.second.hours.isEmpty()) 0 else 1) }
                .thenBy { parentClash(it.first, parents) != null }
                .thenBy { it.second.warns.isNotEmpty() }
                .thenBy { !Picks.hoursFine(it.second) }.thenBy { !it.second.weekend }
                // Cùng mức: gần ngày lý tưởng (ăn hỏi khoảng 3 tuần trước cưới), không quá xa.
                .thenBy { kotlin.math.abs(anchor - it.second.jd) },
        )
        // Các ngày gợi ý cách nhau ít nhất 5 ngày để có lựa chọn thật (không chỉ hai ngày liền nhau).
        val chosen = mutableListOf<Pair<DayInfo, PickDay>>()
        for (d in ranked) { if (chosen.size >= count) break; if (chosen.none { kotlin.math.abs(it.second.jd - d.second.jd) < 5 }) chosen += d }
        val out = chosen.sortedBy { it.second.jd }.map { (info, d) ->
            Engage(
                d, 0, !d.good,
                trucNote = info.truc.takeIf { it in ENGAGE_TRUC }?.let { "theo lễ ăn hỏi, trực ${it.label}" },
                parentNote = parentClash(info, parents)?.let { "$it, nhẹ, không loại ngày" },
            )
        }
        return out to (if (avoid7) all.count { it.second.good && it.second.month7 } else 0)
    }

    fun schedule(
        weddingJd: Int, persons: List<Person>, today: Int, avoid7: Boolean, count: Int = 3,
        parents: List<WeddingHours.Parent> = emptyList(), dongChiAge: Boolean = AgeReckon.dongChi,
    ): Schedule {
        val prof = Picks.profile(Purpose.DINH_HON)
        val window = engageWindow(weddingJd, today)
        val (eng, skipped) = pickDays(window, weddingJd - 21, persons, parents, today, avoid7, count)
        val engage = eng.map { it.copy(daysBefore = weddingJd - it.day.jd) }
        // Dạm ngõ trước ngày ăn hỏi gợi ý sớm nhất: 1–8 tuần trước đó, lý tưởng khoảng 3 tuần; ưu tiên cuối tuần, 2–3 lựa chọn.
        // CN-c: ngày ăn hỏi sớm nhất quá gần (dạm ngõ phải cách hôm nay ít nhất 1 tuần) thì tính theo ngày ăn hỏi gợi ý kế tiếp, nói rõ.
        val anchors = engage.map { it.day.jd }.ifEmpty { listOf(weddingJd) }
        fun meetFor(anchor: Int): Pair<IntRange, List<Engage>> {
            val win = maxOf(anchor - ENGAGE_MAX, today + MEET_LEAD)..(anchor - ENGAGE_MIN)
            return win to pickDays(win, anchor - 21, persons, parents, today, avoid7, 3, weekendFirst = true).first.map { it.copy(daysBefore = anchor - it.day.jd) }
        }
        val firstTry = meetFor(anchors.first())
        val (anchor, found) = if (firstTry.second.isNotEmpty()) anchors.first() to firstTry
        else anchors.drop(1).asSequence().map { it to meetFor(it) }.firstOrNull { it.second.second.isNotEmpty() } ?: (anchors.first() to firstTry)
        // CN-d: chưa có ngày ăn hỏi gợi ý thì không xếp dạm ngõ (dạm ngõ tính theo ngày ăn hỏi); câu dưới phần dạm ngõ nói rõ.
        val (meetWindow, meet) = if (engage.isEmpty()) found.first to emptyList<Engage>() else found
        val returns = RETURN_DAYS.map { k -> returnDay(weddingJd + k, k, persons, prof) }
        val wDay = Picks.dayAt(Purpose.CUOI_HOI, persons, weddingJd, today, null, dongChiAge)
        val bedWindow = maxOf(today + 1, weddingJd - BED_DAYS)..(weddingJd - 1)
        return Schedule(
            weddingJd, window, engage,
            skipped7 = skipped,
            returns = returns,
            returnPick = RETURN_ORDER.firstNotNullOfOrNull { k -> returns.firstOrNull { it.daysAfter == k && it.ok } },
            hours = WeddingHours.plan(weddingJd, persons, parents),
            meetWindow = meetWindow, meet = meet, meetAnchor = anchor,
            weddingKimLau = wDay.yearBad, dongChiAge = Picks.dcOn(Purpose.CUOI_HOI, persons, dongChiAge),
            bed = bed(bedWindow, weddingJd, persons, today), bedWindow = bedWindow,
            party = party(weddingJd, persons, today),
        )
    }

    /** Ban ngày 5h–17h (lại mặt, khi 7h–13h không có giờ hợp tuổi). */
    private val DAYTIME = listOf(Chi.MAO, Chi.THIN, Chi.TI, Chi.NGO, Chi.MUI, Chi.THAN)

    private fun returnDay(jd: Int, k: Int, persons: List<Person>, prof: Picks.Profile): Return {
        val info = DayCalculator.of(jd)
        val issue = clash(info, persons) ?: if (TabooDay.QUY_KY in info.taboos) "Ngày Quy Kỵ, sách kiêng đi rồi trở về" else null
        val years = persons.map { it.year }
        fun ok(hs: List<Chi>) = hs.filter { !Picks.nhatPha(it, info.canChiDay.chi) }
        val hours = if (issue != null) emptyList()
        else ok(Picks.hours(info, prof, years)).ifEmpty { ok(Picks.hours(info, prof.copy(window = DAYTIME), years)) }
        return Return(jd, k, info.lunar, issue, hours)
    }

    /**
     * Kê giường cưới (an sàng, tùy nhà): chấm theo việc Kê giường mới cho hai vợ chồng trong [window] (tuần trước cưới). Ngày Tốt trước,
     * rồi ngày dùng được; cùng mức thì có giờ, ít lưu ý, sát ngày cưới hơn (nhiều nhà kê giường một, hai hôm trước cưới).
     */
    private fun bed(window: IntRange, weddingJd: Int, persons: List<Person>, today: Int): Bed? {
        if (window.isEmpty()) return null
        val prof = Picks.profile(Purpose.KE_GIUONG)
        // CN-e: ngày kê giường gợi ý phải có giờ kê giường (giờ hoàng đạo ban ngày hợp tuổi hai người, không phải giờ Nhật Phá).
        // Ngày chỉ còn giờ Nhật Phá (vd 14/12/2026, ngày Tuất: giờ Thìn 7h–9h xung ngày) thì không chọn. Cả tuần không có ngày nào có
        // giờ thì để trống: chủ sản phẩm chốt 3/12/2026 khuyên kê ngay sáng ngày cưới cho an toàn, không kê sớm hơn một tuần.
        fun cands(r: IntRange) = r.map { Picks.day(DayCalculator.of(it), Purpose.KE_GIUONG, prof, persons, it - today, null) }
            .filter { (it.good || it.usable) && it.hours.isNotEmpty() }
        val days = cands(window)
        val best = days.sortedWith(
            // Mức xếp chung ([Picks.rankGrade]): ngày có lưu ý (Nguyệt Tận…) hạ một bậc, nên ngày "Dùng được" không vướng đứng trước.
            compareByDescending<PickDay> { Picks.rankGrade(it) }.thenBy { it.warns.isNotEmpty() }.thenByDescending { it.good }.thenByDescending { it.jd },
        ).firstOrNull() ?: return null
        return Bed(best, weddingJd - best.jd)
    }

    /** Tiệc nhà gái hôm trước (tùy vùng): xung tuổi ai thì ghi chú; giờ khai tiệc là giờ hoàng đạo hợp tuổi 15h–21h. */
    private fun party(weddingJd: Int, persons: List<Person>, today: Int): Party? {
        val jd = weddingJd - 1
        if (jd <= today) return null
        val info = DayCalculator.of(jd)
        val prof = Picks.profile(Purpose.DINH_HON)
        val hour = Picks.hours(info, prof.copy(window = listOf(Chi.THAN, Chi.DAU, Chi.TUAT)), persons.map { it.year })
            .firstOrNull { !Picks.nhatPha(it, info.canChiDay.chi) }
        val taboo = listOf(TabooDay.TAM_NUONG, TabooDay.NGUYET_KY).firstOrNull { it in info.taboos }?.label
        return Party(jd, info.lunar, clash(info, persons), hour, taboo)
    }

    // ───────── Chữ cho thẻ (dùng chung giao diện và mẫu đầu ra) ─────────

    fun dateText(jd: Int): String = LunarCalendar.jdToDate(jd).let { "${WEEKDAY_NAMES[weekdayIndex(jd)]} ${it.day}/${it.month}/${it.year}" }

    fun beforeText(n: Int): String = if (n % 7 == 0) "trước cưới ${n / 7} tuần" else "trước cưới $n ngày"

    /**
     * Nhãn mức theo bộ chữ chung của danh sách ngày (CN-c): Rất tốt, Tốt; dưới Tốt (ngày Bình thường dùng được, hoặc đã hạ vì trực Kiến,
     * Mãn) là "Dùng được", như danh sách và thẻ năm, không dùng chữ "Bình thường" cho cùng một mức.
     */
    private fun gradeWord(e: Engage): String = if (e.shownGrade.ordinal >= Grade.TOT.ordinal) e.shownGrade.label else "Dùng được"

    /** Dòng mức của một ngày ăn hỏi: "Tốt · trước cưới 3 tuần"; trực Kiến, Mãn: "Dùng được (theo lễ ăn hỏi, trực Mãn) · …". */
    fun engageHead(e: Engage): String = "${gradeWord(e)}${e.trucNote?.let { " ($it)" } ?: ""} · ${beforeText(e.daysBefore)}"

    /** Dòng mức của một ngày dạm ngõ: "Tốt · Thứ Bảy · trước ngày ăn hỏi 3 tuần". */
    fun meetHead(e: Engage): String = "${gradeWord(e)}${e.trucNote?.let { " (${it.replace("lễ ăn hỏi", "lễ dạm ngõ")})" } ?: ""} · " +
        (if (e.day.weekend) "cuối tuần · " else "") + beforeText(e.daysBefore).replace("trước cưới", "trước ngày ăn hỏi")

    /**
     * Lý do ngắn: sao, trực, quan hệ tuổi của ngày, rồi mức theo từng người khi hai người khác mức
     * ("Hoàng đạo Kim Quỹ · trực Thành · tam hợp tuổi cô dâu · chú rể Tốt, cô dâu Rất tốt").
     */
    fun engageWhy(e: Engage): String {
        val per = e.day.personGrades.takeIf { g -> g.size == 2 && g[0].grade != g[1].grade }
            ?.joinToString(", ") { "${it.role.lowercase()} ${it.grade.label}" }
        // Lưu ý của ngày (Nguyệt Tận…) nói như ở các việc khác (CN-c).
        return listOfNotNull(e.day.reason, per, e.parentNote, e.day.warns.firstOrNull()?.let { "lưu ý: $it" }).joinToString(" · ")
    }

    fun engageHours(e: Engage): String =
        if (e.day.hours.isEmpty()) "Giờ đẹp: chưa có giờ hợp tuổi trong 7h–13h, nên hỏi thêm"
        else "Giờ đẹp: ${clockHours(e.day.hours)}" + (hoursAside(e.day, Picks.profile(Purpose.DINH_HON))?.let { ", $it" } ?: "")

    fun returnHead(r: Return): String = "${dateText(r.jd)} · ${r.daysAfter} ngày sau cưới"

    fun returnLine(r: Return): String = r.issue
        ?: if (r.hours.isEmpty()) "Không xung tuổi hai người" else "Không xung tuổi hai người · giờ tốt ${clockHours(r.hours)}"

    /** Câu dưới phần dạm ngõ. */
    fun meetNote(s: Schedule): String = when {
        // CN-d: chỉ nói "ngày ăn hỏi đã gần" khi có ngày ăn hỏi gợi ý.
        s.engage.isEmpty() && s.window.isEmpty() -> "Ngày cưới đã gần, chưa đủ thời gian xếp dạm ngõ riêng. Tùy nhà, nhiều nơi gộp dạm ngõ, ăn hỏi vào trước lễ cưới."
        s.engage.isEmpty() -> "Chưa có ngày ăn hỏi hợp tuổi trong 8 tuần trước cưới, nên app chưa xếp dạm ngõ. Tùy nhà, nhiều nơi gộp dạm ngõ với lễ ăn hỏi."
        s.meetWindow.isEmpty() || s.meet.isEmpty() -> "Ngày ăn hỏi đã gần, chưa có ngày dạm ngõ hợp tuổi trước đó. Tùy nhà, nhiều nơi gộp dạm ngõ với lễ ăn hỏi."
        // Dạm ngõ tính theo ngày ăn hỏi gợi ý kế tiếp: nói rõ để nhà chọn ăn hỏi sớm nhất thì biết gộp.
        s.engage.isNotEmpty() && s.meetAnchor != s.engage.first().day.jd ->
            "Ngày dạm ngõ tính theo ngày ăn hỏi ${dateText(s.meetAnchor)}; chọn ăn hỏi ${dateText(s.engage.first().day.jd)} thì nhiều nơi gộp dạm ngõ với ăn hỏi. Dạm ngõ là buổi gặp mặt nhỏ giữa hai nhà."
        else -> "Dạm ngõ là buổi gặp mặt nhỏ giữa hai nhà, trước ăn hỏi. Tùy nhà, nhiều nơi gộp với lễ ăn hỏi."
    }

    const val ENGAGE_SUB = "Gợi ý trong 1–8 tuần trước cưới, cách hôm nay ít nhất 2 tuần để kịp chuẩn bị, hợp tuổi hai người"

    /** Câu dưới phần ăn hỏi: ngày cưới quá gần, ít ngày Tốt, đã bỏ tháng 7 âm. */
    fun engageNote(s: Schedule): String? = buildList {
        when {
            s.window.isEmpty() -> add("Ngày cưới còn dưới 3 tuần, không đủ 2 tuần chuẩn bị lễ ăn hỏi. Tùy nhà, nhiều nơi làm lễ ăn hỏi gộp ngay trước lễ cưới.")
            s.engage.isEmpty() -> add("Trong 8 tuần trước ngày cưới chưa có ngày hợp tuổi hai người. Tùy nhà, có thể ăn hỏi sớm hơn hoặc hỏi xong cưới ngay.")
            s.engage.any { it.fallback } -> add("Khoảng này ít ngày Tốt, có thêm ngày dùng được (không xung tuổi, không phạm ngày kỵ).")
        }
        if (s.skipped7 > 0) add("Đã bỏ ${s.skipped7} ngày tốt rơi vào tháng 7 âm.")
    }.joinToString(" ").ifEmpty { null }

    fun returnNote(s: Schedule): String =
        if (s.returnPick == null) "Ba ngày sau cưới đều có điều nên tránh. Tùy nhà, có nơi lại mặt ngay trong ngày cưới; nên hỏi người lớn hai bên."
        else "Gợi ý ${dateText(s.returnPick.jd)}. Lại mặt thường 2–3 ngày sau cưới, có nơi ngay trong ngày hoặc hôm sau."

    /** Ngày cưới rơi vào Kim Lâu theo cách tính tuổi nhà đã chọn: một câu ở thẻ (cách tính chỉ nói ở đây khi thẻ năm đã ẩn). */
    fun kimLauNote(s: Schedule): String? = if (!s.weddingKimLau) null
    else "Ngày này rơi vào năm Kim Lâu của cô dâu" + (if (s.dongChiAge) " (nhà tính tuổi từ Đông Chí)" else "") + ". Nhiều nhà vẫn cưới và làm lễ hóa giải, nên hỏi người lớn."

    const val BED_TITLE = "Kê giường cưới (tùy nhà)"
    const val PARTY_TITLE = "Tiệc nhà gái hôm trước (tùy vùng)"

    /** Dòng mức của ngày kê giường: "Tốt · trước cưới 2 ngày". */
    fun bedHead(b: Bed): String = "${if (b.day.good) b.day.grade.label else "Dùng được"} · ${beforeText(b.daysBefore)}"

    fun bedHours(b: Bed): String = if (b.day.hours.isEmpty()) "Giờ kê giường: chưa có giờ hoàng đạo hợp tuổi hai người ban ngày, tùy nhà"
    else "Giờ kê giường: ${clockHours(b.day.hours.take(2))}"

    /** Câu dưới mục kê giường. */
    fun bedNote(s: Schedule): String = when {
        s.bedWindow.isEmpty() -> "Cưới đã sát; nhiều nhà kê giường ngay sáng ngày cưới, trước giờ đón dâu."
        s.bed == null -> "Tuần trước cưới chưa có ngày kê giường có giờ hợp tuổi hai người; nên kê ngay sáng ngày cưới, trước giờ đón dâu, cho chắc."
        else -> "Chọn theo việc Kê giường mới, hợp tuổi hai vợ chồng. Nhiều nhà nhờ một người song toàn (vợ chồng đủ đôi, con cái đề huề) kê và trải giường."
    }

    /** Dòng ngày tiệc nhà gái. */
    fun partyHead(p: Party): String = "${dateText(p.jd)} · hôm trước cưới"

    fun partyLine(p: Party): String = listOfNotNull(
        p.issue?.let { "$it; tiệc là tiệc mời khách, nhiều nhà vẫn đãi, hoặc đãi trưa ngày cưới" },
        p.hour?.let { "giờ khai tiệc ${clockHours(listOf(it))}, giờ hoàng đạo hợp tuổi hai người" } ?: "giờ khai tiệc tùy nhà, buổi chiều tối",
    ).joinToString(" · ").replaceFirstChar { it.uppercase() }

    /**
     * CN-h: hôm tiệc nhà gái rơi vào ngày Tam Nương (hoặc Nguyệt Kỵ): báo nhẹ, vì phần kê giường ngay trên lại tránh ngày này.
     * Tiệc là tiệc mời khách, không phải lễ, nên nhiều nhà không kiêng; nhà kỹ thì đãi trưa ngày cưới. Không loại, không đổi ngày.
     */
    fun partyTaboo(p: Party): String? = p.taboo?.let {
        "Hôm này là ngày $it; tiệc không phải lễ nên nhiều nhà không kiêng, nhà kỹ thì đãi trưa ngày cưới."
    }

    const val PARTY_NOTE = "Nhiều nơi miền Bắc nhà gái đãi họ hàng chiều tối hôm trước; có nơi đãi trưa ngày cưới. Tùy vùng."

    /** Bản chữ đầy đủ của thẻ (mẫu đầu ra, kiểm thử). */
    fun text(s: Schedule): String = buildString {
        appendLine("LỊCH CẢ ĐÁM")
        appendLine("Ngày cưới: ${dateText(s.weddingJd)} (${lunarWords(DayCalculator.of(s.weddingJd).lunar)})")
        kimLauNote(s)?.let { appendLine("  $it") }
        appendLine("Dạm ngõ")
        s.meet.forEach { e ->
            appendLine("  ${dateText(e.day.jd)} (${lunarWords(e.day.lunar)})")
            appendLine("    ${meetHead(e)}")
            appendLine("    ${engageWhy(e)}")
            appendLine("    ${engageHours(e)}")
        }
        appendLine("  ${meetNote(s)}")
        appendLine("Ăn hỏi, ${ENGAGE_SUB.replaceFirstChar { it.lowercase() }}")
        s.engage.forEach { e ->
            appendLine("  ${dateText(e.day.jd)} (${lunarWords(e.day.lunar)})")
            appendLine("    ${engageHead(e)}")
            appendLine("    ${engageWhy(e)}")
            appendLine("    ${engageHours(e)}")
        }
        engageNote(s)?.let { appendLine("  $it") }
        if (s.engage.isNotEmpty()) appendLine("  $ENGAGE_CUSTOM")
        appendLine(BED_TITLE)
        s.bed?.let { b ->
            appendLine("  ${dateText(b.day.jd)} (${lunarWords(b.day.lunar)})")
            appendLine("    ${bedHead(b)}")
            appendLine("    ${b.day.reason}")
            appendLine("    ${bedHours(b)}")
        }
        appendLine("  ${bedNote(s)}")
        s.party?.let { pt ->
            appendLine(PARTY_TITLE)
            appendLine("  ${partyHead(pt)} (${lunarWords(pt.lunar)})")
            appendLine("    ${partyLine(pt)}")
            partyTaboo(pt)?.let { appendLine("    $it") }
            appendLine("  $PARTY_NOTE")
        }
        append(WeddingHours.text(s.hours))
        appendLine("Lại mặt, để tham khảo")
        s.returns.forEach { r -> appendLine("  ${returnHead(r)}: ${returnLine(r)}") }
        appendLine("  ${returnNote(s)}")
    }

    const val ENGAGE_CUSTOM = "Theo lệ phổ biến; tùy nhà, có nơi hỏi xong cưới ngay."
}
