package com.rvn.licham.core.score

import com.rvn.licham.core.calendar.Can
import com.rvn.licham.core.calendar.CanChi
import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.data.Tables

/**
 * Xem tuổi hợp (vợ chồng, làm ăn) và chọn tuổi xông đất.
 *
 * Mỗi tiêu chí cho 3 mức: hợp (2), bình hòa (1), khắc / xung (0). Không hiện số cho người dùng:
 * tổng điểm chỉ dùng để quy ra mức chữ (quy tắc chủ sản phẩm).
 *
 * Xem tuổi (5 tiêu chí, như app 2.x): mệnh nạp âm, thiên can, địa chi, cung phi Bát trạch, ngũ hành cung phi.
 * Khác app 2.x: bảng thiên can đủ 5 cặp hợp (Giáp–Kỷ, Ất–Canh, Bính–Tân, Đinh–Nhâm, Mậu–Quý) và 4 cặp xung
 * (Giáp–Canh, Ất–Tân, Bính–Nhâm, Đinh–Quý), xét hai chiều như nhau; ngũ hành và địa chi cũng xét hai chiều.
 *
 * Xông đất (6 tiêu chí): can, chi, mệnh của người xông so với gia chủ và so với năm mới; hợp gia chủ là chính (tính gấp đôi).
 * Người có chi lục xung với gia chủ hoặc với năm thì xếp "nên tránh".
 */
object TuoiHop {
    enum class Level(val points: Int) { HOP(2), BINH(1), KHAC(0) }

    /** Một tiêu chí: [name] "Mệnh", "Thiên can"…; [detail] "Lộ Bàng Thổ và Kiếm Phong Kim"; [relation] "Thổ sinh Kim". */
    data class Criterion(val name: String, val detail: String, val relation: String, val level: Level)

    /** 5 mức chữ cho hai người. */
    enum class Grade(val label: String) { RAT_HOP("Rất hợp"), HOP("Hợp"), BINH_THUONG("Bình thường"), IT_HOP("Ít hợp"), CHUA_HOP("Chưa hợp") }

    data class Person(val year: Int, val male: Boolean) {
        val canChi: CanChi get() = CanChiCalculator.year(year)
        val napAm get() = Tables.napAm.getValue(canChi)
        val cung get() = PersonalFacts.cungPhi(year, male)
        val cungElement: String get() = CUNG_ELEMENT.getValue(cung.name)
    }

    data class PairResult(val a: Person, val b: Person, val criteria: List<Criterion>, val grade: Grade) {
        val good get() = criteria.filter { it.level == Level.HOP }
        val bad get() = criteria.filter { it.level == Level.KHAC }
    }

    val CUNG_ELEMENT = mapOf(
        "Khảm" to "Thủy", "Ly" to "Hỏa", "Chấn" to "Mộc", "Tốn" to "Mộc",
        "Càn" to "Kim", "Đoài" to "Kim", "Khôn" to "Thổ", "Cấn" to "Thổ",
    )

    // ---- thiên can ----
    private val CAN_HOP = mapOf(
        setOf(Can.GIAP, Can.KY) to "Thổ", setOf(Can.AT, Can.CANH) to "Kim", setOf(Can.BINH, Can.TAN) to "Thủy",
        setOf(Can.DINH, Can.NHAM) to "Mộc", setOf(Can.MAU, Can.QUY) to "Hỏa",
    )
    private val CAN_XUNG = setOf(setOf(Can.GIAP, Can.CANH), setOf(Can.AT, Can.TAN), setOf(Can.BINH, Can.NHAM), setOf(Can.DINH, Can.QUY))

    fun canCriterion(a: Can, b: Can): Criterion {
        val key = setOf(a, b)
        val detail = "${a.label} và ${b.label}"
        return when {
            CAN_HOP[key] != null -> Criterion("Thiên can", detail, "${a.label} – ${b.label} tương hợp (hóa ${CAN_HOP[key]})", Level.HOP)
            key in CAN_XUNG -> Criterion("Thiên can", detail, "${a.label} – ${b.label} tương xung", Level.KHAC)
            else -> Criterion("Thiên can", detail, "Bình hòa", Level.BINH)
        }
    }

