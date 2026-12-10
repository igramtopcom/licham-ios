package com.rvn.licham.core.events

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.LunarDate
import com.rvn.licham.core.home.HolidayReminders
import com.rvn.licham.core.home.MonthText
import com.rvn.licham.core.home.WEEKDAY_NAMES
import com.rvn.licham.core.home.weekdayIndex
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.booleanOrNull
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.intOrNull
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive

/*
 * Sự kiện người dùng tạo (giỗ, sinh nhật, kỷ niệm…), dòng tab Sự kiện, tin báo giỗ. Chuyển từ androidApp ui/events/EventModels.kt
 * để app iOS dùng chung; Android giữ biểu tượng, đọc ghi JSON bằng org.json và lịch nhắc. JSON ở đây cùng khóa với Android
 * (sao lưu đọc được qua lại).
 */


/** Loại sự kiện người dùng tạo. Chọn loại sẽ điền sẵn lịch, kiểu lặp và mốc nhắc. */
enum class EventType(
    val code: String, val label: String, val hint: String, val placeholder: String,
    val lunar: Boolean, val repeat: Repeat, val reminders: Set<Int>,
) {
    // Giỗ mới: nhắc trước 1 tuần (kịp báo họ hàng, đặt cỗ) và trước 1 ngày (kịp đi chợ). Giỗ đã lưu giữ nguyên mốc cũ.
    GIO("gio", "Giỗ", "Giỗ tính theo âm lịch, lặp lại hằng năm.", "Ví dụ: Giỗ ông nội", true, Repeat.YEARLY, setOf(1, 7)),
    SINH_NHAT("sn", "Sinh nhật", "Sinh nhật thường theo dương lịch, lặp lại hằng năm.", "Ví dụ: Sinh nhật mẹ", false, Repeat.YEARLY, setOf(0)),
    KY_NIEM("kn", "Kỷ niệm", "Ngày cưới, ngày quen nhau… lặp lại hằng năm.", "Ví dụ: Kỷ niệm ngày cưới", false, Repeat.YEARLY, setOf(1)),
    CUNG_LE("cl", "Cúng lễ", "Cúng đất đai, cúng tất niên… thường theo âm lịch.", "Ví dụ: Cúng đất đai", true, Repeat.YEARLY, setOf(1)),
    CONG_VIEC("cv", "Công việc", "Ký hợp đồng, khai trương, hẹn gặp…", "Ví dụ: Ký hợp đồng", false, Repeat.ONCE, setOf(1)),
    KHAC("khac", "Khác", "Bất kỳ ngày nào bạn muốn nhớ.", "Ví dụ: Họp lớp", false, Repeat.ONCE, setOf(1));

    companion object {
        fun of(code: String): EventType = entries.firstOrNull { it.code == code } ?: KHAC
    }
}

enum class Repeat(val code: String, val label: String) {
    YEARLY("year", "Hằng năm"), MONTHLY("month", "Hằng tháng"), ONCE("once", "Không lặp lại");

    companion object {
        fun of(code: String): Repeat = entries.firstOrNull { it.code == code } ?: YEARLY
    }
}

/** Các mốc nhắc (số ngày trước sự kiện). Trước 2 tuần, 1 tháng: kịp báo họ hàng ở xa, đặt cỗ. */
val REMINDER_OFFSETS = listOf(0 to "Đúng ngày", 1 to "Trước 1 ngày", 3 to "Trước 3 ngày", 7 to "Trước 1 tuần", 14 to "Trước 2 tuần", 30 to "Trước 1 tháng")

/** "trước 1 tuần", "trước 2 tuần", "trước 1 tháng", "trước 3 ngày", "đúng ngày". */
fun offsetLabel(d: Int): String = when (d) {
    0 -> "đúng ngày"
    7 -> "trước 1 tuần"
    14 -> "trước 2 tuần"
    30 -> "trước 1 tháng"
    else -> "trước $d ngày"
}

/** Nhắc chiều hôm trước ngày giỗ (cúng tiên thường): giờ cố định 3:00 chiều. */
const val EVE_REMIND_AT = 15 * 60

/**
 * Sự kiện người dùng tạo. Ngày gốc lưu theo lịch đã chọn: âm ([lunar] = true, có thể là tháng nhuận) hoặc dương.
 * [year] là năm gốc (năm mất, năm sinh, năm cưới…) để tính "Giỗ lần thứ N" / "N tuổi"; 0 = không nhớ.
 * Sự kiện một lần luôn có năm (năm của ngày diễn ra).
 */
