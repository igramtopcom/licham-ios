package com.rvn.licham.core.pick

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarDate
import com.rvn.licham.core.home.Grade
import com.rvn.licham.core.home.chiHourRange
import com.rvn.licham.core.home.lunarMonthName
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.TuoiHop

/* Chữ dùng chung của Xem ngày tốt (giờ, ngày âm bằng chữ), chuyển từ androidApp ui/pick/PickDaysTwo.kt để app iOS dùng chung. */

/** Không còn giờ nào hợp tuổi trong khung của việc. */
fun noHours(prof: Picks.Profile) = if (prof.hoursLabel == "Đón dâu") "hỏi thêm giờ" else "không có giờ hợp tuổi trong khung ${prof.windowText}"

/**
 * CN-d: ngày không có giờ gợi ý. Giờ hợp tuổi duy nhất là giờ Nhật Phá (xung với ngày) thì nói rõ app đã bỏ giờ đó, không gợi ý.
 * [short]: bản ngắn cho dòng danh sách ("Chưa có giờ hợp tuổi: giờ Thìn xung ngày").
 */
fun noHoursFor(d: PickDay, prof: Picks.Profile, short: Boolean = false): String = d.phaOnly?.let { h ->
    if (short) "chưa có giờ hợp tuổi: giờ ${h.label} xung ngày"
    else "chưa có giờ hợp tuổi; giờ ${hr(h)} (${h.label}) xung với ngày (Nhật Phá) nên app bỏ"
} ?: noHours(prof)

/** "Mùng 8 tháng Mười", "Rằm tháng Giêng", "24 tháng Chạp" (+ " nhuận"). */
fun lunarWords(l: LunarDate): String {
    val day = when { l.day == 15 -> "Rằm"; l.day <= 10 -> "Mùng ${l.day}"; else -> "${l.day}" }
    return "$day tháng ${lunarMonthName(l.month)}${if (l.isLeap) " nhuận" else ""}"
}

/** "7h–9h (giờ Thìn), 9h–11h (giờ Tỵ)". */
fun clockHours(hours: List<Chi>): String = hours.joinToString(", ") { "${hr(it)} (${it.label})" }

/**
 * Ghi chú cạnh giờ: ngày trùng tuổi (cưới) là "giờ tam hợp tuổi Hợi"; giờ ngoài khung thường dùng thì nói sớm hay muộn hơn
 * thường lệ (Mão 5h–7h sớm hơn, Mùi 13h–15h muộn hơn khung 7h–13h).
 * Ghép sau dấu phẩy, không bọc ngoặc; bên trong chỉ một cặp ngoặc: "sớm hơn thường lệ, vì giờ Ngọ 11h–13h xung với ngày (Nhật Phá)".
 */
fun hoursAside(d: PickDay, prof: Picks.Profile): String? = when {
    d.tamHopFor != null -> "giờ tam hợp tuổi ${d.tamHopFor.label}"
    !d.hoursOutside || d.hours.isEmpty() -> null
    else -> when {
        d.hours.all { h -> prof.window.all { h.ordinal < it.ordinal } } -> "sớm hơn thường lệ"
        d.hours.all { h -> prof.window.all { h.ordinal > it.ordinal } } -> "muộn hơn thường lệ"
        else -> "ngoài giờ thường lệ"
    } + (d.phaSkipped?.let { ", vì giờ ${it.label} ${hr(it)} xung với ngày (Nhật Phá)" } ?: "")
}

/**
 * Dòng giờ đầy đủ không lồng ngoặc (F-HN-2 lỗi 9): "Đón dâu: 5h–7h (Mão), sớm hơn thường lệ. Giờ Ngọ xung ngày nên tránh."
 * Trước đây: "Đón dâu: 5h–7h (Mão) (sớm hơn thường lệ, vì giờ 11h–13h (Ngọ) xung với ngày (Nhật Phá))".
 */
