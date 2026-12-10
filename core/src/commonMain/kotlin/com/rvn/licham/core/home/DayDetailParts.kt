package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.SolarDate
import com.rvn.licham.core.day.DayInfo
import com.rvn.licham.core.score.DayScore
import com.rvn.licham.core.score.DayScorer
import com.rvn.licham.core.score.IssueLevel
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.PurposeRules
import kotlin.math.roundToInt

/*
 * Phần dữ liệu Chi tiết ngày dùng chung Android và iOS (chuyển từ androidApp ui/detail/DayDetailModels.kt).
 * Android giữ tên cũ qua typealias; DayDetailData.of gọi các hàm ở [DayDetailParts].
 */

/** Một thành phần điểm, thang [-2, 2] → hiển thị như thanh lệch tâm. */
data class ScorePart(val label: String, val hint: String, val value: Double)

data class IssueView(val title: String, val body: String, val severe: Boolean)

data class PurposeScore(val purpose: Purpose, val score: Int, val excluded: Boolean)

/** Trạng thái một giờ so với bây giờ; ngày khác hôm nay thì mọi giờ là [AHEAD]. */
enum class HourState { PAST, NOW, NEXT, AHEAD }

/** [deity]: thần trực của giờ (Thanh Long, Minh Đường…). */
data class HourCell(val chi: Chi, val range: String, val canChi: String, val good: Boolean, val state: HourState, val deity: String = "")

/**
 * Giờ xuất hành Lý Thuần Phong. [deity], [hoangDao]: thần trực của cùng giờ theo bảng giờ hoàng đạo (ô giờ đi trùng giờ hắc đạo ghi nhỏ tên thần);
 * [description]: lời giải của loại giờ (TraditionTables), hiện khi chạm ô.
 */
data class TravelCell(
    val chi: Chi, val range: String, val type: String, val rating: String, val good: Boolean, val state: HourState,
    val deity: String = "", val hoangDao: Boolean = true, val description: String = "",
)

/**
 * Một dòng "Nên tránh" có lý do: [names] các việc cùng lý do ("Động thổ", "Sang cát"), [reason] tên ngày kỵ / sao gây ra
 * ("ngày Tam Nương, sao Thổ Phủ"), [meanings] (tên, lời giải) cho nút "Xem ý nghĩa".
 */
data class AvoidItem(val names: List<String>, val reason: String, val meanings: List<Pair<String, String>>)

/** Một dòng so ngày với tuổi: [tone] 1 tốt, 0 trung tính, -1 xấu. */
data class CompatLine(val title: String, val verdict: String, val tone: Int, val body: String)

object DayDetailParts {
    fun parts(s: DayScore, personal: Boolean) = listOf(
        ScorePart("Vận khí", if (personal) "khí ngày, khí tháng, tuổi" else "khí ngày, khí tháng", s.vanKhi),
        ScorePart("Cát hung", "sao Ngọc Hạp", s.catHung),
        ScorePart("Nhị thập bát tú", "", s.star28),
        ScorePart("Thập nhị trực", "", s.truc),
    )

    /** Hai giờ tam hợp với chi [chi] ("giờ Mão, Mùi"): cùng nhóm Thân Tý Thìn, Dần Ngọ Tuất, Tỵ Dậu Sửu, Hợi Mão Mùi. Khớp Chọn ngày (cưới hỏi). */
    fun tamHop(chi: String): String {
        val names = listOf("Tý", "Sửu", "Dần", "Mão", "Thìn", "Tỵ", "Ngọ", "Mùi", "Thân", "Dậu", "Tuất", "Hợi")
        val i = names.indexOf(chi).takeIf { it >= 0 } ?: return "giờ tam hợp"
        return "giờ ${names[(i + 4) % 12]}, ${names[(i + 8) % 12]}"
    }

