package com.rvn.licham.core.score

import com.rvn.licham.core.calendar.Can
import com.rvn.licham.core.calendar.CanChi
import com.rvn.licham.core.calendar.Chi
import kotlin.concurrent.Volatile

/**
 * Chế độ engine. Mặc định dùng công thức đã sửa (chủ sản phẩm chốt 20/11/2026, docs/CONVENTIONS.md mục C1–C5):
 * C1 trực đổi ngay trong ngày giao tiết; C2 Thiên Xá, Âm Thác, Dương Thác chỉ ở đúng ngày can chi; C3 nội khí: chi khắc can
 * (phạt nhật) xấu, can khắc chi (chế nhật) trung bình; C4 tương hình đủ bộ Dần–Tỵ–Thân, bỏ cặp sai Thân–Dậu;
 * C5 điểm 28 tú (đánh giá chung) theo đúng tính chất sao; C6 sao tháng, ngày kỵ theo tháng tra theo tháng tiết khí (thần trực theo tháng âm);
 * C7 tháng trọng không có Thiên Đức, Thiên Đức Hợp (Hiệp Kỷ Biện Phương Thư).
 * [legacy2x] = true tái hiện đúng app Flutter 2.1.6, chỉ để test vàng đối chiếu (golden/out) chạy được.
 */
object EngineMode {
    @Volatile var legacy2x: Boolean = false

    /** C2: Thiên Xá theo mùa (tháng tiết khí 1–3 Mậu Dần, 4–6 Giáp Ngọ, 7–9 Mậu Thân, 10–12 Giáp Tý). */
    private val THIEN_XA = listOf(CanChi(Can.MAU, Chi.DAN), CanChi(Can.GIAP, Chi.NGO), CanChi(Can.MAU, Chi.THAN), CanChi(Can.GIAP, Chi.TY))

    /** C2: Dương Thác, Âm Thác theo tháng (tiết khí) 1–12. */
    private val DUONG_THAC = listOf(
        CanChi(Can.GIAP, Chi.DAN), CanChi(Can.AT, Chi.MAO), CanChi(Can.GIAP, Chi.THIN), CanChi(Can.DINH, Chi.TI), CanChi(Can.BINH, Chi.NGO), CanChi(Can.DINH, Chi.MUI),
        CanChi(Can.CANH, Chi.THAN), CanChi(Can.TAN, Chi.DAU), CanChi(Can.CANH, Chi.TUAT), CanChi(Can.QUY, Chi.HOI), CanChi(Can.NHAM, Chi.TY), CanChi(Can.QUY, Chi.SUU),
    )
    private val AM_THAC = listOf(
        CanChi(Can.CANH, Chi.TUAT), CanChi(Can.TAN, Chi.DAU), CanChi(Can.CANH, Chi.THAN), CanChi(Can.DINH, Chi.MUI), CanChi(Can.BINH, Chi.NGO), CanChi(Can.DINH, Chi.TI),
        CanChi(Can.GIAP, Chi.THIN), CanChi(Can.AT, Chi.MAO), CanChi(Can.GIAP, Chi.DAN), CanChi(Can.QUY, Chi.SUU), CanChi(Can.NHAM, Chi.TY), CanChi(Can.QUY, Chi.HOI),
    )

    /**
     * C2: bảng Ngọc Hạp của app cũ lưu ba sao này theo can và theo chi riêng nên ngày nào trùng can hoặc chi cũng được gán.
     * Giữ sao khi đúng ngày can chi của sao.
     */
    fun keepNgocHap(name: String, day: CanChi, month: Int): Boolean {
        if (legacy2x) return true
        val m = (month - 1).mod(12)
        return when (name) {
            // C7: tháng trọng (2, 5, 8, 11) Thiên Đức ở phương quẻ Khôn, Càn, Cấn, Tốn nên không có ngày Thiên Đức, Thiên Đức Hợp
            // (Hiệp Kỷ Biện Phương Thư quyển 5: "四仲之月天徳居四維故無合也"; bảng cũ ghi chi Thân, Hợi, Dần, Tỵ và hợp Tý, Dần, Hợi, Thân).
            "Thiên Đức", "Thiên Đức Hợp" -> month !in setOf(2, 5, 8, 11)
            "Thiên Xá" -> day == THIEN_XA[m / 3]
            "Dương Thác" -> day == DUONG_THAC[m]
            "Âm Thác" -> day == AM_THAC[m]
            else -> true
        }
    }

