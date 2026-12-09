package com.rvn.licham.core.score

import com.rvn.licham.core.day.DayInfo
import com.rvn.licham.core.day.TabooDay
import com.rvn.licham.core.day.Traditions

/**
 * Quy tắc riêng theo việc của Lịch Âm (tầng chặn). Chấm điểm v2 (28/11/2026) chuyển từ tầng app vào lõi: [DayScorer] áp khi
 * [EngineMode.v2On], nên mọi nơi gọi đều nhận điểm đã chặn; chế độ 2.1.6 vẫn trả điểm thô cho test vàng.
 * Rà soát 16/11/2026 (docs/design/good-days-v3): bộ chấm lõi coi Thụ Tử, Tam Nương, Nguyệt Kỵ… chỉ là lưu ý cho phần lớn việc,
 * nên vẫn ra ngày "Rất tốt" mà người xem lịch thấy sai ngay. Mọi màn (Home, Chi tiết ngày, Xem ngày tốt, Tiện ích) đi qua
 * [forPurpose] nên cùng một kết quả.
 *
 * - [Rule.avoidTaboos], [Rule.avoidStars]: ngày nên tránh hẳn cho việc này (thêm lỗi EXCLUDE).
 * - [Rule.capTaboos], [Rule.capStars], [Rule.capKhongMinh]: vẫn dùng được nhưng tối đa Bình thường.
 */
object PurposeRules {
    data class Rule(
        val avoidTaboos: Set<TabooDay> = emptySet(),
        val avoidStars: Set<String> = emptySet(),
        val capTaboos: Set<TabooDay> = emptySet(),
        val capStars: Set<String> = emptySet(),
        /** Xuất hành: ngày Khổng Minh xấu (Đạo Tặc, Kim Thổ, Thiên Tặc…) tối đa Bình thường. */
        val capKhongMinh: Boolean = false,
        /** Trực không hợp việc (cưới gả: Phá, Bế) tối đa Bình thường. */
        val capTruc: Set<com.rvn.licham.core.day.Truc> = emptySet(),
        /** Sao 28 tú lịch Việt ghi kỵ việc này: tối đa Bình thường. */
        val capStar28: Set<String> = emptySet(),
        /** Sao 28 tú làm việc này tối đa "Tốt" (không "Rất tốt"). */
        val capTotStar28: Set<String> = emptySet(),
        /** Chi ngày làm việc này tối đa "Tốt" (cưới: ngày Hợi, Bành Tổ "Hợi bất giá thú"). */
        val capTotChi: Set<com.rvn.licham.core.calendar.Chi> = emptySet(),
        /** Ngày kỵ làm việc này tối đa "Tốt" (cưới: Trùng Phục khi đã có sao Đức). */
        val capTotTaboos: Set<TabooDay> = emptySet(),
        /** Bành Tổ kiêng riêng việc này ([HomeChores.BANH_TO]: Bính không sửa bếp, Thân không kê giường): tối đa Bình thường. */
        val banhTo: HomeChores.BanhTo? = null,
    )

    /**
     * 28 tú kỵ cưới gả (bảng cưới hỏi −2): lịch Việt in rõ "kỵ cưới gả" cho các sao này, người xem ngày cưới để ý (thẩm định 28/11/2026,
     * docs/design/cham-diem-v2/REVIEW.md). Không tăng trọng số 28 tú chung vì Hiệp Kỷ không dùng 28 tú.
     */
    private val KY_CUOI_28 = setOf("Cang", "Đê", "Tâm", "Ngưu", "Hư", "Mão", "Chủy", "Sâm", "Quỷ", "Liễu", "Tinh", "Dực")

    private val TN = TabooDay.TAM_NUONG
    private val NK = TabooDay.NGUYET_KY
    private val TT = TabooDay.THU_TU
    private val TP = TabooDay.TRUNG_PHUC
    private val DC = TabooDay.DUONG_CONG_KY_NHAT
    private val KT = TabooDay.KIM_THAN_THAT_SAT

    /** "Tam Nương, Nguyệt Kỵ ra đi mất cả": tránh hẳn cho việc đi lại, làm ăn, nhà cửa. Thụ Tử: trăm sự đều kỵ. */
    private val CORE = setOf(TN, NK, TT)