data class UserEvent(
    val id: String,
    val type: EventType,
    val title: String,
    val lunar: Boolean,
    val year: Int, val month: Int, val day: Int, val leap: Boolean = false,
    val repeat: Repeat,
    val reminders: Set<Int>,
    /** Giờ nhắc, tính bằng phút từ 0:00 (mặc định 7:00). */
    val remindAt: Int = 7 * 60,
    /** Giờ diễn ra (phút từ 0:00), null = cả ngày. */
    val timeAt: Int? = null,
    val note: String = "",
    /** Năm cuối còn lặp (năm âm nếu theo âm lịch), 0 = lặp mãi. Ví dụ nhắc cúng sao chỉ đến hết năm của sao đó. */
    val endYear: Int = 0,
    /**
     * Chỉ cho giỗ: thêm nhắc chiều hôm trước ([EVE_REMIND_AT]) để cúng tiên thường, tùy nếp nhà. Mặc định tắt.
     * Là phần thêm của các mốc nhắc: không có mốc nào thì cũng không nhắc chiều hôm trước (chuông tắt là tắt hẳn).
     */
    val eve: Boolean = false,
    /**
     * Chỉ cho giỗ, khi ở nước ngoài (D9, đề xuất múi giờ): nhắc thêm vào thứ Bảy trước ngày giỗ (giỗ rơi vào cuối tuần thì không), vì
     * nhiều nhà ở xa làm giỗ sớm vào ngày nghỉ. Là phần thêm của các mốc nhắc như [eve].
     */
    val weekend: Boolean = false,
    /** Chỉ cho giỗ, khi ở nước ngoài (D9): nhắc lúc ở Việt Nam đã là ngày giỗ, giờ [remindAt] theo giờ Việt Nam. */
    val vnDay: Boolean = false,
) {
    /** Có lời nhắc (chuông đang bật). */
    val hasReminder: Boolean get() = reminders.isNotEmpty()

    /** Nhắc chiều hôm trước có hiệu lực. */
    val eveOn: Boolean get() = eve && type == EventType.GIO && reminders.isNotEmpty()
    val weekendOn: Boolean get() = weekend && type == EventType.GIO && reminders.isNotEmpty()
    val vnDayOn: Boolean get() = vnDay && type == EventType.GIO && reminders.isNotEmpty()

    companion object
}

/** JD của ngày âm trong năm âm [y]; tháng nhuận không có thì dùng tháng thường, ngày 30 tháng thiếu thì lùi về 29. */
private fun lunarJd(y: Int, m: Int, d: Int, leap: Boolean): Int? {
    val isLeap = leap && LunarCalendar.leapMonthOf(y) == m
    val start = LunarCalendar.lunarMonthStartJd(y, m, isLeap) ?: return null
    val len = LunarCalendar.lunarMonthLength(y, m, isLeap) ?: return null
    return start + d.coerceAtMost(len) - 1
}

private val SOLAR_MONTH_DAYS = intArrayOf(31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)

/**
 * Sự kiện đọc từ máy hoặc từ tệp sao lưu (tệp lạ có thể ghi tháng 13, năm 99999…): hợp lệ thì trả bản đã cắt gọn chữ,
 * sai thì null. Một sự kiện hỏng không được làm sập Home hay làm mất nhắc của các sự kiện khác.
 */
fun UserEvent.sanitized(today: Int): UserEvent? {
    if (id.isBlank() || id.length > 80) return null
    if (month !in 1..12) return null
    if (day !in 1..(if (lunar) 30 else SOLAR_MONTH_DAYS[month - 1])) return null
    if (year != 0 && year !in 1800..2200) return null
    if (endYear != 0 && endYear !in 1800..2300) return null
    if (remindAt !in 0 until 24 * 60 || (timeAt != null && timeAt !in 0 until 24 * 60)) return null
    if (reminders.any { it !in 0..60 }) return null
    val e = if (title.length > 200 || note.length > 2000) copy(title = title.take(200), note = note.take(2000)) else this
    return e.takeIf { runCatching { it.originJd(); it.occurrences(today - 400, today + 400) }.isSuccess }
}

private fun solarJd(y: Int, m: Int, d: Int): Int {
    val leapYear = (y % 4 == 0 && y % 100 != 0) || y % 400 == 0
    val dd = if (m == 2 && d == 29 && !leapYear) 28 else d
    return LunarCalendar.jdFromDate(dd, m, y)
}

