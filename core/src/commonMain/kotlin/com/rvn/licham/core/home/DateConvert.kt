package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.LunarDate
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.HoangDao
import com.rvn.licham.core.events.Holiday
import com.rvn.licham.core.events.Holidays

/**
 * Đổi ngày âm – dương v2 (mockup DN1–DN7), bản dùng chung cho iOS (chép từ ConvertModel.kt Android, test đối chiếu
 * ConvertDnTest.ios_*): logic thuần, test được.
 * Ngày đang xem luôn là một JD; "lịch nhập" (dương / âm) chỉ quyết định ô Ngày / Tháng / Năm đọc theo lịch nào.
 */
object DateConvert {
    const val MIN_YEAR = 1900
    const val MAX_YEAR = 2100

    /** Kết quả đặt ngày: JD và lời báo khi phải lùi (ngày 31/2, ngày 30 tháng thiếu, tháng nhuận năm không có). */
    data class Picked(val jd: Int, val note: String? = null)

    fun solarMonthLength(y: Int, m: Int): Int = when (m) {
        2 -> if ((y % 4 == 0 && y % 100 != 0) || y % 400 == 0) 29 else 28
        4, 6, 9, 11 -> 30
        else -> 31
    }

    fun setSolar(y: Int, m: Int, d: Int): Picked {
        val yy = y.coerceIn(MIN_YEAR, MAX_YEAR)
        val len = solarMonthLength(yy, m)
        val dd = d.coerceIn(1, len)
        val note = if (d > len) "Tháng $m năm $yy chỉ có $len ngày, đã lùi về ngày $len." else null
        return Picked(LunarCalendar.jdFromDate(dd, m, yy), note)
    }

    /** Các tháng âm của năm [y] theo thứ tự: (tháng, nhuận). Năm có tháng nhuận thì 13 tháng. */
    fun lunarMonths(y: Int): List<Pair<Int, Boolean>> {
        val lm = LunarCalendar.leapMonthOf(y)
        return (1..12).flatMap { m -> if (m == lm) listOf(m to false, m to true) else listOf(m to false) }
    }

    fun lunarMonthLength(y: Int, m: Int, leap: Boolean): Int = LunarCalendar.lunarMonthLength(y, m, leap) ?: 30

    fun setLunar(y: Int, m: Int, d: Int, leap: Boolean): Picked {
        val yy = y.coerceIn(MIN_YEAR, MAX_YEAR)
        val notes = mutableListOf<String>()
        val hasLeap = leap && LunarCalendar.leapMonthOf(yy) == m
        if (leap && !hasLeap) notes += "Năm ${CanChiCalculator.year(yy).label} không có tháng $m nhuận, đã chọn tháng $m thường."
        val len = lunarMonthLength(yy, m, hasLeap)
        if (d > len) notes += "Tháng ${lunarMonthName(m)}${if (hasLeap) " nhuận" else ""} năm ${CanChiCalculator.year(yy).label} thiếu, chỉ đến $len, đã lùi về ngày $len."
        val start = LunarCalendar.lunarMonthStartJd(yy, m, hasLeap) ?: LunarCalendar.jdFromDate(1, 1, yy)
        return Picked(start + d.coerceIn(1, len) - 1, notes.joinToString(" ").ifEmpty { null })
    }

    /** "Mùng 8 tháng Mười (8/10)", "Rằm tháng Tám (15/8)", "29 tháng Chạp (29/12)", có "nhuận" khi tháng nhuận. */
    fun lunarTitle(l: LunarDate): String {
        val leap = if (l.isLeap) " nhuận" else ""
        val day = when { l.day == 15 -> "Rằm"; l.day <= 10 -> "Mùng ${l.day}"; else -> "${l.day}" }
        return "$day tháng ${lunarMonthName(l.month)}$leap (${l.day}/${l.month}$leap)"
    }

    /**
     * Năm âm luôn kèm năm số (can chi lặp lại sau 60 năm: Bính Ngọ là 1966 hay 2026?): "năm Bính Ngọ (2026)".
     * Khác năm dương (trước Tết) thì nói rõ "(âm lịch 1965)" để khỏi tưởng nhập sai năm.
     */
    fun lunarYearText(lunarYear: Int, solarYear: Int): String =
        "năm ${CanChiCalculator.year(lunarYear).label} (${if (lunarYear != solarYear) "âm lịch " else ""}$lunarYear)"

