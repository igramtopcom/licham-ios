package com.rvn.licham.core.pick

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.SolarDate
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.HoangDao
import com.rvn.licham.core.home.Grade
import com.rvn.licham.core.home.WEEKDAY_SHORT
import com.rvn.licham.core.home.gradeOf
import com.rvn.licham.core.home.weekdayIndex
import com.rvn.licham.core.score.DayScorer
import com.rvn.licham.core.score.IssueLevel
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.PurposeRules
import kotlin.math.roundToInt

/*
 * Chấm ngày theo việc (Xem ngày tốt), chuyển từ androidApp ui/pick/GoodDaysScreen.kt để app iOS dùng chung
 * (thẻ "Ngày tốt 2 tuần tới" ở Trang chủ, màn Xem ngày tốt). Android giữ tên cũ qua typealias.
 */

private fun com.rvn.licham.core.score.DayScore.forPurpose(info: com.rvn.licham.core.day.DayInfo) = PurposeRules.apply(this, info)

/** Việc làm nhà (động thổ, nhập trạch, mua nhà đất, yểm trấn): gia chủ chỉ xét xung khi có người được mượn tuổi đứng lễ. */
val HOUSE_PURPOSES = setOf(Purpose.DONG_THO, Purpose.NHAP_TRACH, Purpose.MUA_NHA_DAT, Purpose.YEM_TRAN)

/** Vai khi xem ngày sang cát: phần tuổi chấm theo người mất; người đứng lễ (con trưởng, trưởng họ…) chỉ xét xung. */
const val NGUOI_MAT = "Người mất"
const val DUNG_LE = "Người đứng lễ"

// ---------------------------------------------------------------- mô hình

/** Người được xem tuổi: vai (Chú rể / Cô dâu / Gia chủ / ""), năm sinh âm. */
data class Person(val role: String, val year: Int)

data class PersonGrade(val role: String, val grade: Grade)

/** Một ngày đã chấm cho việc đang xem. [grade] = mức thấp nhất trong các người (cưới hỏi phải hợp cả hai). */
data class PickedDay(
    val jd: Int, val solar: String, val lunar: String, val weekday: String, val left: Int,
    val deity: String, val hoangDao: Boolean, val grade: Grade, val pct: Int,
    val persons: List<PersonGrade>, val warn: String?, val demoted: Boolean,
    val excluded: Boolean, val avoidReason: String?,
    /** Mức nếu bỏ qua ngày kỵ (để nói "những ngày nhiều sao tốt lại trùng ngày kỵ"). */
    val rawGood: Boolean,
    val wasGood: Boolean = false,
    /** Mọi lưu ý (tên ngắn), để hiện thành nhãn. */
    val warns: List<String> = emptyList(),
    /** Cưới: ngày đủ điểm Tốt nhưng chỉ dùng được nếu làm theo các điều này (research/hoa_giai_cuoi.md, nhóm C). */
    val conditions: List<String> = emptyList(),
)


object GoodDays {
    /** Chấm 90 ngày tới (từ ngày mai) — lọc theo khoảng ở giao diện. */
    fun compute(purpose: Purpose, persons: List<Person>, today: Int): List<PickedDay> = (1..90).map { i -> day(DayCalculator.of(today + i), purpose, persons, i) }

