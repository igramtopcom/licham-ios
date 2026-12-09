package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive

/**
 * Phần đọc bài văn khấn dùng cho iOS (thẻ cúng lễ ở Trang chủ mở thẳng bài): tách đoạn, tự điền ngày khấn, ô chưa điền thì nhắc
 * tự đọc ("(đọc tên mình)"). Cùng quy tắc với androidApp ui/vankhan/VanKhanModel.kt (IosPrayerParityTest so từng bài).
 * Phần điền thông tin, lưu tên, giỗ theo sự kiện của màn Văn khấn đầy đủ chuyển ở đợt Văn khấn.
 */
data class PrayerDoc(
    val id: String, val title: String, val sub: String, val offerings: List<String>, val instructions: List<String>, val source: String,
    /** Tên các bản để chọn: "Miền Bắc"… hoặc nhãn bản ("Trong nhà", "Ngoài trời"); rỗng khi chỉ một bản. */
    val variants: List<String>,
    /** Bản theo miền (lưu lựa chọn miền chung cho mọi bài). */
    val regional: Boolean,
    val regionKeys: List<String>,
)

/** Một mảnh của dòng khấn: [blank] = ô chưa điền, hiện lời nhắc tự đọc. */
data class PrayerSeg(val text: String, val blank: Boolean)

/** Một khối của bài: 0 tiêu đề phần, 1 lời dặn (không đọc), 2 "Nam mô A Di Đà Phật!", 3 đoạn khấn. */
data class PrayerBlock(val kind: Int, val text: String, val times: Int, val cue: String?, val lines: List<List<PrayerSeg>>)

object PrayerText {
    private class Tpl(val label: String?, val region: String?, val text: String)
    private class Full(val id: String, val title: String, val short: String, val sub: String, val offerings: String, val instructions: String, val source: String, val templates: List<Tpl>)

    private var all: Map<String, Full> = emptyMap()

    /** Nạp nội dung vankhan.json (iOS gọi cùng lúc với [Rituals.install]). */
    fun install(json: String) {
        all = Json.parseToJsonElement(json).jsonArray.associate { e ->
            val o = e.jsonObject
            fun s(k: String) = o[k]?.takeIf { it !is JsonNull }?.jsonPrimitive?.content.orEmpty()
            val id = s("id")
            id to Full(
                id, s("title"), s("short"), s("sub"), s("offerings"), s("instructions"), s("source"),
                o["templates"]?.jsonArray?.map { t ->
                    val to = t.jsonObject
                    fun ts(k: String) = to[k]?.takeIf { it !is JsonNull }?.jsonPrimitive?.content
                    Tpl(ts("label"), ts("region"), ts("text").orEmpty())
                }.orEmpty(),
            )
        }
    }

    private val REGION_NAMES = mapOf("b" to "Miền Bắc", "t" to "Miền Trung", "n" to "Miền Nam")

    fun doc(id: String): PrayerDoc? {
        val p = all[id] ?: return null
        val regional = p.templates.count { it.region != null } >= 2
        val variants = when {
            regional -> p.templates.map { REGION_NAMES[it.region] ?: it.region.orEmpty() }
            p.templates.size >= 2 -> p.templates.mapIndexed { i, t -> t.label ?: "Bản ${i + 1}" }
            else -> emptyList()
        }
        return PrayerDoc(
            p.id, Rituals.prayerTitle(p.short), p.sub, listLines(p.offerings), listLines(p.instructions), p.source, variants, regional,
            if (regional) p.templates.map { it.region.orEmpty() } else emptyList(),
        )
    }

    /** Dòng của phần Lễ vật / Cách cúng, bỏ gạch đầu dòng ("- "); giữ số thứ tự của các bước. */
    fun listLines(text: String): List<String> = text.lines().map { it.trim() }.filter { it.isNotEmpty() }.map { it.removePrefix("- ").removePrefix("• ") }

    /** Chỉ số bản theo miền [region] ("b", "t", "n") hoặc theo [variant]. */
    fun templateIndex(id: String, region: String, variant: Int): Int {
        val p = all[id] ?: return 0
        return if (p.templates.count { it.region != null } >= 2) p.templates.indexOfFirst { it.region == region }.coerceAtLeast(0)
        else variant.coerceIn(0, (p.templates.size - 1).coerceAtLeast(0))
    }

    /** Giá trị tự điền theo ngày khấn và cách đọc mặc định của các lựa chọn. */
    fun values(jd: Int): Map<String, String> = autoValues(jd) + choiceDefaults()