    fun solarTitle(jd: Int): String {
        val s = LunarCalendar.jdToDate(jd)
        return "${WEEKDAY_NAMES[weekdayIndex(jd)]} ${s.day}/${s.month}/${s.year}"
    }

    /**
     * "hôm nay", "còn 303 ngày", "đã qua 52 ngày"; từ một năm trở lên đếm năm và tháng theo lịch:
     * "còn 1 năm 7 tháng" (vừa tròn), "còn hơn 1 năm 6 tháng" (dư dưới nửa tháng), "còn gần 1 năm 7 tháng" (dư từ nửa tháng).
     */
    fun relative(jd: Int, today: Int): String {
        val diff = jd - today
        when (diff) {
            0 -> return "hôm nay"
            1 -> return "ngày mai"
            -1 -> return "hôm qua"
        }
        val a = LunarCalendar.jdToDate(minOf(jd, today))
        val b = LunarCalendar.jdToDate(maxOf(jd, today))
        var months = (b.year - a.year) * 12 + (b.month - a.month)
        if (b.day < a.day) months -= 1
        if (months < 12) return if (diff > 0) "còn $diff ngày" else "đã qua ${-diff} ngày"
        val ay = a.year + (a.month - 1 + months) / 12
        val am = (a.month - 1 + months) % 12 + 1
        val rest = maxOf(jd, today) - LunarCalendar.jdFromDate(minOf(a.day, solarMonthLength(ay, am)), am, ay)
        val (total, lead) = when {
            rest == 0 -> months to ""
            rest < 15 -> months to "hơn "
            else -> (months + 1) to "gần "
        }
        val span = if (total % 12 == 0) "${total / 12} năm" else "${total / 12} năm ${total % 12} tháng"
        return if (diff > 0) "còn $lead$span" else "$lead$span trước"
    }

    /**
     * Ngày dương thuộc năm âm trước (tháng 1–2 dương, trước Tết): lời nhắc tuổi âm — chỗ người dùng hay nhầm nhất.
     * null khi năm âm trùng năm dương.
     */
    fun beforeTetNote(jd: Int): String? {
        val s = LunarCalendar.jdToDate(jd)
        val l = LunarCalendar.jdToLunar(jd)
        if (l.year == s.year) return null
        val old = CanChiCalculator.year(l.year).label
        val new = CanChiCalculator.year(s.year).label
        return "Ngày này còn thuộc năm $old âm lịch (trước Tết $new). Sinh ngày này là tuổi $old, không phải $new."
    }

    /**
     * Ngày âm ở một năm: [jd] luôn ở tháng thường. [shortTo]: tháng thiếu nên lùi về ngày này.
     * [leapSame]: năm có thêm tháng nhuận trùng tháng này, [leapJd] là ngày ấy trong tháng nhuận (tùy nhà có nơi làm cả hai).
     * [laterDays]: rơi muộn hơn năm trước bấy nhiêu ngày (dương lịch), vì giữa hai lần có một tháng nhuận:
     * tháng [laterLeapMonth] nhuận của năm [laterLeapYear] (năm này, đứng trước tháng giỗ; hoặc năm trước, sau tháng giỗ).
     * F-DN-b: không còn câu "muộn hơn mọi năm" (chuyên gia vòng 2: 2034, 2037 cũng muộn mà không ghi, nói quá).
     */
    data class YearRow(
        val year: Int, val jd: Int, val shortTo: Int? = null, val leapSame: Int? = null, val leapJd: Int? = null,
        val laterDays: Int? = null, val laterLeapMonth: Int? = null, val laterLeapYear: Int? = null,
    ) {
        /** Ghi chú dưới dòng năm, câu đủ ý. */
        val note: String?
            get() = listOfNotNull(
                shortTo?.let { "Tháng thiếu nên lấy ngày $it." },
                leapSame?.let { m -> "Năm này có thêm tháng $m nhuận. Giỗ làm vào tháng $m thường như ngày trên; tùy nhà, có nơi làm cả tháng nhuận (${leapJd?.let(::dayText)})." },
                laterDays?.let { n ->
                    val why = when {
                        laterLeapMonth == null -> ""
                        laterLeapYear == year -> " vì có tháng $laterLeapMonth nhuận đứng trước"
                        else -> " vì năm $laterLeapYear có tháng $laterLeapMonth nhuận"
                    }
                    "Muộn hơn năm trước $n ngày$why."
                },
            ).joinToString(" ").ifEmpty { null }

        /** Ghi chú gọn trong tin chia sẻ (bỏ lời giải thích "muộn hơn"). */
        val shareNote: String?
            get() = listOfNotNull(
                shortTo?.let { "tháng thiếu, lấy ngày $it" },
                leapSame?.let { m -> "năm có tháng $m nhuận; tùy nhà, có nơi làm cả ${leapJd?.let(::dayText)}" },
            ).joinToString("; ").ifEmpty { null }
    }