    /** Chấm một ngày; [i] = số ngày tính từ hôm nay. Quy tắc riêng theo việc (nên tránh, hạ mức) nằm ở [PurposeRules]. */
    fun day(info: com.rvn.licham.core.day.DayInfo, purpose: Purpose, persons: List<Person>, i: Int): PickedDay {
        val jd = info.jd
        val deity = HoangDao.of(info)
        val wedding = purpose == Purpose.CUOI_HOI || purpose == Purpose.DINH_HON
        // Cưới (research/hoa_giai_cuoi.md): điều kiện "dùng được nếu…" thay cho tránh hẳn / hạ mức.
        // Mỗi điều kiện: (tên ngắn cho nhãn lưu ý, vế câu đọc liền sau "nếu", không có dấu hai chấm).
        val conds = mutableListOf<Pair<String, String>>()
        if (wedding && info.taboos.any { it == com.rvn.licham.core.day.TabooDay.NGUYET_KY })
            conds += "Nguyệt Kỵ" to "đoàn đón dâu đi giờ hoàng đạo, khởi hành sớm (ngày Nguyệt Kỵ)"
        if (purpose == Purpose.CUOI_HOI && info.taboos.any { it == com.rvn.licham.core.day.TabooDay.QUY_KY })
            conds += "Quy Kỵ" to "để lễ lại mặt sang ngày khác (ngày Quy Kỵ)"
        // Tuổi có trong bảng tuổi xung của ngày (màn Chi tiết ngày hiện ở dòng "Tuổi xung"): xung tuổi người đó, nên tránh
        // như mọi ngày xung tuổi khác, không thành "dùng được nếu…". Áp cho mọi việc có xét tuổi.
        val tableClash = persons.filter { com.rvn.licham.core.score.PurposeRules.tableClash(info, it.year) }.map { it.role }.toSet()
        // Việc chung (trang Hôm nay, nút "Tìm thêm"): tuổi xung ngày chỉ hạ còn Cân nhắc, kèm lời, như tờ lịch Hôm nay và Chi tiết ngày
        // (F-HN-2 lỗi 4: cùng ngày 6/12/2026 mà Hôm nay ghi Cân nhắc, Xem ngày ghi Nên tránh). Việc cụ thể (cưới, động thổ…) vẫn nên tránh.
        val chung = purpose == Purpose.TOT_XAU_CHUNG
        fun withTable(role: String, s0: com.rvn.licham.core.score.DayScore): com.rvn.licham.core.score.DayScore {
            if (role !in tableClash) return s0
            val s = s0.copy(percentage = minOf(s0.percentage, com.rvn.licham.core.score.PurposeRules.CLASH_CAP))
            if (chung) return s
            // Đã có lỗi xung tuổi nên tránh (lục xung, thiên khắc địa xung khi sang cát) thì không thêm lần nữa.
            if (s.issues.any { it.level == IssueLevel.EXCLUDE && it.source == com.rvn.licham.core.score.ScoreIssue.Source.VAN_KHI }) return s
            // Lời lục xung mức lưu ý (lõi thêm khi hạ trần xung tuổi) thay bằng lời xung tuổi nên tránh, không hiện hai lần.
            return s.copy(issues = s.issues.filterNot { it.level == IssueLevel.WARN && it.reason.startsWith("Lục xung") } +
                com.rvn.licham.core.score.ScoreIssue(IssueLevel.EXCLUDE, com.rvn.licham.core.score.ScoreIssue.Source.VAN_KHI,
                "$TABLE_CLASH: ngày ${info.canChiDay.label}"))
        }
        val raw = if (persons.isEmpty()) listOf("" to DayScorer.score(info, purpose))
        else if (wedding) persons.map {
            val b = SolarDate(it.year, 7, 1)
            var s = com.rvn.licham.core.score.PurposeRules.apply(DayScorer.score(info, purpose, b, applyRules = false), info)
            if (com.rvn.licham.core.score.PurposeRules.ageClash(info, b)) {
                // Tuổi có trong bảng tuổi xung thì không coi là xung nhẹ.
                if (com.rvn.licham.core.score.PurposeRules.heavyClash(info, it.year) || it.role in tableClash) s = com.rvn.licham.core.score.PurposeRules.applyAge(s, info, b)
                else {
                    // Xung nhẹ: bỏ lỗi "Lục xung" và trần Cân nhắc, thành điều kiện chọn giờ hợp tuổi.
                    s = s.copy(issues = s.issues.filterNot { iss -> iss.level == IssueLevel.EXCLUDE && iss.reason.startsWith("Lục xung") })
                    conds += "xung nhẹ tuổi ${it.role.lowercase()}" to "làm lễ vào giờ hợp tuổi, người tuổi xung tạm tránh lúc cô dâu vào cửa (xung nhẹ tuổi ${it.role.lowercase()})"
                }
            }
            it.role to withTable(it.role, s)
        }
        else persons.map {
            // Sang cát: người đứng lễ chỉ xét xung tuổi (Hiệp Kỷ quyển 33: "祭主止忌冲"); phần tuổi chấm theo người mất.
            // Làm nhà có mượn tuổi: người đứng lễ (người được mượn) chấm đủ, gia chủ chỉ xét xung (lệ "nhiều nhà vẫn tránh ngày xung tuổi gia chủ").
            var s = if (xungOnly(purpose, it.role, persons)) DayScorer.score(info, purpose) else DayScorer.score(info, purpose, SolarDate(it.year, 7, 1))
            s = PurposeRules.applyAge(s, info, SolarDate(it.year, 7, 1))
            if (purpose == Purpose.SANG_CAT) com.rvn.licham.core.score.PurposeRules.sangCatHeavyClash(info, it.year, it.role == NGUOI_MAT)?.let { why ->
                s = s.copy(issues = s.issues + com.rvn.licham.core.score.ScoreIssue(IssueLevel.EXCLUDE, com.rvn.licham.core.score.ScoreIssue.Source.VAN_KHI,
                    "${why.replaceFirstChar { c -> c.uppercase() }} với tuổi ${it.role.lowercase()}"))
            }
            it.role to withTable(it.role, s)
        }
        val scores = raw.map { (r, s) -> r to s.forPurpose(info) }
        // Người đã xung tuổi theo bảng (vd. ngày Tân Hợi, tuổi Ất Hợi) thì ngày nên tránh, không xét trùng tuổi nữa.
        val self0 = PurposeRules.selfPunish(purpose, info, persons.filter { it.role !in tableClash }.map { it.role to it.year })
        // Cưới: ngày trùng tuổi (tự hình) sách không kiêng; nếu gia đình để ý thì chọn giờ tam hợp.
        if (wedding && self0 != null) {
            val who = self0.substringAfter("trùng tuổi ").substringBefore(" (")
            conds += self0.replaceFirstChar { it.uppercase() } to "chọn giờ tam hợp với tuổi $who (ngày ${info.canChiDay.chi.label} trùng tuổi)"
        }
        val self = self0.takeIf { !wedding }
        // Ngày Hắc đạo có sao Đức, Thiên Xá thì theo sao tốt (Hiệp Kỷ quyển 10), không giữ trần "Tốt".
        val hac = deity.isHacDao && !(wedding && com.rvn.licham.core.score.PurposeRules.hasVirtue(info))
        val grades = scores.map { (role, s) ->
            val g = gradeOf(s.percentage.roundToInt(), hac)
            PersonGrade(role, if (self != null && g.ordinal > Grade.BINH_THUONG.ordinal) Grade.BINH_THUONG else g)
        }
        val headline0 = grades.minBy { it.grade.ordinal }.grade
        // Ngày đủ điểm Tốt mà có điều kiện: mức "Dùng được nếu…" (hiện Bình thường kèm điều kiện), không gọi là Tốt.
        val condGood = conds.isNotEmpty() && headline0.ordinal >= Grade.TOT.ordinal
        val headline = if (condGood) Grade.BINH_THUONG else headline0
        val caps = PurposeRules.capReasons(purpose, info) + listOfNotNull(self)
        val demoted = caps.isNotEmpty()
        // Ngày lẽ ra Tốt nhưng bị hạ (Kim Thần Thất Sát khi cưới, Tam Nương khi cúng lễ…) — để nói rõ lý do.
        val wasGood = demoted && raw.all { gradeOf(it.second.percentage.roundToInt(), deity.isHacDao).ordinal >= Grade.TOT.ordinal }
        // Mọi lưu ý (không chỉ cái đầu tiên), tên ngắn: "ngày Nguyệt Tận", "trùng Thái Tuế"…
        val quiet = PurposeRules.quiet(purpose)
        val condNames = if (wedding) setOf("Nguyệt Kỵ", "Quy Kỵ") else emptySet()
        val warns0 = scores.flatMap { (role, s) ->
            s.issues.filter { iss -> iss.level == IssueLevel.WARN && quiet.none { iss.reason.startsWith(it.label) } && condNames.none { iss.reason.startsWith(it) } }.map { iss ->
                // "Thái Tuế" của bộ chấm là ngày trùng chi với tuổi: nói rõ tuổi ai, không dùng chữ Thái Tuế (dễ hiểu là hạn năm).
                if (iss.source == com.rvn.licham.core.score.ScoreIssue.Source.THAI_TUE) "ngày trùng tuổi${if (role.isEmpty()) "" else " " + role.lowercase()} (${info.canChiDay.chi.label})"
                else iss.reason.substringBefore(":").substringBefore(" – ").trim().trimEnd('.')
                    .let { if (it.startsWith("Ngày") || it.startsWith("Lục xung")) it.replaceFirstChar { ch -> ch.lowercase() } else "ngày $it" }
            }
        }.distinct()
        // Việc chung: tuổi có tên trong bảng tuổi xung mà không lục xung (lục xung đã có lời "lục xung với tuổi") nêu thành lưu ý đầu tiên.
        val tableWarns = if (!chung) emptyList() else persons.filter { p ->
            p.role in tableClash && (info.canChiDay.chi.ordinal - CanChiCalculator.year(p.year).chi.ordinal).mod(12) != 6
        }.map { p -> tableClashText(info.canChiDay, p.year, if (persons.size < 2) ageLabel(p.year) else p.role.lowercase()) }
        // Điều kiện của ngày chưa đủ Tốt thì chỉ là lưu ý.
        val warns = tableWarns + (if (condGood) warns0 else warns0 + conds.map { it.first.replaceFirstChar { c -> c.lowercase() } })
        val warn = if (demoted) "${caps.joinToString(", ").replaceFirstChar { it.uppercase() }} · nên chỉ xếp Bình thường"
        else warns.firstOrNull()?.let { "Lưu ý: $it" }
        val avoid = scores.flatMap { (role, s) ->
            s.issues.filter { it.level == IssueLevel.EXCLUDE }.map { iss ->
                // Tên ngắn: bỏ phần giải thích sau ":" hoặc " – ".
                val name = iss.reason.substringBefore(":").substringBefore(" – ").trim().trimEnd('.')
                if (name.startsWith("Lục xung với tuổi")) {
                    val pair = name.substringAfter("(", "").substringBefore(")").replace("-", "–")
                    "Xung tuổi ${if (persons.size < 2) ageLabel(persons.first().year) else role.lowercase()}" + (if (pair.isNotEmpty()) " ($pair)" else "")
                } else if (name == TABLE_CLASH) {
                    // Bảng tuổi xung của ngày có cả tuổi bị can khắc mà không lục xung (ngày Tân Hợi, tuổi Ất Hợi): nói đúng là khắc.
                    val who = if (persons.size < 2) ageLabel(persons.first().year) else role.lowercase()
                    persons.firstOrNull { it.role == role }?.let { tableClashText(info.canChiDay, it.year, who) } ?: "Xung tuổi $who (${iss.reason.substringAfter(": ")})"
                } else name
            }
        }.distinct()
        val l = info.lunar
        return PickedDay(
            jd = jd, solar = "${info.solar.day}/${info.solar.month}", lunar = "${l.day}/${l.month}${if (l.isLeap) "N" else ""}",
            weekday = WEEKDAY_SHORT[weekdayIndex(jd)], left = i, deity = deity.name, hoangDao = deity.isHoangDao,
            grade = headline, pct = scores.minOf { it.second.percentage }.roundToInt(), persons = if (persons.isEmpty()) emptyList() else grades,
            warn = warn, demoted = demoted, excluded = avoid.isNotEmpty(), avoidReason = avoid.joinToString(", ").ifEmpty { null },
            conditions = if (condGood && avoid.isEmpty()) conds.map { it.second }.distinct() else emptyList(),
            rawGood = headline.ordinal >= Grade.TOT.ordinal, wasGood = wasGood, warns = warns,
        )
    }
}

