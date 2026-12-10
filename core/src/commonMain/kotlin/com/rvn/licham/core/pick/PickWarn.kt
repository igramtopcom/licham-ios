package com.rvn.licham.core.pick

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.tuvi.HouseYears

/**
 * Lời báo năm phạm ngoài mốc đang xem (yearWarning Android) và bảng "Kim Lâu là gì?" (KimLauSheet), cho iOS.
 * Kim Lâu luôn miễn phí (SPEC-033 §1.3).
 */
object PickWarn {
    class Warn(val text: String, val kimLau: KimLau?)

    /** Bảng "Kim Lâu là gì?": bốn câu ngắn. */
    class KimLau(val lines: List<String>)

    fun yearWarn(purpose: Purpose, p: PickPlan, range: String, today: Int, persons: List<Person>, female: Boolean?): Warn? {
        if (range.startsWith("m:")) return null
        val limit = Picks.span(range)?.days?.let { today + it } ?: Int.MAX_VALUE
        val inRange = p.days.filter { it.jd <= limit }
        if (!p.hasYearChecks || (purpose != Purpose.CUOI_HOI && purpose !in Picks.HOUSE)) return null
        val y = p.years.firstOrNull { y -> y.isBad && inRange.none { it.ageYear == y.lunarYear } && (inRange.isEmpty() || y.startJd > inRange.last().jd) } ?: return null
        // Năm gợi ý: cùng quy tắc năm "Nên" của thẻ Chọn năm cưới / Chọn năm làm nhà. Trong 4 năm sau không có thì không gợi ý.
        val after = (y.lunarYear + 1..y.lunarYear + 4).firstOrNull { yr ->
            if (purpose == Purpose.CUOI_HOI) WeddingYears.clear(persons, yr) else HouseYears.clear(persons, yr, female)
        }
        val afterText = after?.let { "năm ${CanChiCalculator.year(it).label} $it" }
        val tet = Picks.dmy(y.startJd)
        // Năm trước đó cũng phạm thì không khuyên "trước Tết".
        val beforeOk = p.years.firstOrNull { it.lunarYear == y.lunarYear - 1 }?.isBad != true
        return if (purpose == Purpose.CUOI_HOI) {
            Warn(
                "Năm ${y.name} ${y.lunarYear} cô dâu phạm Kim Lâu. " + when {
                    beforeOk -> "Nếu cưới trong năm tới, nên cưới trước Tết ($tet)" + (afterText?.let { " hoặc sang $it." } ?: ".")
                    afterText != null -> "Nếu cưới trong năm tới, nên chọn $afterText."
                    else -> "Nhiều nhà vẫn cưới và làm lễ hóa giải, nên hỏi người lớn."
                },
                kimLau(p, y),
            )
        } else {
            val bad = y.bad.joinToString(", ") { it.substringBefore(" (") }
            val ways = listOfNotNull(if (beforeOk) "làm trước Tết ($tet)" else null, afterText?.let { "sang $it" }, "mượn tuổi người khác đứng ra làm")
            Warn(
                "Năm ${y.name} ${y.lunarYear} gia chủ phạm $bad. Nếu ${PurposeCatalog.label(purpose).lowercase()} trong năm tới, nên " +
                    (if (ways.size == 1) ways[0] else ways.dropLast(1).joinToString(", ") + " hoặc " + ways.last()) + ".",
                null,
            )
        }
    }

    fun kimLau(p: PickPlan, y: PickYear): KimLau = KimLau(listOf(
        // Cách tính tuổi nhà đã chọn ở thẻ "Chọn năm cưới" (CN-c): từ Tết hay từ Đông Chí.
        if (p.dongChiAge) "Kim Lâu tính theo tuổi mụ của cô dâu; nhà đã chọn tính tuổi tăng từ Đông Chí, không đợi Tết."
        else "Kim Lâu tính theo tuổi mụ của cô dâu; tuổi mụ tăng một khi sang Tết âm lịch.",
        "Năm ${y.name}, cô dâu ${y.age} tuổi mụ, rơi vào ${y.bad.joinToString(", ")}.",
        if (p.dongChiAge) "Nhiều nhà chọn cưới năm khác, hoặc vẫn cưới và làm lễ xin dâu (đón dâu hai lần) trước Đông Chí."
        else "Nhiều nhà chọn cưới năm khác, hoặc vẫn cưới và hóa giải: chọn ngày ${WeddingYears.khungText(y.lunarYear, p.days.firstOrNull()?.jd?.minus(1) ?: y.startJd)}, hoặc làm lễ xin dâu (đón dâu hai lần).",
        "Cách làm mỗi vùng một khác, nên hỏi người lớn trong nhà.",
    ))
}
