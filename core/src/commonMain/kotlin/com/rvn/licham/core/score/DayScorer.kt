package com.rvn.licham.core.score

import com.rvn.licham.core.calendar.CanChi
import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.SolarDate
import com.rvn.licham.core.data.Tables
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.DayInfo
import kotlinx.serialization.json.double
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive

/** Một vấn đề làm ngày xấu đi: ngày kỵ, trùng Thái Tuế, Lục xung với tuổi. */
data class ScoreIssue(val level: IssueLevel, val source: Source, val reason: String) {
    enum class Source { TABOO, THAI_TUE, VAN_KHI }
}

/** Đánh giá chung theo % (ngưỡng của bảng điểm ngày, khác ngưỡng màu của UI). */
enum class DayRating(val label: String) { RAT_TOT("Rất tốt"), TOT("Tốt"), TRUNG_BINH("Trung bình"), XAU("Xấu") }

data class DayScore(
    val purpose: Purpose,
    /** Điểm tổng thang [-2, 2]. */
    val score: Double,
    /** Điểm tổng 0..100 — số hiển thị cho người dùng. */
    val percentage: Double,
    val rating: DayRating,
    /** Điểm thành phần, thang [-2, 2]. */
    val vanKhi: Double,
    val catHung: Double,
    val star28: Double,
    val truc: Double,
    val issues: List<ScoreIssue>,
) {
    val isExcluded: Boolean get() = issues.any { it.level == IssueLevel.EXCLUDE }
}

/**
 * Chấm điểm ngày theo mục đích — tái hiện GoodBadDayService.calculateDayScore của app 2.1.6.
 * Giữ nguyên thứ tự phép tính để kết quả số học trùng khớp.
 */
object DayScorer {

    fun score(date: SolarDate, purpose: Purpose, birthDate: SolarDate? = null): DayScore =
        score(DayCalculator.of(date), purpose, birthDate)

    /** [applyRules]: false trả điểm chưa qua tầng chặn, trần xung tuổi (xem ngày cưới cần phân biệt xung nặng, nhẹ). */
    fun score(day: DayInfo, purpose: Purpose, birthDate: SolarDate? = null, applyRules: Boolean = true): DayScore {
        // v2: việc cúng lễ chỉ xét xung tuổi (Hiệp Kỷ quyển 33 "祭主止忌冲"): chấm như không có tuổi rồi áp trần xung tuổi.
        if (EngineMode.v2On && birthDate != null && purpose in PurposeRules.TE_TU) {
            val g = score(day, purpose, null, applyRules = false)
            return if (applyRules) PurposeRules.applyAge(PurposeRules.apply(g, day), day, birthDate) else g
        }
        val personalized = birthDate != null
        // Can chi năm sinh theo năm ÂM của ngày sinh.
        val birthYear: CanChi? = birthDate?.let {
            CanChiCalculator.year(LunarCalendar.solarToLunar(it).year)
        }
        val issues = mutableListOf<ScoreIssue>()

        // 1. Ngày kỵ
        for (t in day.taboos) {
            val level = ScoreRules.tabooLevel(purpose, t) ?: continue
            issues += ScoreIssue(level, ScoreIssue.Source.TABOO, "${t.label}: ${t.description}")
        }
        // 2. Thái Tuế (2.1.6 gọi ngày trùng chi tuổi là "Thái Tuế"; v2 bỏ: Thái Tuế là chi của năm, Hiệp Kỷ bác lệ kiêng ngày bản mệnh)
        if (!EngineMode.v2On && birthYear != null && day.canChiDay.chi == birthYear.chi) {
            ScoreRules.thaiTueLevel(purpose)?.let {
                issues += ScoreIssue(it, ScoreIssue.Source.THAI_TUE, "${ScoreRules.THAI_TUE_REASON} (${day.canChiDay.chi.label})")
            }
        }
        // 3. Vận khí
        val vanKhi = vanKhi(day, birthYear, purpose, issues)
        fun w(f: String) = if (EngineMode.v2On) EngineMode.weight(f, personalized) else ScoreRules.weight(purpose, f, personalized)
        val vanKhiW = vanKhi * w("VanKhi")
        // 4. Cát hung (Ngọc Hạp)
        val catHung = catHung(day, purpose)
        val catHungW = catHung * w("CatHung")
        // 5. 28 tú
        val tu = EngineMode.star28Score(purpose, day.star28.name, ScoreRules.purposeRating(ScoreRules.star28Ratings, purpose, day.star28.name, 0.0))
        val tuW = tu * w("28Tu")
        // 6. 12 trực
        val truc = EngineMode.trucScore(purpose, day.truc.label, ScoreRules.purposeRating(ScoreRules.trucRatings, purpose, day.truc.label, 0.0))
        val trucW = truc * w("12Truc")

        // 7–9. Tổng hợp
        val totalWeights = if (EngineMode.v2On) EngineMode.totalWeight(personalized) else ScoreRules.totalWeight(purpose, personalized)
        val total = vanKhiW + catHungW + tuW + trucW
        val normalized = if (totalWeights == 0.0) 0.0 else (total / (totalWeights * 2.0) * 2.0).coerceIn(-2.0, 2.0)
        val pct = (((normalized + 2.0) / 4.0 * 100.0) + (if (EngineMode.v2On) EngineMode.PURPOSE_SHIFT[purpose] ?: 0.0 else 0.0)).coerceIn(0.0, 100.0)
        val rating = ratingOf(pct)
        val raw = DayScore(purpose, normalized, pct, rating, vanKhi, catHung, tu, truc, issues)
        // v2: tầng chặn theo việc và trần xung tuổi nằm trong lõi (trước ở tầng app); 2.1.6 trả điểm thô.
        return if (EngineMode.v2On && applyRules) PurposeRules.applyAge(PurposeRules.apply(raw, day), day, birthDate) else raw
    }

