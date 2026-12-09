package com.rvn.licham.core.score

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi

/**
 * Kiểm tra tuổi theo NĂM ÂM (không theo ngày): Kim Lâu, Hoang Ốc, Tam Tai.
 * Công thức chép theo app 2.x (feng_shui_extension.dart) để kết quả khớp bản đang chạy.
 * Tuổi dùng tuổi mụ: năm âm cần xét − năm sinh âm + 1.
 */
object YearAgeChecks {
    enum class KimLau(val label: String, val meaning: String) {
        // Lời dịu, không dọa (quy tắc chủ sản phẩm).
        THAN("Kim Lâu Thân", "dễ ảnh hưởng bản thân"),
        THE("Kim Lâu Thê", "dễ ảnh hưởng vợ / chồng"),
        TU("Kim Lâu Tử", "dễ ảnh hưởng con cái"),
        LUC_SUC("Kim Lâu Lục Súc", "dễ ảnh hưởng vật nuôi, làm ăn"),
    }

    data class HoangOc(val name: String, val isGood: Boolean, val meaning: String)

    private val HOANG_OC = listOf(
        HoangOc("Nhất Cát", true, "Làm nhà thuận lợi, mọi việc thuận buồm xuôi gió"),
        HoangOc("Nhì Nghi", true, "Làm nhà xong thịnh vượng, giàu có"),
        HoangOc("Tam Địa Sát", false, "Năm này làm nhà chưa thuận, dễ vất vả"),
        HoangOc("Tứ Tấn Tài", true, "Làm nhà xong tiền tài dư giả, làm ăn phát đạt"),
        HoangOc("Ngũ Thọ Tử", false, "Năm này làm nhà chưa thuận, việc nhà dễ bận lòng"),
        HoangOc("Lục Hoang Ốc", false, "Năm này làm nhà chưa thuận, làm ăn dễ chậm"),
    )

    /** Năm Tam Tai theo nhóm tam hợp của tuổi: Thân-Tý-Thìn → Dần, Mão, Thìn; Dần-Ngọ-Tuất → Thân, Dậu, Tuất; Hợi-Mão-Mùi → Tỵ, Ngọ, Mùi; Tỵ-Dậu-Sửu → Hợi, Tý, Sửu. */
    private val TAM_TAI: Map<Set<Chi>, List<Chi>> = mapOf(
        setOf(Chi.THAN, Chi.TY, Chi.THIN) to listOf(Chi.DAN, Chi.MAO, Chi.THIN),
        setOf(Chi.DAN, Chi.NGO, Chi.TUAT) to listOf(Chi.THAN, Chi.DAU, Chi.TUAT),
        setOf(Chi.HOI, Chi.MAO, Chi.MUI) to listOf(Chi.TI, Chi.NGO, Chi.MUI),
        setOf(Chi.TI, Chi.DAU, Chi.SUU) to listOf(Chi.HOI, Chi.TY, Chi.SUU),
    )

    fun lunarAge(birthLunarYear: Int, lunarYear: Int): Int = lunarYear - birthLunarYear + 1

    /** null = không phạm Kim Lâu. */
    fun kimLau(age: Int): KimLau? = if (age <= 0) null else when (age % 9) {
        1 -> KimLau.THAN
        3 -> KimLau.THE
        6 -> KimLau.TU
        8 -> KimLau.LUC_SUC
        else -> null
    }

    fun hoangOc(age: Int): HoangOc? = if (age <= 0) null else HOANG_OC[(age / 10 + age % 10 - 1).mod(6)]

    /** 1, 2, 3 = năm Tam Tai thứ mấy; null = không phạm. */
    fun tamTai(birthLunarYear: Int, lunarYear: Int): Int? {
        val birthChi = CanChiCalculator.year(birthLunarYear).chi
        val yearChi = CanChiCalculator.year(lunarYear).chi
        val years = TAM_TAI.entries.first { birthChi in it.key }.value
        return years.indexOf(yearChi).takeIf { it >= 0 }?.plus(1)
    }
}