    /**
     * Ngày trăm sự kỵ theo lịch xưa: đánh giá chung (và theo tuổi) tối đa "Bình thường" — mức "Tốt" nghĩa là "Thuận cho việc lớn",
     * mà đây đúng là những ngày kiêng việc lớn (chủ sản phẩm chốt 18/11/2026, CONVENTIONS O9). Trước đó 111/1.095 ngày
     * (2025–2027) loại này được "Tốt", "Rất tốt" và 77% tuần biểu đồ 14 ngày có ngày kỵ trong "3 ngày tốt nhất".
     */
    val BACH_SU: Set<TabooDay> = setOf(TT, TN, NK, DC)

    /**
     * Tầng chặn theo sách (chấm điểm v2, docs/design/cham-diem-v2, 28/11/2026): Nguyệt Phá (≡ trực Phá) kỵ mọi việc lớn, sao Đức gặp
     * Nguyệt Phá mất sức (Hiệp Kỷ quyển 10); Vãng Vong kỵ đi xa, nhậm chức, cưới gả, về nhà; Địa Tặc (天賊) kỵ đi xa, Đức không giải.
     */
    private const val NP = "Nguyệt Phá"
    private const val VV = "Vãng Vong (Thổ Kỵ)"
    private const val DT = "Địa Tặc"

    /** Tứ Phế, Tứ Ly, Tứ Tuyệt: "gặp Đức vẫn kỵ", mọi việc lớn tối đa Bình thường (trừ cầu an, cúng sao, giấy tờ). */
    private val HK_BIG = setOf(TabooDay.TU_PHE, TabooDay.TU_LY, TabooDay.TU_TUYET)
    private val SMALL = setOf(Purpose.CUU_MANG, Purpose.CUNG_SAO_GIAI_HAN, Purpose.DANG_KY_GIAY_TO)

    fun of(p: Purpose): Rule = base(p).let { r ->
        var cap = r.capTaboos
        var avoid = r.avoidTaboos
        if (p !in SMALL) cap = cap + HK_BIG
        if (p == Purpose.CUOI_HOI || p == Purpose.DINH_HON) cap = cap + TabooDay.BAT_CHUYEN
        if (p in setOf(Purpose.NHAP_TRACH, Purpose.XUAT_HANH)) cap = cap + TabooDay.QUY_KY
        if (p == Purpose.DONG_THO || p == Purpose.SANG_CAT) avoid = avoid + TabooDay.THO_PHU
        r.copy(capTaboos = cap, avoidTaboos = avoid)
    }