/** Ngày gốc (đúng ngày đã chọn) của sự kiện. */
fun UserEvent.originJd(): Int {
    val y = if (year > 0) year else 2000
    return if (lunar) lunarJd(y, month, day, leap) ?: solarJd(y, month, day) else solarJd(y, month, day)
}

/** Các lần diễn ra trong khoảng [from, to] (theo JD). */
fun UserEvent.occurrences(from: Int, to: Int): List<Int> {
    if (repeat == Repeat.ONCE) return listOf(originJd()).filter { it in from..to }
    val out = mutableListOf<Int>()
    if (lunar) {
        val ly0 = LunarCalendar.jdToLunar(from).year - 1
        val ly1 = LunarCalendar.jdToLunar(to).year
        for (y in ly0..ly1) {
            // Giỗ người mất vào tháng nhuận: hằng năm làm vào tháng thường (theo lệ phổ biến).
            if (repeat == Repeat.YEARLY) lunarJd(y, month, day, leap && type != EventType.GIO)?.let { out += it }
            else for (m in 1..12) lunarJd(y, m, day, false)?.let { out += it }
        }
    } else {
        val y0 = LunarCalendar.jdToDate(from).year
        val y1 = LunarCalendar.jdToDate(to).year
        for (y in y0..y1) {
            if (repeat == Repeat.YEARLY) out += solarJd(y, month, day)
            else for (m in 1..12) if (day <= 28 || runCatching { LunarCalendar.jdToDate(solarJd(y, m, day)).month == m }.getOrDefault(false)) out += solarJd(y, m, day)
        }
    }
    // Có năm gốc thì không nhắc các lần trước năm đó; không nhớ năm thì lặp từ mọi năm.
    val origin = if (year > 0) originJd() else Int.MIN_VALUE
    // Có năm cuối thì dừng sau năm đó.
    val end = if (endYear > 0) (if (lunar) LunarCalendar.lunarToSolar(LunarDate(endYear + 1, 1, 1, false))?.let { LunarCalendar.jdFromDate(it) - 1 } else solarJd(endYear, 12, 31)) ?: Int.MAX_VALUE else Int.MAX_VALUE
    return out.filter { it in from..to && it >= origin && it <= end }.distinct().sorted()
}

/** Lần diễn ra kế tiếp kể từ [fromJd] (tính cả hôm nay), hoặc null nếu đã qua (sự kiện một lần). */
fun UserEvent.nextJd(fromJd: Int): Int? = occurrences(fromJd, fromJd + 400).firstOrNull()

/** "Tròn 8 năm" (kỷ niệm) / "Tròn 8 tuổi" (sinh nhật) cho lần diễn ra [jd]; null khi không có ý nghĩa. */
fun UserEvent.anniversary(jd: Int): String? {
    if (repeat != Repeat.YEARLY || year <= 0) return null
    val occYear = if (lunar) LunarCalendar.jdToLunar(jd).year else LunarCalendar.jdToDate(jd).year
    val n = occYear - year
    if (n < 1) return null
    return when (type) {
        EventType.KY_NIEM -> "Tròn $n năm"
        EventType.SINH_NHAT -> "Tròn $n tuổi"
        EventType.GIO -> when (n) { 1 -> "Giỗ đầu"; 2 -> "Giỗ hết"; else -> "Giỗ lần thứ $n" }
        else -> null
    }
}

/** Mô tả ngày gốc: "20 tháng 10 âm" / "3 tháng 12" (một lần thì kèm năm). */
fun UserEvent.dateLabel(): String {
    val leapTxt = if (lunar && leap) " nhuận" else ""
    if (repeat == Repeat.MONTHLY && lunar) return "$day âm lịch, hằng tháng" + if (endYear > 0) " đến hết năm ${CanChiCalculator.year(endYear).label}" else ""
    return if (repeat == Repeat.ONCE) "$day tháng $month$leapTxt năm $year${if (lunar) " âm lịch" else ""}" else "$day tháng $month$leapTxt${if (lunar) " âm" else ""}"
}

/** "7:00 sáng", "3:30 chiều" (giờ nhắc, giờ cúng). */
fun minutesLabel(m: Int): String {
    val h = (m / 60) % 24
    val part = when { h == 0 -> "đêm"; h < 11 -> "sáng"; h < 13 -> "trưa"; h < 18 -> "chiều"; else -> "tối" }
    val h12 = if (h % 12 == 0) 12 else h % 12
    return "$h12:${(m % 60).toString().padStart(2, '0')} $part"
}

// ---------------------------------------------------------------- dòng hiển thị chung (ngày lễ + sự kiện của bạn)

