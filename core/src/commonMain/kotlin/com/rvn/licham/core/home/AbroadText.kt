package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.events.EventType
import com.rvn.licham.core.events.UserEvent
import com.rvn.licham.core.events.occurrences

/**
 * Lời cho người ở ngoài Việt Nam (ZoneText Android, phần iOS cần): thẻ "Bạn đang ở ngoài Việt Nam", giờ Việt Nam bây giờ, và dòng
 * "Ở Việt Nam đã sang ngày giỗ". App đưa vào tên thành phố, độ lệch múi giờ và giờ Việt Nam (lõi không giữ múi giờ).
 */
object AbroadText {
    /** "6 giờ tối", "11 giờ 5 trưa". */
    fun clock(h: Int, m: Int): String {
        val part = when { h == 0 -> "đêm"; h < 11 -> "sáng"; h < 13 -> "trưa"; h < 18 -> "chiều"; else -> "tối" }
        val h12 = if (h % 12 == 0) 12 else h % 12
        return "$h12 giờ" + (if (m != 0) " $m" else "") + " $part"
    }

    /** "chậm hơn Việt Nam 15 tiếng" theo độ lệch giây của máy so với UTC. */
    fun gap(offsetSec: Int): String {
        val d = 7 * 3600 - offsetSec
        val m = kotlin.math.abs(d) / 60
        val amount = "${m / 60} tiếng" + when (m % 60) { 0 -> ""; 30 -> " rưỡi"; else -> " ${m % 60} phút" }
        return (if (d > 0) "chậm hơn" else "nhanh hơn") + " Việt Nam " + (if (m < 60) "$m phút" else amount)
    }

    /** Tên thành phố từ mã múi giờ ("America/Los_Angeles" ra "Los Angeles"); không có thì null. */
    fun city(zoneId: String): String? =
        zoneId.substringAfterLast('/', "").replace('_', ' ').takeIf { it.isNotBlank() && '/' in zoneId && !zoneId.startsWith("Etc/") }

    fun body(zoneId: String, offsetSec: Int): String =
        "Ngày âm, giỗ, rằm, Tết vẫn theo lịch Việt Nam, như lịch treo tường ở nhà. Ngày hôm nay, giờ hoàng đạo và giờ nhắc thì theo " +
            "đồng hồ ở đây (${(city(zoneId)?.let { "$it, " } ?: "") + gap(offsetSec)})."

    /** "Ở Việt Nam bây giờ là 11 giờ 5 trưa chủ nhật 6/12 (28 tháng Mười âm)." */
    fun vnNowLine(day: Int, month: Int, year: Int, hour: Int, minute: Int): String {
        val jd = LunarCalendar.jdFromDate(day, month, year)
        val name = DayDetailText.lunarName(LunarCalendar.jdToLunar(jd))
        return "Ở Việt Nam bây giờ là ${clock(hour, minute)} ${weekdayLower(jd)} $day/$month (${name}${if ("Tết" in name) "" else " âm"})."
    }

    const val SETTINGS_HINT = "Muốn app chạy theo giờ Việt Nam: vào Cá nhân, Cài đặt, Múi giờ."

    fun weekdayLower(jd: Int): String = WEEKDAY_NAMES[weekdayIndex(jd)].replaceFirstChar { it.lowercase() }

    fun gioName(title: String): String = title.trim().let { t ->
        listOf("ngày giỗ ", "đám giỗ ", "giỗ ").firstOrNull { t.startsWith(it, ignoreCase = true) }?.let { t.substring(it.length).trim().ifEmpty { t } } ?: t
    }

    /** Ở xa, tối hôm trước giỗ (Việt Nam đã sang ngày [vnJd] > [today]): mỗi giỗ ngày mai một dòng. */
    fun gioEveLines(events: List<UserEvent>, today: Int, vnJd: Int): List<String> {
        if (vnJd <= today) return emptyList()
        val s = LunarCalendar.jdToDate(today + 1)
        return events.filter { it.type == EventType.GIO && it.occurrences(today + 1, today + 1).isNotEmpty() }.map { g ->
            "Ở Việt Nam đã sang ngày giỗ ${gioName(g.title)}. Ở đây ngày giỗ là ngày mai, ${weekdayLower(today + 1)} ${s.day}/${s.month}."
        }
    }
}