    /** C3: điểm nội khí. Bảng cũ: Can khắc Chi −2, Chi khắc Can −1 (ngược với lịch cổ). */
    fun noiKhiScore(key: String, legacyScore: Double): Double = if (legacy2x) legacyScore else when (key) {
        "Chi khắc Can" -> -2.0 // phạt nhật
        "Can khắc Chi" -> 0.0 // chế nhật
        else -> legacyScore
    }

    /** C2: ngày Thiên Xá theo mùa của tháng tiết khí (xuân Mậu Dần, hạ Giáp Ngọ, thu Mậu Thân, đông Giáp Tý); chế độ 2.1.6 không thêm. */
    fun isThienXa(day: CanChi, month: Int): Boolean = !legacy2x && day == THIEN_XA[(month - 1).mod(12) / 3]

    /** Thiên Nguyện theo tháng tiết khí 1–12 (Hiệp Kỷ quyển 5): Ất Hợi, Giáp Tuất, Ất Dậu, Bính Thân, Đinh Mùi, Mậu Ngọ, Kỷ Tỵ, Canh Thìn, Tân Mão, Nhâm Dần, Quý Sửu, Giáp Tý. */
    private val THIEN_NGUYEN = listOf(
        CanChi(Can.AT, Chi.HOI), CanChi(Can.GIAP, Chi.TUAT), CanChi(Can.AT, Chi.DAU), CanChi(Can.BINH, Chi.THAN), CanChi(Can.DINH, Chi.MUI), CanChi(Can.MAU, Chi.NGO),
        CanChi(Can.KY, Chi.TI), CanChi(Can.CANH, Chi.THIN), CanChi(Can.TAN, Chi.MAO), CanChi(Can.NHAM, Chi.DAN), CanChi(Can.QUY, Chi.SUU), CanChi(Can.GIAP, Chi.TY),
    )

    /** v2: ngày Thiên Nguyện (không có ở bảng 2.1.6). */
    fun isThienNguyen(day: CanChi, month: Int): Boolean = !legacy2x && day == THIEN_NGUYEN[(month - 1).mod(12)]

    /** C5: điểm 28 tú. Bảng cũ cho Vĩ, Cơ, Thất, Sâm, Tỉnh điểm âm, Tinh điểm dương, trái với tính chất sao; Giác hợp cưới hỏi. */
    private val STAR28_FIX: Map<String, Map<String, Double>> = mapOf(
        "TOT_XAU_CHUNG" to mapOf("Vĩ" to 2.0, "Cơ" to 1.5, "Thất" to 1.5, "Sâm" to 1.0, "Tỉnh" to 1.5, "Tinh" to -1.5),
        "CUOI_HOI" to mapOf("Giác" to 1.5),
    )

    fun star28Score(purpose: Purpose, star: String, legacyScore: Double): Double {
        if (legacy2x) return legacyScore
        // v2 bước 1: 18 bảng theo việc còn sao đảo dấu như bảng chung trước C5 (docs/design/cham-diem-v2).
        if (useV2) (HomeChores.star28(purpose, star) ?: ScoreFixesV2.STAR28_FULL[purpose.code]?.get(star))?.let { return it }
        return STAR28_FIX[purpose.code]?.get(star)
            // Mục đích không có bảng riêng cho sao này thì dùng điểm chung đã sửa (giống cách engine rơi về TOT_XAU_CHUNG).
            ?: if (ScoreRules.star28Ratings[purpose.code]?.containsKey(star) != true) STAR28_FIX["TOT_XAU_CHUNG"]?.get(star) ?: legacyScore else legacyScore
    }