enum class SystemGroup { LE_TET, RAM_MUNG_MOT }

/** Một dòng của tab Sự kiện. [event] != null là sự kiện của bạn; ngược lại là ngày lễ do app tự tính. */
data class EventItem(
    val key: String, val jd: Int, val title: String, val sub: String,
    val event: UserEvent? = null,
    val group: SystemGroup? = null,
    val isTet: Boolean = false, val dayOff: Boolean = false,
    /** Chỉ cho ngày lễ: mặc định có nhắc không (Rằm, Mùng 1…), dùng chung với thẻ "Sắp tới" trên Home. */
    val remindByDefault: Boolean = false,
    /** Chỉ cho ngày lễ: tên theo Holiday.name để mở trang ngày lễ. */
    val holiday: String? = null,
    /** Chỉ cho ngày lễ: lễ tính theo âm lịch (Tết, Rằm, Mùng 1, lễ âm), tô nâu đồng ở ô ngày. */
    val lunar: Boolean = false,
    /** Chỉ cho ngày lễ: Giao thừa đến Mùng 3 Tết, ô ngày tô dải đỏ son. */
    val tetSeason: Boolean = false,
    /** Chỉ cho ngày lễ: ngày Rằm / Mùng 1, kể cả khi trùng lễ âm (Tết Nguyên Tiêu, Vu Lan…), hiện ở bộ lọc "Rằm, Mùng 1". */
    val monthly: Boolean = false,
)

object EventsData {
    /**
     * Ngày lễ mặc định có nhắc: mọi Rằm, Mùng 1 (kể cả Rằm tháng Giêng, tháng Tư, tháng Bảy, tháng Tám trùng lễ âm), Vía Thần Tài
     * và Ông Công Ông Táo (23 tháng Chạp, nhà nào cũng cúng, không cần mở Sổ Tết mới được nhắc).
     * Dùng chung cho tab Sự kiện, thẻ "Sắp tới" trên Home và lịch nhắc. Mấy ngày Tết có dấu Tết thay chuông nên không nhắc.
     * Chỉ là mặc định: người dùng đã tắt chuông dòng nào ([com.rvn.licham.notify.ReminderPrefs.State.off]) thì vẫn tắt.
     */
    fun remindsByDefault(h: Holiday): Boolean = h.isMonthly || h.name == "Vía Thần Tài" || h.name == ONG_TAO

    const val ONG_TAO = "Ông Công Ông Táo"

    /** Số ngày tới của danh sách ngày lễ ở tab Sự kiện. */
    const val LIST_DAYS = 180

    /**
     * Ngày cuối của danh sách ngày lễ: cuối tháng dương chứa ngày thứ [LIST_DAYS], để tháng cuối không bị cắt giữa chừng
     * (đếm thiếu Mùng 1, Đoan Ngọ… của tháng đó).
     */
    fun listEnd(today: Int): Int {
        val s = LunarCalendar.jdToDate(today + LIST_DAYS)
        return LunarCalendar.jdFromDate(1, if (s.month == 12) 1 else s.month + 1, if (s.month == 12) s.year + 1 else s.year) - 1
    }

    /** Ngày lễ trong khoảng, dùng đúng tên và dòng phụ như thẻ "Sắp tới" trên Home. */
    fun holidays(from: Int, to: Int): List<EventItem> = Holidays.between(from, to).distinctBy { it.jd to it.name }.map { h ->
        val (title, sub) = MonthText.holidayLabel(h)
        val l = LunarCalendar.jdToLunar(h.jd)
        val lunarTxt = "${l.day}/${l.month}${if (l.isLeap) " nhuận" else ""} âm"
        val generic = sub == "Nghỉ lễ" || sub == "Ngày kỷ niệm" || sub == "Lễ âm lịch"
        EventItem(
            key = "${h.jd}:$title", jd = h.jd, title = title, sub = if (generic) lunarTxt else sub,
            group = if (h.kind == Holiday.Kind.RAM || h.kind == Holiday.Kind.MUNG_MOT) SystemGroup.RAM_MUNG_MOT else SystemGroup.LE_TET,
            isTet = h.kind == Holiday.Kind.TET && h.name == "Tết Nguyên Đán", dayOff = h.isPublicHoliday,
            remindByDefault = remindsByDefault(h),
            holiday = h.name,
            tetSeason = h.kind == Holiday.Kind.TET,
            monthly = h.isMonthly,
            lunar = h.kind == Holiday.Kind.TET || h.kind == Holiday.Kind.LUNAR_FESTIVAL || h.kind == Holiday.Kind.RAM || h.kind == Holiday.Kind.MUNG_MOT,
        )
    }.distinctBy { it.key }

