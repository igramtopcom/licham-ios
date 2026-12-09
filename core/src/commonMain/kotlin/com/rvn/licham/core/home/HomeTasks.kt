package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.SolarDate
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.DayInfo
import com.rvn.licham.core.day.HoangDao
import com.rvn.licham.core.events.Holiday
import com.rvn.licham.core.events.Holidays
import com.rvn.licham.core.score.DayScore
import com.rvn.licham.core.score.DayScorer
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.PurposeRules
import kotlin.math.roundToInt

/** Điểm từng việc (trừ việc chung) đã áp PurposeRules, và theo tuổi khi có [birth]. */
fun scoredPurposes(info: DayInfo, birth: SolarDate? = null): List<Pair<Purpose, DayScore>> =
    Purpose.entries.filter { it != Purpose.TOT_XAU_CHUNG }.map { p ->
        val s = PurposeRules.apply(DayScorer.score(info, p, birth), info)
        p to if (birth != null) PurposeRules.applyAge(s, info, birth) else s
    }

/** Việc nên làm, nên tránh của một ngày (thẻ "Hôm nay nên làm gì"), chuyển từ androidApp HomeData.day. */
class DayTasks(
    /** Việc nên làm kèm điểm. [nenGood] = có việc ≥60 ("Nên"); không thì là các việc 40–59 ("Tạm được"). */
    val nen: List<Pair<String, Int>>,
    val nenGood: Boolean,
    val ky: List<String>,
    /** "ngày Thổ Phù" (ngày kỵ đầu tiên), hoặc null. */
    val kyReason: String?,
) {
    companion object {
        /** [scored]: điểm từng việc chung (không theo tuổi), xem [scoredPurposes]. */
        fun of(info: DayInfo, scored: List<Pair<Purpose, DayScore>> = scoredPurposes(info)): DayTasks {
            val ok = scored.filter { !it.second.isExcluded }.sortedByDescending { it.second.percentage }
            val nenGood = ok.any { it.second.percentage >= 60 }
            val nen = ok.filter { it.second.percentage >= if (nenGood) 60.0 else 40.0 }.take(3).map { it.first.shortName to it.second.percentage.roundToInt() }
            return DayTasks(nen, nenGood, ky(scored), info.taboos.firstOrNull()?.let { "ngày ${it.label}" })
        }

        /** Việc nên tránh: tránh hẳn hoặc dưới 40, nặng trước; tối đa 3 việc. */
        fun ky(scored: List<Pair<Purpose, DayScore>>): List<String> =
            scored.filter { it.second.isExcluded || it.second.percentage < 40 }
                .sortedBy { if (it.second.isExcluded) -1.0 else it.second.percentage }.map { it.first.shortName }.take(3)

        /** Việc nhà có xem ngày: kê giường, sửa bếp ([com.rvn.licham.core.score.HomeChores]). */
        private val HOUSE_CHORES = listOf(Purpose.KE_GIUONG, Purpose.DAT_BEP)

        /**
         * Dòng "Việc nhà" (F-HN-1, đề xuất 2): việc thường ngày (đi chợ, cúng thường ngày, dọn dẹp) không cần chọn ngày; kê giường, sửa bếp
         * thì nói hôm nay hợp, hoặc để ngày nào (trong 14 ngày tới, theo tuổi nếu đã khai). Mùng 1–3 Tết: lệ kiêng quét nhà, tùy nhà.
         */
        fun chores(info: DayInfo, birthYear: Int?): String {
            val l = info.lunar
            if (!l.isLeap && l.month == 1 && l.day <= 3) return "Đi lễ, chúc Tết: thuận. Quét nhà, đổ rác: nhiều nhà kiêng trong ba ngày Tết, tùy nhà."
            val base = "Đi chợ, cúng thường ngày, dọn dẹp: làm bình thường."
            val birth = birthYear?.let { SolarDate(it, 7, 1) }
            fun scores(i: DayInfo) = HOUSE_CHORES.map { p -> PurposeRules.applyAge(PurposeRules.apply(DayScorer.score(i, p, birth), i), i, birth) }
            val today = scores(info)
            return when {
                today.all { !it.isExcluded && it.percentage >= 60 } -> "$base Kê giường, sửa bếp: hôm nay hợp."
                today.any { it.isExcluded || it.percentage < 40 } -> {
                    val next = (1..14).map { info.jd + it }.firstOrNull { j -> scores(DayCalculator.of(j)).all { !it.isExcluded && it.percentage >= 60 } }
                    "$base Kê giường, sửa bếp: " + (next?.let { j ->
                        val s = LunarCalendar.jdToDate(j)
                        "để ${WEEKDAY_SHORT[weekdayIndex(j)]} ${s.day}/${s.month}."
                    } ?: "chọn ngày khác.")
                }
                else -> base
            }
        }
    }
}

/** Một ô của dải tuần trên Trang chủ. */
data class WeekCell(
    val jd: Int, val dow: String, val solarDay: Int, val lunarLabel: String, val lunarBold: Boolean,
    /** true Hoàng đạo, false Hắc đạo, null ngày thường (không chấm). */
    val hoangDao: Boolean?, val hasEvent: Boolean, val isRed: Boolean,
) {
    /** Cho Swift: 1 Hoàng đạo, -1 Hắc đạo, 0 ngày thường. */
    val tone: Int get() = when (hoangDao) { true -> 1; false -> -1; null -> 0 }
}

object WeekCells {
    /** Cột của ngày trong lưới tuần: tuần luôn từ Thứ Hai (0) đến Chủ nhật (6), theo thói quen ở Việt Nam. */
    fun weekStart(jd: Int): Int = jd - jd.mod(7)

    fun of(jd: Int): List<WeekCell> {
        val start = weekStart(jd)
        val holidays = Holidays.between(start, start + 6).groupBy { it.jd }
        return (0 until 7).map { i ->
            val j = start + i
            val info = DayCalculator.of(j)
            val l = info.lunar
            val hs = holidays[j].orEmpty()
            WeekCell(
                jd = j, dow = WEEKDAY_SHORT[weekdayIndex(j)], solarDay = info.solar.day,
                // Mùng 1 tháng nhuận ghi "1/5nh" để khác mùng 1 tháng thường cùng số (F-LT-1 lỗi 8: chữ "N" người lớn tuổi không hiểu;
                // dòng đầu lịch tháng ghi đủ chữ "nhuận").
                lunarLabel = if (l.day == 1) "${l.day}/${l.month}${if (l.isLeap) "nh" else ""}" else "${l.day}",
                lunarBold = l.day == 1 || l.day == 15 || hs.any { it.kind == Holiday.Kind.TET },
                hoangDao = HoangDao.of(info).let { d -> d.label?.let { d.isHoangDao } },
                hasEvent = hs.isNotEmpty(),
                isRed = weekdayIndex(j) == 6 || hs.any { it.isPublicHoliday || it.kind == Holiday.Kind.TET },
            )
        }
    }
}
