package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.DayInfo
import com.rvn.licham.core.day.XuatHanhDirections
import com.rvn.licham.core.events.Holiday
import com.rvn.licham.core.events.HolidayText
import com.rvn.licham.core.events.Holidays
import com.rvn.licham.core.events.anniversary
import com.rvn.licham.core.events.occurrences

/** Một lời chúc gửi được: [to] nhãn người nhận ("Bố mẹ"), [text] lời chúc. */
data class GreetingLine(val to: String, val text: String)

/**
 * Thẻ ngày lễ lớn hôm nay trên Trang chủ (HolidayGreetingCard Android): [label] "HÔM NAY · 20/11", [title] dòng chào, [line] lời của app.
 * [lunar]: ngày lễ âm lịch thì nút, chữ nhấn theo tông nâu đồng. [send]: có lời chúc gửi được ([greetings]). [holiday]: tên để mở bài.
 */
data class SheetGreeting(
    val label: String, val title: String, val line: String, val lunar: Boolean, val send: Boolean,
    val greetings: List<GreetingLine>, val holiday: String,
)

/** Một hướng thần trong thẻ Xuất hành đầu năm. [avoid]: Hạc Thần (nên tránh). */
data class XuatGod(val god: String, val direction: String, val note: String, val avoid: Boolean)

/** Một giờ xuất hành: tên, khoảng giờ, đã qua (hôm nay). */
data class XuatHour(val name: String, val range: String, val past: Boolean)

/** Thẻ "Xuất hành đầu năm" (tháng Giêng trong dịp Tết, XuatHanhCard Android). */
data class SheetXuat(val day: String, val gods: List<XuatGod>, val note: String, val hours: List<XuatHour>, val clashNote: String?)

/** Một dòng thẻ "Sắp tới" (ngày lễ). [remindByDefault]: Rằm, Mùng 1, vía Thần Tài, ông Công ông Táo nhắc sẵn. */
data class UpcomingRow(
    val jd: Int, val day: Int, val month: Int, val title: String, val subtitle: String, val daysLeft: Int,
    val isTet: Boolean, val remindByDefault: Boolean, val holiday: String,
    /** Dòng sự kiện của bạn (giỗ, sinh nhật…): id sự kiện; null là ngày lễ. */
    val eventId: String? = null,
) {
    /** Khóa nhắc "jd:tên" (như EventItem.key Android). */
    val key: String get() = "$jd:$title"
    /** Dấu Tết thay chuông (Tết, Giao thừa, Mùng 2, Mùng 3): "HOA_DAO", "PHAO_HOA", "HOA_MAI", "LI_XI"; null = có chuông. */
    val tetMark: String? get() = HolidayReminders.tetMark(title, isTet)
}

/** Một thông báo nhắc ngày lễ: báo lúc [minutes] phút sau 0 giờ ngày [notifyJd] (giờ máy). */
data class ReminderPlan(val id: String, val notifyJd: Int, val minutes: Int, val title: String, val text: String, val keys: List<String>)

/**
 * Nhắc ngày lễ (ReminderPrefs + phần ngày lễ của Reminders Android): chỉ lưu khóa người dùng tự bật / tự tắt; Rằm, Mùng 1 theo công
 * tắc cả loạt (mặc định bật); nhắc hôm trước lúc [at] (mặc định 7:00 sáng). Hai ngày lễ cùng ngày gộp một thông báo.
 * Giao thừa, Mùng 1–3 Tết không có chuông (dấu Tết thay) nên không nhắc.
 */
object HolidayReminders {
    const val WINDOW_DAYS = 60

    fun tetMark(title: String, isTet: Boolean): String? = when {
        isTet -> "HOA_DAO"
        title == "Giao thừa" -> "PHAO_HOA"
        title == "Mùng 2 Tết" -> "HOA_MAI"
        title == "Mùng 3 Tết" -> "LI_XI"
        else -> null
    }

    fun seriesOf(title: String): String? = when {
        title.startsWith("Rằm tháng") -> "ram"
        title.startsWith("Mùng 1 tháng") -> "m1"
        else -> null
    }