    fun mine(events: List<UserEvent>, from: Int, to: Int): List<EventItem> = events.flatMap { e ->
        e.occurrences(from, to).map { jd ->
            val l = LunarCalendar.jdToLunar(jd)
            // Luôn giữ ngày âm (ngày quan trọng với giỗ), thêm "Giỗ lần thứ N" / "N tuổi" khi biết năm.
            val lunarTxt = "${l.day}/${l.month}${if (l.isLeap) " nhuận" else ""} âm"
            EventItem(
                key = "${e.id}@$jd", jd = jd, title = e.title,
                sub = e.anniversary(jd)?.let { "$lunarTxt · $it" } ?: lunarTxt,
                event = e,
            )
        }
    }

    fun lunarOf(jd: Int): LunarDate = LunarCalendar.jdToLunar(jd)

    /**
     * Ngày lễ sẽ nhắc, gộp theo ngày: hai dòng cùng ngày cùng bật (Mùng 1 tháng Hai và Ngày Quốc tế Phụ nữ) chỉ thành một
     * thông báo, không báo hai lần. Bỏ mấy ngày Tết (dấu Tết thay chuông). [isOn]: chuông của từng dòng đang bật.
     * [tetBookOn]: đã bật nhắc trong Sổ Tết thì ông Táo do Sổ Tết nhắc (tối hôm trước, giờ đẹp, nút bài khấn), không nhắc thêm ở đây.
     */
    fun holidayReminders(items: List<EventItem>, tetBookOn: Boolean = false, isOn: (EventItem) -> Boolean): List<List<EventItem>> =
        items.filter { it.event == null && isOn(it) && HolidayReminders.tetMark(it.title, it.isTet) == null && !(tetBookOn && it.holiday == ONG_TAO) }
            .groupBy { it.jd }.entries.sortedBy { it.key }.map { (_, day) -> day.sortedByDescending { it.monthly } }
}

// ---------------------------------------------------------------- trạng thái nhắc (nói thật khi thông báo đang tắt)

/**
 * Nhãn nhỏ dưới chuông ở danh sách: chỉ ghi "Sẽ nhắc" khi thông báo gửi được. Thông báo tắt thì không ghi chữ (chuông xám):
 * banner đầu tab đã nói, thẻ Sắp tới và trang chi tiết ghi "chưa nhắc được"; mười mấy nhãn giống nhau chỉ làm rối danh sách.
 */
fun bellLabel(on: Boolean, canNotify: Boolean): String? = if (on && canNotify) "Sẽ nhắc" else null

/** Trạng thái đọc cho trình đọc màn hình. */
fun bellState(on: Boolean, canNotify: Boolean): String = when {
    !on -> "Chưa nhắc"
    canNotify -> "Sẽ nhắc"
    else -> "Đã bật nhắc nhưng thông báo đang tắt, chưa nhắc được"
}

/** Dòng nhắc ở trang ngày lễ. */
fun holidayRemindTitle(on: Boolean, canNotify: Boolean): String = when {
    !on -> "Nhắc tôi ngày này"
    canNotify -> "Sẽ nhắc ngày này"
    else -> "Sẽ nhắc khi bạn bật thông báo"
}

// ---------------------------------------------------------------- giỗ: báo họ hàng, sắm lễ

/**
 * Tin báo giỗ soạn sẵn để gửi họ hàng (người dùng tự chọn nơi gửi qua bảng chia sẻ, sửa được trước khi gửi):
 * "Giỗ ông nội ngày 12/3 âm lịch, nhằm Chủ nhật, 18/4/2027. Mời cả nhà thu xếp về dự."
 */
fun UserEvent.gioInvite(jd: Int): String {
    val l = LunarCalendar.jdToLunar(jd)
    val s = LunarCalendar.jdToDate(jd)
    val name = title.trim().let { if (it.lowercase().startsWith("giỗ")) it else "Giỗ $it" }
    val wd = WEEKDAY_NAMES[weekdayIndex(jd)]
    val at = timeAt?.let { " Cúng lúc ${minutesLabel(it)}." }.orEmpty()
    val which = anniversary(jd)?.let { if (it == "Giỗ đầu" || it == "Giỗ hết") " Năm nay là ${it.lowercase()}." else null }.orEmpty()
    return "$name ngày ${l.day}/${l.month}${if (l.isLeap) " nhuận" else ""} âm lịch, nhằm $wd, ${s.day}/${s.month}/${s.year}.$which$at Mời cả nhà thu xếp về dự."
}