    /** Mức theo điểm phần trăm; tầng chặn, trần xung tuổi hạ điểm thì tính lại mức theo đây (#25). */
    fun ratingOf(pct: Double): DayRating = when {
        pct >= 80 -> DayRating.RAT_TOT
        pct >= 60 -> DayRating.TOT
        pct >= 40 -> DayRating.TRUNG_BINH
        else -> DayRating.XAU
    }

    /** Vận khí thang [-2, 2]: Nội khí + Khí tháng (+ Can–Can, Chi–Chi, Nạp âm với tuổi). */
    private fun vanKhi(day: DayInfo, birth: CanChi?, purpose: Purpose, issues: MutableList<ScoreIssue>): Double {
        val r = ScoreRules
        val dayCan = day.canChiDay.can.label
        val dayChi = day.canChiDay.chi.label
        val canHanh = r.canToHanh.getValue(dayCan)
        val chiHanh = r.chiToHanh.getValue(dayChi)

        // Nội khí: quan hệ ngũ hành can–chi của ngày.
        val noiKhiKey = when {
            canHanh == chiHanh -> "Đồng hành"
            r.isSinh(chiHanh, canHanh) -> "Chi sinh Can"
            r.isSinh(canHanh, chiHanh) -> "Can sinh Chi"
            r.isKhac(chiHanh, canHanh) -> "Chi khắc Can"
            r.isKhac(canHanh, chiHanh) -> "Can khắc Chi"
            else -> "Không xác định"
        }
        val v2 = EngineMode.v2On
        val noiKhi = if (v2) EngineMode.noiKhiV2(noiKhiKey) else EngineMode.noiKhiScore(noiKhiKey, r.noiKhiScores[noiKhiKey] ?: 0.0)

        // Khí tháng: can ngày–can tháng + chi ngày–chi tháng.
        fun monthRelation(month: String, dayH: String) = when {
            r.isSinh(month, dayH) -> "Tháng sinh Ngày"
            month == dayH -> "Đồng hành"
            r.isSinh(dayH, month) -> "Ngày sinh Tháng"
            r.isKhac(month, dayH) -> "Tháng khắc Ngày"
            r.isKhac(dayH, month) -> "Ngày khắc Tháng"
            else -> "Trung tính"
        }
        val monthCanHanh = r.canToHanh.getValue(day.canChiMonth.can.label)
        val monthChiHanh = r.chiToHanh.getValue(day.canChiMonth.chi.label)
        var khiThang = 0.0
        khiThang += r.khiThangCanScores[monthRelation(monthCanHanh, canHanh)] ?: 0.0
        khiThang += r.khiThangChiScores[monthRelation(monthChiHanh, chiHanh)] ?: 0.0
        khiThang = r.fixed1(khiThang).toDouble() // app cũ làm tròn 1 chữ số qua chuỗi
        if (v2) khiThang = EngineMode.khiThangV2(day.canChiDay, day.tietMonth, canHanh, chiHanh)

        fun lin(x: Double) = (x.coerceIn(-2.0, 2.0) + 2.0) / 4.0 * 100.0
        val noiKhiPct = if (v2) lin(noiKhi) else r.toPercent(r.noiKhiPct, noiKhi)
        val khiThangPct = if (v2) lin(khiThang) else r.toPercent(r.khiThangPct, khiThang, -3.0, 3.0)

        val total: Double
        if (birth == null) {
            val w = if (v2) EngineMode.VAN_KHI_GENERAL else r.vanKhiWeightsGeneral
            total = (noiKhiPct * w.getValue("NoiKhi") + khiThangPct * w.getValue("KhiThang")).coerceIn(0.0, 100.0)
        } else {
            val canCan = if (!EngineMode.v2On) canCanScore(day.canChiDay, birth) else EngineMode.canCanScore(day.canChiDay.can, birth.can)
            val chiRel = r.chiChiRelation(day.canChiDay.chi, birth.chi)
            val chiChi = EngineMode.chiChiScore(chiRel, r.chiChiAgeScores[chiRel] ?: 0.0)
            val napAm = napAmScore(day.canChiDay, birth)
            val w = if (v2) EngineMode.VAN_KHI_PERSONAL else r.vanKhiWeightsPersonalized
            total = (
                noiKhiPct * w.getValue("NoiKhi") +
                    khiThangPct * w.getValue("KhiThang") +
                    (if (v2) lin(canCan) else r.toPercent(r.canCanPct, canCan)) * w.getValue("CanCan") +
                    r.toPercent(r.chiChiPct, chiChi) * w.getValue("ChiChi") +
                    r.toPercent(r.napAmPct, napAm) * w.getValue("NapAm")
                ).coerceIn(0.0, 100.0)

            // Chỉ Lục xung tạo vấn đề (app cũ đã bỏ Tương phá, Tương hại).
            if (chiRel == "Lục xung") {
                // Việc nhà (XH5) không có trong bảng 2.1.6: tránh ngày xung tuổi người nấu, vợ chồng như việc nhà cửa khác.
                when (r.chiChiRules[chiRel]?.get(purpose.code) ?: if (purpose in HomeChores.PURPOSES) "exclude" else "none") {
                    "exclude" -> IssueLevel.EXCLUDE
                    "warn" -> IssueLevel.WARN
                    else -> null
                }?.let {
                    issues += ScoreIssue(it, ScoreIssue.Source.VAN_KHI, "$chiRel với tuổi ($dayChi-${birth.chi.label}).")
                }
            }
        }
        return ((total / 100.0 * 4.0) - 2.0).coerceIn(-2.0, 2.0)
    }

