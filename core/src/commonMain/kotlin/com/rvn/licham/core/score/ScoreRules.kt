package com.rvn.licham.core.score

import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.data.Tables
import com.rvn.licham.core.day.TabooDay
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.double
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive

/** Mức độ của một vấn đề: loại trừ ngày hoặc cảnh báo. */
enum class IssueLevel { EXCLUDE, WARN }

/** Quy tắc và bảng điểm cho chấm điểm ngày — tái hiện app 2.1.6. */
internal object ScoreRules {
    private fun obj(key: String) = Tables.root[key]!!.jsonObject

    private fun doubleMap(o: JsonObject): Map<String, Double> =
        o.entries.associate { (k, v) -> k to v.jsonPrimitive.double }

    private fun nested(key: String): Map<String, Map<String, Double>> =
        obj(key).entries.associate { (k, v) -> k to doubleMap(v.jsonObject) }

    val weightsPersonalized by lazy { nested("purposeWeightsPersonalized") }
    val weightsGeneral by lazy { nested("purposeWeightsGeneral") }

    /** Trọng số một yếu tố ("CatHung", "28Tu", "12Truc", "VanKhi"); thiếu → TOT_XAU_CHUNG; thiếu yếu tố → 1.0. */
    fun weight(purpose: Purpose, factor: String, personalized: Boolean): Double {
        val table = if (personalized) weightsPersonalized else weightsGeneral
        val row = table[purpose.code] ?: table.getValue(Purpose.TOT_XAU_CHUNG.code)
        return row[factor] ?: 1.0
    }

    fun totalWeight(purpose: Purpose, personalized: Boolean): Double {
        val table = if (personalized) weightsPersonalized else weightsGeneral
        val row = table[purpose.code] ?: table.getValue(Purpose.TOT_XAU_CHUNG.code)
        return row.values.reduce { a, b -> a + b }
    }

    // ---- Vận khí ----
    val noiKhiScores: Map<String, Double> by lazy {
        obj("noiKhiScores").entries.associate { (k, v) -> k to v.jsonObject["score"]!!.jsonPrimitive.double }
    }
    val khiThangCanScores by lazy { doubleMap(obj("khiThangCanCanScores")) }
    val khiThangChiScores by lazy { doubleMap(obj("khiThangChiChiScores")) }
    val noiKhiPct by lazy { doubleMap(obj("noiKhiScoreToPercentage")) }
    val khiThangPct by lazy { doubleMap(obj("khiThangScoreToPercentage")) }
    val canCanPct by lazy { doubleMap(obj("canCanAgeScoreToPercentage")) }
    val chiChiPct by lazy { doubleMap(obj("chiChiAgeScoreToPercentage")) }
    val napAmPct by lazy { doubleMap(obj("napAmAgeScoreToPercentage")) }
    val vanKhiWeightsPersonalized by lazy { doubleMap(obj("vanKhiWeightsPersonalized")) }
    val vanKhiWeightsGeneral by lazy { doubleMap(obj("vanKhiWeightsGeneral")) }
    val canCanRelations: JsonObject by lazy { obj("canCanNewRelationships") }
    val chiChiAgeScores: Map<String, Double> by lazy {
        obj("chiChiAgeInfo").entries.associate { (k, v) -> k to v.jsonObject["score"]!!.jsonPrimitive.double }
    }
    val napAmAgeScores: Map<String, Double> by lazy {
        obj("napAmAgeInfo").entries.associate { (k, v) -> k to v.jsonObject["score"]!!.jsonPrimitive.double }
    }
    val canToHanh: Map<String, String> by lazy {
        obj("canToHanh").entries.associate { (k, v) -> k to v.jsonPrimitive.content }
    }
    val chiToHanh: Map<String, String> by lazy {
        obj("chiToHanh").entries.associate { (k, v) -> k to v.jsonPrimitive.content }
    }
    val chiChiRules: Map<String, Map<String, String>> by lazy {
        obj("vanKhiChiChiRules").entries.associate { (k, v) ->
            k to v.jsonObject.entries.associate { (p, l) -> p to l.jsonPrimitive.content }
        }
    }