    private fun base(p: Purpose): Rule = when (p) {
        // Cưới gả: thêm Trùng Phục; Kim Thần Thất Sát, sao Ly Sàng, Không Phòng hạ còn Bình thường.
        // Cưới (research/hoa_giai_cuoi.md): Nguyệt Kỵ, Quy Kỵ, lục xung nhẹ, tự hình là "dùng được nếu…" (xử lý ở tầng xem ngày);
        // Kim Thần Thất Sát không có trong sách, bỏ trần.
        Purpose.CUOI_HOI -> Rule(
            avoidTaboos = setOf(TN, TT, TP), avoidStars = setOf(NP, VV), capStars = setOf("Ly Sàng", "Không Phòng"),
            capTruc = setOf(com.rvn.licham.core.day.Truc.PHA, com.rvn.licham.core.day.Truc.BE),
            capStar28 = KY_CUOI_28, capTotChi = setOf(com.rvn.licham.core.calendar.Chi.HOI),
        )
        Purpose.DINH_HON -> Rule(
            avoidTaboos = setOf(TN, TT, TP), avoidStars = setOf(NP, VV), capStars = setOf("Ly Sàng", "Không Phòng"),
            capTruc = setOf(com.rvn.licham.core.day.Truc.PHA, com.rvn.licham.core.day.Truc.BE), capTotStar28 = KY_CUOI_28,
        )
        Purpose.DONG_THO -> Rule(avoidTaboos = CORE, avoidStars = setOf("Thổ Phủ", "Thổ Cẩm", "Thổ Ôn (Thiên Cẩu)", NP))
        Purpose.NHAP_TRACH -> Rule(avoidTaboos = CORE, avoidStars = setOf("Thiên Hỏa", "Hỏa Tai", NP, VV))
        // Đại Hao luôn trùng trực Định: tránh hẳn thì mọi ngày Định đều "Nên tránh" dù bảng trực cho dương; chỉ hạ mức (thẩm định 28/11/2026).
        Purpose.KHAI_TRUONG -> Rule(avoidTaboos = CORE, avoidStars = setOf("Thiên Tặc", NP), capStars = setOf("Đại Hao (Tử khí, quan phú)"))
        Purpose.XUAT_HANH -> Rule(avoidTaboos = CORE + DC, avoidStars = setOf(NP, VV, DT), capKhongMinh = true)
        Purpose.MUA_XE -> Rule(avoidTaboos = CORE + DC, avoidStars = setOf(NP))
        Purpose.NHAN_CONG -> Rule(avoidTaboos = CORE, avoidStars = setOf(NP, VV))
        Purpose.KY_HOP_DONG, Purpose.MUA_NHA_DAT -> Rule(avoidTaboos = CORE, avoidStars = setOf(NP))
        // Sang cát (research/sang_cat.md, Hiệp Kỷ quyển 10, 11): tránh Thụ Tử, Tam Nương, Sát Chủ Âm, Tứ Phế, Nguyệt Phá, Trùng Phục/Tang
        // (gặp Đức, Xá, Lục Hợp thì chỉ hạ mức, xem [ruleFor]); Tứ Thời Đại Mộ (Ngũ Mộ) hạ mức. Thiên Cẩu sách chỉ kỵ cúng tế, không chặn.
        Purpose.SANG_CAT -> Rule(
            avoidTaboos = setOf(TT, TP, TN, TabooDay.SAT_CHU_AM, TabooDay.TU_PHE), avoidStars = setOf("Trùng Tang", NP),
            capTaboos = setOf(NK), capStars = setOf("Tứ Thời Đại Mộ"),
        )
        // Cầu an, làm phúc: không cấm ngày nào, chỉ hạ mức.
        Purpose.CUU_MANG -> Rule(capTaboos = setOf(TN, NK))
        // Việc chung: ngày trăm sự kỵ và ngày Nguyệt Phá tối đa Bình thường.
        Purpose.TOT_XAU_CHUNG -> Rule(capTaboos = BACH_SU, capStars = setOf(NP))
        // Cúng sao giải hạn, làm giấy tờ: Nguyệt Phá chỉ hạ mức (sách cho tế tự, giải trừ gặp Nguyệt Phá vẫn dùng được).
        Purpose.CUNG_SAO_GIAI_HAN, Purpose.DANG_KY_GIAY_TO -> Rule(avoidTaboos = setOf(TT, TN), capTaboos = setOf(NK), capStars = setOf(NP))
        // Việc nhà (XH5, xem HomeChores): Tam Nương, Thụ Tử, Nguyệt Phá tránh hẳn như việc thường; Nguyệt Kỵ hạ mức.
        // Bếp: Nguyệt Hỏa (Độc Hỏa) sách Việt ghi rõ "xấu làm bếp" nên tránh hẳn; Hỏa Tai (kỵ làm nhà, lợp nhà, bếp) hạ mức.
        // Giường: trực Bế (Hiệp Kỷ cấm kê giường), sao Ly Sàng hạ mức.
        Purpose.DAT_BEP -> Rule(
            avoidTaboos = setOf(TT, TN), avoidStars = setOf(NP, "Nguyệt Hỏa (Độc Hỏa)"), capTaboos = setOf(NK), capStars = setOf("Hỏa Tai"),
            banhTo = HomeChores.BANH_TO[Purpose.DAT_BEP],
        )
        Purpose.KE_GIUONG -> Rule(
            avoidTaboos = setOf(TT, TN), avoidStars = setOf(NP), capTaboos = setOf(NK), capStars = setOf("Ly Sàng"),
            capTruc = setOf(com.rvn.licham.core.day.Truc.BE), banhTo = HomeChores.BANH_TO[Purpose.KE_GIUONG],
        )
        // Tam Nương là ngày kỵ ai cũng biết: người xem coi là "nên tránh", không phải "cân nhắc" (rà soát 16/11/2026).
        else -> Rule(avoidTaboos = setOf(TT, TN), avoidStars = setOf(NP), capTaboos = setOf(NK))
    }

