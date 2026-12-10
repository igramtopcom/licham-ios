package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.events.UserEvent
import com.rvn.licham.core.events.nextJd

/** Một cách đọc của chỗ cần chọn: [label] hiện cho người dùng, [text] điền vào bài, [extra] các ô thêm đi kèm. */
data class PrayerOption(val label: String, val text: String, val extra: Map<String, String> = emptyMap())

/** Chỗ trong bài cần chọn ([ask] hỏi ngay trong bài); [fallback] -1 = không đoán thay (bố mẹ còn hay đã khuất). */
data class PrayerChoice(val key: String, val hint: String, val ask: String, val options: List<PrayerOption>, val fallback: Int)

/** Một ô điền của bài: ô chữ ([choice] null) hoặc ô chọn. [aboutDeceased] = về người mất, không lưu vào kho chung. */
data class PrayerInput(val key: String, val label: String, val hint: String, val optional: Boolean, val aboutDeceased: Boolean, val choice: PrayerChoice?)

/**
 * Điền thông tin bài khấn cho iOS (PersonalizeSheet, VanKhanStore.values Android): ô cần nhập, lựa chọn, người được giỗ,
 * ngày mất, ngày tiên thường. App lưu giá trị (chữ cho ô chữ, chỉ số cho ô chọn) và gọi [values] để có bộ giá trị đọc bài.
 */
object PrayerFill {
    val AUTO_FIELDS = setOf("ngay_am_lich", "nam_am_lich", "nam_cu", "nam_moi", "ngay_duong", "dip_gio")
    val OPTIONAL_FIELDS = setOf("phap_danh", "mo_tang")
    /** Ô về người mất: không vào kho chung (giỗ bố không tự điền sang giỗ mẹ). */
    val PRIVATE_FIELDS = setOf("ten_nguoi_mat", "ngay_mat", "mo_tang")

    private val HINTS = mapOf(
        "ten_nguoi_khan" to "Người đứng khấn. Nên ghi đủ họ tên.",
        "dia_chi" to "Nhiều nhà khấn đến phường / xã là đủ.",
        "ho_gia_dinh" to "Họ của dòng tộc được thờ trên ban thờ nhà mình (VD: Nguyễn).",
        "mo_tang" to "Không bắt buộc.", "phap_danh" to "Không bắt buộc.",
        "nha_moi" to "Địa chỉ ngôi nhà vừa dọn đến.",
        "ten_nguoi_mat" to "Chọn danh xưng rồi ghi họ tên, VD: Nguyễn Văn Bình.",
        "ngay_mat" to "VD: 16 tháng Mười năm Bính Thân.",
    )