    /**
     * v2: ngưỡng chuẩn hóa Cát hung = phân vị 1% và 99% của tổng điểm sao trong ngày (cách tính v2: bỏ sao gắn trực, cơ chế Đức),
     * đo trên mọi ngày 1900–2100. Bảng 2.1.6 lấy cực trị nên điểm Cát hung bị nén về giữa; ngày vượt hai đầu chạm ±2.
     */
    val CAT_HUNG_MIN_MAX: Map<String, Map<String, Double>> = mapOf(
        "TOT_XAU_CHUNG" to mapOf("min" to -9.0, "max" to 7.0),
        "KHAI_TRUONG" to mapOf("min" to -7.5, "max" to 8.0),
        "CUOI_HOI" to mapOf("min" to -9.5, "max" to 7.0),
        "MUA_NHA_DAT" to mapOf("min" to -6.5, "max" to 8.0),
        "DONG_THO" to mapOf("min" to -10.5, "max" to 6.5),
        "NHAP_TRACH" to mapOf("min" to -8.5, "max" to 7.5),
        "XUAT_HANH" to mapOf("min" to -7.0, "max" to 8.0),
        "KY_HOP_DONG" to mapOf("min" to -7.5, "max" to 7.5),
        "DINH_HON" to mapOf("min" to -8.0, "max" to 7.0),
        "SANG_CAT" to mapOf("min" to -9.5, "max" to 7.0),
        "DOI_BAN_THO" to mapOf("min" to -7.25, "max" to 8.0),
        "LAP_BAN_THO" to mapOf("min" to -7.5, "max" to 8.0),
        "CUNG_SAO_GIAI_HAN" to mapOf("min" to -6.0, "max" to 8.5),
        "YEM_TRAN" to mapOf("min" to -8.0, "max" to 7.25),
        "CUU_MANG" to mapOf("min" to -5.0, "max" to 9.0),
        "MUA_XE" to mapOf("min" to -6.5, "max" to 7.5),
        "THI_CU" to mapOf("min" to -6.0, "max" to 7.0),
        "NHAN_CONG" to mapOf("min" to -7.0, "max" to 8.25),
        "DANG_KY_GIAY_TO" to mapOf("min" to -6.5, "max" to 7.0),
        // Việc nhà (XH5): đo cùng cách trên bảng điểm của [HomeChores].
        "DAT_BEP" to mapOf("min" to -9.0, "max" to 7.0),
        "KE_GIUONG" to mapOf("min" to -9.0, "max" to 7.0),
    )

    /**
     * Cân chỉnh theo việc (28/11/2026): cúng sao giải hạn, cầu an ít điều kiêng nên ra ngày Tốt quá dễ (29,7%, 37,7% số ngày 2025–2027
     * so với 22% của việc chung). Trừ bớt điểm để còn khoảng 25%, 28% (cầu an vẫn nhỉnh hơn vì là việc ít kiêng nhất).
     */
    val PURPOSE_SHIFT: Map<Purpose, Double> = mapOf(Purpose.CUNG_SAO_GIAI_HAN to -3.0, Purpose.CUU_MANG to -5.0)

    /** Bật các sửa của chấm điểm v2 (docs/design/cham-diem-v2). Tắt để đo trước/sau; [legacy2x] luôn tắt v2. */
    @Volatile var v2: Boolean = true
    private val useV2 get() = !legacy2x && v2

    /** v2 bước 1: điểm trực theo việc đã sửa theo Hiệp Kỷ và lời trực của app (`TrucLore`). */
    fun trucScore(purpose: Purpose, truc: String, legacyScore: Double): Double =
        if (!useV2) legacyScore else HomeChores.truc(purpose, truc) ?: ScoreFixesV2.TRUC_FULL[purpose.code]?.get(truc) ?: legacyScore

