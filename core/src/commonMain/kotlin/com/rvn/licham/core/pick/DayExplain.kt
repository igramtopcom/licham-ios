package com.rvn.licham.core.pick

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.XuatHanhDirections
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.home.WEEKDAY_NAMES
import com.rvn.licham.core.home.chiHourRange
import com.rvn.licham.core.home.weekdayIndex

/**
 * "Ngày này cho việc …" (docs/design/good-days-v7): một ngày giải thích theo đúng việc đang xem — mức theo từng tuổi,
 * vì sao tốt, cần lưu ý gì, giờ, hướng, ngày gần đó tốt hơn; và nội dung gửi cho gia đình.
 * Dùng cho cả "kiểm tra ngày đang tính" lẫn khi bấm một ngày trong danh sách.
 */
data class DayExplain(
    val purpose: Purpose,
    val day: PickDay,
    /** "Tốt", "Dùng được", "Cân nhắc", "Nên tránh"… */
    val verdict: String,
    val goods: List<String>,
    val bads: List<String>,
    val hoursLabel: String,
    val hyThan: String,
    val taiThan: String,
    val avoidDir: String?,
    /** Ngày gần đó (±15 ngày, từ ngày mai) tốt hơn, gần nhất trước. Rỗng nếu ngày này đã Tốt. */
    val better: List<PickDay>,
    val persons: List<Person>,
)

/** Nghĩa ngắn của các ngày kỵ hay gặp. */
private val TABOO_MEANING = mapOf(
    "Tam Nương" to "dân gian kiêng làm việc lớn",
    "Nguyệt Kỵ" to "mùng 5, 14, 23 âm, kiêng đi xa, làm việc lớn",
    "Thụ Tử" to "trăm việc nên tránh",
    "Trùng Phục" to "kiêng cưới hỏi, an táng",
    "Dương Công Kỵ Nhật" to "kiêng xuất hành, khởi công",
    "Sát Chủ Dương" to "kiêng làm nhà, cưới hỏi",
    "Kim Thần Thất Sát" to "kiêng động thổ, sửa nhà",
)

/** Nghĩa ngắn của lưu ý ngày (ngày vẫn dùng được). */
private val WARN_MEANING = mapOf(
    "Nguyệt Tận" to "ngày cuối tháng âm, nhiều nhà tránh khởi việc lớn",
)

