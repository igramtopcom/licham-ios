package com.rvn.licham.core.score

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.data.Tables
import com.rvn.licham.core.day.Traditions

/** Thông tin cá nhân tính từ năm sinh âm lịch (và giới tính): cung phi, tuổi hợp / kỵ, hai tuổi có hợp nhau không. */
object PersonalFacts {
    data class CungPhi(val name: String, val group: String, val goodDirection: String)

    // Số Lạc Thư → cung. Hướng tốt = hướng Sinh Khí theo Bát trạch.
    private val CUNG = mapOf(
        1 to CungPhi("Khảm", "Đông tứ mệnh", "Đông Nam"),
        2 to CungPhi("Khôn", "Tây tứ mệnh", "Đông Bắc"),
        3 to CungPhi("Chấn", "Đông tứ mệnh", "Nam"),
        4 to CungPhi("Tốn", "Đông tứ mệnh", "Bắc"),
        6 to CungPhi("Càn", "Tây tứ mệnh", "Tây"),
        7 to CungPhi("Đoài", "Tây tứ mệnh", "Tây Bắc"),
        8 to CungPhi("Cấn", "Tây tứ mệnh", "Tây Nam"),
        9 to CungPhi("Ly", "Đông tứ mệnh", "Đông"),
    )

    private fun root(n: Int): Int = if (n <= 0) 9 else 1 + (n - 1) % 9
    private fun digitSum(n: Int): Int = n.toString().sumOf { it.digitToInt() }

    /**
     * Cung phi (cung mệnh Bát trạch) theo năm sinh âm lịch.
     * Nam: 11 − (tổng chữ số năm, rút về một chữ số); Nữ: 4 + (tổng đó); rút gọn về 1–9. Số 5: nam Khôn, nữ Cấn.
     * Ví dụ: nam 1990 → Khảm, nữ 1992 → Đoài, nam 1980 → Khôn, nữ 1980 → Tốn, nam 2000 → Ly, nữ 2000 → Càn.
     */
    fun cungPhi(lunarYear: Int, male: Boolean): CungPhi {
        val r = root(digitSum(lunarYear))
        var k = if (male) root(11 - r) else root(4 + r)
        if (k == 5) k = if (male) 2 else 8
        return CUNG.getValue(k)
    }

    private val XUNG = listOf(
        setOf(Chi.TY, Chi.NGO, Chi.MAO, Chi.DAU),
        setOf(Chi.DAN, Chi.THAN, Chi.TI, Chi.HOI),
        setOf(Chi.THIN, Chi.TUAT, Chi.SUU, Chi.MUI),
    )

    /**
     * Tuổi hợp (tam hợp + lục hợp) và tuổi kỵ (tứ hành xung) của một chi.
     * Chi vừa lục hợp vừa nằm trong nhóm xung (vd. Thân – Tỵ) thì bỏ khỏi cả hai để không tự mâu thuẫn.
     */
    fun tuoiHop(chi: Chi): Pair<List<Chi>, List<Chi>> {
        val (tam, luc) = Traditions.hopChi(chi)
        val xung = XUNG.first { chi in it }.filter { it != chi }.sortedBy { it.ordinal }
        // Tam hợp trước (theo thứ tự 12 chi), lục hợp sau: Ngọ → Dần, Tuất, Mùi.
        val hop = tam.sortedBy { it.ordinal } + (if (luc in xung) emptyList() else listOf(luc))
        return hop to xung.filter { it != luc }
    }

    /**
     * Chi lục hợp bị [tuoiHop] bỏ ra vì cùng nhóm tứ hành xung (Dần – Hợi, Tỵ – Thân); các chi khác: null.
     * Nhiều sách vẫn ghi hai cặp này là hợp, nên màn Cá nhân nói rõ "lục hợp nhưng cùng nhóm xung, tùy nhà" thay vì im lặng bỏ đi.
     * Không đổi kết quả [tuoiHop].
     */
    fun lucHopTuyNha(chi: Chi): Chi? {
        val luc = Traditions.hopChi(chi).second
        return luc.takeIf { XUNG.first { g -> chi in g }.contains(it) }
    }