    /** v2 bước 1: điểm sao Ngọc Hạp theo việc (sao chuyên kỵ bị nới, sao phạt ở việc không kỵ, Thiên Xá, sao cát giả). */
    fun ngocHapScore(purpose: Purpose, star: String, legacyScore: Double): Double =
        if (!useV2) legacyScore
        // Thiên Nguyện: bậc thượng cát cùng Đức, Xá (HK10), chủ cưới gả, nạp tài.
        else if (star == "Thiên Nguyện") when (purpose) { Purpose.CUOI_HOI, Purpose.DINH_HON -> 2.0; Purpose.TOT_XAU_CHUNG, Purpose.KHAI_TRUONG, Purpose.KY_HOP_DONG -> 1.5; else -> 1.0 }
        else HomeChores.ngocHap(purpose, star) ?: ScoreFixesV2.NGOC_HAP_FULL[purpose.code]?.get(star) ?: legacyScore

    /**
     * v2 bước 1: Can ngày – can tuổi theo thập thần (Hiệp Kỷ quyển 33, mục 論相主): ngũ hợp +2 (đủ 5 cặp, hai chiều); tỷ kiên +1,5;
     * chính ấn +1,5; thiên ấn +0,5; thực, thương −0,5; kiếp tài −1; thất sát −2; quan, tài không hợp 0.
     * Bảng 2.1.6 chỉ có 3/5 cặp ngũ hợp (Ất–Canh, Đinh–Nhâm bị −2), đồng can 0, kiếp tài +1.
     */
    internal val v2On: Boolean get() = useV2

    fun canCanScore(day: Can, birth: Can): Double {
        val d = day.ordinal; val b = birth.ordinal
        val de = d / 2; val be = b / 2 // hành: 0 Mộc, 1 Hỏa, 2 Thổ, 3 Kim, 4 Thủy
        val samePolarity = d % 2 == b % 2
        if ((d - b).mod(10) == 5) return 2.0 // ngũ hợp: Giáp–Kỷ, Ất–Canh, Bính–Tân, Đinh–Nhâm, Mậu–Quý
        return when {
            de == be -> if (samePolarity) 1.5 else -1.0
            (de + 1).mod(5) == be -> if (samePolarity) 0.5 else 1.5 // ngày sinh tuổi: ấn
            (be + 1).mod(5) == de -> -0.5 // tuổi sinh ngày: thực, thương
            (de + 2).mod(5) == be -> if (samePolarity) -2.0 else 0.0 // ngày khắc tuổi: thất sát / chính quan
            else -> 0.0 // tuổi khắc ngày: tài
        }
    }

    /**
     * v2 bước 1: Chi ngày – chi tuổi. Với tuổi chủ, lục hợp hơn tam hợp (Hiệp Kỷ quyển 33); trùng chi không phải phạm Thái Tuế (sách bác lệ
     * kiêng ngày bản mệnh) nên 0; tương hại −1, tương phá −0,5 (sách không đặt hình, hại, phá giữa ngày và tuổi thành quy tắc).
     */
    fun chiChiScore(relation: String, legacyScore: Double): Double = if (!useV2) legacyScore else when (relation) {
        "Lục hợp" -> 2.0
        "Tam hợp" -> 1.5
        "Trùng (Đồng Chi)" -> 0.0
        "Tương hại" -> -1.0
        "Tương phá" -> -0.5
        else -> legacyScore
    }

    // ───────── Chấm điểm v2 bước 2: cấu trúc (docs/design/cham-diem-v2) ─────────

    /**
     * Sao Ngọc Hạp luôn trùng đúng một trực (đo 1950–2049): Thiên Phú, Lộc Khố, Quả Tú, Thổ Ôn ≡ Mãn; Thiên Hỷ, Cô Thần ≡ Thành;
     * Nguyệt Phá ≡ Phá; Sinh Khí ≡ Khai; Thổ Phủ ≡ Kiến; Tiểu Hao ≡ Bình; Địa Phá ≡ Thu; Đại Hao ≡ Định; Tam Hợp ≡ Định hoặc Thành.
     * Hiệp Kỷ chấm nên/kỵ theo trực đã gồm các thần này, nên bảng trực mang phần đó; các sao vẫn hiển thị nhưng không cộng vào Cát hung.
     */
    val TRUC_BOUND = setOf(
        "Thiên Phú (Trực Mãn)", "Lộc Khố", "Quả Tú", "Thổ Ôn (Thiên Cẩu)", "Thiên Hỷ", "Cô Thần", "Nguyệt Phá", "Sinh Khí",
        "Thổ Phủ", "Tiểu Hao", "Địa Phá", "Đại Hao (Tử khí, quan phú)", "Tam Hợp",
    )

