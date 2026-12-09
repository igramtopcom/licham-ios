package com.rvn.licham.core.events

import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.LunarDate
import com.rvn.licham.core.calendar.SolarDate

/** Một ngày lễ/ngày đặc biệt, tính offline. */
data class Holiday(
    val name: String,
    val solar: SolarDate,
    val jd: Int,
    val kind: Kind,
    /** Ngày nghỉ lễ chính thức. */
    val isPublicHoliday: Boolean = false,
    /**
     * Lễ âm rơi đúng ngày Rằm / Mùng 1 (Tết Nguyên Tiêu, Phật Đản, Vu Lan, Trung Thu là Rằm; Tết Nguyên Đán là Mùng 1):
     * [Kind.RAM] / [Kind.MUNG_MOT]. Lễ và ngày Rằm gộp làm một dòng, vẫn thuộc loạt Rằm / Mùng 1 hằng tháng.
     */
    val monthly: Kind? = null,
) {
    enum class Kind { TET, LUNAR_FESTIVAL, NATIONAL, OBSERVANCE, MUNG_MOT, RAM }

    /** Ngày Rằm hoặc Mùng 1 (kể cả khi trùng lễ âm). */
    val isMonthly: Boolean get() = kind == Kind.RAM || kind == Kind.MUNG_MOT || monthly != null

    /** Rằm (kể cả Rằm trùng lễ âm). */
    val isRam: Boolean get() = kind == Kind.RAM || monthly == Kind.RAM

    /**
     * Tên hiện cho người xem (chủ sản phẩm 25/11/2026: thêm "Ngày …" để dễ hiểu đây là ngày gì). [name] giữ nguyên làm khóa bài viết
     * và để so sánh trong code (tên đầy đủ ở tiêu đề bài viết); tên quá dài dùng cách gọi ngắn quen thuộc, không viết tắt bằng chữ cái
     * ("Ngày thành lập Đảng", "Ngày Quân đội Nhân dân"); tên đã rõ (Tết…, Lễ…, Ngày Thống nhất, Giỗ Tổ Hùng Vương, Vía Thần Tài…) không đổi.
     */
    val displayName: String get() = DISPLAY[name] ?: name

    private companion object {
        val DISPLAY = mapOf(
            "Thành lập Đảng Cộng sản Việt Nam" to "Ngày thành lập Đảng",
            "Quốc tế Phụ nữ" to "Ngày Quốc tế Phụ nữ",
            "Quốc tế Lao động" to "Ngày Quốc tế Lao động",
            "Quốc tế Thiếu nhi" to "Ngày Quốc tế Thiếu nhi",
            "Thương binh Liệt sĩ" to "Ngày Thương binh – Liệt sĩ",
            "Quốc khánh" to "Ngày Quốc khánh",
            "Phụ nữ Việt Nam" to "Ngày Phụ nữ Việt Nam",
            "Nhà giáo Việt Nam" to "Ngày Nhà giáo Việt Nam",
            "Văn hóa Việt Nam" to "Ngày Văn hóa Việt Nam",
            "Quân đội Nhân dân Việt Nam" to "Ngày Quân đội Nhân dân",
        )
    }
}

/**
 * Ngày lễ Việt Nam tính hoàn toàn offline từ lõi âm lịch.
 * (Sự kiện hệ thống từ server và sự kiện cá nhân sẽ gộp vào ở module Sự kiện.)
 */
object Holidays {
    private data class Lunar(val month: Int, val day: Int, val name: String, val kind: Holiday.Kind, val off: Boolean = false)
    /** [since]: năm dương bắt đầu có ngày này (0 = mọi năm). [offSince]: năm bắt đầu là ngày nghỉ lễ (khi [off]). */
    private data class Solar(val month: Int, val day: Int, val name: String, val off: Boolean = false, val since: Int = 0, val offSince: Int = 0)