    /**
     * Nghĩa ngắn của 30 nạp âm (vài chữ, cho danh sách gia đình): "Sơn Đầu Hỏa" → "lửa đỉnh núi".
     * Theo cùng cách hiểu với lời giải dài ở Chi tiết ngày (NapAmNotes: Thạch Lựu là cây lựu, Kim Bạch là vàng lá, Phú Đăng là đèn có chụp).
     */
    fun napAmNghia(name: String): String? = NAP_AM_NGHIA[name]

    private val NAP_AM_NGHIA = mapOf(
        "Hải Trung Kim" to "vàng đáy biển",
        "Kiếm Phong Kim" to "vàng mũi kiếm",
        "Bạch Lạp Kim" to "kim loại trắng như sáp",
        "Sa Trung Kim" to "vàng trong cát",
        "Kim Bạch Kim" to "vàng lá mỏng",
        "Thoa Xuyến Kim" to "vàng trâm xuyến",
        "Đại Lâm Mộc" to "cây rừng lớn",
        "Dương Liễu Mộc" to "cây dương liễu",
        "Tùng Bách Mộc" to "cây tùng bách",
        "Bình Địa Mộc" to "cây đồng bằng",
        "Tang Đố Mộc" to "gỗ cây dâu",
        "Thạch Lựu Mộc" to "cây lựu",
        "Giản Hạ Thủy" to "nước khe núi",
        "Tuyền Trung Thủy" to "nước giếng mạch",
        "Trường Lưu Thủy" to "nước sông dài",
        "Thiên Hà Thủy" to "nước mưa trời",
        "Đại Khê Thủy" to "nước suối lớn",
        "Đại Hải Thủy" to "nước biển lớn",
        "Lư Trung Hỏa" to "lửa trong lò",
        "Sơn Đầu Hỏa" to "lửa đỉnh núi",
        "Tích Lịch Hỏa" to "lửa sấm sét",
        "Sơn Hạ Hỏa" to "lửa chân núi",
        "Phú Đăng Hỏa" to "lửa ngọn đèn",
        "Thiên Thượng Hỏa" to "lửa trên trời",
        "Lộ Bàng Thổ" to "đất ven đường",
        "Thành Đầu Thổ" to "đất tường thành",
        "Ốc Thượng Thổ" to "đất mái nhà",
        "Bích Thượng Thổ" to "đất tường vách",
        "Đại Trạch Thổ" to "đất đầm lớn",
        "Sa Trung Thổ" to "đất pha cát",
    )

    data class PairCompat(val chiRelation: String, val elementText: String, val good: Boolean?, val summary: String)

    /** Hai tuổi (năm sinh âm) có hợp nhau không: quan hệ địa chi + ngũ hành nạp âm. good: true hợp, false kỵ, null bình thường. */
    fun pairCompat(a: Int, b: Int): PairCompat {
        val ca = CanChiCalculator.year(a); val cb = CanChiCalculator.year(b)
        val rel = ScoreRules.chiChiRelation(ca.chi, cb.chi)
        val ea = Tables.napAm.getValue(ca).element; val eb = Tables.napAm.getValue(cb).element
        val el = when {
            ea == eb -> "Cùng hành $ea"
            ScoreRules.isSinh(ea, eb) -> "$ea sinh $eb (tương sinh)"
            ScoreRules.isSinh(eb, ea) -> "$eb sinh $ea (tương sinh)"
            ScoreRules.isKhac(ea, eb) -> "$ea khắc $eb (tương khắc)"
            ScoreRules.isKhac(eb, ea) -> "$eb khắc $ea (tương khắc)"
            else -> "$ea và $eb"
        }
        val chiGood = rel == "Tam hợp" || rel == "Lục hợp"
        val chiBad = rel in setOf("Lục xung", "Tương hại", "Tương hình", "Tương phá", "Tự hình")
        val elGood = el.contains("tương sinh") || el.startsWith("Cùng hành")
        val elBad = el.contains("tương khắc")
        // Địa chi quyết định chính; ngũ hành nạp âm làm nặng thêm hoặc gỡ lại.
        val good = when {
            chiGood -> if (elBad) null else true
            chiBad -> if (elGood) null else false
            elGood -> true
            elBad -> false
            else -> null
        }
        val summary = when (good) {
            true -> "Hai tuổi hợp nhau"
            false -> "Hai tuổi không hợp, nên cân nhắc khi làm việc lớn chung"
            null -> "Hai tuổi bình thường, không xung không hợp rõ"
        }
        return PairCompat(rel, el, good, summary)
    }
}
