package com.rvn.licham.core.score

import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.day.DayInfo

/**
 * Lời giải "Can chi · Vận khí" cho màn Chi tiết ngày (mục "Can chi, Vận khí" của app 2.x, tab Chi tiết).
 * Cùng quy tắc với phần Vận khí của [DayScorer]: nội khí (ngũ hành can – chi của ngày), khí tháng (can ngày – can tháng,
 * chi ngày – chi tháng), và hợp, kỵ theo địa chi. App 2.x có nhiều câu gõ cứng (luôn "tương sinh", luôn "Thủy khắc Thổ",
 * tuổi hợp, kỵ cố định); ở đây mọi câu tính theo đúng ngày. Không in điểm số, chỉ mức chữ cùng thang với thanh "Vì sao".
 */
object VanKhiExplain {
    /** Một ý: [label] mức chữ (Tốt, Khá, Trung bình, Hơi xấu, Xấu), [tone] 1 tốt, 0 vừa, -1 xấu. */
    data class Line(val text: String, val label: String, val tone: Int)

    data class Result(
        val noiKhi: Line,
        val canThang: String,
        val chiThang: String,
        /** Tổng khí ngày – tháng. */
        val khiThang: Line,
        /** Quan hệ → các chi: "tam hợp", "lục hợp", "xung", "hình", "hại", "phá". */
        val hop: List<Pair<String, List<Chi>>>,
        val ky: List<Pair<String, List<Chi>>>,
    )

    private fun pairs(vararg p: Pair<Chi, Chi>): Map<Chi, Chi> = p.flatMap { (a, b) -> listOf(a to b, b to a) }.toMap()
    private val TAM_HOP = listOf(setOf(Chi.THAN, Chi.TY, Chi.THIN), setOf(Chi.DAN, Chi.NGO, Chi.TUAT), setOf(Chi.TI, Chi.DAU, Chi.SUU), setOf(Chi.HOI, Chi.MAO, Chi.MUI))
    private val LUC_HOP = pairs(Chi.TY to Chi.SUU, Chi.DAN to Chi.HOI, Chi.MAO to Chi.TUAT, Chi.THIN to Chi.DAU, Chi.TI to Chi.THAN, Chi.NGO to Chi.MUI)
    private val XUNG = pairs(Chi.TY to Chi.NGO, Chi.SUU to Chi.MUI, Chi.DAN to Chi.THAN, Chi.MAO to Chi.DAU, Chi.THIN to Chi.TUAT, Chi.TI to Chi.HOI)
    private val HAI = pairs(Chi.TY to Chi.MUI, Chi.SUU to Chi.NGO, Chi.DAN to Chi.TI, Chi.MAO to Chi.THIN, Chi.THAN to Chi.HOI, Chi.DAU to Chi.TUAT)
    private val PHA = pairs(Chi.TY to Chi.DAU, Chi.SUU to Chi.THIN, Chi.DAN to Chi.HOI, Chi.MAO to Chi.NGO, Chi.TI to Chi.THAN, Chi.MUI to Chi.TUAT)
    private val HINH = listOf(setOf(Chi.DAN, Chi.TI, Chi.THAN), setOf(Chi.SUU, Chi.TUAT, Chi.MUI), setOf(Chi.TY, Chi.MAO))
    private val TU_HINH = setOf(Chi.THIN, Chi.NGO, Chi.DAU, Chi.HOI)

    private fun word(score: Double) = when {
        score >= 2 -> "Tốt" to 1
        score >= 1 -> "Khá" to 1
        score > -1 -> "Trung bình" to 0
        score > -2 -> "Hơi xấu" to -1
        else -> "Xấu" to -1
    }

