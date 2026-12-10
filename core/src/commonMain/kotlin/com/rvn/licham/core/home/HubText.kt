package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.XuatHanhDirections

/** Lễ khấn sắp tới: tên, dòng thời gian ("Ngày mai, Thứ Ba 24/11", "8/12 · còn 15 ngày"), số ngày nữa. */
data class KhanDay(val name: String, val line: String, val days: Int)

/**
 * Chữ của tab Tiện ích (UtilitiesScreen, TodayTiles Android) dùng chung cho iOS: đầu tab, lễ khấn sắp tới, dòng hôm nay trên các ô.
 */
object HubText {
    /** "Mùng 1 tháng Mười Một, năm Bính Ngọ" (dòng dưới tiêu đề Tiện ích). */
    fun lunarLine(jd: Int): String {
        val l = LunarCalendar.jdToLunar(jd)
        return "${if (l.day <= 10) "Mùng " else "Ngày "}${l.day} tháng ${lunarMonthName(l.month)}${if (l.isLeap) " nhuận" else ""}, năm ${CanChiCalculator.year(l.year).label}"
    }

    /** Nhãn ngày nhỏ đầu tab: "Thứ Tư · 10/12/2026"; [short] bỏ năm (chữ lớn). */
    fun eyebrow(jd: Int, short: Boolean): String {
        val s = LunarCalendar.jdToDate(jd)
        val wd = WEEKDAY_NAMES[weekdayIndex(jd)]
        return if (short) "$wd ${s.day}/${s.month}" else "$wd · ${s.day}/${s.month}/${s.year}"
    }

    /** Tên lễ của một ngày âm (null nếu không phải ngày khấn): ông Công ông Táo, Giao thừa, mùng 1 Tết, rằm, mùng 1. */
    fun leName(jd: Int): String? {
        val l = LunarCalendar.jdToLunar(jd)
        val tomorrow = LunarCalendar.jdToLunar(jd + 1)
        return when {
            tomorrow.month == 1 && tomorrow.day == 1 && !tomorrow.isLeap -> "Giao thừa"
            l.month == 1 && l.day == 1 && !l.isLeap -> "Mùng 1 Tết"
            l.month == 12 && l.day == 23 -> "Ông Công ông Táo"
            l.day == 15 -> "Rằm tháng ${lunarMonthName(l.month)}" + if (l.isLeap) " nhuận" else ""
            l.day == 1 -> "Mùng 1 tháng ${lunarMonthName(l.month)}" + if (l.isLeap) " nhuận" else ""
            else -> null
        }
    }

    fun nextLe(today: Int): KhanDay {
        val d = (0..31).first { leName(today + it) != null }
        val s = LunarCalendar.jdToDate(today + d)
        val wd = WEEKDAY_NAMES[weekdayIndex(today + d)]
        val whenText = when (d) { 0 -> "Hôm nay"; 1 -> "Ngày mai"; else -> "còn $d ngày" }
        return KhanDay(leName(today + d)!!, if (d <= 1) "$whenText, $wd ${s.day}/${s.month}" else "${s.day}/${s.month} · $whenText", d)
    }

    /** "Hỷ Thần Đông Nam" và "Tài Thần Chính Đông" của hôm nay (ô Xuất hành). */
    fun hyThan(jd: Int): String = "Hỷ Thần " + XuatHanhDirections.hyThan(DayCalculator.of(jd).canChiDay.can)
    fun taiThan(jd: Int): String = "Tài Thần " + XuatHanhDirections.taiThan(DayCalculator.of(jd).canChiDay.can).direction

    /** "Hôm nay 1/11 âm" (ô Đổi ngày). */
    fun lunarToday(jd: Int): String {
        val l = LunarCalendar.jdToLunar(jd)
        return "Hôm nay ${l.day}/${l.month}${if (l.isLeap) " nhuận" else ""} âm"
    }

    /** Nhãn ô lưới của một việc: "Dạm ngõ – Ăn hỏi" thành "Dạm ngõ, ăn hỏi". */
    fun cellLabel(label: String): String {
        val t = label.replace(" – ", ", ")
        val head = t.substringBefore(", ")
        val rest = t.substringAfter(", ", "")
        return if (rest.isEmpty()) head else "$head, " + rest.replaceFirstChar { it.lowercase() }
    }
}