    /** Sao giải Phục nhật, Trùng nhật khi sang cát (HK10: gặp Đức, Xá, Lục Hợp thì "不忌"). */
    private val SANG_CAT_RELIEF = setOf("Thiên Đức", "Nguyệt Đức", "Thiên Đức Hợp", "Nguyệt Đức Hợp", "Thiên Xá", "Lục Hợp")

    /** Luật theo việc cho một ngày cụ thể: sang cát gặp Đức, Xá, Lục Hợp thì Trùng Phục, Trùng Tang chỉ hạ mức thay vì tránh hẳn. */
    fun ruleFor(p: Purpose, info: DayInfo): Rule {
        val r = of(p)
        if ((p == Purpose.CUOI_HOI || p == Purpose.DINH_HON) && hasVirtue(info)) {
            // Hiệp Kỷ quyển 10 "德可制煞": có Đức, Xá thì Trùng Phục chỉ tối đa Tốt; bỏ trần Ly Sàng, Không Phòng, ngày Hợi;
            // 28 tú kỵ cưới tối đa Tốt; trực Bế hết kỵ trừ tháng Dần, Thân, Tỵ, Hợi (research/hoa_giai_cuoi.md).
            val beOk = info.tietMonth !in setOf(1, 4, 7, 10)
            return r.copy(
                avoidTaboos = r.avoidTaboos - TP, capTotTaboos = r.capTotTaboos + TP,
                capStars = r.capStars - setOf("Ly Sàng", "Không Phòng"), capTotChi = emptySet(),
                capStar28 = emptySet(), capTotStar28 = r.capTotStar28 + r.capStar28,
                capTruc = if (beOk) r.capTruc - com.rvn.licham.core.day.Truc.BE else r.capTruc,
                // Bát Chuyên chỉ Thiên Nguyện giải được (Hiệp Kỷ quyển 10).
                capTaboos = if (info.catTinh.any { it.name == "Thiên Nguyện" }) r.capTaboos - TabooDay.BAT_CHUYEN else r.capTaboos,
            )
        }
        if (p != Purpose.SANG_CAT || info.catTinh.none { it.name in SANG_CAT_RELIEF }) return r
        return r.copy(avoidTaboos = r.avoidTaboos - TP, avoidStars = r.avoidStars - "Trùng Tang", capTaboos = r.capTaboos + TP, capStars = r.capStars + "Trùng Tang")
    }

    private val WOOD = setOf(com.rvn.licham.core.calendar.Chi.DAN, com.rvn.licham.core.calendar.Chi.MAO)
    private val METAL = setOf(com.rvn.licham.core.calendar.Chi.THAN, com.rvn.licham.core.calendar.Chi.DAU)
    private val FIRE = setOf(com.rvn.licham.core.calendar.Chi.TI, com.rvn.licham.core.calendar.Chi.NGO)
    private val WATER = setOf(com.rvn.licham.core.calendar.Chi.HOI, com.rvn.licham.core.calendar.Chi.TY)

    /** Việc cúng lễ: người chủ lễ chỉ kiêng ngày xung tuổi (Hiệp Kỷ quyển 33), không chấm phần tuổi. */
    val TE_TU = setOf(Purpose.CUNG_SAO_GIAI_HAN, Purpose.CUU_MANG, Purpose.LAP_BAN_THO, Purpose.DOI_BAN_THO)

    /** Sao Đức (Thiên Đức, Nguyệt Đức, hai Đức Hợp, Thiên Xá) có trong ngày. */
    fun hasVirtue(info: DayInfo): Boolean = info.catTinh.any { it.name in EngineMode.VIRTUE }

    /**
     * Cưới: xung tuổi nặng, không hóa giải (Hiệp Kỷ quyển 33): thiên khắc địa xung, hoặc "tây xung đông" (tuổi Dần, Mão gặp ngày Thân, Dậu),
     * "bắc xung nam" (tuổi Tỵ, Ngọ gặp ngày Hợi, Tý). Xung nhẹ (chiều ngược lại, Thổ xung Thổ) dùng được nếu chọn giờ hợp tuổi.
     */
    fun heavyClash(info: DayInfo, birthYear: Int): Boolean {
        val y = com.rvn.licham.core.calendar.CanChiCalculator.year(birthYear)
        val d = info.canChiDay
        if ((d.chi.ordinal - y.chi.ordinal).mod(12) != 6) return false
        if ((d.can.ordinal / 2 + 2).mod(5) == y.can.ordinal / 2) return true
        return (y.chi in WOOD && d.chi in METAL) || (y.chi in FIRE && d.chi in WATER)
    }