    private fun dayText(jd: Int): String { val s = LunarCalendar.jdToDate(jd); return "${WEEKDAY_NAMES[weekdayIndex(jd)]} ${s.day}/${s.month}" }

    /** Ngày âm [l] ở năm âm [y] (giỗ, sinh nhật âm): tháng nhuận thì lấy tháng thường (như nhắc giỗ), ngày 30 mà tháng thiếu lấy 29. */
    fun yearRow(l: LunarDate, y: Int): YearRow? {
        if (y > MAX_YEAR) return null
        val jd = regularJd(l, y) ?: return null
        val len = lunarMonthLength(y, l.month, false)
        val lm = LunarCalendar.leapMonthOf(y)
        val leapJd = if (lm == l.month) LunarCalendar.lunarMonthStartJd(y, lm, true)?.let { it + minOf(l.day, lunarMonthLength(y, lm, true)) - 1 } else null
        // So với cùng ngày âm năm trước: muộn hơn (thường 18–20 ngày) khi giữa hai lần có một tháng nhuận.
        val later = regularJd(l, y - 1)?.let { prev ->
            val p = LunarCalendar.jdToDate(prev)
            val sameDay = LunarCalendar.jdFromDate(minOf(p.day, solarMonthLength(p.year + 1, p.month)), p.month, p.year + 1)
            (jd - sameDay).takeIf { it > 0 }
        }
        val prevLm = LunarCalendar.leapMonthOf(y - 1)
        val (leapM, leapY) = when {
            later == null -> null to null
            lm != null && lm < l.month -> lm to y
            prevLm != null && prevLm >= l.month -> prevLm to (y - 1)
            else -> null to null
        }
        return YearRow(
            year = y, jd = jd,
            shortTo = len.takeIf { l.day > it },
            leapSame = lm?.takeIf { leapJd != null }, leapJd = leapJd,
            laterDays = later, laterLeapMonth = leapM, laterLeapYear = leapY,
        )
    }

    /** Ngày âm [l] (tháng thường) ở năm âm [y]; ngày 30 mà tháng thiếu lấy 29. */
    private fun regularJd(l: LunarDate, y: Int): Int? {
        if (y < MIN_YEAR || y > MAX_YEAR) return null
        val start = LunarCalendar.lunarMonthStartJd(y, l.month, false) ?: return null
        return start + minOf(l.day, lunarMonthLength(y, l.month, false)) - 1
    }

    /** "mùng 10", "rằm", "ngày 20" (chữ thường, dùng giữa câu). */
    private fun dayWord(d: Int): String = when { d == 15 -> "rằm"; d <= 10 -> "mùng $d"; else -> "ngày $d" }

    /**
     * Năm đang chọn có tháng nhuận trùng tháng của ngày âm [l]: báo ngày ở tháng kia (chọn tháng thường thì báo tháng nhuận,
     * chọn tháng nhuận thì báo tháng thường). null khi năm không có tháng nhuận trùng tháng ấy.
     */
    fun sameYearLeapNote(l: LunarDate): String? {
        if (LunarCalendar.leapMonthOf(l.year) != l.month) return null
        val other = !l.isLeap
        val start = LunarCalendar.lunarMonthStartJd(l.year, l.month, other) ?: return null
        val len = lunarMonthLength(l.year, l.month, other)
        val d = minOf(l.day, len)
        val m = l.month
        val head = if (l.isLeap) "Năm này có cả tháng $m thường" else "Năm này có thêm tháng $m nhuận"
        val short = if (d < l.day) " (tháng thiếu, lấy ngày $d)" else ""
        return "$head: ${dayWord(d)} tháng $m ${if (other) "nhuận" else "thường"} là ${solarTitle(start + d - 1)}$short. " +
            "Giỗ hay làm vào tháng $m thường; tùy nhà, có nơi làm cả hai."
    }