    /** Hành của thiên can: Giáp Ất Mộc, Bính Đinh Hỏa, Mậu Kỷ Thổ, Canh Tân Kim, Nhâm Quý Thủy. */
    fun canElement(c: Can): String = listOf("Mộc", "Hỏa", "Thổ", "Kim", "Thủy")[c.ordinal / 2]

    /**
     * Cặp can khắc nhau mà app xếp bình hòa (cùng âm dương, ngoài 4 cặp tương xung): Giáp–Mậu, Ất–Kỷ, Bính–Canh, Đinh–Tân,
     * Mậu–Nhâm, Kỷ–Quý. Đây là chỗ các phái khác nhau: phần đông chỉ tính 4 cặp xung; có sách coi mọi cặp can khắc là tương khắc.
     * Trả về (can khắc, can bị khắc), null nếu không phải cặp này.
     */
    fun canKhac(a: Can, b: Can): Pair<Can, Can>? {
        // Chỉ cặp cùng âm dương (thiên can tương khắc theo sách: Giáp khắc Mậu…); cặp khác âm dương như Ất–Mậu ít nơi coi là khắc.
        if (canCriterion(a, b).level != Level.BINH || a == b || a.ordinal % 2 != b.ordinal % 2) return null
        val ea = canElement(a); val eb = canElement(b)
        return when {
            ScoreRules.isKhac(ea, eb) -> a to b
            ScoreRules.isKhac(eb, ea) -> b to a
            else -> null
        }
    }

    /** Cho tầng giao diện (ScoreRules là internal): quan hệ hai chi ("Tương hại"…), hành sinh, hành khắc. */
    fun chiRelation(a: com.rvn.licham.core.calendar.Chi, b: com.rvn.licham.core.calendar.Chi): String = ScoreRules.chiChiRelation(a, b)
    fun sinh(a: String, b: String): Boolean = ScoreRules.isSinh(a, b)
    fun khac(a: String, b: String): Boolean = ScoreRules.isKhac(a, b)

    // ---- địa chi: xét hai chiều (bảng tương hình của app cũ một chiều) ----
    private val CHI_BAD = setOf("Lục xung", "Tương hại", "Tương hình", "Tương phá", "Tự hình")

    fun chiCriterion(a: CanChi, b: CanChi): Criterion {
        val r1 = ScoreRules.chiChiRelation(a.chi, b.chi)
        val r2 = ScoreRules.chiChiRelation(b.chi, a.chi)
        val rel = if (r1.startsWith("Trung bình")) r2 else r1
        val detail = "${a.chi.label} và ${b.chi.label}"
        return when {
            rel == "Tam hợp" || rel == "Lục hợp" -> Criterion("Địa chi", detail, "${a.chi.label} – ${b.chi.label} ${rel.lowercase()}", Level.HOP)
            rel in CHI_BAD -> Criterion("Địa chi", detail, "${a.chi.label} – ${b.chi.label} ${rel.lowercase()}", Level.KHAC)
            rel.startsWith("Trùng") -> Criterion("Địa chi", detail, "Cùng tuổi ${a.chi.label}", Level.BINH)
            else -> Criterion("Địa chi", detail, "Bình hòa", Level.BINH)
        }
    }

    /**
     * Cùng hành theo câu dân gian: lưỡng Thổ thành sơn, lưỡng Thủy thành giang, lưỡng Mộc thành lâm (hợp);
     * lưỡng Kim Kim khuyết, lưỡng Hỏa Hỏa diệt (chưa hợp).
     */
    val SAME_ELEMENT = mapOf(
        "Thổ" to ("lưỡng Thổ thành sơn" to Level.HOP), "Thủy" to ("lưỡng Thủy thành giang" to Level.HOP),
        "Mộc" to ("lưỡng Mộc thành lâm" to Level.HOP), "Kim" to ("lưỡng Kim Kim khuyết" to Level.KHAC),
        "Hỏa" to ("lưỡng Hỏa Hỏa diệt" to Level.KHAC),
    )