    fun isOn(on: Set<String>, off: Set<String>, ram: Boolean, mungMot: Boolean, key: String, title: String, byDefault: Boolean): Boolean {
        if (key in on) return true
        if (key in off) return false
        if (!byDefault) return false
        return when (seriesOf(title)) { "ram" -> ram; "m1" -> mungMot; else -> true }
    }

    private class Item(val key: String, val jd: Int, val title: String, val sub: String, val isTet: Boolean, val byDefault: Boolean, val monthly: Boolean)

    /** Ngày lễ trong [from, to] như EventsData.holidays (dòng phụ chung đổi thành ngày âm). */
    private fun items(from: Int, to: Int): List<Item> = Holidays.between(from, to).distinctBy { it.jd to it.name }.map { h ->
        val (title, sub) = MonthText.holidayLabel(h)
        val l = LunarCalendar.jdToLunar(h.jd)
        val generic = sub == "Nghỉ lễ" || sub == "Ngày kỷ niệm" || sub == "Lễ âm lịch"
        Item(
            "${h.jd}:$title", h.jd, title, if (generic) "${l.day}/${l.month}${if (l.isLeap) " nhuận" else ""} âm" else sub,
            h.kind == Holiday.Kind.TET && h.name == "Tết Nguyên Đán",
            h.isMonthly || h.name == "Vía Thần Tài" || h.name == "Ông Công Ông Táo", h.isMonthly,
        )
    }

    private fun dateText(jd: Int): String {
        val s = LunarCalendar.jdToDate(jd)
        val l = LunarCalendar.jdToLunar(jd)
        return "${WEEKDAY_NAMES[weekdayIndex(jd)]} ${s.day}/${s.month} · ${l.day}/${l.month}${if (l.isLeap) " nhuận" else ""} âm"
    }

    /** Các thông báo nhắc ngày lễ từ hôm nay đến [WINDOW_DAYS] ngày tới (chưa lọc mốc đã qua: app tự bỏ mốc trước giờ hiện tại). */
    fun plan(todayJd: Int, on: Set<String>, off: Set<String>, ram: Boolean, mungMot: Boolean, at: Int): List<ReminderPlan> =
        items(todayJd, todayJd + WINDOW_DAYS + 1)
            .filter { isOn(on, off, ram, mungMot, it.key, it.title, it.byDefault) && tetMark(it.title, it.isTet) == null }
            .groupBy { it.jd }.entries.sortedBy { it.key }.map { (_, d) -> d.sortedByDescending { it.monthly } }
            .map { day ->
                val h = day.first()
                val prep = LeDay.of(DayCalculator.of(h.jd))?.let { "\nChuẩn bị: ${it.offer}." }.orEmpty()
                val subs = day.map { it.sub }.filterNot { it.endsWith("âm") }.distinct()
                ReminderPlan(
                    "sys:${h.key}", h.jd - 1, at, "Ngày mai: ${day.joinToString(" · ") { it.title }}",
                    "${dateText(h.jd)}${subs.joinToString("") { " · $it" }}$prep", day.map { it.key },
                )
            }

    /** Tiện cho iOS (Set Swift khó truyền): danh sách khóa. */
    fun planOf(todayJd: Int, on: List<String>, off: List<String>, ram: Boolean, mungMot: Boolean, at: Int): List<ReminderPlan> =
        plan(todayJd, on.toSet(), off.toSet(), ram, mungMot, at)

    /** Như [isOnOf] cho một dòng bất kỳ (tab Sự kiện iOS): khóa, tên, mặc định có nhắc. */
    fun isOnKey(on: List<String>, off: List<String>, ram: Boolean, mungMot: Boolean, key: String, title: String, byDefault: Boolean): Boolean =
        isOn(on.toSet(), off.toSet(), ram, mungMot, key, title, byDefault)

    fun isOnOf(on: List<String>, off: List<String>, ram: Boolean, mungMot: Boolean, row: UpcomingRow): Boolean =
        isOn(on.toSet(), off.toSet(), ram, mungMot, row.key, row.title, row.remindByDefault)
}