    // ---- Cát hung, 28 tú, trực ----
    val catHungStarRatings by lazy { nested("catHungStarRatings") }
    val catHungMinMax by lazy { nested("catHungMinMax") }
    val star28Ratings by lazy { nested("star28RatingByPurpose") }
    val trucRatings by lazy { nested("trucRatingByPurpose") }

    /** Tra bảng theo mục đích; không có thì theo TOT_XAU_CHUNG; không có nữa thì [fallback]. */
    fun purposeRating(table: Map<String, Map<String, Double>>, purpose: Purpose, key: String, fallback: Double): Double =
        table[purpose.code]?.get(key) ?: table[Purpose.TOT_XAU_CHUNG.code]?.get(key) ?: fallback

    // ---- Ngày kỵ theo mục đích (TabooDayService) ----
    private val W = IssueLevel.WARN
    private val X = IssueLevel.EXCLUDE

    val tabooSeverity: Map<Purpose, Map<TabooDay, IssueLevel>> = run {
        val tn = TabooDay.TAM_NUONG; val nk = TabooDay.NGUYET_KY; val nt = TabooDay.NGUYET_TAN
        val dc = TabooDay.DUONG_CONG_KY_NHAT; val sca = TabooDay.SAT_CHU_AM; val scd = TabooDay.SAT_CHU_DUONG
        val kt = TabooDay.KIM_THAN_THAT_SAT; val tt = TabooDay.THU_TU; val tp = TabooDay.TRUNG_PHUC
        mapOf(
            Purpose.CUOI_HOI to mapOf(tn to X, nk to W, nt to W, dc to X, scd to X, kt to W, tt to W, tp to W),
            Purpose.DONG_THO to mapOf(tn to W, nk to W, nt to W, dc to X, scd to X, kt to X, tt to W, tp to W),
            Purpose.NHAP_TRACH to mapOf(tn to W, nk to W, nt to W, dc to X, scd to X, kt to W, tt to W),
            Purpose.KHAI_TRUONG to mapOf(tn to X, nk to W, nt to W, dc to X, scd to X, kt to W, tt to W, tp to W),
            Purpose.XUAT_HANH to mapOf(tn to W, nk to W, nt to W, kt to W),
            Purpose.MUA_NHA_DAT to mapOf(tn to W, nk to W, nt to W, dc to X, scd to W, kt to W),
            Purpose.KY_HOP_DONG to mapOf(tn to W, nk to W, dc to X, kt to W),
            Purpose.DINH_HON to mapOf(tn to W, nk to W, nt to W, dc to X, scd to X, kt to W),
            Purpose.SANG_CAT to mapOf(tn to W, nk to W, nt to W, dc to X, sca to X, kt to W, tt to W, tp to W),
            Purpose.DOI_BAN_THO to mapOf(tn to W, nk to W, dc to X, scd to X, kt to W),
            Purpose.LAP_BAN_THO to mapOf(tn to W, nk to W, dc to X, scd to X, kt to W),
            Purpose.CUNG_SAO_GIAI_HAN to mapOf(tn to W, nk to W, kt to W),
            Purpose.YEM_TRAN to mapOf(tn to W, nk to W, nt to W, dc to X, scd to X, kt to W),
            Purpose.CUU_MANG to mapOf(tn to W, nk to W, nt to W),
            Purpose.MUA_XE to mapOf(tn to W, nk to W, kt to W),
            Purpose.THI_CU to mapOf(tn to W, nk to W, kt to W),
            Purpose.NHAN_CONG to mapOf(tn to W, nk to W, nt to W, dc to X, scd to W, kt to W),
            Purpose.DANG_KY_GIAY_TO to mapOf(nk to W),
            // Việc nhà (XH5): như dời bàn thờ (việc trong nhà, có động chạm); sửa bếp kỵ Sát Chủ như việc nhà cửa, kê giường chỉ lưu ý.
            Purpose.DAT_BEP to mapOf(tn to W, nk to W, nt to W, dc to X, scd to X, kt to W),
            Purpose.KE_GIUONG to mapOf(tn to W, nk to W, nt to W, dc to X, scd to W, kt to W),
            Purpose.TOT_XAU_CHUNG to mapOf(
                tn to W, nk to W, nt to W, dc to W, sca to W, scd to W, kt to W, tt to W, tp to W,
            ),
        )
    }