    private fun sameElement(name: String, detail: String, e: String): Criterion {
        val (saying, level) = SAME_ELEMENT[e] ?: ("" to Level.BINH)
        return Criterion(name, detail, "Cùng hành $e" + if (saying.isNotEmpty()) " ($saying)" else "", level)
    }

    // ---- ngũ hành: tương sinh (chiều nào cũng được) hợp; cùng hành theo câu dân gian; tương khắc khắc ----
    fun elementCriterion(name: String, detail: String, ea: String, eb: String): Criterion = when {
        ScoreRules.isSinh(ea, eb) -> Criterion(name, detail, "$ea sinh $eb", Level.HOP)
        ScoreRules.isSinh(eb, ea) -> Criterion(name, detail, "$eb sinh $ea", Level.HOP)
        ea == eb -> sameElement(name, detail, ea)
        ScoreRules.isKhac(ea, eb) -> Criterion(name, detail, "$ea khắc $eb", Level.KHAC)
        ScoreRules.isKhac(eb, ea) -> Criterion(name, detail, "$eb khắc $ea", Level.KHAC)
        else -> Criterion(name, detail, "Bình hòa", Level.BINH)
    }

    // ---- cung phi Bát trạch: sao của cung người này đặt ở hướng cung người kia (đối xứng) ----
    fun cungCriterion(a: Person, b: Person): Criterion {
        val ca = a.cung.name; val cb = b.cung.name
        val star = BatTrach.star(ca, BatTrach.TRIGRAMS.indexOf(cb))
        val detail = "$ca và $cb"
        return Criterion("Cung phi", detail, "${star.label} (${star.meaning})", if (star.good) Level.HOP else Level.KHAC)
    }

    /** Hai người (vợ chồng hoặc làm ăn). */
    fun pair(a: Person, b: Person): PairResult {
        val c = listOf(
            elementCriterion("Mệnh", "${a.napAm.name} và ${b.napAm.name}", a.napAm.element, b.napAm.element),
            canCriterion(a.canChi.can, b.canChi.can),
            chiCriterion(a.canChi, b.canChi),
            cungCriterion(a, b),
            elementCriterion("Hành của cung", "${a.cung.name} (${a.cungElement}) và ${b.cung.name} (${b.cungElement})", a.cungElement, b.cungElement),
        )
        val pts = c.sumOf { it.level.points }
        val grade = when {
            pts >= 9 -> Grade.RAT_HOP
            pts >= 7 -> Grade.HOP
            pts >= 5 -> Grade.BINH_THUONG
            pts >= 3 -> Grade.IT_HOP
            else -> Grade.CHUA_HOP
        }
        return PairResult(a, b, c, grade)
    }

    // ---------------------------------------------------------------- xông đất

    enum class XongGrade(val label: String) { RAT_HOP("Rất hợp"), HOP("Hợp"), BINH_THUONG("Bình thường"), IT_HOP("Ít hợp"), NEN_TRANH("Nên tránh") }

    data class XongResult(
        val year: Int, val canChi: CanChi, val ageMu: Int,
        val withHost: List<Criterion>, val withYear: List<Criterion>, val grade: XongGrade,
        val hostCanChi: CanChi, val yearCanChi: CanChi,
        /** Chỗ các sách khác nhau (người năm tuổi xông năm tuổi, can khắc can gia chủ): lời "tùy sách" cho người dùng. */
        val tuySach: List<String> = emptyList(),
    ) {
        val hostPoints: Int get() = withHost.sumOf { it.level.points }
        val yearPoints: Int get() = withYear.sumOf { it.level.points }
        /** Điểm để xếp (không hiện): hợp gia chủ tính gấp đôi hợp năm; mỗi chỗ tùy sách lùi một bậc. */
        val score: Int get() = 2 * hostPoints + yearPoints - tuySach.size
        val napAm get() = Tables.napAm.getValue(canChi)
    }

