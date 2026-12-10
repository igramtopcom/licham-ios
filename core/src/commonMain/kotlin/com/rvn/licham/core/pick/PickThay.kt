package com.rvn.licham.core.pick

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.score.Purpose

/** Bối cảnh màn Xem ngày tốt gửi kèm câu hỏi Thầy (pickThayContext Android): việc, tuổi, mốc, ngày tốt gần nhất, ngày nên khuyên nhất. */
object PickThay {
    val ASK: List<String> = listOf("Nên chọn ngày nào trong các ngày này?", "Giờ nào tốt nhất cho ngày đó?", "Có ngày nào sớm hơn không?")

    fun screen(purpose: Purpose): String = "Xem ngày tốt: ${purpose.shortName}"

    fun pickThayContext(
        purpose: Purpose, persons: List<Person>, plan: PickPlan?, range: String, today: Int, avoid7: Boolean, weekendOnly: Boolean,
    ): String = buildString {
        append("Đang xem ngày tốt cho việc: ${purpose.displayName} (mã ${purpose.code}). ")
        append(if (persons.isEmpty()) "Không xét tuổi. " else "Xét tuổi: " + persons.joinToString(", ") { "${it.role.ifEmpty { "Người làm" }} sinh năm âm ${it.year} (${CanChiCalculator.year(it.year).label})" } + ". ")
        val p = plan ?: run { append("Màn đang tính danh sách ngày."); return@buildString }
        val month = if (range.startsWith("m:")) range.removePrefix("m:").toIntOrNull()?.let { p.months.getOrNull(it) } else null
        val span = Picks.span(range)
        val limit = span?.days?.let { today + it } ?: Int.MAX_VALUE
        val shown = p.days.filter { d ->
            Picks.visible(d, avoid7) && (!weekendOnly || d.weekend) && (month?.let { d.jd in it.firstJd..it.lastJd } ?: (d.jd <= limit))
        }
        append("Mốc đang xem: ${month?.let { "${it.label} năm ${it.year}" } ?: span?.label ?: "12 tháng tới"}${if (weekendOnly) ", chỉ ngày cuối tuần" else ""}. ")
        val good = shown.filter { it.good }.sortedBy { it.jd }
        append("Màn hiện ${good.size} ngày tốt. ")
        if (good.isNotEmpty()) append(
            "Các ngày tốt gần nhất: " + good.take(6).joinToString("; ") { d ->
                "${com.rvn.licham.core.home.WEEKDAY_NAMES[d.weekday]} ${d.solar.day}/${d.solar.month}/${d.solar.year} (âm ${d.lunar.day}/${d.lunar.month}), " +
                    "ngày ${CanChiCalculator.day(d.jd).label}${ageFitText(d.jd, persons)}, ${d.grade.label.lowercase()}, ${d.reason}" + (if (d.hours.isNotEmpty()) ", giờ tốt ${d.hours.take(3).joinToString(", ") { it.label }}" else "") +
                    (d.phaOnly?.let { ", chưa có giờ hợp tuổi vì giờ ${it.label} xung với ngày (Nhật Phá), đã bỏ" } ?: "") +
                    (d.phaSkipped?.takeIf { d.phaOnly == null }?.let { ", giờ ${it.label} xung với ngày (Nhật Phá) nên đã bỏ, chỉ nêu giờ tốt ở trên" } ?: "") + (d.yearTag?.let { ", $it" } ?: "") +
                    (if (d.monthClash) ", tháng âm xung tuổi gia chủ, nên tránh" else "")
            } + ". ",
        )
        if (p.dongChiAge) append("Nhà tính tuổi từ Đông Chí khi xét Kim Lâu (đã chọn ở thẻ năm); năm tuổi đổi ở Đông Chí. ")
        // Ô gợi ý đầu màn (cùng cách chọn với màn): Thầy nói khớp với ngày app đã đưa lên đầu.
        // TH8 (máy thật: Thầy chép lời dặn "ngày ở ô gợi ý đầu màn, app đã cân sẵn"): bối cảnh gọi là ngày nên khuyên nhất, không nhắc ô gợi ý hay app đã cân.
        if (month == null) {
            // CN-f: cùng hàm chọn ngày nổi bật với màn ([Picks.heroPick]).
            Picks.heroPick(p, limit, today, avoid7, weekendOnly)?.let { hp ->
                val h = hp.hero
                append("Ngày nên khuyên nhất: ${com.rvn.licham.core.home.WEEKDAY_NAMES[h.weekday]} ${h.solar.day}/${h.solar.month}/${h.solar.year}")
                if (h.monthClash) append(" (tháng âm xung tuổi gia chủ, nên tránh; app chỉ chọn ngày này khi không còn ngày tốt nào khác cùng nhóm năm)")
                hp.alt?.let { a -> append("; ngày khác: ${a.solar.day}/${a.solar.month}/${a.solar.year}") }
                hp.closer?.let { c -> append("; ${Picks.closerText(c)}, không chọn làm ngày khuyên nhất") }
                Picks.heroNote(hp, span?.label)?.let { append(". ${it.trimEnd('.')}") }
                append(". Hỏi nên chọn ngày nào thì nêu ngày này trước, kèm lý do của chính ngày đó (giờ tốt, cuối tuần, hợp tuổi, lưu ý); chọn ngày khác thì nói rõ vì sao. Không nhắc tới ô gợi ý hay chuyện app đã cân, đã tính. ")
            }
        }
        p.years.filter { it.isBad && it.age != null }.forEach { y -> append("Năm ${y.name} ${y.lunarYear}: ${y.bad.joinToString(", ")}. ") }
        p.ageNote?.let { append("$it ") }
        append("Cần ngày ngoài danh sách này thì gọi tim_ngay_tot với đúng mã việc và năm sinh.")
    }

    internal fun ageFitText(jd: Int, persons: List<Person>): String {
        if (persons.isEmpty()) return ""
        val dayChi = CanChiCalculator.day(jd).chi
        return " (" + persons.joinToString("; ") { p ->
            val chi = CanChiCalculator.year(p.year).chi
            val who = "tuổi ${chi.label}" + p.role.takeIf { it.isNotEmpty() }?.let { " của ${it.lowercase()}" }.orEmpty()
            val (tam, luc) = com.rvn.licham.core.day.Traditions.hopChi(chi)
            when (dayChi) {
                in tam -> "tam hợp $who"
                luc -> "lục hợp $who"
                com.rvn.licham.core.score.TuoiHop.xungOf(chi) -> "xung $who"
                else -> "không xung $who"
            }
        } + ")"
    }
}