    /** Ngày đã lưu (giỗ, sinh nhật âm của người thân, kỷ niệm theo âm) để chạm là đổi ngay. [jd]: ngày gốc (ngày mất, ngày sinh). */
    data class SavedDay(val title: String, val day: Int, val month: Int, val leap: Boolean, val jd: Int) {
        /** "10/5 âm", "10/5 nhuận âm". */
        val dayText: String get() = "$day/$month${if (leap) " nhuận" else ""} âm"
    }

    /**
     * Từ Sự kiện (gồm cả sinh nhật người thân ở Cả nhà khi bật nhắc theo âm): các ngày theo âm lịch lặp hằng năm.
     * Giỗ đứng trước, sau đó theo lần sắp tới gần nhất. Bỏ Cúng lễ (cúng sao, cúng đất đai: không phải "ngày của một người").
     */
    fun savedDays(events: List<com.rvn.licham.core.events.UserEvent>, today: Int, max: Int = 8): List<SavedDay> {
        val gio = com.rvn.licham.core.events.EventType.GIO
        return events.asSequence()
            .filter { it.lunar && it.repeat == com.rvn.licham.core.events.Repeat.YEARLY && it.type != com.rvn.licham.core.events.EventType.CUNG_LE }
            .filter { it.month in 1..12 && it.day in 1..30 && it.year in MIN_YEAR..MAX_YEAR }
            .distinctBy { listOf(it.title.trim(), it.month, it.day, it.leap) }
            .map { e ->
                val jd = setLunar(e.year, e.month, e.day, e.leap).jd
                val next = upcomingYears(LunarCalendar.jdToLunar(jd), today, 1).firstOrNull()?.jd ?: Int.MAX_VALUE
                Triple(e, SavedDay(e.title.trim().ifEmpty { e.type.label }, e.day, e.month, e.leap, jd), next)
            }
            .sortedWith(compareBy({ it.first.type != gio }, { it.third }))
            .map { it.second }.take(max).toList()
    }

    /** Ngày âm này ở [count] năm sau năm [fromYear] (mặc định năm kế tiếp). */
    fun nextYears(l: LunarDate, count: Int = 3, fromYear: Int = l.year + 1): List<YearRow> =
        (0 until count).mapNotNull { k -> yearRow(l, maxOf(fromYear, l.year + 1) + k) }

    /**
     * Danh sách giỗ, sinh nhật âm: bắt đầu từ lần sắp tới (kể cả hôm nay). Ngày năm nay đã qua thì bắt đầu từ năm sau,
     * không tốn một dòng cho "đã qua … ngày".
     */
    fun upcomingYears(l: LunarDate, today: Int, count: Int = 3): List<YearRow> {
        var y = maxOf(l.year + 1, LunarCalendar.jdToLunar(today).year)
        while (true) {
            val r = yearRow(l, y) ?: return emptyList()
            if (r.jd >= today) break
            y++
        }
        return nextYears(l, count, y)
    }

    /** Tên ngày âm không kèm số: "Mùng 10 tháng Năm". */
    fun lunarName(l: LunarDate): String = lunarTitle(l.copy(isLeap = false)).substringBefore(" (")

    /**
     * Tin chia sẻ. Đổi từ dương: "16/11/2026 (Thứ Hai) = Mùng 8 tháng Mười (8/10) năm Bính Ngọ (2026) âm lịch".
     * Đổi từ âm: ngày âm đứng trước, kèm cả danh sách [rows] các năm tới để gửi anh em một lần.
     */
    fun shareText(jd: Int, lunarFrom: Boolean = false, rows: List<YearRow> = emptyList()): String {
        val s = LunarCalendar.jdToDate(jd)
        val l = LunarCalendar.jdToLunar(jd)
        val wd = WEEKDAY_NAMES[weekdayIndex(jd)]
        if (!lunarFrom) return "${s.day}/${s.month}/${s.year} ($wd) = ${lunarTitle(l)} ${lunarYearText(l.year, s.year)} âm lịch"
        val head = "${lunarTitle(l)} năm ${CanChiCalculator.year(l.year).label} (${l.year}) âm lịch = $wd ${s.day}/${s.month}/${s.year} dương lịch"
        if (rows.isEmpty()) return head
        val list = rows.joinToString("\n") { r ->
            val rs = LunarCalendar.jdToDate(r.jd)
            "${r.year}: ${WEEKDAY_NAMES[weekdayIndex(r.jd)]} ${rs.day}/${rs.month}/${rs.year}" + (r.shareNote?.let { " ($it)" } ?: "")
        }
        return "$head\n\n${lunarName(l)} âm lịch các năm tới:\n$list"
    }