    /**
     * Mệnh người xông với mệnh gia chủ: người xông sinh gia chủ (sinh nhập) là hợp; gia chủ sinh người xông
     * (sinh xuất) chỉ bình hòa; khắc nhau là chưa hợp.
     */
    private fun hostElement(guestName: String, hostName: String, g: String, h: String): Criterion {
        val detail = "$guestName và $hostName"
        return when {
            ScoreRules.isSinh(g, h) -> Criterion("Mệnh", detail, "Mệnh người xông ($g) sinh mệnh gia chủ ($h)", Level.HOP)
            ScoreRules.isSinh(h, g) -> Criterion("Mệnh", detail, "Mệnh gia chủ ($h) sinh mệnh người xông ($g)", Level.BINH)
            g == h -> sameElement("Mệnh", detail, g)
            ScoreRules.isKhac(g, h) -> Criterion("Mệnh", detail, "$g khắc $h", Level.KHAC)
            ScoreRules.isKhac(h, g) -> Criterion("Mệnh", detail, "$h khắc $g", Level.KHAC)
            else -> Criterion("Mệnh", detail, "Bình hòa", Level.BINH)
        }
    }

    /**
     * Một người xông đất năm âm [lunarYear] cho gia chủ sinh năm [host]. Hợp gia chủ là chính: điểm với gia chủ tính gấp đôi
     * điểm với năm; "Hợp" phải được ít nhất 4/6 với gia chủ và chi không khắc chi gia chủ, "Rất hợp" phải hợp chi gia chủ.
     * Chỗ các sách khác nhau (năm tuổi, can khắc) ghi vào [XongResult.tuySach]; trong cùng mức, tuổi vướng tùy sách xếp sau
     * tuổi không vướng gì ([xongCandidates]).
     */
    fun xong(candidate: Int, host: Int, lunarYear: Int): XongResult {
        val cc = CanChiCalculator.year(candidate)
        val hc = CanChiCalculator.year(host)
        val yc = CanChiCalculator.year(lunarYear)
        val na = Tables.napAm.getValue(cc); val nh = Tables.napAm.getValue(hc); val ny = Tables.napAm.getValue(yc)
        // Thứ tự như Xem tuổi: mệnh, thiên can, địa chi.
        val withHost = listOf(
            hostElement(na.name, nh.name, na.element, nh.element),
            canCriterion(cc.can, hc.can), chiCriterion(cc, hc),
        )
        val withYear = listOf(
            elementCriterion("Mệnh", "${na.name} và năm ${ny.name}", na.element, ny.element),
            canCriterion(cc.can, yc.can), chiCriterion(cc, yc),
        )
        val tuySach = buildList {
            if (cc.chi == yc.chi) add("Tuổi ${cc.chi.label} xông năm ${yc.chi.label} là năm tuổi: có sách kiêng, có sách cho là bình thường.")
            canKhac(cc.can, hc.can)?.let { (k, b) ->
                add(
                    if (k == cc.can) "Can ${k.label} khắc can ${b.label} của gia chủ: phần đông sách không tính, có sách kiêng."
                    else "Can ${k.label} của gia chủ khắc can ${b.label}: phần đông sách không tính, có sách kiêng.",
                )
            }
        }
        val xung = ScoreRules.chiChiRelation(cc.chi, hc.chi) == "Lục xung" || ScoreRules.chiChiRelation(cc.chi, yc.chi) == "Lục xung"
        val h = withHost.sumOf { it.level.points }
        val score = 2 * h + withYear.sumOf { it.level.points } - tuySach.size
        val hostChi = withHost[2].level
        val grade = when {
            xung -> XongGrade.NEN_TRANH
            hostChi == Level.HOP && h >= 5 && score >= 14 -> XongGrade.RAT_HOP
            hostChi != Level.KHAC && h >= 4 && score >= 10 -> XongGrade.HOP
            score >= 8 -> XongGrade.BINH_THUONG
            else -> XongGrade.IT_HOP
        }
        return XongResult(candidate, cc, lunarYear - candidate + 1, withHost, withYear, grade, hc, yc, tuySach)
    }