    /** Các khối của bản [tpl] để đọc khi khấn ngày [jd]: bỏ lời chú "> " khi [hideNotes], bỏ dòng ô không bắt buộc còn trống. */
    fun blocks(id: String, tpl: Int, jd: Int, hideNotes: Boolean = false): List<PrayerBlock> {
        val t = all[id]?.templates?.getOrNull(tpl) ?: return emptyList()
        val values = values(jd)
        return parse(prepare(t.text, values, hideNotes, dropEmptyOptional = true)).map { b ->
            if (b.kind != 3) b else b.copy(lines = b.rawLines.map { ln -> segments(ln, values) })
        }.map { it.block }
    }

    /** Chữ bài để chia sẻ hoặc sao chép: ô trống ghi "…". */
    fun share(id: String, tpl: Int, jd: Int): String {
        val p = all[id] ?: return ""
        val t = p.templates.getOrNull(tpl) ?: return ""
        return Rituals.prayerTitle(p.short) + "\n\n" + plain(prepare(t.text, values(jd), false, dropEmptyOptional = true), values(jd))
    }

    /** Như [blocks] với bộ giá trị đã điền [values] (PrayerFill.values). */
    fun blocksWith(id: String, tpl: Int, values: Map<String, String>, hideNotes: Boolean): List<PrayerBlock> {
        val t = all[id]?.templates?.getOrNull(tpl) ?: return emptyList()
        return parse(prepare(t.text, values, hideNotes, dropEmptyOptional = true)).map { b ->
            if (b.kind != 3) b else b.copy(lines = b.rawLines.map { ln -> segments(ln, values) })
        }.map { it.block }
    }

    /** Như [share] với bộ giá trị đã điền. */
    fun shareWith(id: String, tpl: Int, values: Map<String, String>): String {
        val p = all[id] ?: return ""
        val t = p.templates.getOrNull(tpl) ?: return ""
        return Rituals.prayerTitle(p.short) + "\n\n" + plain(prepare(t.text, values, false, dropEmptyOptional = true), values)
    }

    /** Các ô có trong bản [tpl] của bài (theo thứ tự xuất hiện, không lặp). */
    fun fieldKeys(id: String, tpl: Int): List<String> =
        all[id]?.templates?.getOrNull(tpl)?.let { t -> FIELD_RX.findAll(t.text).map { it.groupValues[1] }.distinct().toList() }.orEmpty()

    /** Nhóm của bài (để biết bài việc tang). */
    fun catsOf(id: String): List<String> = Rituals.all.firstOrNull { it.id == id }?.cats.orEmpty()

    fun fieldLabel(key: String): String = FIELD_LABELS[key] ?: key

    // ------------------------------------------------------------ quy tắc (như VanKhanModel.kt)

    private val FIELD_RX = Regex("""\{([a-z_]+)\}""")
    private val NAMO_RX = Regex("""^Nam mô A Di Đà Phật!\s*(?:\((\d) lần(?:,\s*([^)]*))?\))?\s*$""")
    val OPTIONAL_FIELDS = setOf("phap_danh", "mo_tang")