    /** Hai sao cùng vị trí, cùng nghĩa: chỉ tính một lần (lấy sao nặng hơn). */
    val SAME_STAR = listOf(
        setOf("Thiên Hỏa", "Thiên Ngục"),
        // Cùng gốc Ngũ Hư (五虛) của sách; Ngũ Hư, Tứ Thời Cô Quả luôn nằm trong ngày Hoang Vu (thẩm định 28/11/2026).
        setOf("Hoang Vu", "Ngũ Hư", "Tứ Thời Cô Quả"),
    )

    /** Sao Đức (Hiệp Kỷ quyển 10: thượng cát, chế được hung bậc trung): Thiên Đức, Nguyệt Đức, hai Đức Hợp, Thiên Xá. */
    val VIRTUE = setOf("Thiên Đức", "Nguyệt Đức", "Thiên Đức Hợp", "Nguyệt Đức Hợp", "Thiên Xá", "Thiên Nguyện")

    /** Hung gặp Đức thì hết kỵ (HK10 "不忌"): Cửu Không, Ngũ Hư, Trùng Phục, Trùng Tang (chặn sang cát vẫn giữ ở PurposeRules). */
    val VIRTUE_CLEARS = setOf("Cửu Không", "Ngũ Hư", "Hoang Vu", "Tứ Thời Cô Quả", "Trùng Phục", "Trùng Tang")

    /** Hung gặp Đức thì giảm một nửa (giải một phần): Nguyệt Yếm, Nguyệt Hư, Nguyệt Hình, Phi Ma Sát, Thiên Hỏa/Thiên Ngục, Kiếp Sát. */
    val VIRTUE_HALVES = setOf("Nguyệt Yếm Đại Họa", "Nguyệt Hư (Nguyệt Sát)", "Nguyệt Hình", "Phi Ma Sát (Tai Sát)", "Thiên Hỏa", "Thiên Ngục", "Kiếp Sát")

    /**
     * Tổng điểm sao Ngọc Hạp v2: bỏ sao gắn trực, tính một lần sao trùng, có Đức (trừ ngày trực Phá: "德神臨此失力") thì
     * hung bậc trung hết hoặc giảm nửa.
     */
    fun ngocHapSum(cat: List<String>, hung: List<String>, trucPha: Boolean, rating: (String, Boolean) -> Double): Double {
        val c = cat.filter { it !in TRUC_BOUND }
        var h = hung.filter { it !in TRUC_BOUND }
        for (g in SAME_STAR) {
            val hit = h.filter { it in g }
            if (hit.size > 1) { val keep = hit.minBy { rating(it, false) }; h = h.filter { it !in g } + keep }
        }
        val virtue = !trucPha && c.any { it in VIRTUE }
        var x = c.sumOf { rating(it, true) }
        for (n in h) {
            val v = rating(n, false)
            x += if (virtue && n in VIRTUE_CLEARS) 0.0 else if (virtue && n in VIRTUE_HALVES) v / 2 else v
        }
        return x
    }

    /** Trọng số v2, giống nhau cho mọi việc (việc khác nhau ở bảng điểm, tầng chặn). Vận khí gồm Khí tháng, Nội khí và khi có tuổi là phần Tuổi. */
    private val WEIGHTS_GENERAL = mapOf("CatHung" to 4.0, "28Tu" to 1.0, "12Truc" to 2.0, "VanKhi" to 2.0)
    private val WEIGHTS_PERSONAL = mapOf("CatHung" to 3.5, "28Tu" to 0.75, "12Truc" to 1.75, "VanKhi" to 4.0)
    fun weight(factor: String, personalized: Boolean): Double = (if (personalized) WEIGHTS_PERSONAL else WEIGHTS_GENERAL).getValue(factor)
    fun totalWeight(personalized: Boolean): Double = (if (personalized) WEIGHTS_PERSONAL else WEIGHTS_GENERAL).values.sum()