/** Gợi ý sắm lễ giỗ, giữ ngắn; mâm cỗ, lễ vật tùy nếp nhà. Đánh dấu riêng cho từng lần giỗ. */
val GIO_PREP = listOf(
    "Báo họ hàng, người thân",
    "Đặt hoặc lo mâm cỗ",
    "Hương, nến, hoa tươi",
    "Mâm ngũ quả, trầu cau, rượu",
    "Dọn dẹp nhà cửa, ban thờ",
)

/** Việc "Báo họ hàng, người thân" trong [GIO_PREP]: bấm "Báo họ hàng" thì tự đánh dấu. -1 nếu danh sách không còn việc này. */
val GIO_PREP_BAO_HO_HANG: Int = GIO_PREP.indexOf("Báo họ hàng, người thân")

/** Khóa lưu dấu sắm lễ của một lần giỗ (sự kiện [UserEvent.id], ngày [jd]). */
fun gioPrepKey(id: String, jd: Int): String = "prep:$id@$jd"

/** Đọc ghi danh sách sự kiện bằng JSON cùng khóa với Android (prefs "events", tệp sao lưu). */
object UserEventsJson {
    private val json = Json { ignoreUnknownKeys = true }

    fun encode(e: UserEvent): JsonObject = JsonObject(buildMap {
        put("id", JsonPrimitive(e.id)); put("type", JsonPrimitive(e.type.code)); put("title", JsonPrimitive(e.title))
        put("lunar", JsonPrimitive(e.lunar)); put("y", JsonPrimitive(e.year)); put("m", JsonPrimitive(e.month)); put("d", JsonPrimitive(e.day))
        put("leap", JsonPrimitive(e.leap)); put("repeat", JsonPrimitive(e.repeat.code))
        put("rem", JsonArray(e.reminders.sorted().map { JsonPrimitive(it) })); put("remAt", JsonPrimitive(e.remindAt))
        e.timeAt?.let { put("at", JsonPrimitive(it)) }
        put("note", JsonPrimitive(e.note))
        if (e.endYear > 0) put("endY", JsonPrimitive(e.endYear))
        if (e.eve) put("eve", JsonPrimitive(true))
        if (e.weekend) put("wkd", JsonPrimitive(true))
        if (e.vnDay) put("vnDay", JsonPrimitive(true))
    })

    fun decode(o: JsonObject): UserEvent {
        fun str(k: String) = o[k]?.jsonPrimitive?.contentOrNull.orEmpty()
        fun int(k: String, def: Int = 0) = o[k]?.jsonPrimitive?.intOrNull ?: def
        fun bool(k: String) = o[k]?.jsonPrimitive?.booleanOrNull ?: false
        return UserEvent(
            id = o["id"]!!.jsonPrimitive.content, type = EventType.of(str("type")), title = str("title"),
            lunar = bool("lunar"), year = int("y"), month = int("m"), day = int("d"), leap = bool("leap"),
            repeat = Repeat.of(str("repeat")),
            reminders = o["rem"]?.jsonArray?.mapNotNull { it.jsonPrimitive.intOrNull }?.toSet() ?: emptySet(),
            remindAt = int("remAt", 7 * 60), timeAt = o["at"]?.jsonPrimitive?.intOrNull, note = str("note"),
            endYear = int("endY"), eve = bool("eve"), weekend = bool("wkd"), vnDay = bool("vnDay"),
        )
    }

    fun write(events: List<UserEvent>): String = JsonArray(events.map { encode(it) }).toString()

    /** Đọc từng mục, bỏ mục hỏng (không bỏ cả danh sách), như parseEvents của Android. */
    fun read(raw: String?, today: Int): List<UserEvent> {
        val a = runCatching { json.parseToJsonElement(raw ?: "[]").jsonArray }.getOrNull() ?: return emptyList()
        return a.mapNotNull { el -> runCatching { decode(el.jsonObject).sanitized(today) }.getOrNull() }
    }
}

/** Một lời nhắc sự kiện của bạn cho app iOS: báo lúc [minutes] phút từ 0 giờ ngày [notifyJd] (giờ máy). */
data class EventPlan(val id: String, val notifyJd: Int, val minutes: Int, val title: String, val text: String, val eventId: String, val jd: Int)