    /**
     * Ngày kỵ v2 (chỉ có khi không ở chế độ 2.1.6): lưu ý để hiện tên ngày như ngày kỵ khác; tầng chặn ([PurposeRules]) hạ mức hoặc tránh hẳn.
     * Tứ Phế, Tứ Ly, Tứ Tuyệt: mọi việc; Bát Chuyên: cưới, đính hôn; Quy Kỵ: nhập trạch, đi xa, cưới; Thổ Phù: động thổ, sang cát.
     */
    private val V2_TABOO: Map<TabooDay, Set<Purpose>?> = mapOf(
        TabooDay.TU_PHE to null, TabooDay.TU_LY to null, TabooDay.TU_TUYET to null,
        TabooDay.BAT_CHUYEN to setOf(Purpose.CUOI_HOI, Purpose.DINH_HON),
        TabooDay.QUY_KY to setOf(Purpose.NHAP_TRACH, Purpose.XUAT_HANH, Purpose.CUOI_HOI),
        TabooDay.THO_PHU to setOf(Purpose.DONG_THO, Purpose.SANG_CAT),
    )

    /** Mức độ của ngày kỵ cho mục đích; không có trong mục đích → theo TOT_XAU_CHUNG. */
    fun tabooLevel(purpose: Purpose, taboo: TabooDay): IssueLevel? {
        if (taboo in V2_TABOO) return if (V2_TABOO[taboo]?.contains(purpose) != false) IssueLevel.WARN else null
        return tabooSeverity[purpose]?.get(taboo) ?: tabooSeverity.getValue(Purpose.TOT_XAU_CHUNG)[taboo]
    }

    // ---- Thái Tuế (ThaiTueService) ----
    const val THAI_TUE_REASON = "Ngày trùng Thái Tuế – dễ động mệnh khí, nên cân nhắc nếu là việc trọng đại"

    fun thaiTueLevel(purpose: Purpose): IssueLevel? = when (purpose) {
        Purpose.DONG_THO, Purpose.SANG_CAT, Purpose.YEM_TRAN -> IssueLevel.EXCLUDE
        Purpose.CUNG_SAO_GIAI_HAN, Purpose.CUU_MANG, Purpose.DANG_KY_GIAY_TO -> null
        else -> IssueLevel.WARN
    }

    // ---- Quan hệ địa chi (ChiRelationService) ----
    private fun pairs(vararg p: Pair<Chi, Chi>): Map<Chi, Chi> = (p.toList() + p.map { it.second to it.first }).toMap()

