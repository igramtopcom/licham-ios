package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.SolarDate
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.DayInfo
import com.rvn.licham.core.score.AgeCompatibility
import com.rvn.licham.core.score.DayScorer
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.PurposeRules
import kotlin.math.roundToInt

/** Một cột của biểu đồ điểm ngày: [top] là "Nay"/thứ, [date] là ngày dương (kèm tháng khi sang tháng mới). */
data class ChartDay(
    val jd: Int, val top: String, val date: String, val score: Int, val isToday: Boolean, val isBest: Boolean, val isSunday: Boolean,
    /** Mức hiển thị (đã áp quy tắc Hắc đạo). [score] chỉ để vẽ chiều cao cột. */
    val grade: Grade,
    /** Cho ô "3 ngày tốt nhất": "T3 17/11" và "9/10 âm". */
    val weekdayDate: String, val lunar: String,
    /**
     * Ngày kỵ hoặc lưu ý của ngày ("ngày Thụ Tử", "ngày Nguyệt Tận"), đúng như màn Xem ngày việc chung ghi. Mức [grade] đã theo
     * kết luận của Xem ngày (F-HN-2 đề xuất 3): ngày Bình thường vướng lưu ý là Cân nhắc; ngày Tốt vướng lưu ý giữ Tốt và được
     * đánh dấu chấm than trên cột ([marked]).
     */
    val note: String? = null,
    /** Ô gợi ý: lời dè chừng nhẹ của ngày ("Lục hại nhẹ, có nơi kiêng"), null khi ngày không vướng gì. */
    val tileNote: String? = null,
) {
    /** Ngày từ Bình thường trở lên mà vướng ngày kỵ, lưu ý: dấu chấm than nhỏ trên cột (vòng rỗng dành cho Hắc đạo ở dải tuần). */
    val marked: Boolean get() = note != null && grade.ordinal >= Grade.BINH_THUONG.ordinal
}

/**
 * Biểu đồ Ngày tốt 2 tuần tới. [top3]: tối đa 3 ngày gợi ý, xếp theo ngày. Chỉ lấy ngày Tốt trở lên không vướng gì (không ngày kỵ,
 * lưu ý; theo tuổi thì can ngày không khắc can tuổi, không xung, hình, hại, phá tuổi). Theo tuổi mà chưa đủ 3 ngày thì thêm ngày
 * chỉ vướng lục hại (nhẹ, có nơi kiêng), có ghi rõ; khi ấy [strict] = false và nhãn đổi thành "ngày tốt cho bạn" (F-HN-2 đề xuất 1).
 */
data class ChartView(val days: List<ChartDay>, val top3: List<ChartDay>, val personal: Boolean, val strict: Boolean = true)

/** Thẻ "Ngày tốt 2 tuần tới" ở Trang chủ (chuyển từ HomeModels.chart của Android để iOS dùng chung). */
object HomeChart {
    /** Can ngày khắc can năm sinh (Thiên can "Bất lợi" ở Chi tiết ngày): Bính khắc Canh, Giáp khắc Mậu… */
    fun canKhacTuoi(info: DayInfo, birthYear: Int): Boolean =
        (info.canChiDay.can.ordinal / 2 + 2).mod(5) == CanChiCalculator.year(birthYear).can.ordinal / 2

    /** Tiện cho iOS: năm sinh 0 = chưa nhập. */
    fun ofYear(todayJd: Int, birthYear: Int): ChartView = of(todayJd, birthYear.takeIf { it != 0 })

    fun of(todayJd: Int, birthYear: Int?): ChartView {
        val birth = birthYear?.let { SolarDate(it, 7, 1) }
        val persons = birthYear?.let { listOf(com.rvn.licham.core.pick.Person("", it)) }.orEmpty()
        class Raw(val info: DayInfo, val pct: Double, val grade: Grade, val note: String?, val clean: Boolean, val light: Boolean)
        val raw = (0 until 14).map { i ->
            val info = DayCalculator.of(todayJd + i)
            // Cột cao theo điểm của bộ chấm chung; mức và lưu ý theo đúng kết luận của màn Xem ngày việc chung (nút "Tìm thêm"),
            // để cùng một ngày không mang hai mức (F-HN-2 lỗi 3, 4).
            val s = DayScorer.score(info, Purpose.TOT_XAU_CHUNG, birth).let { PurposeRules.applyAge(PurposeRules.apply(it, info), info, birth) }
            val p = com.rvn.licham.core.pick.GoodDays.day(info, Purpose.TOT_XAU_CHUNG, persons, i)
            val usable = p.grade == Grade.BINH_THUONG && p.warns.isEmpty() && !p.demoted
            val grade = when {
                p.excluded -> Grade.XAU
                p.grade.ordinal >= Grade.TOT.ordinal -> p.grade
                usable -> Grade.BINH_THUONG
                else -> if (p.grade.ordinal < Grade.KHONG_TOT.ordinal) p.grade else Grade.KHONG_TOT
            }
            val cap = PurposeRules.capReasons(Purpose.TOT_XAU_CHUNG, info).firstOrNull()
                ?.let { n -> if (n.startsWith("sao ") || n.startsWith("Ngày") || n.startsWith("trực ")) n.replaceFirstChar { it.lowercase() } else "ngày $n" }
            val note = p.warns.firstOrNull() ?: cap.takeIf { p.demoted }
            val c = birthYear?.let { AgeCompatibility.of(info, it) }
            // Ngày gợi ý (đề xuất 1): Tốt trở lên, không ngày kỵ, lưu ý; theo tuổi thì không xung (cả bảng tuổi xung), hình, hại,
            // phá, và can ngày không khắc can tuổi. Ngày chỉ vướng lục hại là lựa chọn dự phòng, có ghi rõ.
            val okDay = !p.excluded && grade.ordinal >= Grade.TOT.ordinal && note == null &&
                (birthYear == null || (!PurposeRules.clashesAge(info, birthYear) && !canKhacTuoi(info, birthYear)))
            val clean = okDay && (c == null || !c.chiIsBad)
            val light = okDay && c?.chiRelation == "Tương hại"
            Raw(info, s.percentage, grade, note, clean, light)
        }
        val rank = compareByDescending<Raw> { it.grade.ordinal }.thenByDescending { it.pct }.thenBy { it.info.jd }
        val strict = raw.filter { it.clean }.sortedWith(rank).take(3)
        val picks = strict + raw.filter { it.light }.sortedWith(rank).take(3 - strict.size)
        val best = picks.firstOrNull()?.info?.jd
        val days = raw.mapIndexed { i, r ->
            val info = r.info
            val wd = weekdayIndex(info.jd)
            ChartDay(
                jd = info.jd, top = if (i == 0) "Nay" else WEEKDAY_SHORT[wd],
                date = if (i == 0 || info.solar.day == 1) "${info.solar.day}/${info.solar.month}" else "${info.solar.day}",
                score = r.pct.roundToInt(), isToday = i == 0, isBest = info.jd == best, isSunday = wd == 6, grade = r.grade,
                weekdayDate = "${WEEKDAY_SHORT[wd]} ${info.solar.day}/${info.solar.month}", lunar = "${info.lunar.day}/${info.lunar.month}${if (info.lunar.isLeap) " nhuận" else ""} âm",
                note = r.note, tileNote = if (r.light && !r.clean) "Lục hại nhẹ, có nơi kiêng" else null,
            )
        }
        val top3 = picks.sortedBy { it.info.jd }.map { p -> days.first { it.jd == p.info.jd } }
        return ChartView(days, top3, birthYear != null, strict = picks.all { it.clean })
    }
}