    /** Lời gốc của engine giữ nguyên trong lõi (test đối chiếu Dart); ở đây đổi sang lời dịu, tách tên – lời đúng cho từng loại. */
    fun issues(s: DayScore, info: DayInfo, birthYear: Int? = null) = s.issues.map {
        val dayChi = info.canChiDay.chi.label
        val birthChi = birthYear?.let { y -> com.rvn.licham.core.calendar.CanChiCalculator.year(y).chi.label }
        when (it.source) {
            com.rvn.licham.core.score.ScoreIssue.Source.THAI_TUE ->
                IssueView("Trùng tuổi", "Ngày $dayChi trùng tuổi ${birthChi ?: dayChi}. Việc lớn nên chọn ngày khác; nếu cần dùng ngày này thì chọn giờ tam hợp với tuổi ${birthChi ?: dayChi} (${tamHop(birthChi ?: dayChi)}).", it.level == IssueLevel.EXCLUDE)
            com.rvn.licham.core.score.ScoreIssue.Source.VAN_KHI ->
                IssueView("Xung tuổi", "Ngày $dayChi xung tuổi ${birthChi ?: ""}. Việc lớn nên chọn ngày khác.".replace("tuổi .", "tuổi."), it.level == IssueLevel.EXCLUDE)
            else -> {
                val raw = it.reason.substringBefore(":").trim()
                val body = it.reason.substringAfter(":", "").trim()
                IssueView(com.rvn.licham.core.data.StarNames.display(raw), SoftCopy.taboo(raw, body), it.level == IssueLevel.EXCLUDE)
            }
        }
    }.distinctBy { it.title }

    fun scored(info: DayInfo, birth: SolarDate?) = Purpose.entries.filter { it != Purpose.TOT_XAU_CHUNG }.map {
        it to DayScorer.score(info, it, birth).let { s0 -> PurposeRules.applyAge(PurposeRules.apply(s0, info), info, birth) }
    }

    fun purposes(sc: List<Pair<Purpose, DayScore>>) = sc.map { (p, s) -> PurposeScore(p, s.percentage.roundToInt(), s.isExcluded) }
        .sortedWith(compareBy({ it.excluded }, { -it.score }))