fun hoursLine(label: String, d: PickDay, prof: Picks.Profile): String {
    val aside = when {
        d.tamHopFor != null -> "giờ tam hợp tuổi ${d.tamHopFor.label}"
        !d.hoursOutside -> null
        d.hours.all { h -> prof.window.all { h.ordinal < it.ordinal } } -> "sớm hơn thường lệ"
        d.hours.all { h -> prof.window.all { h.ordinal > it.ordinal } } -> "muộn hơn thường lệ"
        else -> "ngoài giờ thường lệ"
    }
    // Chỉ có giờ thì là dòng nhãn như "Hướng Tài Thần: Tây Nam", không chấm cuối; có lời thêm mới thành câu.
    val skip = d.phaSkipped?.let { " Giờ ${it.label} xung ngày nên tránh." }
    val head = "$label: ${clockHours(d.hours)}" + (aside?.let { ", $it" } ?: "")
    return if (aside == null && skip == null) head else "$head.${skip ?: ""}"
}

/** Bản ngắn của [hoursAside] cho dòng danh sách (CN-d: câu trọn, không bị cắt): "sớm vì giờ Ngọ xung ngày". */
fun hoursAsideShort(d: PickDay, prof: Picks.Profile): String? {
    val full = hoursAside(d, prof) ?: return null
    val skip = d.phaSkipped ?: return full
    val early = d.hours.all { h -> prof.window.all { h.ordinal < it.ordinal } }
    val late = d.hours.all { h -> prof.window.all { h.ordinal > it.ordinal } }
    return (if (early) "sớm" else if (late) "muộn" else "ngoài giờ thường lệ") + " vì giờ ${skip.label} xung ngày"
}

/** "15h–17h" không ngắt dòng giữa chừng (nối bằng ký tự không ngắt). */
fun hr(c: Chi): String = chiHourRange(c).replace("–", "\u2060–\u2060")

/* Đếm ngày theo mốc, dòng ngày trong danh sách, lời hợp tuổi (chuyển từ PickDaysTwo.kt, PickDaysScreen.kt). */

/** Cách đưa ngày Bình thường dùng được vào danh sách: không, thu vào một dòng (việc vừa), hay xen luôn (việc thường). */
enum class UsableMode { NONE, COLLAPSED, INLINE }

/**
 * F-XT-a: ngày có chi tương hại với tuổi một người (ngày Thân, tuổi Hợi). Hiệp Kỷ không đặt hình, hại, phá giữa ngày và tuổi thành
 * điều kiêng nên app chỉ trừ nhẹ ([com.rvn.licham.core.score.EngineMode.chiChiScore]); có sách coi là nên tránh. Nói ra để người tra
 * chéo trang khác thấy app biết và có lý do. Trả về vai người ("Cô dâu") và "Thân hại Hợi"; rỗng nếu không hại tuổi ai.
 */
fun haiOf(d: PickDay, persons: List<Person>): List<Pair<String, String>> {
    val dc = CanChiCalculator.day(d.jd).chi
    return persons.filter { it.role.isNotEmpty() }.mapNotNull { p ->
        val pc = CanChiCalculator.year(p.year).chi
        if (TuoiHop.chiRelation(dc, pc) != "Tương hại") null else p.role to "${dc.label} hại ${pc.label}"
    }
}

private const val HAI_WHY = "Sách Hiệp Kỷ không coi ngày hại tuổi là điều kiêng nên app chỉ trừ nhẹ, không loại; có sách coi là nên tránh, tùy nhà."

/**
 * F-XT-b: dòng mức hợp tuổi từng người của ô ngày đẹp nhất. Ngày hại tuổi ai thì ghi ngay ở mức người đó
 * ("cô dâu: Rất tốt, đã trừ nhẹ vì Thân hại Hợi"), để thẻ không vừa ghi "Rất tốt" vừa nói "hại tuổi" mà không nối hai ý.
 */
fun gradeLine(d: PickDay, persons: List<Person>): String? {
    if (d.personGrades.size != 2) return null
    val hai = haiOf(d, persons).toMap()
    return "Hợp tuổi " + d.personGrades.joinToString(" · ") { g -> "${g.role.lowercase()}: ${g.grade.label}" + (hai[g.role]?.let { ", đã trừ nhẹ vì $it" } ?: "") }
}

/**
 * F-XT-b: lời giải dưới ô ngày đẹp nhất, chỉ nói về chính ngày đó (ngày khác có dòng riêng [haiAltLine]). Dòng mức từng người đã ghi
 * "Thân hại Hợi" thì chỉ còn câu vì sao; không có dòng đó (chỉ nhập một tuổi) thì nói đủ ai bị hại. Null nếu ngày không hại tuổi ai.
 */