    val CHOICES: List<PrayerChoice> = listOf(
        PrayerChoice(
            "bo_me", "Bố mẹ đã khuất thì kính lạy Hiển khảo, Hiển tỷ. Bố mẹ còn thì kính lạy Tổ khảo, Tổ tỷ.", "Bố mẹ của người khấn còn hay đã khuất?",
            listOf(
                PrayerOption("Bố mẹ đã khuất", "Hiển khảo, Hiển tỷ"), PrayerOption("Bố đã khuất", "Tổ khảo, Tổ tỷ, Hiển khảo"),
                PrayerOption("Mẹ đã khuất", "Tổ khảo, Tổ tỷ, Hiển tỷ"), PrayerOption("Bố mẹ còn", "Tổ khảo, Tổ tỷ"),
            ),
            -1,
        ),
        PrayerChoice(
            "noi_le", "", "Đi lễ ở chùa, đền hay phủ?",
            listOf(
                PrayerOption("Chùa", "chùa", mapOf("noi_le_kinh" to "")),
                PrayerOption("Đền", "đền", mapOf("noi_le_kinh" to "Con kính lạy Thánh Mẫu, Đức Ông, Đức Thánh Trần.")),
                PrayerOption("Phủ", "phủ", mapOf("noi_le_kinh" to "Con kính lạy Thánh Mẫu, Đức Ông, Đức Thánh Trần.")),
            ),
            0,
        ),
        PrayerChoice("dip_ra_mo", "", "Ra mộ dịp nào?", listOf(PrayerOption("Thanh Minh", "tiết Thanh Minh"), PrayerOption("Rằm tháng Bảy", "dịp Rằm tháng Bảy"), PrayerOption("Cuối năm", "dịp cuối năm"), PrayerOption("Tảo mộ", "dịp tảo mộ")), 0),
        PrayerChoice("viec_xay", "", "Đã làm việc gì trên đất?", listOf(PrayerOption("Xây cất", "xây cất"), PrayerOption("Sửa chữa", "sửa chữa"), PrayerOption("Cải tạo", "cải tạo"), PrayerOption("Dựng công trình", "dựng công trình")), 0),
        PrayerChoice("viec_dong_tho", "", "Khởi công việc gì?", listOf(PrayerOption("Xây nhà mới", "xây nhà mới"), PrayerOption("Sửa nhà", "sửa chữa nhà ở"), PrayerOption("Đào móng", "đào móng"), PrayerOption("Dựng cổng", "dựng cổng")), 0),
        PrayerChoice("cach_co", "", "Cơ sở có được do thuê, mua hay xây?", listOf(PrayerOption("Thuê", "thuê được"), PrayerOption("Mua", "mua được"), PrayerOption("Xây", "xây cất được")), 0),
        PrayerChoice("loai_co_so", "", "Cơ sở là gì?", listOf(PrayerOption("Cửa hàng", "cửa hàng"), PrayerOption("Văn phòng", "văn phòng"), PrayerOption("Nhà xưởng", "nhà xưởng"), PrayerOption("Công ty", "công ty")), 0),
        PrayerChoice("con_moi_sinh", "", "Con trai hay con gái?", listOf(PrayerOption("Con trai", "con trai"), PrayerOption("Con gái", "con gái")), 0),
        PrayerChoice("dip_day", "Đầy cữ: con trai 7 ngày, con gái 9 ngày. Thôi nôi là đầy năm.", "Cúng dịp nào?", listOf(PrayerOption("Đầy tháng", "đầy tháng"), PrayerOption("Đầy cữ", "đầy cữ"), PrayerOption("Đầy năm (thôi nôi)", "đầy năm")), 0),
        PrayerChoice(
            "con_cuoi", "", "Cưới cho con trai hay con gái?",
            listOf(PrayerOption("Con trai (nhà trai)", "con trai", mapOf("cau_cuoi" to "Sinh trai có vợ,")), PrayerOption("Con gái (nhà gái)", "con gái", mapOf("cau_cuoi" to "Sinh gái có chồng,"))),
            0,
        ),
    )
    private val EXTRAS: Map<String, String> = CHOICES.flatMap { c -> c.options.flatMap { it.extra.keys }.distinct().map { it to c.key } }.toMap()

    /** Danh xưng người được giỗ theo quan hệ (Bố → Hiển khảo…). */
    val GIO_TITLES: List<Pair<String, String>> = listOf(
        "Bố" to "Hiển khảo", "Mẹ" to "Hiển tỷ", "Ông" to "Hiển tổ khảo", "Bà" to "Hiển tổ tỷ",
        "Cụ ông" to "Hiển tằng tổ khảo", "Cụ bà" to "Hiển tằng tổ tỷ",
        "Ông ngoại" to "Ngoại tổ khảo", "Bà ngoại" to "Ngoại tổ tỷ",
    )
    val GIO_RELATIONS: List<String> get() = GIO_TITLES.map { it.first }

    /** Đoán quan hệ từ tên sự kiện giỗ ("Giỗ ông nội" → Ông); -1 = không đoán được. */
    fun guessGioRelation(eventTitle: String): Int {
        val t = " " + eventTitle.lowercase() + " "
        fun word(vararg ws: String) = ws.any { " $it " in t }
        return when {
            "cụ ông" in t || "cụ cố ông" in t -> 4
            "cụ bà" in t || "cụ cố bà" in t -> 5
            "ông ngoại" in t -> 6
            "bà ngoại" in t -> 7
            word("bố", "cha", "ba") -> 0
            word("mẹ", "má", "mạ", "u") -> 1
            " ông" in t -> 2
            " bà" in t -> 3
            else -> -1
        }
    }