    private val LUNAR = listOf(
        Lunar(1, 1, "Tết Nguyên Đán", Holiday.Kind.TET, off = true),
        Lunar(1, 2, "Mùng 2 Tết", Holiday.Kind.TET, off = true),
        Lunar(1, 3, "Mùng 3 Tết", Holiday.Kind.TET, off = true),
        Lunar(1, 7, "Khai hạ", Holiday.Kind.LUNAR_FESTIVAL),
        Lunar(1, 10, "Vía Thần Tài", Holiday.Kind.LUNAR_FESTIVAL),
        Lunar(1, 15, "Tết Nguyên Tiêu", Holiday.Kind.LUNAR_FESTIVAL),
        Lunar(3, 3, "Tết Hàn Thực", Holiday.Kind.LUNAR_FESTIVAL),
        Lunar(3, 10, "Giỗ Tổ Hùng Vương", Holiday.Kind.NATIONAL, off = true),
        Lunar(4, 15, "Lễ Phật Đản", Holiday.Kind.LUNAR_FESTIVAL),
        Lunar(5, 5, "Tết Đoan Ngọ", Holiday.Kind.LUNAR_FESTIVAL),
        Lunar(7, 7, "Lễ Thất Tịch", Holiday.Kind.LUNAR_FESTIVAL),
        Lunar(7, 15, "Lễ Vu Lan", Holiday.Kind.LUNAR_FESTIVAL),
        Lunar(8, 15, "Tết Trung Thu", Holiday.Kind.LUNAR_FESTIVAL),
        Lunar(9, 9, "Tết Trùng Cửu", Holiday.Kind.LUNAR_FESTIVAL),
        Lunar(10, 10, "Tết Thường Tân", Holiday.Kind.LUNAR_FESTIVAL),
        Lunar(12, 23, "Ông Công Ông Táo", Holiday.Kind.LUNAR_FESTIVAL),
    )

    private val SOLAR = listOf(
        Solar(1, 1, "Tết Dương lịch", off = true),
        Solar(2, 3, "Thành lập Đảng Cộng sản Việt Nam"),
        Solar(2, 14, "Lễ Tình nhân"),
        Solar(3, 8, "Quốc tế Phụ nữ"),
        Solar(4, 30, "Ngày Thống nhất", off = true),
        Solar(5, 1, "Quốc tế Lao động", off = true),
        Solar(6, 1, "Quốc tế Thiếu nhi"),
        // Luật sửa đổi Bộ luật Lao động (Quốc hội thông qua 21/11/2026, hiệu lực 1/3/2027): 27/7 nghỉ lễ hưởng nguyên lương từ năm 2027.
        Solar(7, 27, "Thương binh Liệt sĩ", off = true, offSince = 2027),
        Solar(9, 2, "Quốc khánh", off = true),
        Solar(10, 20, "Phụ nữ Việt Nam"),
        Solar(11, 20, "Nhà giáo Việt Nam"),
        // Nghị quyết 28/2026/QH16 (hiệu lực 1/7/2026): 24/11 hằng năm là Ngày Văn hóa Việt Nam, nghỉ hưởng nguyên lương.
        Solar(11, 24, "Văn hóa Việt Nam", off = true, since = 2026),
        Solar(12, 22, "Quân đội Nhân dân Việt Nam"),
        Solar(12, 24, "Lễ Giáng sinh"),
    )

    /** Ngày theo thứ trong tháng: Chủ nhật thứ [nth] của tháng [month]. */
    private data class Weekday(val month: Int, val nth: Int, val name: String)

    private val SUNDAYS = listOf(
        Weekday(5, 2, "Ngày của Mẹ"),
        Weekday(6, 3, "Ngày của Cha"),
    )

    /** JD của Chủ nhật thứ [nth] trong tháng. (jd + 1) % 7 == 0 là Chủ nhật. */
    internal fun nthSunday(year: Int, month: Int, nth: Int): Int {
        val first = LunarCalendar.jdFromDate(1, month, year)
        val firstSunday = first + ((7 - (first + 1) % 7) % 7)
        return firstSunday + 7 * (nth - 1)
    }