    /**
     * Lý do hợp của một tuổi xông đất bằng lời dễ hiểu, mạnh nhất trước: hợp chi gia chủ, hợp can gia chủ, mệnh sinh mệnh
     * gia chủ, rồi hợp với năm. Không hợp điều nào thì một câu "không xung".
     */
    fun xongReasons(r: XongResult): List<String> {
        val (hm, hcan, hz) = r.withHost
        val (ym, ycan, yz) = r.withYear
        val g = r.canChi; val h = r.hostCanChi; val y = r.yearCanChi
        fun chiRel(k: Criterion) = if (k.relation.endsWith("tam hợp")) "Tam hợp" else "Lục hợp"
        val ge = Tables.napAm.getValue(g).element; val he = Tables.napAm.getValue(h).element
        val out = mutableListOf<String>()
        if (hz.level == Level.HOP) out += "${chiRel(hz)} tuổi ${h.chi.label} của gia chủ"
        if (hcan.level == Level.HOP) out += "Can ${g.can.label} hợp can ${h.can.label} của gia chủ"
        if (hm.level == Level.HOP) out += if (ge == he) "Cùng mệnh $ge với gia chủ" else "Mệnh $ge sinh mệnh $he của gia chủ"
        if (yz.level == Level.HOP) out += "${chiRel(yz)} năm ${y.chi.label}"
        if (ycan.level == Level.HOP) out += "Can ${g.can.label} hợp can ${y.can.label} của năm"
        if (ym.level == Level.HOP) out += "Mệnh $ge hợp năm ${y.label}"
        return out.ifEmpty { listOf("Không xung gia chủ, không xung năm mới") }
    }

    /**
     * Dòng nhỏ trên thẻ tuổi khi vướng chỗ các sách khác nhau: "Năm tuổi, tùy sách", "Can Bính khắc Canh, tùy sách";
     * null khi không vướng gì. Lời đủ ở [XongResult.tuySach] (bảng chi tiết).
     */
    fun xongTuySachTag(r: XongResult): String? {
        val namTuoi = r.canChi.chi == r.yearCanChi.chi
        val khac = canKhac(r.canChi.can, r.hostCanChi.can)
        return when {
            namTuoi && khac != null -> "Năm tuổi, can khắc, tùy sách"
            namTuoi -> "Năm tuổi, tùy sách"
            khac != null -> "Can ${khac.first.label} khắc ${khac.second.label}, tùy sách"
            else -> null
        }
    }

    /**
     * Các tuổi xông đất cho gia chủ [host] năm âm [lunarYear], tuổi mụ từ [minAge] đến [maxAge]
     * (người đã trưởng thành, còn khỏe). Xếp tốt trước; cùng mức thì tuổi không vướng tùy sách trước (đúng lời dặn "xếp những tuổi
     * này sau"), rồi điểm cao trước, hợp gia chủ hơn trước, người 25–55 tuổi, gần tuổi 40.
     */
    /** Chi lục xung với [chi] (Ngọ → Tý): tuổi nên tránh xông đất. */
    fun xungOf(chi: com.rvn.licham.core.calendar.Chi): com.rvn.licham.core.calendar.Chi =
        com.rvn.licham.core.calendar.Chi.entries.first { ScoreRules.chiChiRelation(it, chi) == "Lục xung" }

    /** Nhóm tuổi để gợi ý người dễ mời: 18–35, 36–55, 56–70 tuổi mụ. */
    val AGE_BANDS = listOf(18..35, 36..55, 56..70)

    fun xongCandidates(host: Int, lunarYear: Int, minAge: Int = 18, maxAge: Int = 70): List<XongResult> =
        (lunarYear - maxAge + 1..lunarYear - minAge + 1).map { xong(it, host, lunarYear) }
            .sortedWith(compareBy({ it.grade.ordinal }, { it.tuySach.isNotEmpty() }, { -it.score }, { -it.hostPoints }, { if (it.ageMu in 25..55) 0 else 1 }, { kotlin.math.abs(it.ageMu - 40) }))
}