/**
 * Lịch nhắc sự kiện của bạn (cùng lời với Reminders.plan của Android): các mốc trước, chiều hôm trước ngày giỗ, thứ Bảy làm giỗ sớm.
 * Chỉ trả mốc trong [windowDays] ngày tới; app tự bỏ mốc đã qua giờ.
 */
object EventReminders {
    const val WINDOW_DAYS = 60
    /** Nhắc làm giỗ sớm: 7 giờ tối thứ Năm trước thứ Bảy đó. */
    const val ASK_AT = 19 * 60

    fun dateText(jd: Int): String {
        val s = LunarCalendar.jdToDate(jd)
        val l = LunarCalendar.jdToLunar(jd)
        return "${WEEKDAY_NAMES[weekdayIndex(jd)]} ${s.day}/${s.month} · ${l.day}/${l.month}${if (l.isLeap) " nhuận" else ""} âm"
    }

    /** Thứ Bảy gần nhất trước ngày giỗ [jd]; giỗ rơi vào thứ Bảy, Chủ nhật thì null. */
    fun saturdayBefore(jd: Int): Int? {
        val w = weekdayIndex(jd)
        return if (w >= 5) null else jd - (w + 2)
    }

    private fun gioName(title: String): String = title.trim().removePrefix("Giỗ ").removePrefix("giỗ ")

    /**
     * Mốc "Khi Việt Nam sang ngày giỗ" (iOS): mỗi giỗ bật vnDay một mốc, [EventPlan.notifyJd] là ngày giỗ ở đây; app đổi 0 giờ ngày đó
     * ở Việt Nam ra giờ máy (chỉ khi máy chậm hơn Việt Nam) rồi hẹn.
     */
    fun vnDayPlans(events: List<UserEvent>, todayJd: Int, windowDays: Int = WINDOW_DAYS): List<EventPlan> = events.filter { it.vnDayOn }.flatMap { e ->
        e.occurrences(todayJd, todayJd + windowDays + 1).map { jd ->
            val extra = e.anniversary(jd)?.let { " · $it" } ?: ""
            EventPlan("ev:${e.id}@$jd-vn", jd, 0, "Việt Nam đã sang ngày giỗ ${gioName(e.title)}", "Ở đây ngày giỗ là ${dateText(jd)}$extra", e.id, jd)
        }
    }

    fun planOf(events: List<UserEvent>, todayJd: Int, windowDays: Int = WINDOW_DAYS): List<EventPlan> {
        val out = mutableListOf<EventPlan>()
        for (e in events) {
            if (!e.hasReminder) continue
            for (jd in e.occurrences(todayJd, todayJd + windowDays + 31)) {
                val extra = e.anniversary(jd)?.let { " · $it" } ?: ""
                for (before in e.reminders.sorted()) {
                    if (jd - before > todayJd + windowDays || jd - before < todayJd) continue
                    val lead = when (before) { 0 -> "Hôm nay"; 1 -> "Ngày mai"; 7 -> "Còn 1 tuần"; 14 -> "Còn 2 tuần"; 30 -> "Còn 1 tháng"; else -> "Còn $before ngày" }
                    out += EventPlan("ev:${e.id}@$jd-$before", jd - before, e.remindAt, "$lead: ${e.title}", "${dateText(jd)}$extra", e.id, jd)
                }
                if (e.eveOn) {
                    val tien = "Nhà nào cúng tiên thường thì chiều nay sửa lễ, tùy nếp nhà."
                    val sameAfternoon = 1 in e.reminders && e.remindAt in 12 * 60 until 19 * 60
                    if (sameAfternoon) {
                        val i = out.indexOfFirst { it.id == "ev:${e.id}@$jd-1" }
                        if (i >= 0) out[i] = out[i].copy(text = out[i].text + "\n" + tien)
                    } else if (jd - 1 in todayJd..todayJd + windowDays) {
                        out += EventPlan("ev:${e.id}@$jd-eve", jd - 1, EVE_REMIND_AT, "Ngày mai giỗ: ${e.title}", "${dateText(jd)}$extra\n$tien", e.id, jd)
                    }
                }
                if (e.weekendOn) saturdayBefore(jd)?.let { sat ->
                    val ask = sat - 2
                    if (ask in todayJd..todayJd + windowDays) out += EventPlan(
                        "ev:${e.id}@$jd-wkd", ask, ASK_AT, "Giỗ ${gioName(e.title)}: thứ Bảy này làm sớm?",
                        "Ngày giỗ: ${dateText(jd)}$extra\nNhiều nhà ở xa làm giỗ vào thứ Bảy trước ngày giỗ, vì lệ xưa giỗ làm trước chứ không làm sau. Tùy nếp nhà.",
                        e.id, jd,
                    )
                }
            }
        }
        return out.sortedWith(compareBy({ it.notifyJd }, { it.minutes }))
    }
}