    /** Minh Phệ (an táng) và Minh Phệ Đối (mở mộ, đào đất), bảng Hiệp Kỷ quyển 5 đã sửa Thông Thư: ngày nên dùng cho sang cát. */
    val MINH_PHE: Set<String> = setOf(
        "Canh Ngọ", "Nhâm Ngọ", "Giáp Ngọ", "Bính Ngọ", "Nhâm Thân", "Giáp Thân", "Bính Thân", "Canh Thân",
        "Ất Dậu", "Đinh Dậu", "Kỷ Dậu", "Tân Dậu", "Quý Dậu",
        "Canh Tý", "Nhâm Tý", "Bính Tý", "Nhâm Dần", "Giáp Dần", "Bính Dần", "Canh Dần", "Ất Mão", "Đinh Mão", "Tân Mão", "Quý Mão",
    )

    /**
     * Sang cát (Hiệp Kỷ quyển 33: an táng lấy tuổi người mất, người đứng lễ chỉ kỵ xung): quan hệ nặng của ngày với một tuổi, hoặc null.
     * Người mất: chi xung kèm can khắc (thiên khắc địa xung), cùng can (thiên tỷ địa xung) hoặc nạp âm ngày khắc mệnh. Người đứng lễ: thiên khắc địa xung.
     */
    fun sangCatHeavyClash(info: DayInfo, birthYear: Int, deceased: Boolean): String? {
        val y = com.rvn.licham.core.calendar.CanChiCalculator.year(birthYear)
        val d = info.canChiDay
        if ((d.chi.ordinal - y.chi.ordinal).mod(12) != 6) return null
        val de = d.can.ordinal / 2; val be = y.can.ordinal / 2
        if ((de + 2).mod(5) == be) return "thiên khắc địa xung"
        if (!deceased) return null
        if (d.can == y.can) return "thiên tỷ địa xung"
        val dn = com.rvn.licham.core.data.Tables.napAm[d]?.element; val bn = com.rvn.licham.core.data.Tables.napAm[y]?.element
        if (dn != null && bn != null && ScoreRules.isKhac(dn, bn)) return "nạp âm ngày khắc mệnh, lại xung"
        return null
    }

    /**
     * Lưu ý không nêu cho việc này (vẫn tính vào điểm): Kim Thần Thất Sát chỉ kỵ động thổ, xây sửa, mồ mả; Sát Chủ Âm chỉ kỵ
     * mai táng; Trùng Phục chỉ kỵ cưới hỏi, động thổ, khai trương, an táng. Nêu cho mọi việc thì gần nửa số ngày Tốt của khai trương, xuất hành có "Lưu ý" không liên quan.
     */
    fun quiet(p: Purpose): Set<TabooDay> = buildSet {
        // Sửa bếp có thể đục tường, xây bệ (xây sửa nhỏ) nên vẫn nêu.
        if (p !in setOf(Purpose.DONG_THO, Purpose.NHAP_TRACH, Purpose.YEM_TRAN, Purpose.SANG_CAT, Purpose.DAT_BEP)) add(KT)
        if (p != Purpose.SANG_CAT) add(TabooDay.SAT_CHU_AM)
        // Trùng Phục: sách ghi kỵ cưới hỏi, động thổ, khai trương, an táng.
        if (p !in setOf(Purpose.CUOI_HOI, Purpose.DINH_HON, Purpose.DONG_THO, Purpose.KHAI_TRUONG, Purpose.SANG_CAT)) add(TP)
    }

    /** Lý do bị hạ còn Bình thường (rỗng nếu không bị hạ). */
    fun capReasons(purpose: Purpose, info: DayInfo): List<String> {
        val r = ruleFor(purpose, info)
        return buildList {
            info.taboos.filter { it in r.capTaboos }.forEach { add(it.label) }
            info.hungSat.filter { it.name in r.capStars }.forEach { add("sao ${com.rvn.licham.core.data.StarNames.display(it.name)}") }
            if (r.capKhongMinh) Traditions.xuatHanh(info.xuatHanh)?.takeIf { it.rating == "Xấu" }?.let { add("ngày ${it.name} (Khổng Minh)") }
            if (info.truc in r.capTruc) add("trực ${info.truc.label}")
            if (info.star28.name in r.capStar28) add("sao ${info.star28.name} (28 tú)")
            r.banhTo?.takeIf { b -> info.canChiDay.can == b.can || info.canChiDay.chi == b.chi }?.let { b ->
                add("ngày ${if (b.can != null) info.canChiDay.can.label else info.canChiDay.chi.label} (${b.text})")
            }
        }
    }