    /**
     * Can ngày – can tuổi. Với "Hợp Hóa", app cũ kiểm tra điều kiện hóa thật bằng cách tách chuỗi
     * mô tả theo " hoặc " — cách tách này không bao giờ khớp nên luôn là hợp hóa giả.
     * Giữ nguyên để khớp điểm (docs/CONVENTIONS.md, mục Hợp hóa).
     */
    private fun canCanScore(day: CanChi, birth: CanChi): Double {
        val r = ScoreRules
        val rel = r.canCanRelations[day.can.label]?.jsonObject?.get(birth.can.label)?.jsonObject ?: return 0.0
        var score = rel["baseScore"]?.jsonPrimitive?.double ?: 0.0
        val relation = rel["relation"]?.jsonPrimitive?.content ?: "Bình Hòa"
        if (relation.startsWith("Hợp Hóa")) {
            val hoaKhi = rel["hoaKhi"]?.jsonPrimitive?.content
            val condition = rel["condition"]?.jsonPrimitive?.content
            if (hoaKhi != null && condition != null) {
                val conds = condition.lowercase().split(" hoặc ").map { it.trim() }
                val dayChiHanh = r.chiToHanh[day.chi.label]?.lowercase().orEmpty()
                val birthChiHanh = r.chiToHanh[birth.chi.label]?.lowercase().orEmpty()
                val trueHoa = (dayChiHanh.isNotEmpty() && conds.any { dayChiHanh.contains(it) }) ||
                    (birthChiHanh.isNotEmpty() && conds.any { birthChiHanh.contains(it) })
                if (!trueHoa) rel["fakeHợpScore"]?.jsonPrimitive?.double?.let { score = it }
            } else {
                val fallback = r.canCanRelations[day.can.label]?.jsonObject?.get(day.can.label)?.jsonObject
                score = if (fallback?.get("relation")?.jsonPrimitive?.content == "Bình Hòa") {
                    fallback["baseScore"]!!.jsonPrimitive.double
                } else {
                    0.0
                }
            }
        }
        return score
    }