    /** Ngày lễ trong khoảng JD [fromJd, toJd], sắp theo ngày. Có thể kèm mùng 1 / rằm hằng tháng. */
    fun between(fromJd: Int, toJd: Int, includeMonthly: Boolean = true): List<Holiday> {
        val result = mutableListOf<Holiday>()
        val fromYear = LunarCalendar.jdToDate(fromJd).year
        val toYear = LunarCalendar.jdToDate(toJd).year

        fun add(name: String, jd: Int, kind: Holiday.Kind, off: Boolean) {
            if (jd in fromJd..toJd) result += Holiday(name, LunarCalendar.jdToDate(jd), jd, kind, off)
        }

        for (y in fromYear..toYear) {
            for (s in SOLAR) if (y >= s.since) add(s.name, LunarCalendar.jdFromDate(s.day, s.month, y), Holiday.Kind.NATIONAL, s.off && y >= s.offSince)
            for (w in SUNDAYS) add(w.name, nthSunday(y, w.month, w.nth), Holiday.Kind.OBSERVANCE, false)
        }
        // Năm âm có thể lệch năm dương ±1.
        for (ly in (fromYear - 1)..(toYear + 1)) {
            for (l in LUNAR) {
                val solar = LunarCalendar.lunarToSolar(LunarDate(ly, l.month, l.day)) ?: continue
                add(l.name, LunarCalendar.jdFromDate(solar), l.kind, l.off)
            }
            // Giao thừa = ngày cuối tháng Chạp (29 hoặc 30).
            LunarCalendar.lunarMonthStartJd(ly, 12, false)?.let { start ->
                val len = LunarCalendar.lunarMonthLength(ly, 12, false) ?: 30
                add("Giao thừa", start + len - 1, Holiday.Kind.TET, true)
            }
        }
        if (includeMonthly) {
            var jd = fromJd
            while (jd <= toJd) {
                val l = LunarCalendar.jdToLunar(jd)
                if (l.day == 1 || l.day == 15) {
                    val kind = if (l.day == 1) Holiday.Kind.MUNG_MOT else Holiday.Kind.RAM
                    // Trùng lễ âm cùng ngày (Rằm tháng Giêng là Tết Nguyên Tiêu…): gộp vào dòng lễ, không thêm dòng thứ hai.
                    // Trùng ngày lễ dương (Mùng 1 tháng Hai năm 2027 nhằm 8/3): giữ cả hai dòng.
                    val i = result.indexOfFirst { it.jd == jd && (it.kind == Holiday.Kind.TET || it.kind == Holiday.Kind.LUNAR_FESTIVAL) }
                    if (i >= 0) result[i] = result[i].copy(monthly = kind)
                    else add("${if (l.day == 1) "Mùng 1" else "Rằm"} tháng ${l.month}${if (l.isLeap) " nhuận" else ""}", jd, kind, false)
                }
                jd++
            }
        }
        return result.sortedWith(compareBy({ it.jd }, { it.kind.ordinal }))
    }

    /** Ngày [jd] là ngày nghỉ lễ chính thức (số ngày dương tô đỏ như 2/9). */
    fun isDayOff(jd: Int): Boolean = between(jd, jd, includeMonthly = false).any { it.isPublicHoliday }

    /** Mùng 1 Tết kế tiếp tính từ ngày [jd] (gồm cả hôm nay). */
    fun nextTet(jd: Int): Holiday {
        val year = LunarCalendar.jdToDate(jd).year
        for (ly in year..year + 1) {
            val s = LunarCalendar.lunarToSolar(LunarDate(ly, 1, 1))!!
            val tetJd = LunarCalendar.jdFromDate(s)
            if (tetJd >= jd) return Holiday("Tết Nguyên Đán", s, tetJd, Holiday.Kind.TET, true)
        }
        error("unreachable")
    }
}
