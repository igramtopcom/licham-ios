package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarDate
import com.rvn.licham.core.day.DayInfo
import com.rvn.licham.core.day.HoangDao
import com.rvn.licham.core.data.StarNames
import com.rvn.licham.core.score.DayScore
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.PurposeRules

/*
 * Chữ và quy tắc hiển thị dùng chung cho Trang chủ của Android và iOS (chuyển từ androidApp ui/home/HomeModels.kt, 9/12/2026).
 * Android giữ tên cũ qua hàm/typealias trong HomeModels.kt.
 */

val WEEKDAY_NAMES = listOf("Thứ Hai", "Thứ Ba", "Thứ Tư", "Thứ Năm", "Thứ Sáu", "Thứ Bảy", "Chủ nhật")
val WEEKDAY_SHORT = listOf("T2", "T3", "T4", "T5", "T6", "T7", "CN")
// Tháng 11 viết "Mười Một" (không "tháng Một" — dễ đọc nhầm thành tháng 1 dương lịch).
private val LUNAR_MONTH_NAMES = listOf("Giêng", "Hai", "Ba", "Tư", "Năm", "Sáu", "Bảy", "Tám", "Chín", "Mười", "Mười Một", "Chạp")

fun lunarMonthName(m: Int): String = LUNAR_MONTH_NAMES[(m - 1).coerceIn(0, 11)]

/** Thứ trong tuần theo JD: 0 = Thứ Hai … 6 = Chủ nhật. */
fun weekdayIndex(jd: Int): Int = jd.mod(7)

/** Khung giờ của chi, dạng "13h–15h" (gạch không cách theo token). */
fun chiHourRange(chi: Chi): String {
    val start = (chi.ordinal * 2 + 23) % 24
    val end = (start + 2) % 24
    return "${start}h–${end}h"
}

/** Canh giờ của một giờ đồng hồ (0–23) nơi người dùng đang ở: giờ Tý là 23 đến 1 giờ. */
fun chiOfHour(hour: Int): Chi = Chi.entries[((hour + 1) / 2) % 12]

/**
 * 5 mức chữ (không hiện số). Hai mức thấp nói theo hướng việc nên làm, không dọa (quyết định chủ sản phẩm 16/11/2026):
 * "Cân nhắc" (trước là "Không tốt"), "Nên tránh" (trước là "Xấu"). [label] là nhãn ngắn cho biểu đồ, danh sách.
 * Ngưỡng nội bộ 30 / 40 / 60 / 70 chọn theo phân bố 1.095 ngày 2025–2027. Ngày Hắc đạo tối đa "Tốt".
 */
enum class Grade(val label: String) {
    XAU("Nên tránh"), KHONG_TOT("Cân nhắc"), BINH_THUONG("Bình thường"), TOT("Tốt"), RAT_TOT("Rất tốt");

    /** 1..5 đoạn tô trên vòng đánh giá. */
    val segments: Int get() = ordinal + 1

    /**
     * Cụm đứng sau "Với tuổi …:" hoặc "cũng …": "Cân nhắc", "Nên tránh việc lớn", "Tốt"… Tên mức chỉ có một bảng (F-HN-2 lỗi 6:
     * trước đây dòng theo tuổi ghi "Cần cân nhắc" cạnh nhãn "Cân nhắc").
     */
    val phrase: String get() = when (this) {
        XAU -> "Nên tránh việc lớn"
        else -> label
    }

    /** Tiêu đề dạng câu: "Ngày bình thường", "Ngày cần cân nhắc", "Ngày nên tránh việc lớn"… */
    val dayTitle: String get() = if (this == KHONG_TOT) "Ngày cần cân nhắc" else "Ngày " + phrase.replaceFirstChar { it.lowercase() }