/** Chữ dùng chung của tab Sự kiện (Android EventsScreen, EventDetailScreen). */
object EventText {
    /** Số ngày tới tính lại theo hôm nay; 0 là hôm nay. */
    fun countdown(days: Int): String = when {
        days == 0 -> "hôm nay"
        days == 1 -> "ngày mai"
        days < 0 -> "${-days} ngày trước"
        else -> "còn $days ngày"
    }

    fun solarLabel(jd: Int): String {
        val s = LunarCalendar.jdToDate(jd)
        return "${WEEKDAY_NAMES[weekdayIndex(jd)]}, ${s.day}/${s.month}/${s.year}"
    }

    /** "Nhắc trước 1 tuần, trước 1 ngày, chiều hôm trước": mốc xa trước, mốc gần sau. */
    fun remindersLabel(e: UserEvent): String =
        if (e.reminders.isEmpty()) "Chưa đặt nhắc"
        else "Nhắc " + (e.reminders.filter { it > 0 }.sortedDescending().map(::offsetLabel) +
            listOfNotNull("chiều hôm trước".takeIf { e.eveOn }, "đúng ngày".takeIf { 0 in e.reminders })).joinToString(", ")

    /** Các mốc nhắc để chọn (số ngày trước, nhãn). */
    val OFFSETS: List<Int> get() = REMINDER_OFFSETS.map { it.first }

    fun offsetChoice(d: Int): String = REMINDER_OFFSETS.firstOrNull { it.first == d }?.second ?: offsetLabel(d)

    /** Sự kiện mới, id ngẫu nhiên theo thời điểm (app gửi vào). */
    fun makeEvent(
        id: String, type: EventType, title: String, lunar: Boolean, year: Int, month: Int, day: Int, leap: Boolean, rep: Repeat,
        reminders: List<Int>, remindAt: Int, timeAt: Int, note: String, eve: Boolean,
    ): UserEvent = UserEvent(
        id, type, title.trim(), lunar, year, month, day, leap, rep, reminders.toSet(), remindAt,
        timeAt.takeIf { it >= 0 }, note.trim(), eve = eve && type == EventType.GIO,
    )

    /** Kiểu lặp (tên `repeat` trùng từ khóa Swift). */
    fun repeatOf(e: UserEvent): Repeat = e.repeat

    /** Bật / tắt nhắc "Khi Việt Nam sang ngày giỗ" (chỉ giỗ). */
    fun withVnDay(e: UserEvent, on: Boolean): UserEvent = e.copy(vnDay = on && e.type == EventType.GIO)

    /** Bật / tắt nhắc "Cuối tuần trước ngày giỗ" (chỉ giỗ). */
    fun withWeekend(e: UserEvent, on: Boolean): UserEvent = e.copy(weekend = on && e.type == EventType.GIO)

    fun repeatOfType(t: EventType): Repeat = t.repeat

    /** Các loại sự kiện theo thứ tự hiện ở bảng chọn. */
    val TYPES: List<EventType> get() = EventType.entries.toList()

    /** Sửa sự kiện: giữ các phần bảng sửa không có (năm cuối, nhắc thứ Bảy, nhắc giờ Việt Nam). */
    fun keepExtras(e: UserEvent, from: UserEvent?): UserEvent =
        if (from == null) e else e.copy(endYear = from.endYear, weekend = from.weekend && e.type == EventType.GIO, vnDay = from.vnDay && e.type == EventType.GIO)

    /** Bật lại chuông với mốc mặc định của loại sự kiện, hoặc tắt hẳn. */
    fun toggled(e: UserEvent): UserEvent = e.copy(reminders = if (e.reminders.isEmpty()) e.type.reminders else emptySet())

    /** Mốc nhắc đã sắp xếp (số ngày trước). */
    fun reminderList(e: UserEvent): List<Int> = e.reminders.sorted()

    /** Ngày dương jd sang ngày âm của sự kiện (để điền sẵn khi đổi lịch). */
    fun lunarOf(jd: Int): LunarDate = LunarCalendar.jdToLunar(jd)

    /** Tên tháng âm có nhuận không (năm âm [y]): để bảng chọn có ô "nhuận". */
    fun leapMonth(y: Int): Int = LunarCalendar.leapMonthOf(y) ?: 0
}