    /** "Hiển tổ khảo Nguyễn Văn Bình" (bỏ phần trống). [relation] -1 = không có danh xưng. */
    fun gioDeceased(relation: Int, fullName: String): String =
        listOfNotNull(GIO_TITLES.getOrNull(relation)?.second, fullName.trim().ifEmpty { null }).joinToString(" ")

    private fun lunarDayWord(d: Int): String = when { d == 15 -> "Rằm"; d <= 10 -> "mùng $d"; else -> "$d" }

    /** "16 tháng Mười năm Bính Thân" (có năm mất) hoặc "16 tháng Mười âm lịch". */
    fun deathText(e: UserEvent): String {
        val day = "${lunarDayWord(e.day)} tháng ${lunarMonthName(e.month)}${if (e.leap) " nhuận" else ""}"
        return if (!e.lunar) "${e.day}/${e.month}" + (if (e.year > 0) "/${e.year}" else "")
        else if (e.year > 0) "$day năm ${CanChiCalculator.year(e.year).label}" else "$day âm lịch"
    }

    /** Khóa lưu người mất khi mở bài từ danh sách: bài việc tang dùng chung một người, bài khác riêng từng bài. */
    fun personKey(id: String): String = if ("tang" in PrayerText.catsOf(id)) "b:tang" else "b:$id"

    /** Ô người dùng điền hoặc chọn trong bản [tpl] (bỏ ô tự điền; ô thêm quy về lựa chọn của nó). */
    fun inputs(id: String, tpl: Int): List<PrayerInput> =
        PrayerText.fieldKeys(id, tpl).filter { it !in AUTO_FIELDS }.map { EXTRAS[it] ?: it }.distinct().map { k ->
            PrayerInput(k, PrayerText.fieldLabel(k), HINTS[k] ?: CHOICES.firstOrNull { it.key == k }?.hint.orEmpty(), k in OPTIONAL_FIELDS, k in PRIVATE_FIELDS, CHOICES.firstOrNull { it.key == k })
        }

    /** Chỉ số đã chọn (giá trị lưu là chỉ số) hoặc mặc định; -1 = chưa chọn. */
    fun choiceIndex(c: PrayerChoice, stored: Map<String, String>): Int =
        stored[c.key]?.toIntOrNull()?.takeIf { it in c.options.indices } ?: c.fallback

    /** Ngày [jd] là hôm trước lần giỗ tới của [event] (cúng tiên thường). */
    fun tienThuong(event: UserEvent?, jd: Int): Boolean = event != null && event.nextJd(jd) == jd + 1

    /**
     * Bộ giá trị đọc bài: [stored] (ô chung đã lưu: chữ, lựa chọn là chỉ số) < người mất ([deceased], [death], [grave] nếu có)
     * < chữ của lựa chọn < tự điền theo ngày [jd].
     */
    fun values(jd: Int, stored: Map<String, String>, deceased: String, death: String, grave: String, tienThuong: Boolean): Map<String, String> {
        val v = HashMap<String, String>()
        stored.forEach { (k, s) -> if (CHOICES.none { it.key == k } && k !in PRIVATE_FIELDS) v[k] = s }
        if (deceased.isNotBlank()) v["ten_nguoi_mat"] = deceased.trim()
        if (death.isNotBlank()) v["ngay_mat"] = death.trim()
        if (grave.isNotBlank()) v["mo_tang"] = grave.trim()
        CHOICES.forEach { c ->
            val o = c.options.getOrNull(choiceIndex(c, stored)) ?: return@forEach
            v[c.key] = o.text; v.putAll(o.extra)
        }
        v.putAll(PrayerText.autoValues(jd, tienThuong))
        return v
    }

    /** Năm sinh mặc định cho ô "nam_sinh": "Bính Ngọ (1966)". */
    fun birthYearText(year: Int): String = "${CanChiCalculator.year(year).label} ($year)"

    /** Nhãn các ô bắt buộc còn trống (lựa chọn chưa chọn cũng tính). */
    fun missing(id: String, tpl: Int, values: Map<String, String>): List<String> =
        inputs(id, tpl).filter { !it.optional && values[it.key].isNullOrBlank() }.map { it.label }
}