    /** Lý do bị giữ tối đa "Tốt" (rỗng nếu không). */
    fun capTotReasons(purpose: Purpose, info: DayInfo): List<String> {
        val r = ruleFor(purpose, info)
        return buildList {
            if (info.star28.name in r.capTotStar28) add("sao ${info.star28.name} (28 tú)")
            if (info.canChiDay.chi in r.capTotChi) add("ngày ${info.canChiDay.chi.label} (Bành Tổ: kỵ cưới gả)")
            info.taboos.filter { it in r.capTotTaboos }.forEach { add(it.label) }
        }
    }

    /** Bốn chi tự hình: ngày cùng chi với tuổi (Thìn, Ngọ, Dậu, Hợi) không hợp việc lớn của người đó. */
    private val SELF_PUNISH = setOf(com.rvn.licham.core.calendar.Chi.THIN, com.rvn.licham.core.calendar.Chi.NGO, com.rvn.licham.core.calendar.Chi.DAU, com.rvn.licham.core.calendar.Chi.HOI)

    /**
     * Cưới gả: ngày tự hình với tuổi chú rể hoặc cô dâu tối đa Bình thường. Trả về lý do (vd. "trùng tuổi cô dâu (Dậu)") hoặc null.
     * [persons] là (vai, năm sinh âm).
     */
    fun selfPunish(purpose: Purpose, info: DayInfo, persons: List<Pair<String, Int>>): String? {
        if (purpose != Purpose.CUOI_HOI && purpose != Purpose.DINH_HON) return null
        val chi = info.canChiDay.chi
        if (chi !in SELF_PUNISH) return null
        val who = persons.firstOrNull { com.rvn.licham.core.calendar.CanChiCalculator.year(it.second).chi == chi } ?: return null
        return "trùng tuổi ${who.first.lowercase().ifEmpty { "người xem" }} (${chi.label})"
    }

    /** Tên ngày kỵ / sao xấu làm ngày bị tránh hẳn cho việc này. */
    fun avoidNames(purpose: Purpose, info: DayInfo): List<String> {
        val r = ruleFor(purpose, info)
        return info.taboos.filter { it in r.avoidTaboos }.map { it.label } + info.hungSat.filter { it.name in r.avoidStars }.map { it.name }
    }

    /**
     * Ngày lục xung với tuổi (kể cả thiên khắc địa xung): tối đa "Cân nhắc" cho mọi việc của người đó — quy tắc của thầy tử vi,
     * chủ sản phẩm chốt áp cho cả app 18/11/2026. Lời giải thích đã có sẵn trong lỗi "Lục xung với tuổi" của [DayScorer].
     */
    fun ageClash(info: DayInfo, birth: com.rvn.licham.core.calendar.SolarDate): Boolean {
        val year = com.rvn.licham.core.calendar.LunarCalendar.solarToLunar(birth).year
        return com.rvn.licham.core.score.AgeCompatibility.of(info, year).chiRelation == "Lục xung"
    }

    /**
     * Tuổi [birthYear] (năm âm) có trong bảng tuổi xung của ngày ([com.rvn.licham.core.data.Tables.ageConflict], khóa listAgeConflict),
     * đúng bảng màn Chi tiết ngày hiện ở dòng "Tuổi xung". Bảng có cả tuổi cùng chi bị can ngày khắc (vd. ngày Tân Hợi xung tuổi Ất Hợi).
     */
    fun tableClash(info: DayInfo, birthYear: Int): Boolean {
        val label = com.rvn.licham.core.calendar.CanChiCalculator.year(birthYear).label
        return com.rvn.licham.core.data.Tables.ageConflict[info.canChiDay].orEmpty().split(',').any { it.trim() == label }
    }

    /** Điểm cao nhất của mức "Cân nhắc" (mức Cân nhắc là 30–39). */
    const val CLASH_CAP = 39.0

