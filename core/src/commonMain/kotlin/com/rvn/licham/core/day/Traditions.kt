package com.rvn.licham.core.day

import com.rvn.licham.core.calendar.Can
import com.rvn.licham.core.calendar.CanChi
import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarDate
import com.rvn.licham.core.data.Lore
import com.rvn.licham.core.data.NapAm
import com.rvn.licham.core.data.Tables
import com.rvn.licham.core.data.TraditionTables
import com.rvn.licham.core.data.TrucLore
import com.rvn.licham.core.score.ScoreRules

/**
 * Các mục tra cứu dân gian cho màn Chi tiết ngày, chuyển nguyên công thức và lời giải từ app Flutter 2.x:
 * Khổng Minh Lục Diệu, giờ xuất hành Lý Thuần Phong, Bành Tổ bách kỵ, ngày xuất hành Khổng Minh, lời giải 12 trực,
 * can chi của giờ, tuổi hợp với ngày. Chỉ hiển thị, không tham gia chấm điểm.
 */
object Traditions {
    /** Khổng Minh Lục Diệu của ngày: mùng 1 bắt đầu theo tháng âm, mỗi ngày tiến một bước trong chu kỳ 6. */
    fun lucDieu(lunar: LunarDate): Lore {
        val start = TraditionTables.lucDieuStart.getValue(lunar.month)
        val order = TraditionTables.lucDieuOrder
        val name = order[(order.indexOf(start) + lunar.day - 1).mod(6)]
        return TraditionTables.lucDieu.getValue(name)
    }

    /** Một giờ xuất hành Lý Thuần Phong; [good] = Đại An, Tốc Hỷ, Tiểu Cát. */
    data class TravelHour(val chi: Chi, val lore: Lore, val good: Boolean)

    private val GOOD_TRAVEL = setOf("Đại An", "Tốc Hỷ", "Tiểu Cát")

    /** 12 giờ xuất hành Lý Thuần Phong: (ngày âm + tháng âm + khắc − 2) mod 6, khắc = 1 (Tý) … 12 (Hợi). */
    fun lyThuanPhong(lunar: LunarDate): List<TravelHour> = Chi.entries.map { chi ->
        val lore = TraditionTables.lyThuanPhong.getValue((lunar.day + lunar.month + chi.ordinal + 1 - 2).mod(6))
        TravelHour(chi, lore, lore.name in GOOD_TRAVEL)
    }

    /** Bành Tổ bách kỵ: (lời kỵ theo can, lời kỵ theo chi) của ngày, dạng "Hán Việt - giải nghĩa". */
    fun banhTo(day: CanChi): Pair<String, String> =
        TraditionTables.banhToCan[day.can.label].orEmpty() to TraditionTables.banhToChi[day.chi.label].orEmpty()

    /** Ngày xuất hành Khổng Minh (tên lấy từ [DayInfo.xuatHanh]): đánh giá và lời giải. */
    fun xuatHanh(name: String): Lore? = TraditionTables.xuatHanh[name]?.let { (rating, desc) -> Lore(name, rating, desc) }

    /** Lời giải trực: ý nghĩa, việc nên, việc tránh. */
    fun truc(truc: Truc): TrucLore? = TraditionTables.truc[truc.label]

    /** Tuổi xung theo một can chi (ngày hoặc tháng): bảng tuổi xung của app 2.x. */
    fun ageConflict(cc: CanChi): String = Tables.ageConflict[cc].orEmpty()

    /** Thai thần (vị trí kiêng động chạm khi nhà có người mang thai): theo ngày và theo tháng âm. */
    data class ThaiThan(val dayPlace: String, val dayDirection: String, val monthPlace: String)

    private val THAI_CAN = mapOf(
        Can.GIAP to "cửa", Can.KY to "cửa", Can.AT to "cối xay", Can.CANH to "cối xay", Can.BINH to "bếp", Can.TAN to "bếp",
        Can.DINH to "kho", Can.NHAM to "kho", Can.MAU to "phòng ngủ, giường", Can.QUY to "phòng ngủ, giường",
    )
    private val THAI_CHI = mapOf(
        Chi.TY to "cối giã", Chi.NGO to "cối giã", Chi.SUU to "nhà vệ sinh", Chi.MUI to "nhà vệ sinh", Chi.DAN to "lò", Chi.THAN to "lò",
        Chi.MAO to "cửa", Chi.DAU to "cửa", Chi.THIN to "chuồng gà", Chi.TUAT to "chuồng gà", Chi.TI to "giường", Chi.HOI to "giường",
    )
    private val THAI_MONTH = listOf(
        "phòng ngủ, giường", "cửa sổ", "cửa chính, nhà chính", "bếp", "phòng ngủ, giường", "giường, kho",
        "cối giã, cối xay", "nhà vệ sinh, cửa", "cửa phòng", "phòng ngủ, giường", "bếp lò", "phòng ngủ, giường",
    )

    /** Hướng thai thần theo vị trí trong vòng 60 ngày (Giáp Tý = 0), bảng "Trục nhật thai thần chiêm phương". */
    private fun thaiDirection(i: Int): String = when (i) {
        in 0..1 -> "ngoài nhà, hướng Đông Nam"; in 2..6 -> "ngoài nhà, chính Nam"; in 7..12 -> "ngoài nhà, hướng Tây Nam"
        in 13..17 -> "ngoài nhà, chính Tây"; in 18..23 -> "ngoài nhà, hướng Tây Bắc"; in 24..28 -> "ngoài nhà, chính Bắc"
        in 29..33 -> "trong phòng, phía Bắc"; in 34..35 -> "trong phòng, khoảng giữa"; in 36..38 -> "trong phòng, phía Nam"
        39 -> "trong phòng, phía Tây"; in 40..43 -> "trong phòng, phía Đông"; 44 -> "trong phòng, khoảng giữa"
        in 45..50 -> "ngoài nhà, hướng Đông Bắc"; in 51..55 -> "ngoài nhà, chính Đông"; else -> "ngoài nhà, hướng Đông Nam"
    }

