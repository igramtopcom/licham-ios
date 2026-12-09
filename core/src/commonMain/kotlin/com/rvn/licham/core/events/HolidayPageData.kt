package com.rvn.licham.core.events

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.home.HolidayReminders
import com.rvn.licham.core.home.MonthText
import com.rvn.licham.core.home.lunarMonthName

/** Dữ liệu trang một ngày lễ (HolidayPage Android) cho app iOS: tên, dòng trên, lời dẫn, các mục, lời chúc, khóa nhắc. */
data class HolidayPageInfo(
    val jd: Int,
    val title: String,
    val kicker: String,
    val lead: String,
    val sections: List<HolidayArticle.Section>,
    /** Lời riêng tháng này (Rằm, Mùng 1); rỗng nếu không có. */
    val monthLine: String,
    val monthLabel: String,
    val greetingLabel: String,
    /** Chỉ dịp người ta thật sự nhắn nhau mới có lời chúc (chủ sản phẩm 24/11/2026). */
    val greetings: List<HolidayArticle.Greeting>,
    val lunar: Boolean,
    /** Dấu Tết thay chuông; null thì có chuông nhắc. */
    val tetMark: String?,
    /** Khóa nhắc "jd:tên" như dòng tab Sự kiện, tên dòng và mặc định có nhắc. */
    val remindKey: String,
    val remindTitle: String,
    val remindByDefault: Boolean,
    /** Đoạn có nhắc xông đất (Giao thừa, Tết): chỉ số mục để gợi Sổ Tết, -1 nếu không có. */
    val xongDatSection: Int,
    val symbol: String,
)

object HolidayPageData {
    fun of(jd: Int, name: String): HolidayPageInfo? {
        val h = Holidays.between(jd, jd, true).firstOrNull { it.name == name } ?: return null
        val a = HolidayText.of(h) ?: return null
        val l = LunarCalendar.jdToLunar(jd)
        val monthly = h.kind == Holiday.Kind.RAM || h.kind == Holiday.Kind.MUNG_MOT
        val (label, _) = MonthText.holidayLabel(h)
        val isTet = h.kind == Holiday.Kind.TET && h.name == "Tết Nguyên Đán"
        val lunar = h.kind != Holiday.Kind.NATIONAL && h.kind != Holiday.Kind.OBSERVANCE
        val yearName = CanChiCalculator.year(LunarCalendar.jdToLunar(jd + 1).year).label
        return HolidayPageInfo(
            jd = jd,
            title = if (monthly) label else a.title,
            kicker = if (monthly) "${if (h.kind == Holiday.Kind.RAM) "Ngày 15" else "Ngày mùng 1"} tháng ${lunarMonthName(l.month)}${if (l.isLeap) " nhuận" else ""} âm lịch" else a.kicker,
            lead = a.lead,
            sections = a.sections,
            monthLine = (if (monthly && !l.isLeap) a.monthLines[l.month] else null).orEmpty(),
            monthLabel = "Riêng tháng ${lunarMonthName(l.month)}",
            greetingLabel = a.greetingLabel,
            greetings = if (a.send) HolidayText.greetings(a, yearName) else emptyList(),
            lunar = lunar,
            tetMark = HolidayReminders.tetMark(label, isTet),
            remindKey = "$jd:$label",
            remindTitle = label,
            remindByDefault = EventsData.remindsByDefault(h),
            xongDatSection = a.sections.indexOfFirst { s -> s.paragraphs.any { it.contains("xông đất", ignoreCase = true) } },
            symbol = when (h.kind) {
                Holiday.Kind.RAM -> "moon.fill"
                Holiday.Kind.MUNG_MOT -> "moon"
                Holiday.Kind.TET -> "sparkles"
                Holiday.Kind.LUNAR_FESTIVAL -> "flame"
                Holiday.Kind.NATIONAL -> "flag"
                Holiday.Kind.OBSERVANCE -> "heart"
            },
        )
    }
}