    /**
     * Tuổi [birthYear] (năm âm) xung ngày theo luật chung của app: lục xung, hoặc có tên trong bảng tuổi xung của ngày ([tableClash]).
     * Trang Hôm nay, Chi tiết ngày, Xem ngày, dải 2 tuần dùng chung điều kiện này (F-HN-1: trước đây Home chỉ xét lục xung nên
     * 6/12/2026 Giáp Dần thành "hợp tuổi nhất" với Canh Ngọ, trong khi Canh Ngọ có tên trong bảng tuổi xung của ngày).
     */
    fun clashesAge(info: DayInfo, birthYear: Int): Boolean =
        com.rvn.licham.core.score.AgeCompatibility.of(info, birthYear).chiRelation == "Lục xung" || tableClash(info, birthYear)

    /**
     * Ngày xung tuổi (lục xung hoặc bảng tuổi xung): tối đa "Cân nhắc". Lục xung thêm lời "Lục xung với tuổi" nếu bảng chưa có.
     * Bảng tuổi xung mà không lục xung (vd. ngày Giáp Dần, tuổi Canh Ngọ) chỉ hạ trần, không thêm lời: màn Xem ngày tự thêm lời
     * "Xung tuổi theo bảng" (GoodDays.withTable), lời theo tuổi ở Home và Chi tiết ngày nêu rõ "nằm trong bảng tuổi xung".
     */
    fun applyAge(s: DayScore, info: DayInfo, birth: com.rvn.licham.core.calendar.SolarDate?): DayScore {
        if (birth == null) return s
        if (!ageClash(info, birth)) {
            val year = com.rvn.licham.core.calendar.LunarCalendar.solarToLunar(birth).year
            if (!tableClash(info, year) || s.percentage <= CLASH_CAP) return s
            return s.copy(percentage = CLASH_CAP, rating = DayScorer.ratingOf(CLASH_CAP))
        }
        val pct = minOf(s.percentage, CLASH_CAP)
        // Việc cúng lễ chấm không theo tuổi, và việc mà bảng không đặt lỗi lục xung: thêm lời giải thích để màn hiện vì sao ngày bị hạ (#25).
        // Mức lưu ý, không phải tránh hẳn: trần Cân nhắc đã đủ, không đổi danh sách ngày nên tránh.
        val explained = s.issues.any { it.source == ScoreIssue.Source.VAN_KHI && it.reason.startsWith("Lục xung") }
        val birthChi = com.rvn.licham.core.calendar.CanChiCalculator.year(com.rvn.licham.core.calendar.LunarCalendar.solarToLunar(birth).year).chi.label
        val issues = if (explained) s.issues
        else s.issues + ScoreIssue(IssueLevel.WARN, ScoreIssue.Source.VAN_KHI, "Lục xung với tuổi (${info.canChiDay.chi.label}-$birthChi).")
        return s.copy(percentage = pct, rating = DayScorer.ratingOf(pct), issues = issues)
    }

    fun apply(s: DayScore, info: DayInfo): DayScore {
        val r = ruleFor(s.purpose, info)
        val taboos = info.taboos.filter { it in r.avoidTaboos }
        val stars = info.hungSat.filter { it.name in r.avoidStars }
        var issues = s.issues
        if (taboos.isNotEmpty() || stars.isNotEmpty()) {
            issues = issues.filterNot { iss -> iss.level == IssueLevel.WARN && taboos.any { iss.reason.startsWith(it.label) } } +
                taboos.filter { t -> s.issues.none { it.level == IssueLevel.EXCLUDE && it.reason.startsWith(t.label) } }
                    .map { ScoreIssue(IssueLevel.EXCLUDE, ScoreIssue.Source.TABOO, "${it.label}: ${it.description}") } +
                stars.filter { st -> issues.none { it.level == IssueLevel.EXCLUDE && it.reason.startsWith(st.name) } }
                    .map { ScoreIssue(IssueLevel.EXCLUDE, ScoreIssue.Source.TABOO, "${it.name}: ${it.description}") }
        }
        val pct = when {
            capReasons(s.purpose, info).isNotEmpty() -> minOf(s.percentage, 59.0)
            capTotReasons(s.purpose, info).isNotEmpty() -> minOf(s.percentage, 69.0)
            else -> s.percentage
        }
        return s.copy(issues = issues, percentage = pct, rating = DayScorer.ratingOf(pct))
    }
}