    fun thaiThan(day: CanChi, lunarMonth: Int): ThaiThan {
        val i = (6 * day.can.ordinal - 5 * day.chi.ordinal).mod(60)
        val canPlace = THAI_CAN.getValue(day.can)
        val chiPlace = THAI_CHI.getValue(day.chi)
        val place = if (chiPlace in canPlace) canPlace else "$canPlace; $chiPlace"
        return ThaiThan(place, thaiDirection(i), THAI_MONTH[(lunarMonth - 1).mod(12)])
    }

    /** Can chi của một giờ trong ngày (giờ Tý dùng can của ngày đang xét, theo quy ước của app). */
    fun hourCanChi(dayJd: Int, chi: Chi): CanChi = CanChiCalculator.hour(dayJd, maxOf(0, chi.ordinal * 2 - 1))

    private val TAM_HOP = listOf(
        setOf(Chi.THAN, Chi.TY, Chi.THIN), setOf(Chi.DAN, Chi.NGO, Chi.TUAT),
        setOf(Chi.TI, Chi.DAU, Chi.SUU), setOf(Chi.HOI, Chi.MAO, Chi.MUI),
    )
    private val LUC_HOP = mapOf(
        Chi.TY to Chi.SUU, Chi.SUU to Chi.TY, Chi.DAN to Chi.HOI, Chi.HOI to Chi.DAN, Chi.MAO to Chi.TUAT, Chi.TUAT to Chi.MAO,
        Chi.THIN to Chi.DAU, Chi.DAU to Chi.THIN, Chi.TI to Chi.THAN, Chi.THAN to Chi.TI, Chi.NGO to Chi.MUI, Chi.MUI to Chi.NGO,
    )

    /** Tuổi hợp với chi của ngày: hai chi tam hợp và một chi lục hợp. */
    fun hopChi(dayChi: Chi): Pair<List<Chi>, Chi> =
        TAM_HOP.first { dayChi in it }.filter { it != dayChi }.sortedBy { (it.ordinal - dayChi.ordinal).mod(12) } to LUC_HOP.getValue(dayChi)

    /** Màu hợp / kỵ theo hành của mệnh (nạp âm năm sinh): cùng hành và hành sinh ra mình là hợp, hành khắc mình là kỵ. */
    fun luckyColors(element: String): Pair<List<String>, List<String>> = when (element) {
        "Kim" -> listOf("Trắng", "Xám", "Vàng", "Nâu") to listOf("Đỏ", "Hồng", "Tím")
        "Mộc" -> listOf("Xanh lá", "Đen", "Xanh dương") to listOf("Trắng", "Xám")
        "Thủy" -> listOf("Đen", "Xanh dương", "Trắng", "Xám") to listOf("Vàng", "Nâu")
        "Hỏa" -> listOf("Đỏ", "Hồng", "Tím", "Xanh lá") to listOf("Đen", "Xanh dương")
        "Thổ" -> listOf("Đỏ", "Tím", "Vàng", "Nâu") to listOf("Xanh lá")
        else -> emptyList<String>() to emptyList()
    }

    /** Nạp âm của một cặp can chi (ví dụ năm sinh Canh Ngọ → Lộ Bàng Thổ). */
    fun napAm(cc: CanChi): NapAm = Tables.napAm.getValue(cc)

    /** Hành của thiên can. */
    fun canElement(can: Can): String = when (can) {
        Can.GIAP, Can.AT -> "Mộc"
        Can.BINH, Can.DINH -> "Hỏa"
        Can.MAU, Can.KY -> "Thổ"
        Can.CANH, Can.TAN -> "Kim"
        Can.NHAM, Can.QUY -> "Thủy"
    }

    /** Quan hệ thiên can giữa ngày và tuổi, nhìn từ phía người xem. */
    enum class CanRelation { HOP, XUNG, CUNG_HANH, SINH_TUOI, TUOI_SINH, KHAC_TUOI, TUOI_KHAC }

    private val CAN_HOP = setOf(setOf(Can.GIAP, Can.KY), setOf(Can.AT, Can.CANH), setOf(Can.BINH, Can.TAN), setOf(Can.DINH, Can.NHAM), setOf(Can.MAU, Can.QUY))
    private val CAN_XUNG = setOf(setOf(Can.GIAP, Can.CANH), setOf(Can.AT, Can.TAN), setOf(Can.BINH, Can.NHAM), setOf(Can.DINH, Can.QUY))

    fun canRelation(day: Can, birth: Can): CanRelation {
        if (setOf(day, birth) in CAN_HOP) return CanRelation.HOP
        if (setOf(day, birth) in CAN_XUNG) return CanRelation.XUNG
        val d = canElement(day)
        val b = canElement(birth)
        return when {
            d == b -> CanRelation.CUNG_HANH
            ScoreRules.isSinh(d, b) -> CanRelation.SINH_TUOI
            ScoreRules.isSinh(b, d) -> CanRelation.TUOI_SINH
            ScoreRules.isKhac(d, b) -> CanRelation.KHAC_TUOI
            else -> CanRelation.TUOI_KHAC
        }
    }
}