    private val LUC_HOP = pairs(Chi.TY to Chi.SUU, Chi.DAN to Chi.HOI, Chi.MAO to Chi.TUAT, Chi.THIN to Chi.DAU, Chi.TI to Chi.THAN, Chi.NGO to Chi.MUI)
    private val LUC_XUNG = pairs(Chi.TY to Chi.NGO, Chi.SUU to Chi.MUI, Chi.DAN to Chi.THAN, Chi.MAO to Chi.DAU, Chi.THIN to Chi.TUAT, Chi.TI to Chi.HOI)
    private val TUONG_HAI = pairs(Chi.TY to Chi.MUI, Chi.SUU to Chi.NGO, Chi.DAN to Chi.TI, Chi.MAO to Chi.THIN, Chi.THAN to Chi.HOI, Chi.DAU to Chi.TUAT)
    private val TUONG_PHA = pairs(Chi.TY to Chi.DAU, Chi.NGO to Chi.MAO, Chi.THIN to Chi.SUU, Chi.TUAT to Chi.MUI)
    private val TAM_HOP = listOf(
        setOf(Chi.THAN, Chi.TY, Chi.THIN), setOf(Chi.TI, Chi.DAU, Chi.SUU),
        setOf(Chi.DAN, Chi.NGO, Chi.TUAT), setOf(Chi.HOI, Chi.MAO, Chi.MUI),
    )
    private val TU_HINH = setOf(Chi.THIN, Chi.NGO, Chi.DAU, Chi.HOI)
    private val HINH_VO_AN = setOf(Chi.SUU, Chi.TUAT, Chi.MUI)
    private val HINH_VO_LE = pairs(Chi.TY to Chi.MAO)
    // Bảng một chiều của app cũ (Dần→Tỵ, Thân→Dậu) chỉ dùng ở chế độ cũ; mặc định đủ bộ Dần–Tỵ–Thân (C4).
    private val HINH_Y_THE_2X = mapOf(Chi.DAN to Chi.TI, Chi.THAN to Chi.DAU)
    private val HINH_VO_TRI = setOf(Chi.DAN, Chi.TI, Chi.THAN)

    private fun isTuongHinh(a: Chi, b: Chi): Boolean = a != b && (HINH_VO_LE[a] == b || (a in HINH_VO_AN && b in HINH_VO_AN) ||
        if (EngineMode.legacy2x) HINH_Y_THE_2X[a] == b else (a in HINH_VO_TRI && b in HINH_VO_TRI))

    /** Khóa quan hệ Chi ngày – Chi tuổi, đúng thứ tự ưu tiên của app cũ. */
    fun chiChiRelation(day: Chi, birth: Chi): String = when {
        day == birth -> if (day in TU_HINH) "Tự hình" else "Trùng (Đồng Chi)"
        TAM_HOP.any { day in it && birth in it } -> "Tam hợp"
        LUC_HOP[day] == birth -> "Lục hợp"
        LUC_XUNG[day] == birth -> "Lục xung"
        TUONG_HAI[day] == birth -> "Tương hại"
        isTuongHinh(day, birth) -> "Tương hình"
        TUONG_PHA[day] == birth -> "Tương phá"
        else -> "Trung bình (không xung, không hợp)"
    }

    // ---- Ngũ hành (NguHanhRelationService) ----
    private val NGU_HANH = setOf("Kim", "Mộc", "Thủy", "Hỏa", "Thổ")
    private val SINH = mapOf("Mộc" to "Hỏa", "Hỏa" to "Thổ", "Thổ" to "Kim", "Kim" to "Thủy", "Thủy" to "Mộc")
    private val KHAC = mapOf("Kim" to "Mộc", "Mộc" to "Thổ", "Thổ" to "Thủy", "Thủy" to "Hỏa", "Hỏa" to "Kim")

    fun isSinh(a: String, b: String) = a in NGU_HANH && b in NGU_HANH && SINH[a] == b
    fun isKhac(a: String, b: String) = a in NGU_HANH && b in NGU_HANH && KHAC[a] == b

    /** Quy đổi điểm → % bằng bảng (khóa dạng "1.0"), không có thì nội suy tuyến tính. */
    fun toPercent(table: Map<String, Double>, score: Double, min: Double = -2.0, max: Double = 2.0): Double =
        table[fixed1(score)] ?: table[score.toString()]
            ?: ((score.coerceIn(min, max) - min) / (max - min) * 100.0).coerceIn(0.0, 100.0)

    /** Giống Dart `toStringAsFixed(1)` cho các giá trị điểm (bội của 0.5). */
    fun fixed1(x: Double): String {
        val r = kotlin.math.round(x * 10).toLong()
        val sign = if (r < 0) "-" else ""
        val a = kotlin.math.abs(r)
        return "$sign${a / 10}.${a % 10}"
    }
}
