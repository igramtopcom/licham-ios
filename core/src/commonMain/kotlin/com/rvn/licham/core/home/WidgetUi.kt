package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.HoangDao
import com.rvn.licham.core.events.EventsData
import com.rvn.licham.core.events.Holiday
import com.rvn.licham.core.events.Holidays
import com.rvn.licham.core.events.UserEvent
import com.rvn.licham.core.events.UserEventsJson

/*
 * Dữ liệu widget Hôm nay, Tuần, Tháng cho iOS, cùng luật với widget Android (androidApp widget/WidgetModel.kt, SPEC-034).
 * Android giữ bản riêng (gắn với kiểu của ui/home); hai nơi phải nói cùng một câu: ô tuần, ô tháng, dòng giờ tốt, tên dịp ngắn.
 */

/** Một ô lịch tuần, lịch tháng (Android DayCell). */
data class WidgetCell(
    val jd: Int,
    /** "T2" … "CN". */
    val dow: String,
    val solarDay: Int,
    /** "28", mùng 1 "1/11". */
    val lunarLabel: String,
    /** Mùng 1, rằm, Tết: số âm đậm. */
    val lunarBold: Boolean,
    val ram: Boolean,
    val today: Boolean,
    /** Ngoài tháng đang xem (lịch tháng). */
    val outside: Boolean,
    /** Chủ nhật, nghỉ lễ: số dương đỏ. */
    val red: Boolean,
    /** 1 Hoàng đạo (chấm vàng), -1 Hắc đạo (chấm xám), 0 ngày thường. */
    val tone: Int,
    /** Có ngày lễ hoặc sự kiện của bạn: vạch đỏ trên ô. */
    val event: Boolean,
    val mine: Boolean,
)

/** Lịch tháng của widget: "Tháng 12, 2026", "Tháng Mười – Mười Một âm", 4 đến 6 tuần từ Thứ Hai. */
data class WidgetMonth(val title: String, val subtitle: String, val cells: List<WidgetCell>) {
    val weeks: Int get() = cells.size / 7
}

/** Phần chữ riêng của widget Hôm nay (phần còn lại lấy từ [HomeSheet]). */
data class WidgetToday(
    /** "Tháng Mười", "Tháng\nMười Một": dưới số âm to. */
    val lunarMonthLabel: String,
    /** "Năm Bính Ngọ". */
    val lunarYear: String,
    /** "Đang giờ tốt, tới 7h" / "Giờ tốt kế: 13h–15h" / "Hết giờ tốt hôm nay". */
    val hourLine: String,
    val nowGood: Boolean,
    /** "Giờ tốt: 23h–3h, 7h–11h…" (giờ liền nhau gộp). */
    val goodHours: String,
)

object WidgetUi {
    /** Sự kiện của bạn cách hôm nay tối đa bấy nhiêu ngày thì hiện trên widget (Android WidgetData.EVENT_HORIZON). */
    const val EVENT_HORIZON = 30

    /** Tên dịp ở cỡ nhỏ dài tối đa bấy nhiêu ký tự. */
    const val CHIP_SHORT = 14

    /** Danh sách sự kiện app lưu (JSON); lỗi hay trống thì danh sách rỗng. */
    fun mine(raw: String?, todayJd: Int): List<UserEvent> =
        if (raw.isNullOrBlank()) emptyList() else runCatching { UserEventsJson.read(raw, todayJd) }.getOrDefault(emptyList())

    fun today(jd: Int, hour: Int): WidgetToday {
        val info = DayCalculator.of(jd)
        val l = info.lunar
        val all = info.gioHoangDao.sortedBy { it.ordinal }
        val cur = chiOfHour(hour)
        val nowGood = cur in all
        val next = all.firstOrNull { it.ordinal > cur.ordinal }
        val line = when {
            nowGood -> "Đang giờ tốt, tới ${chiHourRange(cur).substringAfter('–')}"
            next != null -> "Giờ tốt kế: ${chiHourRange(next)}"
            else -> "Hết giờ tốt hôm nay"
        }
        return WidgetToday(
            lunarMonthLabel = lunarMonthLabel(lunarMonthName(l.month) + if (l.isLeap) " nhuận" else "", l.month, l.isLeap),
            lunarYear = "Năm " + CanChiCalculator.year(l.year).label,
            hourLine = line,
            nowGood = nowGood,
            goodHours = goodHours(jd),
        )
    }

    /** Các giờ hoàng đạo trong ngày, giờ liền nhau gộp một khoảng (Android WidgetData.goodHours). */
    fun goodHours(jd: Int): String {
        val ords = DayCalculator.of(jd).gioHoangDao.map { it.ordinal }.sorted()
        val ranges = mutableListOf<IntRange>()
        for (o in ords) {
            val last = ranges.lastOrNull()
            if (last != null && last.last + 1 == o) ranges[ranges.size - 1] = last.first..o else ranges += o..o
        }
        return "Giờ tốt: " + ranges.joinToString(", ") { "${(it.first * 2 + 23) % 24}h–${(it.last * 2 + 1) % 24}h" }
    }