    /**
     * Loại sự kiện mở sẵn khi bấm "Lưu sự kiện": đổi từ âm mà ngày đã qua (ngày mất) thì mở sẵn Giỗ, lặp hằng năm theo âm,
     * người dùng chỉ cần gõ tên; còn lại là "Khác", giữ lịch đang nhập. Trả về (loại, theo âm lịch).
     */
    fun savePreset(jd: Int, today: Int, lunarFrom: Boolean): Pair<com.rvn.licham.core.events.EventType, Boolean> =
        if (lunarFrom && jd < today) com.rvn.licham.core.events.EventType.GIO to true
        else com.rvn.licham.core.events.EventType.KHAC to lunarFrom
    // ------------------------------------------------------------ cho iOS (ConvertScreen Android)

    /** Thẻ kết quả: dòng lớn, dòng phụ, dòng lễ và tiết, dòng can chi và thần ngày, ghi chú thần, lời nhắc. */
    data class Result(val title: String, val sub: String, val festival: String, val canChi: String, val deityNote: String, val notices: List<String>)

    fun result(jd: Int, today: Int, lunarFrom: Boolean): Result {
        val s = LunarCalendar.jdToDate(jd)
        val l = LunarCalendar.jdToLunar(jd)
        val info = DayCalculator.of(jd)
        val d = HoangDao.of(info)
        val title = if (lunarFrom) solarTitle(jd) else lunarTitle(l)
        val sub = if (lunarFrom) relative(jd, today)
        else lunarYearText(l.year, s.year) + " · tháng ${if (lunarMonthLength(l.year, l.month, l.isLeap) == 30) "đủ" else "thiếu"}"
        val holiday = Holidays.between(jd, jd).firstOrNull { it.kind != Holiday.Kind.OBSERVANCE }?.displayName
        val festival = listOfNotNull(holiday, "Tiết ${info.solarTerm.label}").joinToString(" · ")
        val canChi = listOf("Ngày ${info.canChiDay.label}", "tháng ${info.canChiMonth.label}", d.label ?: "Ngày thường", d.name).joinToString(" · ")
        val notices = if (lunarFrom) listOfNotNull(sameYearLeapNote(l)) else listOfNotNull(beforeTetNote(jd))
        return Result(title, sub, festival, canChi, d.note.orEmpty(), notices)
    }

    /** Lời dưới lưới chọn ngày khi tháng không đủ ô; "" khi đủ. */
    fun dayHint(jd: Int, lunarFrom: Boolean): String {
        val s = LunarCalendar.jdToDate(jd)
        val l = LunarCalendar.jdToLunar(jd)
        val max = dayMax(jd, lunarFrom)
        return when {
            lunarFrom && max < 30 -> "Tháng ${lunarMonthName(l.month)}${if (l.isLeap) " nhuận" else ""} năm ${CanChiCalculator.year(l.year).label} thiếu, chỉ đến $max."
            !lunarFrom && max < 31 -> "Tháng ${s.month} năm ${s.year} có $max ngày."
            else -> ""
        }
    }

    fun dayMax(jd: Int, lunarFrom: Boolean): Int {
        val s = LunarCalendar.jdToDate(jd)
        val l = LunarCalendar.jdToLunar(jd)
        return if (lunarFrom) lunarMonthLength(l.year, l.month, l.isLeap) else solarMonthLength(s.year, s.month)
    }

    /** Đặt ngày / tháng / năm theo lịch đang nhập, giữ phần còn lại. [month] âm có thể kèm nhuận ([leap]). */
    fun withDay(jd: Int, lunarFrom: Boolean, day: Int): Picked {
        val s = LunarCalendar.jdToDate(jd); val l = LunarCalendar.jdToLunar(jd)
        return if (lunarFrom) setLunar(l.year, l.month, day, l.isLeap) else setSolar(s.year, s.month, day)
    }

