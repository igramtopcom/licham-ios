package com.rvn.licham.core.score

import com.rvn.licham.core.calendar.CanChi
import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.data.Tables
import com.rvn.licham.core.day.DayInfo

/**
 * Quan hệ giữa ngày và tuổi — để GIẢI THÍCH điểm theo tuổi bằng lời (không tham gia tính điểm).
 * Dùng cùng bảng quan hệ địa chi và ngũ hành nạp âm với [DayScorer].
 */
object AgeCompatibility {
    enum class Element { SINH_TUOI, TUOI_SINH, KHAC_TUOI, TUOI_KHAC, CUNG_HANH, BINH }

    data class Result(
        val birth: CanChi,
        /** "Tam hợp", "Lục hợp", "Lục xung", "Tương hại", "Tương hình", "Tương phá", "Tự hình", "Trùng (Đồng Chi)", "Trung bình …" */
        val chiRelation: String,
        val dayElement: String,
        val birthElement: String,
        val element: Element,
    ) {
        val chiIsGood: Boolean get() = chiRelation == "Tam hợp" || chiRelation == "Lục hợp"
        val chiIsBad: Boolean get() = chiRelation in setOf("Lục xung", "Tương hại", "Tương hình", "Tương phá", "Tự hình")
    }

    /** [birthLunarYear] là năm âm lịch sinh (năm tuổi). */
    fun of(day: DayInfo, birthLunarYear: Int): Result {
        val birth = CanChiCalculator.year(birthLunarYear)
        val dayEl = day.napAm.element
        val birthEl = Tables.napAm.getValue(birth).element
        val el = when {
            dayEl == birthEl -> Element.CUNG_HANH
            ScoreRules.isSinh(dayEl, birthEl) -> Element.SINH_TUOI
            ScoreRules.isSinh(birthEl, dayEl) -> Element.TUOI_SINH
            ScoreRules.isKhac(dayEl, birthEl) -> Element.KHAC_TUOI
            ScoreRules.isKhac(birthEl, dayEl) -> Element.TUOI_KHAC
            else -> Element.BINH
        }
        return Result(birth, ScoreRules.chiChiRelation(day.canChiDay.chi, birth.chi), dayEl, birthEl, el)
    }
}