    /**
     * "Nên tránh" có lý do (soát F-CT-1, đề xuất 3): mỗi việc bị loại hoặc dưới mức Bình thường kèm tên ngày kỵ, sao xấu hay xung tuổi gây ra;
     * các việc cùng lý do gộp một dòng. Cùng ngưỡng với danh sách Điểm theo việc (Kỵ, Cân nhắc), nên tóm tắt không nói nhẹ hơn danh sách.
     */
    fun avoidOf(info: DayInfo, sc: List<Pair<Purpose, DayScore>>, birthYear: Int? = null): List<AvoidItem> {
        val bad = sc.filter { it.second.isExcluded || it.second.percentage < 40 }
            .sortedBy { if (it.second.isExcluded) -1.0 else it.second.percentage }
        val meanings = LinkedHashMap<String, String>()
        val groups = LinkedHashMap<String, MutableList<String>>()
        val dayChi = info.canChiDay.chi.label
        val birthChi = birthYear?.let { CanChiCalculator.year(it).chi.label }
        bad.forEach { (p, s) ->
            val keys = mutableListOf<String>()
            // Một tên chỉ nêu một lần (soát F-CT-2, đề xuất 3): Trùng Tang, Thổ Cấm, Nguyệt Hỏa vừa là sao vừa là ngày kỵ thì không ghi
            // "sao X, ngày X"; tên hiển thị qua StarNames ("Thổ Cẩm" của dữ liệu gốc thành "Thổ Cấm").
            val named = mutableSetOf<String>()
            fun taboo(label: String) {
                val name = com.rvn.licham.core.data.StarNames.display(label)
                if (!named.add(name)) return
                keys += "ngày $name"
                meanings.getOrPut(name) { SoftCopy.TABOO[label] ?: info.taboos.firstOrNull { it.label == label }?.description?.takeIf { it.isNotBlank() } ?: SoftCopy.STAR[label].orEmpty() }
            }
            fun star(raw: String) {
                val name = com.rvn.licham.core.data.StarNames.display(raw)
                if (!named.add(name)) return
                keys += "sao $name"
                meanings.getOrPut(name) { SoftCopy.star(raw, info.hungSat.firstOrNull { it.name == raw }?.description.orEmpty()) }
            }
            val lucXung = s.issues.any { it.source == com.rvn.licham.core.score.ScoreIssue.Source.VAN_KHI }
            // Xung theo bảng tuổi xung mà không lục xung (vd. ngày Giáp Dần, tuổi Canh Ngọ): applyAge chỉ hạ trần, không thêm lời, nên trước đây
            // rơi xuống nhánh dưới và đổ cho trực, 28 tú (issue #40). Nêu đúng lý do bảng tuổi xung, như lời theo tuổi phía trên.
            val tableClash = !lucXung && birthYear != null && com.rvn.licham.core.score.PurposeRules.tableClash(info, birthYear)
            val clash = lucXung || tableClash
            if (lucXung && birthChi != null) {
                keys += "$dayChi xung $birthChi"
                meanings.getOrPut("$dayChi xung $birthChi") { "Ngày $dayChi xung tuổi $birthChi: việc lớn của người tuổi này nên chọn ngày khác; việc thường ngày vẫn làm được." }
            } else if (tableClash) {
                val tuoi = CanChiCalculator.year(birthYear!!).label
                val k = "tuổi $tuoi trong bảng tuổi xung"
                keys += k
                meanings.getOrPut(k) { "Tuổi $tuoi có tên trong bảng tuổi xung của ngày ${info.canChiDay.label}: việc lớn của người tuổi này nên chọn ngày khác; việc thường ngày vẫn làm được." }
            }
            if (s.isExcluded) {
                val taboos = info.taboos.map { it.label }.toSet()
                PurposeRules.avoidNames(p, info).forEach { n -> if (n in taboos) taboo(n) else star(n) }
                // Ngày kỵ mà bảng 2.1.6 loại hẳn cho việc này (không qua tầng chặn).
                s.issues.filter { it.level == IssueLevel.EXCLUDE && it.source == com.rvn.licham.core.score.ScoreIssue.Source.TABOO }
                    .map { it.reason.substringBefore(":").trim() }.forEach { taboo(it) }
            } else if (!clash) {
                PurposeRules.capReasons(p, info).forEach { r ->
                    when {
                        r.startsWith("sao ") && !r.endsWith("(28 tú)") ->
                            info.hungSat.firstOrNull { com.rvn.licham.core.data.StarNames.display(it.name) == r.removePrefix("sao ") }?.let { star(it.name) } ?: run { keys += r }
                        info.taboos.any { it.label == r } -> taboo(r)
                        else -> keys += r
                    }
                }
                if (keys.isEmpty()) keys += when (minOf(s.catHung, s.truc, s.star28)) {
                    s.truc -> "trực ${info.truc.label} không hợp việc này"
                    s.star28 -> "sao ${info.star28.name} (28 tú) không hợp việc này"
                    else -> "sao xấu nhiều hơn sao tốt cho việc này"
                }
            }
            if (keys.isEmpty()) keys += "ít sao tốt cho việc này"
            groups.getOrPut(keys.distinct().joinToString(", ")) { mutableListOf() } += p.shortName
        }
        return groups.map { (reason, names) ->
            val parts = reason.split(", ").map { it.removePrefix("ngày ").removePrefix("sao ") }.toSet()
            val ms = meanings.filterKeys { k -> k in parts || reason.contains(k) }.map { it.key to it.value }.filter { it.second.isNotBlank() }
            AvoidItem(names, reason, ms)
        }
    }

    /** Trạng thái các giờ trong [subset] (giờ tốt của một kiểu) theo thời điểm hiện tại. */
    fun states(subset: List<Chi>, isToday: Boolean, now: Chi): Map<Chi, HourState> {
        if (!isToday) return subset.associateWith { HourState.AHEAD }
        val next = subset.firstOrNull { it.ordinal > now.ordinal }
        return subset.associateWith {
            when {
                it == now -> HourState.NOW
                it.ordinal < now.ordinal -> HourState.PAST
                it == next -> HourState.NEXT
                else -> HourState.AHEAD
            }
        }
    }
}

/** Số việc xem ngày (trừ "Tốt xấu chung"): nhãn "Tất cả N việc" ở thẻ Ngày tốt 2 tuần tới. */
fun taskCount(): Int = Purpose.entries.size - 1