    /** Lời khuyên ngắn đi kèm mức đánh giá. */
    val advice: String get() = when (this) {
        // Lời chung khi không biết danh sách việc của ngày; Home dùng HomeData.adviceFor (chỉ nói "Thuận cho việc lớn" khi không việc nào kỵ).
        RAT_TOT, TOT -> "Thuận cho phần lớn việc."
        BINH_THUONG -> "Việc thường ngày cứ làm, việc lớn nên xem thêm."
        KHONG_TOT -> "Việc lớn nên chọn ngày khác; việc thường ngày vẫn làm được."
        XAU -> "Việc thường ngày vẫn làm được."
    }
}

/** [hacDao]: ngày Hắc đạo (8 thần có nhãn) tối đa "Tốt"; ngày thường và Hoàng đạo không giới hạn. */
fun gradeOf(score: Int, hacDao: Boolean = false): Grade {
    val g = when {
        score >= 70 -> Grade.RAT_TOT
        score >= 60 -> Grade.TOT
        score >= 40 -> Grade.BINH_THUONG
        score >= 30 -> Grade.KHONG_TOT
        else -> Grade.XAU
    }
    return if (hacDao && g == Grade.RAT_TOT) Grade.TOT else g
}

fun scoreLabel(score: Int, hacDao: Boolean): String = gradeOf(score, hacDao).label

/** Quan hệ địa chi → cách nói thường: "Tuổi Ngọ xung với ngày Tý". */
fun relVerb(rel: String): String = when (rel) {
    "Tam hợp" -> "tam hợp với"
    "Lục hợp" -> "hợp với"
    "Lục xung" -> "xung với"
    "Tương hại" -> "hại với"
    "Tương hình" -> "hình với"
    "Tương phá" -> "phá với"
    "Tự hình" -> "tự hình với"
    "Trùng (Đồng Chi)" -> "trùng với"
    else -> "bình hòa với"
}

/** Từ 23 tháng Chạp đến mùng 7 tháng Giêng. */
fun isTetPeriod(day: DayInfo): Boolean = isTetPeriod(day.lunar)

fun isTetPeriod(l: LunarDate): Boolean = !l.isLeap && ((l.month == 12 && l.day >= 23) || (l.month == 1 && l.day <= 7))

/** Lời chào đầu Trang chủ theo giờ máy [hour]; dịp Tết (mùng 1 đến mùng 7) là "Xuân Bính Ngọ". */
fun greeting(day: DayInfo, hour: Int): String {
    if (isTetPeriod(day) && day.lunar.month == 1) return "Xuân ${day.canChiYear.label}"
    return when (hour) {
        in 4..10 -> "Chào buổi sáng"
        in 11..13 -> "Chào buổi trưa"
        in 14..17 -> "Chào buổi chiều"
        else -> "Chào buổi tối"
    }
}

/** Lý do ngắn dưới mức đánh giá của ngày (đánh giá chung, chưa theo tuổi). */
object DayReason {
    private val STRONG_STARS = listOf(
        "Thiên Đức", "Nguyệt Đức", "Thiên Đức Hợp", "Nguyệt Đức Hợp", "Thiên Ân", "Nguyệt Ân", "Sinh Khí",
        "Lục Hợp", "Tam Hợp", "Thiên Quý", "Mãn Đức Tinh", "Lộc Khố", "Thiên Tài",
    )

    fun leadStar(day: DayInfo): String? {
        val names = day.catTinh.map { it.name }.filterNot { it.endsWith("Hoàng Đạo") }
        return STRONG_STARS.firstOrNull { it in names } ?: names.firstOrNull()
    }

    /**
     * Tên ngày kỵ trong câu cho người dùng. Tên nghe đáng sợ (Sát Chủ, Kim Thần Thất Sát) nói bằng lời thường, nêu việc phải kiêng
     * (F-LT-1 lỗi 6: "ngày Sát Chủ Dương" trên tờ Rằm làm người lớn tuổi lo); tên sao vẫn có ở Chi tiết ngày.
     */
    fun softTaboo(label: String): String = when (label) {
        "Sát Chủ Dương" -> "ngày kỵ làm nhà, cưới hỏi"
        "Sát Chủ Âm" -> "ngày kỵ an táng, xây mộ"
        else -> if (label.startsWith("Kim Thần Thất Sát")) "ngày kỵ động thổ, xây sửa" else "ngày $label"
    }