fun haiNote(d: PickDay, persons: List<Person>): String? {
    val hai = haiOf(d, persons)
    if (hai.isEmpty()) return null
    if (d.personGrades.size == 2) return HAI_WHY
    val dc = CanChiCalculator.day(d.jd).chi.label
    return "Ngày $dc hại tuổi " + hai.joinToString(", ") { (role, t) -> "${t.substringAfter(" hại ")} của ${role.lowercase()}" } + ". " + HAI_WHY
}

/** F-XT-b: dòng nhỏ ở lựa chọn thứ hai của ô ngày đẹp nhất khi chính ngày đó hại tuổi một người. */
fun haiAltLine(d: PickDay, persons: List<Person>): String? {
    val hai = haiOf(d, persons)
    if (hai.isEmpty()) return null
    val dc = CanChiCalculator.day(d.jd).chi.label
    return "Ngày $dc hại tuổi " + hai.joinToString(", ") { (role, t) -> "${t.substringAfter(" hại ")} của ${role.lowercase()}" } + ": app trừ nhẹ, tùy nhà."
}

/** Nhãn ngày dùng được: có điều kiện (cưới: chọn giờ hợp tuổi, đi sớm…) thì "Dùng được nếu…". */
fun usableLabel(d: PickDay): String = if (d.conditions.isNotEmpty()) "Dùng được nếu…" else "Dùng được"

/** Đếm ở đầu nhóm, nói bằng chữ đủ ý: "12 ngày tốt, 10 ngày dùng được" (không viết tắt "12 tốt · 10 dùng được"). */
fun countLabel(good: Int, usable: Int, weekendOnly: Boolean): String {
    val unit = if (weekendOnly) "ngày cuối tuần" else "ngày"
    return when {
        good == 0 && usable == 0 -> "chưa có ngày tốt"
        usable > 0 -> "${if (good > 0) "$good $unit tốt, " else ""}$usable $unit dùng được"
        else -> "$good $unit"
    }
}

/** "7–9h · 9–11h · 15–17h": dòng giờ gọn trong danh sách (tên giờ can chi có trong bảng chi tiết ngày). */
fun shortHours(hours: List<Chi>): String = hours.joinToString(" · ") { chiHourRange(it).replace("h–", "⁠–⁠") }

/** Dòng giờ của một ngày trong danh sách (CN-d): ngắn, trọn câu. */
fun listLine(d: PickDay, prof: Picks.Profile): String =
    if (d.hours.isEmpty()) noHoursFor(d, prof, short = true).replaceFirstChar { it.uppercase() }
    else if (d.hoursOutside && d.phaSkipped == null) "Chỉ có giờ tốt " + outsideShort(d) + (hoursAsideShort(d, prof)?.let { ", $it" } ?: "")
    else "${if (prof.hoursLabel == "Đón dâu") "Đón dâu" else "Giờ tốt"} " + (if (d.hoursOutside) outsideShort(d) else shortHours(d.hours)) +
        (hoursAsideShort(d, prof)?.let { ", $it" } ?: "")

/** CN-h: một giờ ngoài khung thì ghi kèm tên giờ ("3–5h (Dần)"), vì giờ đó khác lệ thường; hai giờ thì giữ dòng ngắn như cũ. */
fun outsideShort(d: PickDay): String =
    if (d.hours.size == 1) d.hours.first().let { chiHourRange(it).replace("h–", "⁠–⁠") + " (${it.label})" } else shortHours(d.hours)

/** Kết luận một ngày khi xem 7 ngày: Tốt / Dùng được / Cân nhắc / Nên tránh, kèm lý do ngắn. */
fun verdictOf(d: PickDay): Pair<String, String?> = when {
    d.avoid -> "Nên tránh" to d.avoidReason
    d.good -> d.grade.label to null
    d.usable -> "Dùng được" to null
    d.demoted -> "Cân nhắc" to d.capNote
    d.warns.isNotEmpty() -> "Cân nhắc" to "Lưu ý: ${d.warns.first()}"
    else -> "Cân nhắc" to "Ngày ít sao tốt"
}