object HomeExtras {
    /** Ngày lễ của thẻ "Sắp tới": 4 ngày lễ gần nhất trong 100 ngày, thêm Tết Nguyên Đán khi còn ≤120 ngày (như HomeModels.events Android). */
    fun upcoming(todayJd: Int): List<UpcomingRow> {
        val tet = Holidays.nextTet(todayJd)
        val list = Holidays.between(todayJd + 1, todayJd + 100).distinctBy { it.jd }.take(4).toMutableList()
        if (tet.jd - todayJd in 1..120 && list.none { it.jd == tet.jd }) list += tet
        return list.map { h ->
            val (title, sub) = MonthText.holidayLabel(h)
            UpcomingRow(
                h.jd, h.solar.day, h.solar.month, title, sub, h.jd - todayJd,
                isTet = h.kind == Holiday.Kind.TET && h.name == "Tết Nguyên Đán",
                remindByDefault = h.isMonthly || h.name == "Vía Thần Tài" || h.name == "Ông Công Ông Táo",
                holiday = h.name,
            )
        }
    }

    /**
     * Dải sự kiện cho widget (Android WidgetModel.event): sự kiện của bạn trong 30 ngày tới trước (giỗ, sinh nhật), không có thì ngày lễ
     * gần nhất; chỉ từ ngày mai (hôm nay đã ở chip). [raw]: danh sách sự kiện dạng JSON như app lưu. Trả [tên, khi nào, jd, id sự kiện hoặc ""].
     */
    fun widgetEvent(raw: String?, todayJd: Int): List<String>? {
        fun short(t: String) = t.substringBefore(" · ").substringBefore(" – ").trim().ifBlank { t }
        fun whenText(d: Int) = when (d) { 0 -> "hôm nay"; 1 -> "ngày mai"; else -> "còn $d ngày" }
        val mine = runCatching { com.rvn.licham.core.events.UserEventsJson.read(raw, todayJd) }.getOrDefault(emptyList())
        com.rvn.licham.core.events.EventsData.mine(mine, todayJd + 1, todayJd + 30).minByOrNull { it.jd }?.let { i ->
            return listOf(short(i.title), whenText(i.jd - todayJd), "${i.jd}", i.event?.id.orEmpty())
        }
        val h = upcoming(todayJd).firstOrNull() ?: return null
        return listOf(short(h.title), whenText(h.daysLeft), "${h.jd}", "")
    }

    /**
     * Thẻ "Sắp tới" gộp sự kiện của bạn (Android HomeData.upcoming): tối đa 3 sự kiện trong 100 ngày (mỗi sự kiện một lần), ngày lễ
     * bù cho đủ 4 (ít nhất 2), Tết luôn giữ; xếp theo ngày, cùng ngày thì sự kiện của bạn trước.
     */
    fun upcomingAll(todayJd: Int, mine: List<com.rvn.licham.core.events.UserEvent>): List<UpcomingRow> {
        val own = com.rvn.licham.core.events.EventsData.mine(mine, todayJd, todayJd + 100)
            .sortedBy { it.jd }.distinctBy { it.event?.id }.take(3)
            .map { i ->
                val s = LunarCalendar.jdToDate(i.jd)
                UpcomingRow(i.jd, s.day, s.month, i.title, i.sub, i.jd - todayJd, isTet = false, remindByDefault = false, holiday = "", eventId = i.event?.id)
            }
        val holidays = upcoming(todayJd)
        val tet = holidays.filter { it.isTet }
        val rest = holidays.filterNot { it.isTet }.take(maxOf(2, 4 - own.size))
        return (own + rest + tet).sortedWith(compareBy({ it.jd }, { it.eventId == null }))
    }

    /** Giỗ của bạn đúng ngày [jd] (thẻ "HÔM NAY GIỖ"): [id, tên, dòng phụ (giỗ lần thứ, ngày âm), giờ tốt]. */
    fun gioOn(mine: List<com.rvn.licham.core.events.UserEvent>, jd: Int): List<List<String>> {
        val l = LunarCalendar.jdToLunar(jd)
        val hours = LeDay.goodHours(DayCalculator.of(jd), optional = false).orEmpty()
        return mine.filter { it.type == com.rvn.licham.core.events.EventType.GIO && it.occurrences(jd, jd).isNotEmpty() }.map { e ->
            val sub = listOfNotNull(e.anniversary(jd), "${l.day}/${l.month}${if (l.isLeap) " nhuận" else ""} âm").joinToString(" · ")
            listOf(e.id, e.title, sub, hours)
        }
    }