    fun of(day: DayInfo): Result {
        val r = ScoreRules
        val can = day.canChiDay.can.label
        val chi = day.canChiDay.chi.label
        val canH = r.canToHanh.getValue(can)
        val chiH = r.chiToHanh.getValue(chi)

        // Nội khí: đúng thứ tự xét của DayScorer.
        val (noiKey, noiText) = when {
            canH == chiH -> "Đồng hành" to "Can $can và chi $chi cùng hành $canH: nội khí đồng hành, khí vượng."
            r.isSinh(chiH, canH) -> "Chi sinh Can" to "Chi $chi ($chiH) sinh can $can ($canH): nội khí được trợ, ngày thuận."
            r.isSinh(canH, chiH) -> "Can sinh Chi" to "Can $can ($canH) sinh chi $chi ($chiH): nội khí thuận, khí thông."
            r.isKhac(chiH, canH) -> "Chi khắc Can" to "Chi $chi ($chiH) khắc can $can ($canH), gọi là ngày phạt nhật: nội khí nghịch, việc lớn nên cân nhắc, giữ hòa khí."
            r.isKhac(canH, chiH) -> "Can khắc Chi" to "Can $can ($canH) khắc chi $chi ($chiH), gọi là ngày chế nhật: nội khí bị chế ngự, ở mức trung bình; việc nên làm thong thả, kỹ lưỡng."
            else -> "Không xác định" to "Can $can ($canH), chi $chi ($chiH)."
        }
        val (noiWord, noiTone) = word(EngineMode.noiKhiScore(noiKey, r.noiKhiScores[noiKey] ?: 0.0))

        // Khí tháng.
        fun rel(month: String, dayH: String) = when {
            r.isSinh(month, dayH) -> "Tháng sinh Ngày"
            month == dayH -> "Đồng hành"
            r.isSinh(dayH, month) -> "Ngày sinh Tháng"
            r.isKhac(month, dayH) -> "Tháng khắc Ngày"
            r.isKhac(dayH, month) -> "Ngày khắc Tháng"
            else -> "Trung tính"
        }
        fun relText(k: String) = when (k) {
            "Tháng sinh Ngày" -> "tháng sinh ngày, khí tháng nâng đỡ ngày."
            "Đồng hành" -> "cùng hành, hòa khí."
            "Ngày sinh Tháng" -> "ngày sinh tháng, ngày hao khí để sinh tháng, vẫn thuận."
            "Tháng khắc Ngày" -> "tháng khắc ngày, khí tháng lấn át ngày."
            "Ngày khắc Tháng" -> "ngày khắc tháng, khí nghịch nhẹ."
            else -> "không sinh không khắc."
        }
        val mCan = day.canChiMonth.can.label
        val mChi = day.canChiMonth.chi.label
        val mCanH = r.canToHanh.getValue(mCan)
        val mChiH = r.chiToHanh.getValue(mChi)
        val canRel = rel(mCanH, canH)
        val chiRel = rel(mChiH, chiH)
        val total = (r.khiThangCanScores[canRel] ?: 0.0) + (r.khiThangChiScores[chiRel] ?: 0.0)
        val (khiWord, khiTone) = word(total)
        val khiText = when {
            total >= 3 -> "Can, chi ngày đều được khí tháng nâng đỡ."
            total >= 2 -> "Khí ngày được tháng nâng đỡ, khá ổn định."
            total >= 1 -> "Khí tháng hỗ trợ ngày đôi chút."
            total > -1 -> "Khí trung tính, không tốt không xấu."
            total > -2 -> "Khí tháng hơi nghịch với ngày."
            total > -3 -> "Khí tháng khắc chế ngày khá rõ, việc lớn nên cân nhắc."
            else -> "Nghịch khí mạnh, việc lớn nên chọn ngày khác."
        }

        // Hợp, kỵ theo địa chi của ngày, theo bảng chuẩn (soát 20/11/2026): tương hình Dần–Tỵ–Thân, Sửu–Tuất–Mùi, Tý–Mão,
        // tự hình Thìn, Ngọ, Dậu, Hợi; tương phá đủ sáu cặp. Chi đã hợp (Dần–Hợi, Tỵ–Thân vừa lục hợp vừa phá, hình) không nhắc lại ở phần kỵ.
        val d = day.canChiDay.chi
        fun near(l: Collection<Chi>) = l.filter { it != d }.sortedBy { (it.ordinal - d.ordinal).mod(12) }
        val tam = near(TAM_HOP.first { d in it })
        val luc = listOf(LUC_HOP.getValue(d))
        val hopSet = (tam + luc).toSet()
        val hinh = HINH.filter { d in it }.flatMap { it }.toSet().let { near(it) }
        val tu = if (d in TU_HINH) listOf(d) else emptyList()
        val ky = listOf(
            "xung" to listOf(XUNG.getValue(d)), "hình" to (hinh + tu).filter { it !in hopSet }, "hại" to listOf(HAI.getValue(d)),
            "phá" to listOf(PHA.getValue(d)).filter { it !in hopSet },
        ).filter { it.second.isNotEmpty() }
        val hop = listOf("tam hợp" to tam, "lục hợp" to luc)

        return Result(
            noiKhi = Line(noiText, noiWord, noiTone),
            canThang = "Can ngày $can ($canH) với can tháng $mCan ($mCanH): " + relText(canRel),
            chiThang = "Chi ngày $chi ($chiH) với chi tháng $mChi ($mChiH): " + relText(chiRel),
            khiThang = Line(khiText, khiWord, khiTone),
            hop = hop, ky = ky,
        )
    }
}
