package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.DayInfo
import com.rvn.licham.core.day.HoangDao
import com.rvn.licham.core.day.ProverbNotes
import com.rvn.licham.core.day.Proverbs
import com.rvn.licham.core.day.SolarTermNotes
import com.rvn.licham.core.events.Holiday
import com.rvn.licham.core.events.HolidayText
import com.rvn.licham.core.events.Holidays
import com.rvn.licham.core.score.DayScorer
import com.rvn.licham.core.score.PurposeRules
import com.rvn.licham.core.score.Purpose
import kotlin.math.roundToInt

/**
 * Phần đầu tờ lịch Trang chủ: chip, ngày lễ, câu dưới can chi. Android (HomeData.day) và iOS (HomeSheets.of) cùng dựng từ đây
 * để hai app ghi giống nhau.
 */
class SheetLead(
    val le: LeInfo?,
    /** Mai là ngày lễ (chỉ khi hôm nay không phải ngày lễ). */
    val eve: LeInfo?,
    /** Chip đầu tờ lịch; [Pair.second]: true Hoàng đạo, false Hắc đạo, null chip thường. */
    val chips: List<Pair<String, Boolean?>>,
    /** Chip đầu là ngày lễ có bài viết: tên theo Holiday.name. */
    val chipHoliday: String?,
    /** Ngày lễ dương lịch được nghỉ chính thức, chip tông son (trừ 27/7). */
    val stateHoliday: String?,
    /** Chip đầu là tên tiết khí. */
    val termChip: Boolean,
    /** Ngày nghỉ lễ chính thức: số dương lịch tô đỏ. */
    val dayOff: Boolean,
    /** Câu dưới can chi: tục ngữ, câu ghim của ngày, hoặc dòng ý nghĩa ngày lễ. */
    val proverb: String,
    val pinnedProverb: Boolean,
    val canChiItems: List<String>,
) {
    /** Câu dưới can chi là tục ngữ (trong ngoặc kép) hay dòng ý nghĩa lễ (chữ thẳng). */
    val quoted: Boolean get() = le == null || pinnedProverb
}

object SheetLeads {
    fun of(info: DayInfo, deity: HoangDao.Deity = HoangDao.of(info)): SheetLead {
        val jd = info.jd
        val isTetDay = !info.lunar.isLeap && info.lunar.month == 1 && info.lunar.day <= 3
        val holidays = Holidays.between(jd, jd)
        val le = LeDay.of(info)
        val pin = Proverbs.special(jd)?.takeIf { le == null || it.overLe }
        val eve = if (le == null) LeDay.of(DayCalculator.of(jd + 1)) else null
        val festival = holidays.firstOrNull { it.kind == Holiday.Kind.TET || it.kind == Holiday.Kind.LUNAR_FESTIVAL || it.isPublicHoliday }
        // Ngày lễ ứng với chip đầu: ngày lễ âm lịch (kể cả Rằm, Mùng 1) khi chip là chip vàng, không thì ngày lễ đang hiện tên.
        val chipHoliday = (if (le != null) holidays.firstOrNull {
            it.kind == Holiday.Kind.TET || it.kind == Holiday.Kind.LUNAR_FESTIVAL || it.kind == Holiday.Kind.RAM || it.kind == Holiday.Kind.MUNG_MOT
        } else festival)?.takeIf { HolidayText.of(it) != null }?.name
        val state = festival?.takeIf { le == null && it.kind == Holiday.Kind.NATIONAL && it.isPublicHoliday && it.name != "Thương binh Liệt sĩ" }
        // Tên hiện có "Ngày …" khi cần cho dễ hiểu (Holiday.displayName, vd "Ngày Quốc khánh").
        val festivalLabel = festival?.displayName
        val chips = buildList<Pair<String, Boolean?>> {
            add((le?.chip ?: festivalLabel ?: "Tiết ${SolarTermNotes.termOf(jd).label}") to null)
            // Chủ sản phẩm 24/11/2026: ngày thường (không Hoàng đạo, không Hắc đạo) không hiện chip "Thần trực · …" trên tờ lịch;
            // tên thần vẫn có ở Chi tiết ngày và trong lời đánh giá.
            if (deity.label != null) add(deity.chip to deity.isHoangDao)
        }
        return SheetLead(
            le = le, eve = eve, chips = chips, chipHoliday = chipHoliday, stateHoliday = state?.name,
            termChip = le == null && festivalLabel == null,
            dayOff = holidays.any { it.isPublicHoliday },
            // Câu ghim đúng lễ (giỗ Tổ 10/3, mùng 2 Tết) thay dòng ý nghĩa lễ; ngày lễ khác giữ dòng ý nghĩa.
            proverb = pin?.text ?: le?.meaning ?: if (isTetDay) "An khang thịnh vượng, vạn sự như ý." else Proverbs.forDay(jd),
            pinnedProverb = pin != null,
            canChiItems = listOf("Ngày ${info.canChiDay.label}", "Tháng ${info.canChiMonth.label}", "Trực ${info.truc.label}", "Sao ${info.star28.name}"),
        )
    }
}