object Explain {
    fun of(purpose: Purpose, persons: List<Person>, jd: Int, today: Int, female: Boolean? = null): DayExplain {
        val prof = Picks.profile(purpose)
        // Cùng cách tính tuổi (Tết / Đông Chí) và cùng luật mượn tuổi theo năm với danh sách ngày (CN-c).
        fun at(j: Int): PickDay = Picks.dayAt(purpose, persons, j, today, female)
        val d = at(jd)
        val info = DayCalculator.of(jd)
        // Việc trọng đại: ngày Bình thường không gọi là "dùng được" (chỉ gợi ý ngày Tốt).
        val major = prof.tier == Picks.Tier.MAJOR
        val verdict = verdictOf(d).first.let { if (major && it == "Dùng được") "Bình thường" else it }
        // Năm làm nhà theo đúng luật danh sách ngày (F-CN-e): điều không phạm và lưu ý (Tam Tai, Thái Tuế) của năm.
        val houseYear = if (purpose in Picks.HOUSE && persons.isNotEmpty()) Picks.yearAt(purpose, Picks.personsAt(purpose, persons, jd, female), d.ageYear, female) else null
        val goods = buildList {
            d.reason.split(" · ").filter { it.isNotBlank() }.forEach { r ->
                add(
                    when {
                        r.startsWith("trực ") -> "Trực ${r.removePrefix("trực ")}: hợp việc ${PurposeCatalog.label(purpose).lowercase()}"
                        r.startsWith("tam hợp") || r.startsWith("lục hợp") -> r.replaceFirstChar { it.uppercase() }
                        // CN-h: tên sao tốt chính (ngày hoàng đạo kèm sao): "Sao tốt Thiên Hỷ, Ích Hậu".
                        r.startsWith("sao ") -> "Sao tốt ${r.removePrefix("sao ")}"
                        r.startsWith("hướng ") -> null
                        else -> r
                    } ?: return@forEach,
                )
            }
            if (persons.isNotEmpty() && d.avoidReason?.split(", ")?.any { isAgeClash(it) } != true) {
                add(
                    when {
                        persons.size == 2 && purpose in Picks.WEDDING -> "Không xung tuổi chú rể, cô dâu"
                        persons.size == 2 -> "Không xung tuổi ${persons.joinToString(", ") { it.role.lowercase() }}"
                        else -> "Không xung tuổi ${CanChiCalculator.year(persons.first().year).label}"
                    },
                )
            }
            if (d.yearTag == null && persons.isNotEmpty()) {
                // Năm tuổi theo cách tính nhà đã chọn (Tết hay Đông Chí), không nói lại cách tính ở đây.
                val yn = CanChiCalculator.year(d.ageYear).label
                if (purpose == Purpose.CUOI_HOI && persons.any { it.role == "Cô dâu" }) add("Cô dâu không phạm Kim Lâu năm $yn")
                else if (purpose in Picks.HOUSE) {
                    // F-CN-e: nói đúng điều không phạm của năm (Tam Tai giờ là lưu ý, không chặn gia chủ); lưu ý ở phần "Cần lưu ý".
                    val ok = houseYear?.ok?.takeIf { it.isNotEmpty() }?.joinToString(", ") ?: "Kim Lâu, Hoang Ốc"
                    add("${if (d.leader != null) "Người đứng lễ" else "Gia chủ"} không phạm $ok năm $yn")
                }
            }
        }.distinct()
        val bads = buildList {
            // Tên ngày kỵ kèm nghĩa ngắn (người lớn tuổi không phải ai cũng nhớ).
            d.avoidReason?.split(", ")?.forEach { add(TABOO_MEANING[it]?.let { m -> "$it ($m)" } ?: it) }
            // CN-h: ngày cưới hạ mức vì không còn giờ hợp tuổi (3h–19h): có giờ Nhật Phá thì nói một câu gộp, không lặp hai dòng.
            val phaCap = d.capNote == Picks.NO_HOUR_CAP && d.phaOnly != null
            d.capNote?.takeIf { !phaCap }?.let { add("$it: chỉ xếp Bình thường") }
            // CN-d: giờ Nhật Phá không bao giờ được gợi ý; nói vì sao ngày này không có giờ.
            d.phaOnly?.let {
                add("Chưa có giờ hợp tuổi: giờ ${chiHourRange(it)} (${it.label}) xung với ngày (Nhật Phá) nên app bỏ" + if (phaCap) ", ngày chỉ xếp Bình thường" else "")
            }
            // Dưới tiêu đề "Cần lưu ý": không lặp chữ "Lưu ý:" (CN-d), viết hoa đầu câu, kèm nghĩa ngắn nếu có.
            d.warns.forEach { w -> add(w.replaceFirstChar { it.uppercase() } + (WARN_MEANING[w.removePrefix("ngày ")]?.let { " ($it)" } ?: "")) }
            d.yearTag?.let {
                add(
                    if (purpose == Purpose.CUOI_HOI) "Năm Kim Lâu của cô dâu"
                    else if (d.leader != null) "$it của người đứng lễ" else "$it của gia chủ (dân gian thường mượn tuổi)",
                )
            }
            // F-CN-e: năm gia chủ vẫn tự đứng tên được nhưng gặp Tam Tai, Thái Tuế (cùng lời Tử vi năm).
            if (d.yearTag == null) houseYear?.noteLine?.let { add(it.replaceFirstChar { c -> c.uppercase() } + " (gia chủ vẫn tự đứng tên được)") }
            if (prof.officeDays && d.weekend) add("Thứ Bảy, Chủ nhật cơ quan nghỉ")
            if (major && !d.good && !d.avoid) add("Việc trọng đại nên chọn ngày Tốt")
            if (d.nearTet) add("Sát Tết: nên đặt nhà hàng sớm")
        }
        val better = if (d.good) emptyList() else (1..15).flatMap { k -> listOf(jd - k, jd + k) }
            .filter { it > today }.map { at(it) }.filter { it.good && !(prof.officeDays && it.weekend) }
            .sortedWith(compareBy<PickDay> { kotlin.math.abs(it.jd - jd) }.thenByDescending { it.grade.ordinal }).take(2)
        return DayExplain(
            purpose, d, verdict, goods, bads, prof.hoursLabel,
            XuatHanhDirections.hyThan(info.canChiDay.can), XuatHanhDirections.taiThan(info.canChiDay.can).direction,
            XuatHanhDirections.hacThan(info.canChiDay), better, persons,
        )
    }

    private fun clock(hours: List<Chi>) = hours.joinToString(", ") { "${chiHourRange(it)} (${it.label})" }