    private val FIELD_LABELS = mapOf(
        "ten_nguoi_khan" to "Tín chủ", "dia_chi" to "Ngụ tại", "ho_gia_dinh" to "Ban thờ họ",
        "ten_nguoi_mat" to "Người được giỗ", "ngay_mat" to "Ngày mất", "mo_tang" to "Nơi an táng",
        "ten_huong_linh" to "Tên hương linh", "nam_an_tang" to "An táng từ năm", "dia_chi_moi" to "Nơi chuyển mộ đến",
        "ten_co_so" to "Tên cửa hàng, công ty", "dia_chi_co_so" to "Địa chỉ cửa hàng", "loai_xe" to "Loại xe", "bien_so_xe" to "Biển số xe",
        "diem_den" to "Nơi đến", "gio_tot" to "Giờ làm lễ", "ten_sao" to "Sao chiếu mệnh", "ten_mieu" to "Miếu, đền nơi Bà ngự",
        "phap_danh" to "Pháp danh", "ten_con" to "Tên con", "ngay_sinh_con" to "Ngày sinh của con",
        "ten_doi_phuong" to "Kết duyên cùng", "ho_ten_nha_gai_trai" to "Bố mẹ bên kia (họ tên)",
        "nam_sinh" to "Năm sinh", "ngay_sinh" to "Ngày sinh",
        "nha_moi" to "Nhà mới ở", "dia_chi_nha_kia" to "Nhà bên kia ở",
        "bo_me" to "Bố mẹ người khấn", "noi_le" to "Nơi đi lễ", "dip_ra_mo" to "Dịp ra mộ", "viec_xay" to "Việc đã làm",
        "viec_dong_tho" to "Việc khởi công", "cach_co" to "Cơ sở có được do", "loai_co_so" to "Loại cơ sở",
        "con_moi_sinh" to "Con mới sinh", "dip_day" to "Dịp cúng", "con_cuoi" to "Người cưới",
    )
    private val BLANK_LABELS = mapOf(
        "ten_nguoi_khan" to "tên tín chủ", "dia_chi" to "địa chỉ", "ho_gia_dinh" to "họ", "ten_nguoi_mat" to "tên người mất",
        "ngay_mat" to "ngày mất", "mo_tang" to "nơi an táng", "dia_chi_co_so" to "địa chỉ cửa hàng", "ten_co_so" to "tên cửa hàng",
        "nha_moi" to "địa chỉ nhà mới", "dia_chi_nha_kia" to "địa chỉ nhà bên kia",
    )
    private val READ_BLANKS = mapOf(
        "ten_nguoi_khan" to "đọc tên mình", "dia_chi" to "đọc địa chỉ nhà", "ho_gia_dinh" to "đọc họ nhà mình",
        "ten_nguoi_mat" to "đọc tên người mất", "ngay_mat" to "đọc ngày mất", "bo_me" to "đọc theo bố mẹ còn hay đã khuất",
    )

    fun readBlank(key: String): String = "(" + (READ_BLANKS[key] ?: ("đọc " + (BLANK_LABELS[key] ?: FIELD_LABELS[key]?.lowercase() ?: key))) + ")"

    private class Choice(val key: String, val options: List<Pair<String, Map<String, String>>>, val default: Int?)

    private val CHOICES = listOf(
        Choice("bo_me", listOf("Hiển khảo, Hiển tỷ" to emptyMap(), "Tổ khảo, Tổ tỷ, Hiển khảo" to emptyMap(), "Tổ khảo, Tổ tỷ, Hiển tỷ" to emptyMap(), "Tổ khảo, Tổ tỷ" to emptyMap()), null),
        Choice("noi_le", listOf("chùa" to mapOf("noi_le_kinh" to ""), "đền" to mapOf("noi_le_kinh" to "Con kính lạy Thánh Mẫu, Đức Ông, Đức Thánh Trần."), "phủ" to mapOf("noi_le_kinh" to "Con kính lạy Thánh Mẫu, Đức Ông, Đức Thánh Trần.")), 0),
        Choice("dip_ra_mo", listOf("tiết Thanh Minh", "dịp Rằm tháng Bảy", "dịp cuối năm", "dịp tảo mộ").map { it to emptyMap() }, 0),
        Choice("viec_xay", listOf("xây cất", "sửa chữa", "cải tạo", "dựng công trình").map { it to emptyMap() }, 0),
        Choice("viec_dong_tho", listOf("xây nhà mới", "sửa chữa nhà ở", "đào móng", "dựng cổng").map { it to emptyMap() }, 0),
        Choice("cach_co", listOf("thuê được", "mua được", "xây cất được").map { it to emptyMap() }, 0),
        Choice("loai_co_so", listOf("cửa hàng", "văn phòng", "nhà xưởng", "công ty").map { it to emptyMap() }, 0),
        Choice("con_moi_sinh", listOf("con trai", "con gái").map { it to emptyMap() }, 0),
        Choice("dip_day", listOf("đầy tháng", "đầy cữ", "đầy năm").map { it to emptyMap() }, 0),
        Choice("con_cuoi", listOf("con trai" to mapOf("cau_cuoi" to "Sinh trai có vợ,"), "con gái" to mapOf("cau_cuoi" to "Sinh gái có chồng,")), 0),
    )
    private val CHOICE_KEYS: Set<String> = CHOICES.map { it.key }.toSet() + CHOICES.flatMap { c -> c.options.flatMap { it.second.keys } }

    private fun choiceDefaults(): Map<String, String> = buildMap {
        CHOICES.forEach { c -> val o = c.default?.let { c.options[it] } ?: return@forEach; put(c.key, o.first); putAll(o.second) }
    }

    fun lunarDateText(jd: Int): String {
        val l = LunarCalendar.jdToLunar(jd)
        val d = when { l.day == 15 -> "Rằm"; l.day <= 10 -> "mùng ${l.day}"; else -> "${l.day}" }
        return "$d tháng ${lunarMonthName(l.month)}${if (l.isLeap) " nhuận" else ""} năm ${CanChiCalculator.year(l.year).label}"
    }

