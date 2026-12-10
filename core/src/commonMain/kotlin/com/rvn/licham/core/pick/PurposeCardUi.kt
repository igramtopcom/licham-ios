package com.rvn.licham.core.pick

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.LunarDate
import com.rvn.licham.core.data.StarNames
import com.rvn.licham.core.home.Grade
import com.rvn.licham.core.home.SoftCopy
import com.rvn.licham.core.home.WEEKDAY_SHORT
import com.rvn.licham.core.score.Purpose

/**
 * Thẻ "<việc> ngày này" ở Chi tiết ngày (PurposeCard Android): kết luận, câu chính, lý do (tối đa 4), Kim Lâu, giờ, hướng,
 * ngày gần đó tốt hơn và giờ của ngày thay thế. Cùng bộ tính với bảng "Ngày này cho việc…" ở Xem ngày tốt ([Explain]).
 */
object PurposeCardUi {
    class Better(val jd: Int, val label: String)

    class Card(
        val title: String, val verdict: String, val grade: Grade, val avoid: Boolean, val headline: String, val ageLine: String,
        val lines: List<String>, val kimLau: String?, val hours: String?, val dirs: String?, val better: List<Better>, val betterHours: String?,
        val findLabel: String,
    )

    fun of(purpose: Purpose, year: Int?, jd: Int, today: Int): Card {
        val x = Explain.of(purpose, listOfNotNull(year?.let { Person("", it) }), jd, today)
        val name = purpose.shortName
        val lines = if (x.day.good) x.goods else x.bads.map { b ->
            val raw = b.substringBefore(" (")
            val star = SoftCopy.STAR[raw]?.substringAfter(": ")?.trimEnd('.')
            if (star != null && "(" !in b) "${StarNames.display(raw)} ($star)" else b
        }
        val prof = Picks.profile(purpose)
        val hours = if (x.day.avoid) null else {
            val d = x.day
            (if (d.hours.isEmpty()) "Chưa có giờ hợp tuổi trong khung ${prof.windowText}"
            else "${x.hoursLabel}: ${clockHours(d.hours)}" + (hoursAside(d, prof)?.let { ", $it" } ?: "")).replace("⁠", "")
        }
        val dirs = if (!x.day.avoid && (prof.directions || prof.taiThan)) {
            Explain.goodDirs(x).takeIf { it.isNotEmpty() }?.let { l -> "Hướng tốt: " + l.joinToString(", ") { (g, dir) -> "$dir ($g)" } + (x.avoidDir?.let { "; tránh $it" } ?: "") }
        } else null
        val better = x.better.map { b -> Better(b.jd, "${WEEKDAY_SHORT[b.weekday]} ${b.solar.day}/${b.solar.month} · ${b.grade.label}") }
        val betterHours = x.better.firstOrNull()?.takeIf { x.day.avoid && it.hours.isNotEmpty() }?.let { b ->
            "${x.hoursLabel} ngày ${b.solar.day}/${b.solar.month}: ${clockHours(b.hours.take(3))}"
        }
        return Card(
            "$name ngày này", x.verdict, x.day.grade, x.day.avoid, Explain.headline(x),
            if (year != null) "Xét theo tuổi ${CanChiCalculator.year(year).label}." else "Đánh giá chung, chưa xét tuổi.",
            lines.take(4), kimLauNote(x), hours, dirs, better, betterHours, "Tìm ngày khác cho ${name.lowercase()}",
        )
    }

    /** Kim Lâu tính theo năm: ngày thay thế chỉ né được ngày kỵ, không né được Kim Lâu. */
    fun kimLauNote(x: DayExplain): String? {
        if (x.day.yearTag?.contains("Kim Lâu") != true || x.purpose !in Picks.HOUSE || x.day.leader != null) return null
        val tet = LunarCalendar.lunarToSolar(LunarDate(x.day.ageYear + 1, 1, 1, false)) ?: return null
        return "Kim Lâu tính theo năm, ngày nào trước Tết ${tet.day}/${tet.month}/${tet.year} cũng vướng; nên mượn tuổi."
    }

    /** Chip việc ở "Xem một ngày": Chung và các việc hay xem trước; "Việc khác" mở đủ. */
    fun mainPurposes(): List<Purpose> = MAIN

    private val MAIN by lazy {
        listOf(Purpose.TOT_XAU_CHUNG, Purpose.DONG_THO, Purpose.CUOI_HOI, Purpose.NHAP_TRACH, Purpose.KHAI_TRUONG, Purpose.XUAT_HANH)
    }

    fun allPurposes(): List<Purpose> = Purpose.entries.toList()
}