    /** Dòng tên tháng âm dưới số âm to (Android WidgetData.lunarMonthLabel): tên dài xuống dòng, dài nhất viết số. */
    fun lunarMonthLabel(name: String, month: Int, leap: Boolean): String = when {
        name.length <= 5 -> "Tháng $name"
        name.length <= 10 -> "Tháng\n$name"
        else -> "Tháng\n$month${if (leap) " nhuận" else ""}"
    }

    /** Tên dịp ngắn cho cỡ nhỏ (Android WidgetData.chipShort): "Rằm tháng Giêng · Tết Nguyên Tiêu" thành "Nguyên Tiêu". */
    fun chipShort(chip: String): String {
        val base = chip.substringAfter(" · ", chip).trim()
        val s = when {
            chip == "Ông Công Ông Táo" -> "Ông Táo"
            chip.startsWith("Rằm") && !chip.contains(" · ") -> "Rằm"
            chip.startsWith("Mùng 1 tháng") -> "Mùng 1"
            base.startsWith("Tết ") && base.length > CHIP_SHORT -> base.removePrefix("Tết ")
            base == "Giỗ Tổ Hùng Vương" -> "Giỗ Tổ"
            base.startsWith("Ngày ") && base.length > CHIP_SHORT -> base.removePrefix("Ngày ")
            else -> base
        }
        if (s.length <= CHIP_SHORT) return s
        val out = StringBuilder()
        for (w in s.split(' ')) {
            if (out.length + w.length + (if (out.isEmpty()) 0 else 1) > CHIP_SHORT) break
            if (out.isNotEmpty()) out.append(' ')
            out.append(w)
        }
        return out.toString().ifEmpty { s.take(CHIP_SHORT) }
    }

    /** [count] ô liền nhau từ [from]. [month] khác 0: ô ngoài tháng dương đó mờ đi (lịch tháng). */
    fun cells(from: Int, count: Int, todayJd: Int, raw: String?, month: Int): List<WidgetCell> {
        val to = from + count - 1
        val holidays = Holidays.between(from, to).groupBy { it.jd }
        val mineDays = EventsData.mine(mine(raw, todayJd), from, to).map { it.jd }.toSet()
        return (from..to).map { j ->
            val info = DayCalculator.of(j)
            val l = info.lunar
            val hs = holidays[j].orEmpty()
            val deity = HoangDao.of(info)
            WidgetCell(
                jd = j, dow = WEEKDAY_SHORT[weekdayIndex(j)], solarDay = info.solar.day,
                lunarLabel = if (l.day == 1) "${l.day}/${l.month}${if (l.isLeap) "nh" else ""}" else "${l.day}",
                lunarBold = l.day == 1 || l.day == 15 || hs.any { it.kind == Holiday.Kind.TET },
                ram = l.day == 15, today = j == todayJd,
                outside = month != 0 && info.solar.month != month,
                red = weekdayIndex(j) == 6 || hs.any { it.isPublicHoliday || it.kind == Holiday.Kind.TET },
                tone = if (deity.label == null) 0 else if (deity.isHoangDao) 1 else -1,
                event = hs.isNotEmpty() || j in mineDays,
                mine = j in mineDays,
            )
        }
    }

    /** Tuần cuộn của widget Tuần: hôm qua, hôm nay, năm ngày tới. */
    fun week(todayJd: Int, raw: String?): List<WidgetCell> = cells(todayJd - 1, 7, todayJd, raw, 0)

    /** Lịch tháng lệch [offset] tháng so với tháng của [todayJd]: đủ số tuần (4 đến 6), tuần từ Thứ Hai. */
    fun month(todayJd: Int, offset: Int, raw: String?): WidgetMonth {
        val s = LunarCalendar.jdToDate(todayJd)
        val idx = s.year * 12 + (s.month - 1) + offset
        val year = idx.floorDiv(12)
        val month = idx.mod(12) + 1
        val first = LunarCalendar.jdFromDate(1, month, year)
        val next = if (month == 12) LunarCalendar.jdFromDate(1, 1, year + 1) else LunarCalendar.jdFromDate(1, month + 1, year)
        val start = WeekCells.weekStart(first)
        val weeks = (next - start + 6) / 7
        return WidgetMonth("Tháng $month, $year", MonthText.lunarSubtitle(year, month).substringBefore(" · "),
            cells(start, weeks * 7, todayJd, raw, month))
    }
}