/**
 * Một giờ hoàng đạo trên tờ lịch (thẻ Giờ hoàng đạo, HoursCard Android). [state]: -1 đã qua, 0 hiện tại, 1 kế tiếp, 2 chưa tới;
 * ngày khác hôm nay luôn 2. [strong]: ô nổi bật duy nhất (giờ hiện tại, không có thì giờ kế tiếp). [tag]: dòng nhỏ trên tên giờ.
 */
data class SheetHour(val name: String, val range: String, val state: Int, val strong: Boolean, val tag: String)

/** Buổi trong ngày của một giờ chi: nhãn cho ô chưa tới, giúp đọc nhanh "giờ Thân" là lúc nào. */
fun dayPart(chi: Chi): String = when (chi.ordinal) {
    0, 1, 11 -> "Đêm"
    2 -> "Rạng sáng"
    3, 4, 5 -> "Sáng"
    6 -> "Trưa"
    7, 8 -> "Chiều"
    else -> "Tối"
}

/**
 * Thẻ cúng lễ dưới tờ lịch (LeCard Android): chỉ khi ngày có lễ cúng (mùng 1, Rằm, Tết…) và có bài khấn.
 * [motif]: tên LeMotif (MOON_FULL, LOTUS…) để giao diện chọn hình.
 */
data class SheetLe(
    val motif: String, val label: String, val title: String, val sub: String?, val hours: String?, val note: String?,
    val offer: String, val prayers: List<RitualLine>,
)

/** Thẻ hôm trước ngày lễ (EveCard Android): "Mai là Rằm tháng Chạp", ngày, lễ vật cần chuẩn bị. */
data class SheetEve(val motif: String, val title: String, val line: String, val prepare: String)

/**
 * Một chip đầu tờ lịch. [tone]: 1 Hoàng đạo, -1 Hắc đạo, 0 chip thường (tên tiết, ngày lễ).
 * [kind]: 0 chip thường, 1 lễ âm lịch (chip vàng có hình [motif]), 2 lễ dương lịch nghỉ chính thức (tông son), 3 tiết khí (chạm mở phần về tiết).
 * [holiday]: tên ngày lễ có bài viết (chạm để đọc). [term]: tên enum tiết khí khi [kind] = 3, để chọn biểu tượng.
 */
data class SheetChip(
    val label: String, val tone: Int, val kind: Int = 0, val motif: String? = null, val holiday: String? = null, val term: String? = null,
) {
    /** Chip trang trọng (lễ âm lịch, lễ nghỉ chính thức) chiếm trọn một dòng. */
    val strong: Boolean get() = kind == 1 || kind == 2
}

/** Họa tiết ở góc tờ lịch: [decor] tên SheetDecor, [solar] nằm ở cột Dương lịch (vẽ đối xứng gương). */
data class SheetMotif(val decor: String, val solar: Boolean)