    /** Nội dung gửi cho gia đình (Zalo, tin nhắn): ngày dương, ngày âm bằng chữ, mức, tuổi, giờ, hướng. Không emoji. */
    fun shareText(e: DayExplain): String {
        val d = e.day
        val s = LunarCalendar.jdToDate(d.jd)
        return buildList {
            add("Xem ngày ${PurposeCatalog.label(e.purpose).lowercase()}: ${WEEKDAY_NAMES[weekdayIndex(d.jd)]}, ${s.day}/${s.month}/${s.year}")
            add("(${lunarWords(d.lunar)} năm ${CanChiCalculator.year(d.lunar.year).label})")
            add(
                "Đánh giá: ${e.verdict}" + when {
                    // Kê giường (XH5): hai vợ chồng, nói đúng vai.
                    e.persons.size == 2 && e.purpose !in Picks.WEDDING -> " · theo tuổi " + e.persons.joinToString(", ") { "${it.role.lowercase()} ${CanChiCalculator.year(it.year).label} ${it.year}" }
                    e.persons.size == 2 -> " · theo tuổi chú rể ${CanChiCalculator.year(e.persons[0].year).label} ${e.persons[0].year}, cô dâu ${CanChiCalculator.year(e.persons[1].year).label} ${e.persons[1].year}"
                    e.persons.size == 1 -> " · theo tuổi ${CanChiCalculator.year(e.persons[0].year).label} ${e.persons[0].year}"
                    else -> ""
                },
            )
            // Ngày chưa tốt: kèm lý do chính.
            if (!d.good) e.bads.firstOrNull()?.let { add("Lý do: $it") }
            if (d.hours.isNotEmpty()) add("${e.hoursLabel}: ${clock(d.hours)}" + (hoursAside(d, Picks.profile(e.purpose))?.let { ", $it" } ?: ""))
            goodDirs(e).takeIf { it.isNotEmpty() }?.let { add("Hướng tốt: " + it.joinToString(", ") { (n, dir) -> "$dir ($n)" }) }
            e.avoidDir?.let { add("Nên tránh hướng $it") }
            add("Xem bằng Lịch Âm")
        }.joinToString("\n")
    }

    /** Hướng tốt (Hỷ Thần, Tài Thần), bỏ hướng trùng hướng nên tránh để khỏi mâu thuẫn. */
    fun goodDirs(e: DayExplain): List<Pair<String, String>> = listOf("Hỷ Thần" to e.hyThan, "Tài Thần" to e.taiThan)
        .filter { (_, dir) -> e.avoidDir == null || !XuatHanhDirections.sameDirection(dir, e.avoidDir) }

    /** Một dòng kết luận dưới ngày: "Ngày tốt cho cưới hỏi" / "Vì xung tuổi chú rể (Tý–Ngọ)". */
    fun headline(e: DayExplain): String = when {
        e.day.good -> "Ngày tốt cho ${PurposeCatalog.label(e.purpose).lowercase()}"
        // Giữ nguyên chữ hoa của tên riêng (Kim Thần Thất Sát, Tam Nương…); bỏ phần giải thích sau ":" hoặc trong ngoặc nghĩa.
        e.bads.isNotEmpty() -> (if (e.day.avoid) "Nên tránh vì " else "Chưa tốt vì ") + e.bads.first().substringBefore(":")
            .substringBefore(" (dân gian").substringBefore(" (trăm").substringBefore(" (kiêng").substringBefore(" (mùng")
        else -> "Ngày bình thường"
    }

    /** Tiêu đề, loại, ghi chú gợi sẵn khi lưu vào Sự kiện. */
    fun eventPreset(e: DayExplain): Triple<String, com.rvn.licham.core.events.EventType, String> {
        val title = when (e.purpose) {
            Purpose.CUOI_HOI -> "Đám cưới"
            Purpose.DINH_HON -> "Dạm ngõ – Ăn hỏi"
            else -> PurposeCatalog.label(e.purpose)
        }
        val type = when (e.purpose) {
            Purpose.KHAI_TRUONG, Purpose.KY_HOP_DONG, Purpose.NHAN_CONG, Purpose.DANG_KY_GIAY_TO, Purpose.THI_CU, Purpose.MUA_XE, Purpose.MUA_NHA_DAT ->
                com.rvn.licham.core.events.EventType.CONG_VIEC
            Purpose.CUNG_SAO_GIAI_HAN, Purpose.CUU_MANG, Purpose.LAP_BAN_THO, Purpose.DOI_BAN_THO, Purpose.YEM_TRAN, Purpose.SANG_CAT ->
                com.rvn.licham.core.events.EventType.CUNG_LE
            else -> com.rvn.licham.core.events.EventType.KHAC
        }
        val note = buildList {
            if (e.day.hours.isNotEmpty()) add("${e.hoursLabel}: ${clock(e.day.hours)}")
            goodDirs(e).firstOrNull()?.let { (n, dir) -> add("Hướng tốt: $dir ($n)") }
        }.joinToString(". ")
        return Triple(title, type, note)
    }
}