/**
 * Số ở ô mốc (CN-b2). Việc trọng đại có xét năm: ngày Tốt trong năm phạm không tính là "ngày tốt" nhưng vẫn nói số để không trái
 * với danh sách và ô gợi ý: làm nhà "0 tự đứng · 25 cần mượn tuổi"; cưới "12 ngày, năm Kim Lâu" (khi ngoài năm Kim Lâu không có).
 */
fun spanCountLabel(p: PickPlan, ds: List<PickDay>, allBad: Boolean = false): String {
    val tier = p.profile.tier
    val (g, u, b) = spanCount(p, ds)
    // CN-c: ô hẹp (bốn ô một hàng) nên tối đa hai dòng ngắn; câu đủ ý nằm dưới hàng mốc ([spanSummary], [spanTiles]).
    val badWord = when {
        p.purpose == Purpose.CUOI_HOI -> "Kim Lâu"
        p.leader -> "vướng năm"
        else -> "mượn tuổi"
    }
    // CN-h: ô có cả hai số thì mỗi dòng thật ngắn ("22 ngày" / "+15 Kim Lâu"), để cỡ chữ lớn vẫn không quá 3 dòng; câu dưới hàng mốc
    // ([spanSummary]) nói đủ "thêm 15 ngày tốt trong năm Kim Lâu của cô dâu". F-XT-b: không viết tắt "KL" (người lớn tuổi khó đoán).
    val badShort = when {
        p.purpose == Purpose.CUOI_HOI -> "Kim Lâu"
        p.leader -> "vướng"
        else -> "mượn"
    }
    return when {
        tier == Picks.Tier.MINOR -> if (g + u == 0) "không có" else "${g + u} ngày"
        b > 0 && g == 0 && allBad -> "$b ngày"
        b > 0 && g == 0 -> "$b ngày\n$badWord"
        b > 0 && p.purpose in Picks.HOUSE && !p.leader -> "$g tự đứng\n+$b $badShort"
        b > 0 -> "$g ngày\n+$b $badShort"
        g == 0 -> "không có"
        else -> "$g ngày tốt"
    }
}

/** Ngày Tốt ngoài năm phạm ([Triple.first]), ngày dùng được, ngày Tốt trong năm phạm (Kim Lâu cô dâu; gia chủ cần mượn tuổi). */
fun spanCount(p: PickPlan, ds: List<PickDay>): Triple<Int, Int, Int> {
    val skipBad = p.profile.tier == Picks.Tier.MAJOR && p.hasYearChecks
    return Triple(ds.count { it.good && !(skipBad && it.yearBad) }, ds.count { it.usable }, if (skipBad) ds.count { it.good && it.yearBad } else 0)
}

/**
 * Nhãn các ô mốc (CN-c). Mọi ô đều chưa có ngày ngoài năm phạm (gia chủ phạm cả hai năm, cô dâu Kim Lâu) thì ô chỉ ghi "27 ngày",
 * câu chung nói một lần dưới hàng mốc, không lặp "0 tự đứng" bốn lần.
 */
fun spanTiles(p: PickPlan, dss: List<List<PickDay>>): Pair<List<String>, String?> {
    val cs = dss.map { spanCount(p, it) }
    val allBad = p.profile.tier == Picks.Tier.MAJOR && cs.all { it.first == 0 } && cs.any { it.third > 0 }
    val note = if (!allBad) null else when {
        p.purpose == Purpose.CUOI_HOI -> "Các mốc trên đều thuộc năm Kim Lâu của cô dâu: số ngày là ngày tốt trong năm đó."
        p.leader -> "Các mốc trên người đứng lễ đều vướng năm: số ngày là ngày tốt nếu vẫn nhờ người này; nên chọn tuổi khác."
        else -> "Các mốc trên gia chủ đều phạm năm: số ngày là ngày tốt nếu mượn tuổi người khác đứng lễ."
    }
    return dss.map { spanCountLabel(p, it, allBad) } to note
}

/**
 * F-XT-a: ô mốc ghi "+12 Kim Lâu" (ô hẹp); câu chú thích một lần dưới hàng mốc nói số đó là gì.
 * Không nói khi câu dưới hàng mốc đã nói "trong năm Kim Lâu".
 */