    fun withMonth(jd: Int, lunarFrom: Boolean, month: Int, leap: Boolean): Picked {
        val s = LunarCalendar.jdToDate(jd); val l = LunarCalendar.jdToLunar(jd)
        return if (lunarFrom) setLunar(l.year, month, l.day, leap) else setSolar(s.year, month, s.day)
    }

    fun withYear(jd: Int, lunarFrom: Boolean, year: Int): Picked {
        val s = LunarCalendar.jdToDate(jd); val l = LunarCalendar.jdToLunar(jd)
        return if (lunarFrom) setLunar(year, l.month, l.day, l.isLeap) else setSolar(year, s.month, s.day)
    }

    /** Tháng âm của năm đang xem: số tháng và nhuận, xếp như lưới chọn tháng. */
    fun lunarMonthNumbers(y: Int): List<Int> = lunarMonths(y).map { it.first }
    fun lunarMonthLeaps(y: Int): List<Boolean> = lunarMonths(y).map { it.second }

    /** Lời xem trước khi gõ năm: "8/10 âm năm Ất Tỵ = Thứ Hai 17/11/2025". */
    fun yearPreview(jd: Int, lunarFrom: Boolean, y: Int): String {
        val s = LunarCalendar.jdToDate(jd); val l = LunarCalendar.jdToLunar(jd)
        if (y < MIN_YEAR || y > MAX_YEAR) return "Chọn năm từ $MIN_YEAR đến $MAX_YEAR."
        return if (lunarFrom) {
            val r = setLunar(y, l.month, l.day, l.isLeap)
            "${l.day}/${l.month}${if (l.isLeap) " nhuận" else ""} âm năm ${CanChiCalculator.year(y).label} = ${solarTitle(r.jd)}"
        } else {
            val r = setSolar(y, s.month, s.day)
            val rl = LunarCalendar.jdToLunar(r.jd)
            "${s.day}/${s.month}/$y = ${lunarTitle(rl).substringBefore(" (")} năm ${CanChiCalculator.year(rl.year).label}" + if (rl.year != y) " (trước Tết)" else ""
        }
    }

    /** Ngày âm của [jd] ở các năm tới, từ lần sắp tới. */
    fun upcoming(jd: Int, today: Int, count: Int): List<YearRow> = upcomingYears(LunarCalendar.jdToLunar(jd), today, count)

    fun isLeapDay(jd: Int): Boolean = LunarCalendar.jdToLunar(jd).isLeap

    /** Tiêu đề danh sách các năm của ngày âm [jd]. */
    fun yearsHead(jd: Int, today: Int, rows: List<YearRow>): String {
        val l = LunarCalendar.jdToLunar(jd)
        val now = LunarCalendar.jdToLunar(today).year
        val name = lunarName(l)
        return when {
            rows.firstOrNull()?.year == now -> "$name năm nay và các năm tới"
            l.year < now -> "$name các năm tới"
            else -> "$name các năm sau"
        }
    }

    /** Dòng một năm: "Thứ Hai 7/12". */
    fun rowDay(jd: Int): String { val s = LunarCalendar.jdToDate(jd); return "${WEEKDAY_NAMES[weekdayIndex(jd)]} ${s.day}/${s.month}" }

    /** Thẻ "Vừa đổi": dòng trên, dòng dưới. */
    fun recentTop(jd: Int, lunar: Boolean): String {
        val s = LunarCalendar.jdToDate(jd); val l = LunarCalendar.jdToLunar(jd)
        return if (lunar) "${l.day}/${l.month}${if (l.isLeap) " nhuận" else ""} âm ${l.year}" else "${s.day}/${s.month}/${s.year}"
    }

    fun recentSub(jd: Int, lunar: Boolean): String {
        val s = LunarCalendar.jdToDate(jd); val l = LunarCalendar.jdToLunar(jd)
        return if (lunar) "→ ${s.day}/${s.month}/${s.year}" else "→ ${l.day}/${l.month}/${l.year} ${CanChiCalculator.year(l.year).label}"
    }

    /** Loại sự kiện mở sẵn khi bấm "Lưu sự kiện" (mã EventType). */
    fun savePresetType(jd: Int, today: Int, lunarFrom: Boolean): String = savePreset(jd, today, lunarFrom).first.code
}