    fun general(day: DayInfo, deity: HoangDao.Deity, score: Int, tetMode: Boolean): String {
        val star = leadStar(day)
        val goodCount = day.catTinh.count { !it.name.endsWith("Hoàng Đạo") }
        // Ngày trăm sự kỵ (O9) nêu trước: đó là lý do ngày bị hạ còn tối đa Bình thường.
        val bachSu = day.taboos.firstOrNull { it in PurposeRules.BACH_SU }?.label
        val taboo = (bachSu ?: day.taboos.firstOrNull()?.label)?.let { softTaboo(it) }
        return when {
            tetMode && score < 60 && day.lunar.month == 1 -> "Đầu năm" + (bachSu?.let { ", ngày $it" } ?: "") + ", ưu tiên giờ và hướng tốt bên dưới"
            tetMode && score < 60 -> "Cuối năm" + (bachSu?.let { ", ngày $it" } ?: "") + ", việc lớn nên xem kỹ ngày giờ"
            deity.isHacDao && score >= 60 && star != null -> "Hắc đạo nhưng có $goodCount sao tốt, như $star"
            deity.isHacDao -> "Hắc đạo ${deity.name}" + (taboo?.let { ", $it" } ?: "")
            !deity.isHoangDao && score >= 60 -> star?.let { "Có $goodCount sao tốt, như $it" } ?: "Thần ${deity.name} trực, ít sao xấu"
            !deity.isHoangDao -> "Thần ${deity.name} trực, " + (taboo?.let { "gặp $it" } ?: "sao xấu nhiều hơn sao tốt")
            score >= 60 -> "Hoàng đạo ${deity.name}" + (star?.let { ", có $it" } ?: "")
            else -> "Hoàng đạo ${deity.name}, nhưng " + (taboo?.let { "gặp $it" } ?: "nhiều sao xấu")
        }
    }

    /**
     * Lời khuyên theo mức, không nhẹ hơn danh sách việc (F-CT-1): mức Tốt, Rất tốt chỉ nói "Thuận cho việc lớn" khi không việc nào bị
     * kỵ; có thì "Thuận nhiều việc, trừ động thổ (ngày Thổ Phù)". Mức khác giữ lời của [Grade.advice]. [scored]: điểm từng việc
     * (trừ việc chung) đã áp PurposeRules.
     */
    fun advice(grade: Grade, info: DayInfo, scored: List<Pair<Purpose, DayScore>>): String {
        if (grade.ordinal < Grade.TOT.ordinal) return grade.advice
        val bad = scored.filter { it.second.isExcluded || it.second.percentage < 40 }
            .sortedBy { if (it.second.isExcluded) -1.0 else it.second.percentage }.map { it.first }
        if (bad.isEmpty()) return "Thuận cho việc lớn."
        val names = bad.map { it.shortName.lowercase() }
        val list = when (names.size) { 1 -> names[0]; 2 -> "${names[0]} và ${names[1]}"; else -> "${names[0]}, ${names[1]} và vài việc khác" }
        val why = avoidWhy(bad.first(), info)?.let { " ($it)" } ?: ""
        return "Thuận nhiều việc, trừ $list$why."
    }

    /** Tên ngày kỵ hoặc sao xấu làm việc [p] phải tránh hẳn ("ngày Thổ Phù", "sao Nguyệt Phá"), hoặc null. */
    fun avoidWhy(p: Purpose, info: DayInfo): String? {
        val r = PurposeRules.ruleFor(p, info)
        info.taboos.firstOrNull { it in r.avoidTaboos }?.let { return softTaboo(it.label) }
        return info.hungSat.firstOrNull { it.name in r.avoidStars }?.let { "sao ${StarNames.display(it.name)}" }
    }
}