/**
 * Ô ngày Tết thay ô đánh giá (ngày cuối năm, mùng 1–3). [label] "NGÀY TẾT" / "CUỐI NĂM"; [travelLead] phần đậm của dòng xuất hành
 * (mùng 1–3), [travel] phần còn lại.
 */
data class SheetTetDay(val label: String, val title: String, val line: String, val travelLead: String?, val travel: String?)

/** Phần về tiết khí mở dưới câu tục ngữ (chạm chip tiết, hoặc câu của ngày đầu tiết). */
data class SheetTermNote(
    /** Ngày đầu tiết: câu trên tờ lịch là câu của tiết, nghĩa câu đứng đầu. */
    val sayingMeaningFirst: String?,
    /** "Tiết Đông Chí · 22/12 – 4/1". */
    val title: String,
    /** "Giao tiết lúc … (giờ Việt Nam)." chỉ ở ngày đầu tiết. */
    val moment: String?,
    val meaning: String,
    val note: String,
    /** Ca dao của tiết khi câu trên tờ lịch không phải câu đó. */
    val saying: String?,
    val sayingMeaning: String?,
)

/**
 * Tờ lịch của một ngày, gọn cho app iOS (chỉ chữ và số nguyên, dễ dùng từ Swift). Mọi chữ dựng ở lõi theo đúng quy tắc của Android.
 */
data class HomeSheet(
    val jd: Int,
    val isToday: Boolean,
    /** Lời chào đầu trang ("Chào buổi sáng", dịp Tết "Xuân Bính Ngọ"). */
    val greeting: String,
    val weekday: String,
    val solarDay: Int,
    /** "Tháng 12, 2026". */
    val solarMonthLine: String,
    val lunarDay: Int,
    /** "Tháng Mười Một nhuận", tách dòng "Tháng đủ" / "Tháng thiếu" ở [lunarMonthLength]. */
    val lunarMonthName: String,
    val lunarMonthLength: String,
    /** "Năm Bính Ngọ". */
    val lunarYearLine: String,
    val dayOff: Boolean,
    val tetMode: Boolean,
    val chips: List<SheetChip>,
    val canChiItems: List<String>,
    val proverb: String,
    val proverbQuoted: Boolean,
    /** Nhãn mức ("Tốt"), tiêu đề ("Ngày tốt"), số đoạn tô 1..5, lý do, lời khuyên chung. */
    val gradeLabel: String,
    val gradeTitle: String,
    val gradeSegments: Int,
    /** 0..4 theo [Grade.ordinal]: để tô màu theo mức (≥ Tốt xanh, Bình thường vàng, thấp hơn cam). */
    val gradeLevel: Int,
    val reason: String,
    val advice: String,
    val hours: List<SheetHour>,
    /** Dòng phụ cạnh tiêu đề thẻ giờ: "6 giờ tốt", "Còn 3 giờ tốt", "Đã qua hết hôm nay". */
    val hoursNote: String,
    /** "Bây giờ không phải giờ hoàng đạo." khi hôm nay còn giờ tốt mà giờ này không phải. */
    val hoursNowNote: String?,
    /** Thẻ "Hôm nay nên làm gì" (chưa theo tuổi): việc nên làm, nên tránh, lý do kỵ, dòng việc nhà, tuổi xung. */
    val nen: List<String>,
    val nenGood: Boolean,
    val ky: List<String>,
    val kyReason: String?,
    val chores: String,
    val xung: List<String>,
    /** Dải tuần (Thứ Hai đến Chủ nhật) chứa ngày [jd]. */
    val week: List<WeekCell>,
    val le: SheetLe?,
    val eve: SheetEve?,
    /** Màu gáy theo dịp: tên SheetDecor (TET, RAM, MUNG1…), null là gáy thường của app. */
    val decorBind: String?,
    /** Lễ quốc gia: chỉ son dưới gáy thay chỉ vàng. */
    val decorNational: Boolean,
    val motifs: List<SheetMotif>,
    /** Mức lễ (0 thường, 1 rằm/mùng 1, 2 lễ tết cổ truyền): mức 2 có chỉ vàng dưới gáy khi không có chủ đề dịp. */
    val leTier: Int,
    /** Mùng 1–3 Tết: góc khung chỉ son quanh phần ngày. */
    val isTetDay: Boolean,
    val tetDay: SheetTetDay?,
    /** Lời giải nghĩa câu tục ngữ (chạm câu để mở). */
    val proverbMeaning: String?,
    val termNote: SheetTermNote?,
    /** 0 câu không chạm được, 1 chạm mở lời giải nghĩa, 2 chạm mở phần về tiết. */
    val proverbTap: Int,
)