fun ageLabel(y: Int) = CanChiCalculator.year(y).label

/**
 * Người chỉ xét xung tuổi (không cộng điểm hợp tuổi): người đứng lễ khi sang cát (Hiệp Kỷ quyển 33), gia chủ khi làm nhà có
 * người được mượn tuổi đứng lễ (vai [DUNG_LE] trong cùng danh sách).
 */
fun xungOnly(purpose: Purpose, role: String, persons: List<Person>): Boolean =
    (purpose == Purpose.SANG_CAT && role == DUNG_LE) || (purpose in HOUSE_PURPOSES && role == "Gia chủ" && persons.any { it.role == DUNG_LE })

/**
 * Lời cho một tuổi có trong bảng tuổi xung của ngày. Lục xung: "Xung tuổi chú rể (Tỵ–Hợi)". Không lục xung (bảng có cả tuổi bị can
 * khắc, cùng chi hoặc khác chi): nói đúng là khắc, "Khắc tuổi chú rể (can Tân khắc can Ất, lại cùng tuổi Hợi với ngày, có nơi kiêng)",
 * không gọi là xung. CN-c: bỏ lối viết "Hợi gặp Hợi" (người lớn tuổi khó hiểu).
 */
fun tableClashText(day: com.rvn.licham.core.calendar.CanChi, birthYear: Int, who: String): String {
    val a = CanChiCalculator.year(birthYear)
    fun khac(x: com.rvn.licham.core.calendar.Can, y: com.rvn.licham.core.calendar.Can) = (x.ordinal / 2 + 2).mod(5) == y.ordinal / 2
    // Cùng chi với ngày: nói thẳng là cùng tuổi; khác chi (không xung): chỉ nói can khắc.
    val chiPart = if (day.chi == a.chi) ", lại cùng tuổi ${a.chi.label} với ngày, có nơi kiêng" else ""
    return when {
        (day.chi.ordinal - a.chi.ordinal).mod(12) == 6 -> "Xung tuổi $who (${day.chi.label}–${a.chi.label})"
        khac(day.can, a.can) -> "Khắc tuổi $who (can ${day.can.label} khắc can ${a.can.label}$chiPart)"
        // F-HN-2 lỗi 5: "Tuổi Canh Ngọ khắc ngày" đọc như tuổi lấn ngày mà ngày lại nên tránh; nói đúng nguồn: bảng tuổi xung của lịch.
        khac(a.can, day.can) -> (if (who == a.label) who else "Tuổi $who") + " có tên trong bảng tuổi xung ngày ${day.label} (lịch phổ thông)"
        else -> "Kỵ tuổi $who (theo bảng tuổi xung ngày ${day.label})"
    }
}

/** Lý do nên tránh là xung, khắc tuổi (lục xung hoặc bảng tuổi xung của ngày). */
fun isAgeClash(reason: String): Boolean =
    reason.startsWith("Xung tuổi") || reason.startsWith("Khắc tuổi") || reason.startsWith("Kỵ tuổi") || (reason.startsWith("Tuổi ") && reason.contains(" khắc ngày")) ||
        reason.contains(" có tên trong bảng tuổi xung ngày ")

/** Tên lỗi "tuổi có trong bảng tuổi xung của ngày" (để đổi thành "Xung tuổi chú rể (ngày Tân Hợi)" ở dòng nên tránh). */
const val TABLE_CLASH = "Xung tuổi theo bảng"