/**
 * Bảng "Ngày này cho việc …" dựng sẵn chữ cho iOS (DaySheet Android): ngày, mức, vì sao tốt / cần lưu ý (thứ tự theo ngày), giờ,
 * hướng, ngày gần đó tốt hơn, chữ gửi gia đình, gợi ý khi lưu vào Sự kiện.
 */
object DaySheetUi {
    class Better(val jd: Int, val title: String, val lunar: String, val grade: com.rvn.licham.core.home.Grade)

    class Sheet(
        val jd: Int, val kicker: String, val weekday: String, val date: String, val lunar: String,
        val verdict: String, val grade: com.rvn.licham.core.home.Grade, val good: Boolean, val past: Boolean, val headline: String?,
        val persons: List<String>,
        val firstTitle: String, val first: List<String>, val firstGood: Boolean, val secondTitle: String, val second: List<String>,
        val hours: String, val dirs: List<String>, val avoid: String?,
        val betterOn: Boolean, val better: List<Better>,
        val share: String, val eventTitle: String, val eventNote: String,
    )

    fun of(purpose: Purpose, persons: List<Person>, jd: Int, today: Int, female: Boolean?): Sheet {
        val e = Explain.of(purpose, persons, jd, today, female)
        val d = e.day
        val s = LunarCalendar.jdToDate(d.jd)
        val rel = when (d.jd - today) { 0 -> " · hôm nay"; 1 -> " · ngày mai"; else -> "" }
        val prof = Picks.profile(purpose)
        val goodFirst = d.good || e.bads.isEmpty()
        val dirs = Explain.goodDirs(e).map { (n, dir) -> "$n: $dir" }.ifEmpty { listOf("Hôm nay hướng Hỷ Thần, Tài Thần đều trùng hướng nên tránh.") }
        val pg = if (d.personGrades.size == 2 && e.persons.size == 2) e.persons.zip(d.personGrades).map { (p, g) ->
            "Tuổi ${p.role.lowercase()} ${CanChiCalculator.year(p.year).label} ${p.year}: ${g.grade.label}"
        } else emptyList()
        val preset = Explain.eventPreset(e)
        return Sheet(
            d.jd, "NGÀY NÀY CHO VIỆC ${PurposeCatalog.label(purpose).uppercase()}", WEEKDAY_NAMES[weekdayIndex(d.jd)] + rel, "${s.day}/${s.month}/${s.year}",
            "${lunarWords(d.lunar)}, năm ${CanChiCalculator.year(d.lunar.year).label}",
            e.verdict, d.grade, d.good, d.jd < today, if (!d.good) Explain.headline(e) else null, pg,
            if (goodFirst) "Vì sao tốt" else "Cần lưu ý", if (goodFirst) e.goods else e.bads, goodFirst,
            if (goodFirst) "Cần lưu ý" else "Điểm tốt", if (goodFirst) e.bads else e.goods,
            if (d.hours.isEmpty()) "Chưa có giờ hợp tuổi trong khung ${prof.windowText}; nên hỏi thêm người xem ngày" else hoursLine(e.hoursLabel, d, prof),
            dirs, e.avoidDir?.let { "Nên tránh hướng: $it" },
            !d.good && d.jd >= today,
            e.better.map { b ->
                val bs = LunarCalendar.jdToDate(b.jd)
                Better(b.jd, "${WEEKDAY_NAMES[weekdayIndex(b.jd)]} ${bs.day}/${bs.month}/${bs.year}", lunarWords(b.lunar), b.grade)
            },
            Explain.shareText(e), preset.first, preset.third,
        )
    }

    /** Loại sự kiện gợi sẵn khi lưu ngày (mã EventType). */
    fun eventType(purpose: Purpose, persons: List<Person>, jd: Int, today: Int, female: Boolean?): com.rvn.licham.core.events.EventType =
        Explain.eventPreset(Explain.of(purpose, persons, jd, today, female)).second
}