    /**
     * Tỷ phần trong Vận khí. Chung: Khí tháng 0,75 (= 1,5/2), Nội khí 0,25 (= 0,5/2). Theo tuổi (Vận khí 4 = Khí tháng 1,25 + Nội khí 0,25 +
     * Tuổi 2,5; Tuổi = Chi 50%, Can 30%, Nạp âm 20%).
     */
    val VAN_KHI_GENERAL = mapOf("NoiKhi" to 0.25, "KhiThang" to 0.75)
    val VAN_KHI_PERSONAL = mapOf("NoiKhi" to 0.0625, "KhiThang" to 0.3125, "ChiChi" to 0.3125, "CanCan" to 0.1875, "NapAm" to 0.125)

    /** Nội khí v2 (lịch Việt, Hoài Nam Tử): Bảo (can sinh chi) 2, Nghĩa (chi sinh can) 2, Chuyên (đồng hành) 1, Chế (can khắc chi) 0,5, Phạt (chi khắc can) −2. */
    fun noiKhiV2(key: String): Double = when (key) {
        "Can sinh Chi", "Chi sinh Can" -> 2.0
        "Đồng hành" -> 1.0
        "Can khắc Chi" -> 0.5
        "Chi khắc Can" -> -2.0
        else -> 0.0
    }

    private val HANH = mapOf("Mộc" to 0, "Hỏa" to 1, "Thổ" to 2, "Kim" to 3, "Thủy" to 4)

    /** Hành của lệnh tháng theo tháng tiết khí (1 = Dần): Dần Mão Mộc, Tỵ Ngọ Hỏa, Thân Dậu Kim, Hợi Tý Thủy, Thìn Tuất Sửu Mùi Thổ. */
    private fun lenh(tietMonth: Int): Int = when (tietMonth) { 1, 2 -> 0; 4, 5 -> 1; 7, 8 -> 3; 10, 11 -> 4; else -> 2 }

    /** Vượng +2, tướng +2, hưu 0, tù −1,5, tử −2 của một hành so với lệnh. */
    private fun vuongTuong(h: Int, l: Int): Double = when {
        h == l -> 2.0
        (l + 1).mod(5) == h -> 2.0 // lệnh sinh: tướng
        (h + 1).mod(5) == l -> 0.0 // sinh lệnh: hưu
        (h + 2).mod(5) == l -> -1.5 // khắc lệnh: tù
        else -> -2.0 // lệnh khắc: tử
    }

    private val LOC = mapOf(Can.GIAP to 1, Can.AT to 2, Can.BINH to 4, Can.DINH to 5, Can.CANH to 7, Can.TAN to 8, Can.NHAM to 10, Can.QUY to 11)

    /**
     * Khí tháng v2 (Hiệp Kỷ quyển 34, 用日法): vượng tướng của can (nặng, 0,65) và chi (0,35) ngày theo lệnh tháng tiết khí;
     * can đắc lệnh đắc lộc (Giáp–Dần, Ất–Mão, Bính–Tỵ, Đinh–Ngọ, Canh–Thân, Tân–Dậu, Nhâm–Hợi, Quý–Tý) thêm 0,5. Thang −2..2.
     */
    fun khiThangV2(day: CanChi, tietMonth: Int, canHanh: String, chiHanh: String): Double {
        val l = lenh(tietMonth)
        var x = 0.65 * vuongTuong(HANH.getValue(canHanh), l) + 0.35 * vuongTuong(HANH.getValue(chiHanh), l)
        if (LOC[day.can] == tietMonth) x += 0.5
        return x.coerceIn(-2.0, 2.0)
    }
}
