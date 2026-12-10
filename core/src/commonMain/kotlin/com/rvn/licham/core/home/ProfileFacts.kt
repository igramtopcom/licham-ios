package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.day.NapAmNotes
import com.rvn.licham.core.day.Traditions
import com.rvn.licham.core.score.PersonalFacts

/** Một ô thông tin hồ sơ: [key] (year, menh, cung, hop), nhãn, giá trị, dòng phụ. */
data class ProfileFact(val key: String, val cap: String, val value: String, val sub: String)

/**
 * Thông tin tính từ năm sinh cho tab Cá nhân iOS (yearFacts, FactGrid, FactInfoDialog Android): mệnh nạp âm, cung phi,
 * tuổi hợp và kỵ. [gender] -1 chưa rõ, 0 nam, 1 nữ.
 */
object ProfileFacts {
    const val BIRTH_BEFORE_TET_NOTE = "Sinh tháng 1, tháng 2 dương lịch: trước Tết thì tuổi tính theo năm trước. Nhập cả ngày sinh để app tự tính đúng."

    fun canChi(year: Int): String = CanChiCalculator.year(year).label
    fun chiName(year: Int): String = CanChiCalculator.year(year).chi.label
    fun chiIndex(year: Int): Int = CanChiCalculator.year(year).chi.ordinal
    fun element(year: Int): String = Traditions.napAm(CanChiCalculator.year(year)).element
    fun napAm(year: Int): String = Traditions.napAm(CanChiCalculator.year(year)).name

    private fun napAmLine(year: Int): String { val n = napAm(year); return PersonalFacts.napAmNghia(n)?.let { "$n: $it" } ?: n }
    private fun chiList(l: List<Chi>): String = l.joinToString(", ") { it.label }

    fun facts(year: Int, gender: Int): List<ProfileFact> {
        val cc = CanChiCalculator.year(year)
        val (hop, ky) = PersonalFacts.tuoiHop(cc.chi)
        val tuy = PersonalFacts.lucHopTuyNha(cc.chi)
        return buildList {
            add(ProfileFact("year", "Năm sinh", "$year", "${cc.label} (âm lịch)"))
            add(ProfileFact("menh", "Mệnh", element(year), napAmLine(year)))
            if (gender >= 0) PersonalFacts.cungPhi(year, gender == 0).let { add(ProfileFact("cung", "Cung phi", it.name, "Hướng tốt: ${it.goodDirection}")) }
            add(ProfileFact("hop", "Tuổi hợp", chiList(hop), "Kỵ: ${chiList(ky)}" + (tuy?.let { " · ${it.label}: có sách tính hợp, có sách tránh" } ?: "")))
        }
    }

    /** Tiêu đề và lời giải của hộp chi tiết một ô. */
    fun infoTitle(key: String, year: Int, gender: Int): String = when (key) {
        "year" -> "Năm sinh âm lịch"
        "menh" -> "Mệnh ${element(year)}"
        "cung" -> "Cung phi " + (if (gender >= 0) PersonalFacts.cungPhi(year, gender == 0).name else "")
        else -> "Tuổi hợp"
    }

    fun infoBody(key: String, year: Int, gender: Int): String {
        val cc = CanChiCalculator.year(year)
        return when (key) {
            "year" -> "Tuổi tính theo năm âm lịch. $BIRTH_BEFORE_TET_NOTE"
            "menh" -> listOfNotNull(
                "Mệnh (ngũ hành nạp âm) của tuổi ${cc.label} là ${napAmLine(year)}.",
                NapAmNotes.IMAGE[napAm(year)],
                "Dùng để xem ngày, màu sắc, tuổi hợp theo tương sinh – tương khắc.",
            ).joinToString(" ")
            "cung" -> "Cung phi (Bát trạch) tính từ năm sinh âm và giới tính. " + if (gender < 0) "" else PersonalFacts.cungPhi(year, gender == 0).let {
                "${it.name} thuộc ${it.group}; hướng tốt nhất (Sinh Khí) là ${it.goodDirection}. Dùng khi chọn hướng nhà, bàn làm việc, giường ngủ."
            }
            else -> {
                val (hop, ky) = PersonalFacts.tuoiHop(cc.chi)
                val tuy = PersonalFacts.lucHopTuyNha(cc.chi)
                buildString {
                    append("Tuổi ${cc.label} hợp với ${chiList(hop)} (tam hợp, lục hợp); kỵ ${chiList(ky)} (tứ hành xung).")
                    tuy?.let { append(" ${it.label}: lục hợp nhưng cùng nhóm xung, tùy nhà. Có sách tính là hợp, có sách tránh.") }
                    append(" Dùng khi chọn người cùng làm ăn, mượn tuổi, xem tuổi cưới.")
                }
            }
        }
    }
}