    fun autoValues(jd: Int, tienThuong: Boolean = false): Map<String, String> {
        val l = LunarCalendar.jdToLunar(jd)
        val s = LunarCalendar.jdToDate(jd)
        return mapOf(
            "ngay_am_lich" to lunarDateText(jd),
            "nam_am_lich" to CanChiCalculator.year(l.year).label,
            "nam_cu" to CanChiCalculator.year(l.year).label,
            "nam_moi" to CanChiCalculator.year(l.year + 1).label,
            "ngay_duong" to "${s.day} tháng ${s.month} năm ${s.year}",
            "dip_gio" to if (tienThuong) "Ngày tiên thường giỗ" else "Chính ngày giỗ",
        )
    }

    fun prepare(text: String, values: Map<String, String>, hideNotes: Boolean, dropEmptyOptional: Boolean): String =
        text.lines().filterNot { ln ->
            val t = ln.trim()
            val only = FIELD_RX.matchEntire(t)?.groupValues?.get(1)
            (hideNotes && t.startsWith("> ")) ||
                (only != null && only in CHOICE_KEYS && values[only].isNullOrBlank()) ||
                (dropEmptyOptional && FIELD_RX.findAll(t).any { it.groupValues[1] in OPTIONAL_FIELDS && values[it.groupValues[1]].isNullOrBlank() })
        }.joinToString("\n")

    private class Raw(val block: PrayerBlock, val rawLines: List<String>) {
        val kind get() = block.kind
        fun copy(lines: List<List<PrayerSeg>>) = Raw(block.copy(lines = lines), rawLines)
    }

    private fun parse(text: String): List<Raw> {
        val out = mutableListOf<Raw>()
        for (para in text.split(Regex("""\n\s*\n"""))) {
            val buf = mutableListOf<String>()
            fun flush() { if (buf.isNotEmpty()) { out += Raw(PrayerBlock(3, "", 0, null, emptyList()), buf.toList()); buf.clear() } }
            for (raw in para.lines()) {
                val ln = raw.trim()
                if (ln.isEmpty()) continue
                val namo = NAMO_RX.matchEntire(ln)
                when {
                    ln.startsWith("## ") -> { flush(); out += Raw(PrayerBlock(0, ln.removePrefix("## ").trim(), 0, null, emptyList()), emptyList()) }
                    ln.startsWith("> ") -> { flush(); out += Raw(PrayerBlock(1, ln.removePrefix("> ").trim(), 0, null, emptyList()), emptyList()) }
                    namo != null -> { flush(); out += Raw(PrayerBlock(2, "Nam mô A Di Đà Phật!", namo.groupValues[1].toIntOrNull() ?: 1, namo.groupValues[2].trim().ifEmpty { null }, emptyList()), emptyList()) }
                    else -> buf += ln
                }
            }
            flush()
        }
        return out
    }

    private fun segments(line: String, values: Map<String, String>): List<PrayerSeg> {
        val out = mutableListOf<PrayerSeg>()
        var last = 0
        for (m in FIELD_RX.findAll(line)) {
            if (m.range.first > last) out += PrayerSeg(line.substring(last, m.range.first), false)
            val key = m.groupValues[1]
            val v = values[key]?.trim()?.ifEmpty { null }
            out += if (v != null) PrayerSeg(v, false) else PrayerSeg(readBlank(key), true)
            last = m.range.last + 1
        }
        if (last < line.length) out += PrayerSeg(line.substring(last), false)
        return out
    }

    /** Như plainText của Android: tiêu đề viết hoa, lời dặn trong ngoặc, ô trống "…". */
    fun plain(text: String, values: Map<String, String>): String = parse(text).joinToString("\n\n") { r ->
        val b = r.block
        when (b.kind) {
            0 -> b.text.uppercase()
            1 -> "(${b.text})"
            2 -> "Nam mô A Di Đà Phật!" + if (b.times > 1) " (${b.times} lần)" else ""
            else -> r.rawLines.joinToString("\n") { ln ->
                var last = 0
                val sb = StringBuilder()
                for (m in FIELD_RX.findAll(ln)) {
                    sb.append(ln, last, m.range.first)
                    sb.append(values[m.groupValues[1]]?.trim()?.ifEmpty { null } ?: "…")
                    last = m.range.last + 1
                }
                sb.append(ln.substring(last)).toString()
            }
        }
    }
}