fun spanLegend(p: PickPlan, counts: List<String>, summary: String?): String? =
    if (p.purpose == Purpose.CUOI_HOI && counts.any { it.contains("\n+") && it.endsWith(" Kim Lâu") } && summary?.contains("trong năm Kim Lâu") != true)
        "Số sau dấu + là ngày tốt rơi vào năm Kim Lâu của cô dâu."
    else null

/** Câu đủ ý cho ô mốc đang xem khi có cả ngày ngoài và trong năm phạm: "12 tháng tới: 3 ngày tốt, thêm 12 ngày trong năm Kim Lâu…". */
fun spanSummary(p: PickPlan, label: String, ds: List<PickDay>): String? {
    val (g, _, b) = spanCount(p, ds)
    if (g == 0 || b == 0) return null
    return "$label: " + when {
        p.purpose == Purpose.CUOI_HOI -> "$g ngày tốt, thêm $b ngày tốt trong năm Kim Lâu của cô dâu."
        p.leader -> "$g ngày tốt, thêm $b ngày trong năm người đứng lễ vướng."
        else -> "$g ngày gia chủ tự đứng lễ, thêm $b ngày nếu mượn tuổi."
    }
}

/**
 * CN-h: bản miễn phí làm nhà chấm theo tuổi gia chủ; bản đầy đủ tự chấm theo tuổi mượn ở năm gia chủ phạm, nên số ở ô mốc đổi khi mở.
 * Nói trước một câu dưới hàng mốc để người xem không thấy số "nhảy" mà không hiểu vì sao. Chỉ khi có năm gia chủ phạm.
 */
fun freeHouseNote(p: PickPlan, full: Boolean): String? =
    if (full || p.purpose !in Picks.HOUSE_YEAR_PURPOSES || p.leader || p.years.none { it.isBad && it.age != null }) null
    else "Số ngày ở trên chấm theo tuổi gia chủ, chưa chọn người đứng lễ. Năm gia chủ phạm, khi mượn tuổi app chấm lại theo tuổi người đứng lễ nên số có thể khác."

/** Dòng ít ngày tốt (việc trọng đại): [goodN] ngày Tốt ngoài năm phạm, [badN] ngày Tốt trong năm phạm. */
fun fewText(p: PickPlan, label: String, goodN: Int, badN: Int): String = when {
    // Làm nhà: không nói "chưa có ngày tốt" khi danh sách có ngày tốt cần mượn tuổi.
    badN > 0 && p.purpose in Picks.HOUSE && !p.leader ->
        "$label ${if (goodN == 0) "chưa có ngày gia chủ tự đứng lễ; có $badN ngày nếu mượn tuổi." else "chỉ có $goodN ngày gia chủ tự đứng lễ; thêm $badN ngày nếu mượn tuổi."}"
    badN > 0 && goodN == 0 && p.leader ->
        "$label chưa có ngày người đứng lễ không vướng năm; có $badN ngày trong năm người đó vướng, nên chọn tuổi khác hoặc xem mốc xa hơn."
    badN > 0 && goodN == 0 && p.purpose == Purpose.CUOI_HOI ->
        "$label chưa có ngày ngoài năm Kim Lâu của cô dâu; có $badN ngày tốt trong năm Kim Lâu."
    // CN-e: cưới có cả ngày ngoài và trong năm Kim Lâu thì nói đủ hai số (khớp ô mốc "+N Kim Lâu" và nút "Xem N ngày tốt" của nhóm
    // năm Kim Lâu), nói rõ theo cách tính tuổi nhà đã chọn (Tết hay Đông Chí).
    badN > 0 && p.purpose == Purpose.CUOI_HOI ->
        "$label chỉ có $goodN ngày tốt cho cưới hỏi; thêm $badN ngày tốt trong năm Kim Lâu của cô dâu, theo cách tính tuổi từ ${if (p.dongChiAge) "Đông Chí" else "Tết"}."
    else -> "$label ${if (goodN == 0) "chưa có ngày tốt" else "chỉ có $goodN ngày tốt"} cho ${PurposeCatalog.label(p.purpose).lowercase()}."
}

object LunarDateText {
    fun dm(jd: Int) = com.rvn.licham.core.calendar.LunarCalendar.jdToDate(jd).let { "${it.day}/${it.month}" }
    fun year(jd: Int) = com.rvn.licham.core.calendar.LunarCalendar.jdToDate(jd).year
}