    /** Năm âm dùng cho lời chúc: năm của ngày hôm sau (giao thừa chúc năm mới). */
    fun lunarYearNameFor(jd: Int): String = CanChiCalculator.year(LunarCalendar.jdToLunar(jd + 1).year).label

    /** Ngày lễ âm lịch (Tết, Trung Thu…): mọi loại trừ lễ quốc gia và ngày kỷ niệm. */
    fun isLunar(h: Holiday): Boolean = h.kind != Holiday.Kind.NATIONAL && h.kind != Holiday.Kind.OBSERVANCE

    /** Ngày lễ lớn hôm nay có thẻ trên trang chủ (Tết, Trung thu, 20/11…); Rằm, Mùng 1 thường thì không. */
    fun greeting(jd: Int): SheetGreeting? {
        val (h, a) = Holidays.between(jd, jd).firstNotNullOfOrNull { h -> HolidayText.of(h)?.takeIf { it.homeCard }?.let { h to it } } ?: return null
        val year = lunarYearNameFor(h.jd)
        // Dòng nhỏ gọn: tên ngày lễ, trừ khi dòng chào đã nói tên (khi đó ghi ngày dương).
        val name = if (a.homeLine.contains(a.title, ignoreCase = true)) "${h.solar.day}/${h.solar.month}" else a.title
        return SheetGreeting(
            "HÔM NAY · ${name.uppercase()}", a.homeLine, HolidayText.appLine(a, year), isLunar(h), a.send,
            if (a.send) HolidayText.greetings(a, year).map { GreetingLine(it.to, it.text) } else emptyList(), h.name,
        )
    }

    /**
     * Thẻ Xuất hành đầu năm: hướng Hỷ Thần, Tài Thần, Hạc Thần; giờ tốt buổi sáng theo Lý Thuần Phong (ưu tiên giờ vừa Hoàng đạo).
     * Chỉ trong tháng Giêng của dịp Tết. [currentChi]: giờ hiện tại khi ngày là hôm nay (đánh dấu giờ đã qua).
     */
    fun xuatHanh(info: DayInfo, currentChi: Chi?): SheetXuat? {
        if (!(isTetPeriod(info) && info.lunar.month == 1)) return null
        val can = info.canChiDay.can
        val tai = XuatHanhDirections.taiThan(can)
        val hac = XuatHanhDirections.hacThan(info.canChiDay)
        val hy = XuatHanhDirections.hyThan(can)
        val cuuKhong = info.hungSat.any { it.name == "Cửu Không" }
        val note = if (cuuKhong) "Ngày có sao Cửu Không: đi lễ, chúc Tết, xuất hành gần vẫn được; khai trương, cầu tài lớn nên dời."
        else "Xuất hành theo hướng Hỷ Thần, Tài Thần vào giờ tốt (Hoàng đạo, hợp Lý Thuần Phong); tránh hướng Hạc Thần."
        val clash = hac != null && XuatHanhDirections.sameDirection(tai.direction, hac)
        return SheetXuat(
            day = "Ngày ${info.canChiDay.label}",
            gods = listOfNotNull(
                XuatGod("Hỷ Thần", hy, "đón may mắn", false),
                XuatGod("Tài Thần", tai.direction, "đón tài lộc", false),
                hac?.let { XuatGod("Hạc Thần", it, "nên tránh", true) },
            ),
            note = note,
            hours = TetDays.morningTravel(info).map { XuatHour(it.label, chiHourRange(it), currentChi != null && it.ordinal < currentChi.ordinal) },
            clashNote = if (clash) "ⓘ Hôm nay hướng Tài Thần trùng hướng Hạc Thần (nên tránh): nên đi hướng $hy đón Hỷ Thần." else null,
        )
    }

    /** Tiện cho iOS: thẻ xuất hành của ngày [jd]; [hour] giờ máy, chỉ dùng khi [jd] là hôm nay. */
    fun xuatHanhOf(jd: Int, todayJd: Int, hour: Int): SheetXuat? = xuatHanh(DayCalculator.of(jd), if (jd == todayJd) chiOfHour(hour) else null)
}