object HomeSheets {
    /**
     * [todayJd]: hôm nay theo giờ máy (AppZone). [hour]: giờ hiện tại theo giờ máy (0–23), chỉ dùng khi [jd] là hôm nay.
     */
    fun of(jd: Int, todayJd: Int, hour: Int): HomeSheet {
        val info = DayCalculator.of(jd)
        val deity = HoangDao.of(info)
        val lead = SheetLeads.of(info, deity)
        val tetMode = isTetPeriod(info)
        val general = PurposeRules.apply(DayScorer.score(info, Purpose.TOT_XAU_CHUNG), info).percentage.roundToInt()
        val grade = gradeOf(general, deity.isHacDao)
        val scored = scoredPurposes(info)
        val tasks = DayTasks.of(info, scored)
        val isToday = jd == todayJd
        val cur = chiOfHour(hour)
        val all = info.gioHoangDao.sortedBy { it.ordinal } // Tý (23h đêm trước) đứng đầu ngày
        val hasNow = isToday && cur in all
        val next = if (isToday) all.firstOrNull { it.ordinal > cur.ordinal } else null
        val hours = all.map { c ->
            val state = when {
                !isToday -> 2
                c == cur -> 0
                c == next -> 1
                c.ordinal < cur.ordinal -> -1
                else -> 2
            }
            SheetHour(
                c.label, chiHourRange(c), state, strong = state == 0 || (state == 1 && !hasNow),
                tag = when (state) { 0 -> "Hiện tại"; 1 -> "Kế tiếp"; -1 -> "Đã qua"; else -> dayPart(c) },
            )
        }
        val ahead = hours.count { it.state >= 0 }
        val theme = SheetDecors.themeFor(info)
        val term = SolarTermNotes.termOf(jd)
        val meaning = if (lead.quoted) ProverbNotes.of(lead.proverb) else null
        val termText = SolarTermNotes.of(term)
        val isTermSaying = termText != null && termText.saying == lead.proverb
        val tetKind = TetDays.of(info)
        val l = info.lunar
        val s = info.solar
        return HomeSheet(
            jd = jd, isToday = isToday, greeting = greeting(info, hour),
            weekday = WEEKDAY_NAMES[weekdayIndex(jd)],
            solarDay = s.day, solarMonthLine = "Tháng ${s.month}, ${s.year}",
            lunarDay = l.day,
            lunarMonthName = "Tháng ${lunarMonthName(l.month)}" + if (l.isLeap) " nhuận" else "",
            lunarMonthLength = if (info.lunarMonthLength == 30) "Tháng đủ" else "Tháng thiếu",
            lunarYearLine = "Năm ${info.canChiYear.label}",
            dayOff = lead.dayOff, tetMode = tetMode,
            chips = lead.chips.mapIndexed { i, (t, hd) ->
                val kind = when {
                    i != 0 -> 0
                    lead.le != null -> 1
                    lead.stateHoliday != null -> 2
                    lead.termChip && lead.chipHoliday == null -> 3
                    else -> 0
                }
                SheetChip(
                    t, when (hd) { true -> 1; false -> -1; null -> 0 }, kind,
                    motif = if (kind == 1) lead.le?.motif?.name else null,
                    holiday = if (i == 0) lead.chipHoliday else null,
                    term = if (kind == 3) term.name else null,
                )
            },
            canChiItems = lead.canChiItems,
            proverb = lead.proverb, proverbQuoted = lead.quoted,
            gradeLabel = grade.label, gradeTitle = grade.dayTitle, gradeSegments = grade.segments, gradeLevel = grade.ordinal,
            reason = DayReason.general(info, deity, general, tetMode),
            advice = DayReason.advice(grade, info, scored),
            hours = hours, hoursNote = when {
                !isToday -> "${hours.size} giờ tốt"
                ahead == 0 -> "Đã qua hết hôm nay"
                else -> "Còn $ahead giờ tốt"
            },
            hoursNowNote = if (isToday && hasNow.not() && ahead > 0) "Bây giờ không phải giờ hoàng đạo." else null,
            nen = tasks.nen.map { it.first }, nenGood = tasks.nenGood, ky = tasks.ky, kyReason = tasks.kyReason,
            chores = DayTasks.chores(info, null),
            xung = info.ageConflict.split(",").map { it.trim() }.filter { it.isNotEmpty() },
            week = WeekCells.of(jd),
            le = lead.le?.takeIf { it.tier > 0 }?.let { le ->
                val prayers = Rituals.on(jd)
                if (prayers.isEmpty()) null
                else SheetLe(
                    le.motif.name, if (isToday) "${le.label} HÔM NAY" else le.label, le.title,
                    Rituals.cardSub(le.motif, prayers.map { Rituals.rank(it.short, it.cats) }), le.hours, le.note, le.offer,
                    prayers.map { RitualLine(it.id, Rituals.cardTitle(it.short), Rituals.cardNote(it.short)) },
                )
            },
            eve = lead.eve?.takeIf { Rituals.on(jd + 1).isNotEmpty() }?.let { eve ->
                val t = jd + 1
                val ts = LunarCalendar.jdToDate(t)
                val tl = LunarCalendar.jdToLunar(t)
                SheetEve(
                    eve.motif.name, "Mai là ${eve.chip.substringBefore(" · ")}",
                    "${WEEKDAY_NAMES[weekdayIndex(t)]} ${ts.day}/${ts.month} (${tl.day}/${tl.month}${if (tl.isLeap) " nhuận" else ""} âm) · nhiều nhà cúng từ tối hôm trước",
                    "Chuẩn bị: ${eve.offer}.",
                )
            },
            decorBind = theme?.bind?.name, decorNational = theme?.bind?.national == true,
            motifs = theme?.motifs.orEmpty().map { SheetMotif(it.decor.name, it.solar) },
            leTier = lead.le?.tier ?: 0,
            isTetDay = !l.isLeap && l.month == 1 && l.day <= 3,
            tetDay = tetKind?.let { k ->
                val (title, line) = TetDays.text(k)
                val travel = if (k != TetDay.TAT_NIEN) TetDays.travelLine(info, if (isToday) cur else null) else null
                SheetTetDay(if (k == TetDay.TAT_NIEN) "CUỐI NĂM" else "NGÀY TẾT", title, line, travel?.first, travel?.second)
            },
            proverbMeaning = meaning,
            termNote = termText?.let { t ->
                val (a, b) = SolarTermNotes.range(jd)
                val sa = LunarCalendar.jdToDate(a); val sb = LunarCalendar.jdToDate(b)
                SheetTermNote(
                    sayingMeaningFirst = if (isTermSaying && t.sayingMeaning.isNotBlank()) t.sayingMeaning else null,
                    title = "Tiết ${term.label} · ${sa.day}/${sa.month} – ${sb.day}/${sb.month}",
                    moment = SolarTermNotes.startMoment(a)?.let { termMomentVn(it) },
                    meaning = t.meaning, note = t.note,
                    saying = t.saying.takeIf { it.isNotBlank() && !isTermSaying },
                    sayingMeaning = t.sayingMeaning.takeIf { it.isNotBlank() && t.saying.isNotBlank() && !isTermSaying },
                )
            },
            proverbTap = when { isTermSaying -> 2; meaning != null -> 1; else -> 0 },
        )
    }
}