    private fun napAmScore(day: CanChi, birth: CanChi): Double {
        val r = ScoreRules
        val dayHanh = Tables.napAm[day]?.element
        val birthHanh = Tables.napAm[birth]?.element
        val key = when {
            dayHanh == null || birthHanh == null -> "Trung bình (không xung, không hợp)"
            dayHanh == birthHanh -> "Đồng hành"
            r.isSinh(dayHanh, birthHanh) -> "Ngày sinh Tuổi"
            r.isSinh(birthHanh, dayHanh) -> "Tuổi sinh Ngày"
            r.isKhac(dayHanh, birthHanh) -> "Ngày khắc Tuổi"
            r.isKhac(birthHanh, dayHanh) -> "Tuổi khắc Ngày"
            else -> "Trung bình (không xung, không hợp)"
        }
        return r.napAmAgeScores[key] ?: 0.0
    }

    /** Cát hung thang [-2, 2] từ tổng điểm sao Ngọc Hạp, chuẩn hóa theo min/max của mục đích. */
    private fun catHung(day: DayInfo, purpose: Purpose): Double {
        val r = ScoreRules
        var x = 0.0
        if (EngineMode.v2On) {
            x = EngineMode.ngocHapSum(day.catTinh.map { it.name }, day.hungSat.map { it.name }, day.truc == com.rvn.licham.core.day.Truc.PHA) { n, isCat ->
                EngineMode.ngocHapScore(purpose, n, r.purposeRating(r.catHungStarRatings, purpose, n, if (isCat) 0.5 else -0.5))
            }
        } else for (s in day.catTinh) x += EngineMode.ngocHapScore(purpose, s.name, r.purposeRating(r.catHungStarRatings, purpose, s.name, 0.5))
        var hung = 0.0
        if (!EngineMode.v2On) for (s in day.hungSat) hung += EngineMode.ngocHapScore(purpose, s.name, r.purposeRating(r.catHungStarRatings, purpose, s.name, -0.5))
        x += hung
        // Sang cát: ngày Minh Phệ / Minh Phệ Đối là ngày nên dùng (Hiệp Kỷ quyển 5, 10).
        if (EngineMode.v2On && purpose == Purpose.SANG_CAT && day.canChiDay.label in PurposeRules.MINH_PHE) x += 1.5
        val minMax = (if (!EngineMode.v2On) null else EngineMode.CAT_HUNG_MIN_MAX[purpose.code]) ?: r.catHungMinMax[purpose.code] ?: r.catHungMinMax[Purpose.TOT_XAU_CHUNG.code]
        val xMin = minMax?.get("min") ?: -20.0
        val xMax = minMax?.get("max") ?: 20.0
        val absMin = kotlin.math.abs(xMin)
        var pct = if (x <= 0) {
            if (absMin > 0) ((x + absMin) / absMin) * 50.0 else 50.0
        } else {
            if (xMax > 0) (x / xMax) * 50.0 + 50.0 else 100.0
        }
        pct = pct.coerceIn(0.0, 100.0)
        return ((pct / 25.0) - 2.0).coerceIn(-2.0, 2.0)
    }
}
