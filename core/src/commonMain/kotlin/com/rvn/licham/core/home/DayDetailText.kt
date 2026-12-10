package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.LunarDate
import com.rvn.licham.core.calendar.SolarTerm
import com.rvn.licham.core.calendar.SolarTerms
import com.rvn.licham.core.data.StarNames
import com.rvn.licham.core.day.NapAmNotes
import com.rvn.licham.core.day.SolarTermNotes
import com.rvn.licham.core.day.Traditions
import com.rvn.licham.core.day.TravelAdvice
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.VanKhiExplain

/** Cặp chữ (Swift không dùng tiện Pair của Kotlin). */
data class TextPair(val a: String, val b: String)

/**
 * Một dòng trong mục mở của Tra cứu chi tiết. [kind]: 0 đoạn thường, 1 đoạn đậm, 2 chú thích nhỏ, 3 nhãn + chữ ("Nên", "Hợp"),
 * 4 chấm đầu dòng, 5 tên sao + lời, 6 trích dẫn nghiêng, 7 tiêu đề ý (tên, chú thích, mức bên phải), 8 nhãn đậm đầu đoạn ("Sinh khắc: …"),
 * 9 Bành Tổ (can/chi màu đồng, lời kỵ, nghĩa). [tone]: 1 tốt, -1 hơi xấu, -2 xấu, 0 trung tính, 2 màu âm lịch.
 */
data class LookupLine(val kind: Int, val label: String, val text: String, val tone: Int = 0, val hint: String = "")

/** Một mục của Tra cứu chi tiết: tiêu đề, dòng tóm tắt có chấm màu theo [tone], các dòng khi mở. */
data class LookupRow(val title: String, val sub: String, val tone: Int, val lines: List<LookupLine>)

/**
 * Chữ của màn Chi tiết ngày phần chung cho iOS, cùng lời với DayDetailScreen.kt Android (các hàm chép nguyên quy tắc).
 */
object DayDetailText {
    /** "Tạm được" khi không việc nào từ Bình thường. */
    const val SMALL_CHORES = "Việc thường ngày (dọn dẹp, mua sắm nhỏ)"

    fun avoidNames(names: List<String>, total: Int): String = when {
        total > 0 && names.size * 2 > total -> "Hầu hết các việc (${names.size}/$total)"
        else -> names.take(4).joinToString(", ") + if (names.size > 4) " và ${names.size - 4} việc khác" else ""
    }

    fun meaningBody(body: String): String =
        Regex("^(Sao (?:xấu|tốt)(?: nhẹ)?): ").find(body)?.let { m -> m.groupValues[1].lowercase() + ", " + body.substring(m.range.last + 1) } ?: body

    /** Nghĩa các lý do ở Nên tránh và Ngày kỵ: ngày kỵ trước, rồi sao, xung tuổi chưa nói. */
    fun meanings(d: DayDetailGeneral): List<TextPair> =
        (d.issues.map { it.title to it.body } + d.avoid.take(3).flatMap { it.meanings }).distinctBy { it.first }.map { TextPair(it.first, meaningBody(it.second)) }

    /** Lý do của từng dòng Nên tránh, đã rút tên việc: (tên việc, lý do). */
    fun avoidLines(d: DayDetailGeneral): List<TextPair> = d.avoid.take(3).map { TextPair(avoidNames(it.names, d.purposes.size), "vì ${it.reason}") }

    /** Nghĩa các lý do ở chế độ Theo tuổi (Nên tránh theo tuổi, Ngày kỵ của chính ngày). */
    fun meaningsFor(d: DayDetailGeneral, p: DayDetailPersonal): List<TextPair> =
        (d.issues.map { it.title to it.body } + p.avoid.take(3).flatMap { it.meanings }).distinctBy { it.first }.map { TextPair(it.first, meaningBody(it.second)) }

    /** Nên tránh theo tuổi: (tên việc, lý do). */
    fun avoidLinesFor(p: DayDetailPersonal): List<TextPair> = p.avoid.take(3).map { TextPair(avoidNames(it.names, p.purposes.size), "vì ${it.reason}") }

    /** Nên làm / Tạm được theo tuổi: tối đa 3 việc từ Bình thường (không có thì việc thường ngày). */
    fun nenFor(p: DayDetailPersonal): TextPair {
        val ok = p.purposes.filter { !it.excluded }
        val good = ok.any { it.score >= 60 }
        val top = ok.filter { it.score >= if (good) 60 else 40 }.take(3)
        return TextPair(if (good) "Nên làm" else "Tạm được", top.joinToString(" · ") { it.purpose.shortName }.ifEmpty { SMALL_CHORES })
    }

    /** Dòng phụ của thanh điểm thứ [i] ở chế độ Theo tuổi. */
    fun partHintFor(d: DayDetailGeneral, p: DayDetailPersonal, i: Int): String = when (i) {
        2 -> "sao ${d.info.star28.name}"
        3 -> "trực ${d.info.truc.label}"
        else -> p.parts[i].hint
    }

    /** Nên làm / Tạm được của phần chung: cùng bộ việc với Trang chủ (DayTasks). */
    fun nen(d: DayDetailGeneral): TextPair {
        val t = DayTasks.of(d.info, scoredPurposes(d.info))
        return TextPair(if (t.nenGood) "Nên làm" else "Tạm được", t.nen.joinToString(" · ") { it.first }.ifEmpty { SMALL_CHORES })
    }

    /**
     * Thẻ Văn khấn của ngày (VanKhanDayCard Android): tên dịp và tối đa 5 bài, (id, tên chip). Không có bài thì null.
     * Tên dịp theo occasionLabel; tên chip bỏ đuôi "ngày Rằm", "ngày Mùng 1".
     */
    data class DayPrayers(val label: String, val items: List<TextPair>, val note: String?)

    fun prayers(jd: Int): DayPrayers? {
        val list = Rituals.on(jd)
        if (list.isEmpty()) return null
        val l = LunarCalendar.jdToLunar(jd)
        val label = when {
            jd == Rituals.lastDayOfLunarYear(l.year) -> "Tất niên, giao thừa"
            l.month == 1 && l.day == 1 && !l.isLeap -> "Mùng 1 Tết"
            l.day == 15 -> "Rằm tháng ${lunarMonthName(l.month)}"
            l.day == 1 -> "Mùng 1 tháng ${lunarMonthName(l.month)}"
            else -> list.first().short
        }
        val items = list.take(5).map { TextPair(it.id, it.short.replace(Regex("""\s+ngày (Rằm|Mùng 1)$"""), "")) }
        val note = if (list.size > 1 && list.first().short.startsWith("Thần linh")) "Khấn Thần linh trước, Gia tiên sau." else null
        return DayPrayers(label, items, note)
    }

    /** Lời giải ngày xuất hành Khổng Minh (thuộc tính description trùng tên với NSObject bên Swift). */
    fun xuatHanhBody(d: DayDetailGeneral): String = d.xuatHanh?.description.orEmpty()

    /** Hướng tốt đã gộp: (hướng, các thần). */
    fun goodDirs(d: DayDetailGeneral): List<TextPair> = d.dirs.good.map { (dir, gods) -> TextPair(dir, gods.joinToString(", ")) }

    fun ageConflict(d: DayDetailGeneral): String {
        val m = Traditions.ageConflict(d.info.canChiMonth)
        return if (m.isEmpty()) d.info.ageConflict else "Ngày: ${d.info.ageConflict}\nTháng: $m"
    }

    fun partWord(v: Double) = when {
        v >= 1 -> "Tốt"
        v > 0.05 -> "Khá"
        v >= -0.05 -> "Trung bình"
        v > -1 -> "Hơi xấu"
        else -> "Xấu"
    }

    /** Gợi ý sau tên thanh "Vì sao": thanh thứ 3 là sao, thứ 4 là trực. */
    fun partHint(d: DayDetailGeneral, i: Int): String = when (i) {
        2 -> "sao ${d.info.star28.name}"
        3 -> "trực ${d.info.truc.label}"
        else -> d.parts[i].hint
    }

    fun ratingTone(rating: String): Int = when {
        rating.startsWith("Rất xấu") || rating == "Xấu" -> -2
        rating.startsWith("Xấu") || rating == "Hơi xấu" -> -1
        rating.contains("Tốt", ignoreCase = true) -> 1
        else -> 0
    }

    private val PART = mapOf(
        Chi.TY to "Đêm", Chi.SUU to "Đêm", Chi.HOI to "Đêm", Chi.DAN to "Rạng sáng", Chi.MAO to "Sáng", Chi.THIN to "Sáng", Chi.TI to "Sáng",
        Chi.NGO to "Trưa", Chi.MUI to "Chiều", Chi.THAN to "Chiều", Chi.DAU to "Tối", Chi.TUAT to "Tối",
    )

    /** Nhãn trên ô giờ: Hiện tại, Kế tiếp, Đã qua (giờ Tý đã qua là "Đêm qua"), còn lại buổi trong ngày. */
    fun hourTag(h: HourCell): String = when (h.state) {
        HourState.NOW -> "Hiện tại"; HourState.NEXT -> "Kế tiếp"; HourState.PAST -> pastTag(h.chi); HourState.AHEAD -> PART.getValue(h.chi)
    }

    fun pastTag(chi: Chi) = if (chi == Chi.TY) "Đêm qua" else "Đã qua"

    fun hoursNote(d: DayDetailGeneral, good: Boolean): String {
        val left = d.hours.count { it.good && it.state != HourState.PAST }
        return if (!good) "Nên tránh việc lớn" else if (d.isToday) (if (left == 0) "Đã qua hết hôm nay" else "Còn $left giờ tốt") else "6 giờ tốt"
    }

    /** Dòng phụ ô giờ đi: trạng thái, hoặc mức (giờ hắc đạo ghi rõ mức của bảng Lý Thuần Phong). */
    fun travelBottom(t: TravelCell): String = when (t.state) {
        HourState.NOW -> "Hiện tại"; HourState.NEXT -> "Kế tiếp"; HourState.PAST -> pastTag(t.chi)
        HourState.AHEAD -> if (t.hoangDao) t.rating else "${t.rating} (Lý Thuần Phong)"
    }

    /** Lời giải khi chạm ô giờ đi: (tiêu đề, lời, chú thích). */
    fun travelExplain(t: TravelCell): List<String> {
        val split = t.good && !t.hoangDao
        return listOf(
            "Giờ ${t.chi.label} (${t.range}) · ${t.type} · ${t.rating}" + if (split) " (Lý Thuần Phong) · hắc đạo" else "",
            if (split) "Theo bảng Lý Thuần Phong: " + t.description.replaceFirstChar { it.lowercase() } else t.description,
            if (t.hoangDao) "Theo bảng giờ hoàng đạo, đây cũng là giờ ${t.deity} (hoàng đạo)."
            else "Theo bảng giờ hoàng đạo, đây là giờ ${t.deity} (hắc đạo). Hai bảng tính khác nhau, tùy nhà; đi xa, việc lớn nên chọn giờ ở dòng Nên đi.",
        )
    }

    /**
     * Khối "Nên đi" của thẻ Xuất hành: [0] nhãn, [1] lời chính, rồi các dòng phụ (kind 2 chú thích, 0 thường, 1 đậm).
     * [showFind]: hiện nút "Tìm ngày xuất hành".
     */
    data class TravelBlock(val label: String, val text: String, val lines: List<LookupLine>, val showFind: Boolean)

    fun travel(d: DayDetailGeneral, p: DayDetailPersonal? = null): TravelBlock {
        val dayWord = if (d.isToday) "hôm nay" else "ngày này"
        val adv = d.advice
        val noHours = adv.allPast || adv.hours.isEmpty()
        val kmBad = d.xuatHanh?.rating == "Xấu"
        val xh = Purpose.XUAT_HANH
        val ky = (p?.purposes ?: d.purposes).firstOrNull { it.purpose == xh }?.excluded == true
        val clash = p?.travelClash == true
        val label = when {
            noHours -> if (d.isToday) "Hôm nay" else "Ngày này"
            kmBad || ky || clash -> "Nếu cần đi"
            else -> "Nên đi"
        }
        val lines = mutableListOf<LookupLine>()
        TravelAdvice.note(adv)?.let { lines += LookupLine(2, "", it) }
        d.xuatHanh?.takeIf { it.rating == "Xấu" }?.let {
            lines += LookupLine(0, "", "Theo bảng Khổng Minh, $dayWord là ngày ${it.name}, không thuận đi xa; việc cần thì " +
                if (noHours) "giữ đồ cẩn thận." else "đi đúng giờ trên và giữ đồ cẩn thận.", -9)
        }
        // Tuổi đang xem: "Tý xung Ngọ: tuổi Canh Ngọ nên tránh đi xa hôm nay."
        p?.travelNote?.let { lines += LookupLine(1, "", it) }
        if (ky && !clash) {
            val why = (p?.avoid ?: d.avoid).firstOrNull { xh.shortName in it.names }?.reason
            lines += LookupLine(0, "", "Việc Xuất hành ở Điểm theo việc đang ở mức Kỵ" + (why?.let { " (vì $it)" } ?: "") + "; đi xa nên chọn ngày khác.", -9)
        }
        val showNext = adv.noTimeLeft || kmBad || ky || clash
        if (showNext) {
            val j = if (p != null) p.nextTravelJd else d.nextTravelJd
            val a = if (p != null) p.nextTravel else d.nextTravel
            if (j != null && a != null) {
                val k = j - d.info.jd
                val s = LunarCalendar.jdToDate(j)
                val head = when {
                    k == 1 && d.isToday -> "Ngày mai"
                    k == 1 -> "Ngày kế (${s.day}/${s.month})"
                    else -> "Gần nhất là ${WEEKDAY_SHORT[weekdayIndex(j)]} ${s.day}/${s.month}"
                }
                lines += LookupLine(1, "", "$head: ${TravelAdvice.brief(a)}.")
            }
        }
        return TravelBlock(label, TravelAdvice.text(adv, dayWord), lines, showNext)
    }

    /** Lịch Trung Hoa ghi khác lịch Việt Nam một ngày (mùng 1, Rằm, ngày lễ của tháng lệch). */
    private val FEASTS = setOf(1 to 2, 1 to 3, 3 to 3, 3 to 10, 5 to 5, 7 to 7, 9 to 9, 10 to 10, 12 to 23)

    fun chinaDiff(jd: Int): String? {
        val vn = LunarCalendar.jdToLunar(jd)
        val cn = LunarCalendar.jdToLunar(jd, 8.0)
        if (vn == cn) return null
        if (vn.day != 1 && vn.day != 15 && (vn.month to vn.day) !in FEASTS) return null
        val other = "Lịch Trung Hoa, Đài Loan, Hàn và một số lịch in ở nước ngoài tính theo múi giờ nhanh hơn Việt Nam một, hai tiếng"
        val tail = if (vn.day == 1) {
            val s = LunarCalendar.jdToDate(jd + 1)
            "nên ghi ${lunarName(vn)} vào hôm sau, ${s.day}/${s.month}."
        } else "nên ghi ngày này là ${lunarName(cn)}."
        return "Theo lịch Việt Nam, ngày này là ${lunarName(vn)}. $other, $tail"
    }

    /** "mùng 1 Tết", "30 tháng Chạp", "Rằm tháng Tám", "mùng 10 tháng Ba". */
    fun lunarName(l: LunarDate): String {
        if (l.month == 1 && !l.isLeap && l.day <= 3) return "mùng ${l.day} Tết"
        val day = when { l.day == 15 -> "Rằm"; l.day <= 10 -> "mùng ${l.day}"; else -> "${l.day}" }
        return "$day tháng ${lunarMonthName(l.month)}" + if (l.isLeap) " nhuận" else ""
    }

    /** "2 giờ 24 chiều 22/11" theo giờ Việt Nam. */
    fun momentVn(epochSecond: Long, withDate: Boolean = true): String {
        val local = epochSecond + 7 * 3600
        val days = local.floorDiv(86_400L)
        val sec = local - days * 86_400L
        val c = clockText((sec / 3600).toInt(), ((sec % 3600) / 60).toInt())
        if (!withDate) return c
        val d = LunarCalendar.jdToDate((days + 2_440_588L).toInt())
        return "$c ${d.day}/${d.month}"
    }

    /**
     * Các mục Tra cứu chi tiết. [p]: phần theo tuổi khi có năm sinh; [mine]: đang xem chế độ Theo tuổi.
     * Dòng kind 8 có tone khác 0 tô màu nhãn (xanh hợp, đỏ khắc).
     */
    fun lookup(d: DayDetailGeneral, p: DayDetailPersonal? = null, mine: Boolean = false): List<LookupRow> {
        val i = d.info
        val rows = mutableListOf<LookupRow>()
        val vk = VanKhiExplain.of(i)
        val vkWord = partWord(d.parts.firstOrNull()?.value ?: 0.0)
        fun list(l: List<Pair<String, List<Chi>>>) = l.joinToString(" · ") { (k, v) -> v.joinToString(", ") { it.label } + " ($k)" }
        rows += LookupRow(
            "Can chi · Vận khí", "Ngày ${i.canChiDay.label} · tháng ${i.canChiMonth.label} · ${vkWord.lowercase()}", ratingTone(vkWord),
            buildList {
                add(LookupLine(7, "Nội khí", vk.noiKhi.label, vk.noiKhi.tone, "can và chi của ngày"))
                add(LookupLine(0, "", vk.noiKhi.text))
                add(LookupLine(7, "Khí tháng", vk.khiThang.label, vk.khiThang.tone, "ngày so với tháng ${i.canChiMonth.label}"))
                add(LookupLine(4, "", vk.canThang)); add(LookupLine(4, "", vk.chiThang))
                add(LookupLine(1, "", vk.khiThang.text))
                add(LookupLine(1, "", "Tuổi hợp, tuổi kỵ"))
                if (vk.hop.isNotEmpty()) add(LookupLine(3, "Hợp", list(vk.hop), 1))
                if (vk.ky.isNotEmpty()) add(LookupLine(3, "Kỵ", list(vk.ky), -2))
                add(LookupLine(2, "", "Xét theo địa chi năm sinh (con giáp). " + when {
                    p != null && mine -> "Riêng cho tuổi của bạn, xem thẻ “Ngày này với tuổi” ở trên."
                    p != null -> "Chọn “Theo tuổi” ở thẻ Tóm tắt ngày để xem riêng cho tuổi của bạn."
                    else -> "Nhập năm sinh để xem riêng cho tuổi của bạn."
                }))
            },
        )
        val nap = i.napAm
        rows += LookupRow("Ngũ hành nạp âm", "${nap.name} · hành ${nap.element}", 0, buildList {
            add(LookupLine(1, "", "${nap.name}, nghĩa là ${NapAmNotes.GLOSS[nap.name] ?: nap.name}."))
            NapAmNotes.IMAGE[nap.name]?.let { add(LookupLine(0, "", it)) }
            NapAmNotes.cycleText(nap.element)?.let { add(LookupLine(8, "Sinh khắc", it)) }
            val m = p?.lines?.firstOrNull { it.title.startsWith("Nạp âm") }
            if (m != null) {
                val birthNap = m.title.removePrefix("Nạp âm · ").substringBefore(" – ")
                // Nạp âm của tuổi không sợ hành khắc mình (Lộ Bàng Thổ gặp Mộc…), cùng ngoại lệ với Tử vi hôm nay.
                val spared = m.tone < 0 && com.rvn.licham.core.tuvi.DailyTuVi.NAP_AM_EXCEPTIONS[birthNap] == nap.element
                val body = if (spared) "${m.body.substringBefore(":")}, nhưng theo sách lịch xưa $birthNap không sợ hành ${nap.element}." else m.body
                add(LookupLine(8, "Với mệnh $birthNap", body, if (spared) 0 else m.tone))
            } else add(LookupLine(2, "", "Nhập năm sinh ở thẻ Tóm tắt ngày để xem ngày này với mệnh của bạn."))
            val (good, _) = Traditions.luckyColors(nap.element)
            if (good.isNotEmpty()) add(LookupLine(8, "Màu hợp", good.joinToString(", ").lowercase().replaceFirstChar { it.uppercase() } + "."))
            add(LookupLine(2, "", "Nạp âm là tên hành gán cho mỗi cặp can chi trong vòng Lục thập hoa giáp; cứ hai cặp liền nhau, một dương một âm, chung một nạp âm, nên 60 cặp có 30 nạp âm."))
        })
        val starTone = if (i.star28.nature.contains("Xấu")) -2 else if (i.star28.nature.contains("Tốt")) 1 else 0
        val nature28 = if (i.star28.nature == "Trung bình") "Bình" else i.star28.nature
        rows += LookupRow("Nhị thập bát tú", "Sao ${SoftCopy.STAR28_FULL[i.star28.name] ?: i.star28.name} · $nature28", starTone,
            listOf(LookupLine(0, "", SoftCopy.star28(i.star28.name, i.star28.description))))
        d.truc?.let { t ->
            rows += LookupRow("Thập nhị trực", "Trực ${t.name} · ${t.rating}", ratingTone(t.rating),
                listOf(LookupLine(0, "", t.description), LookupLine(3, "Nên", t.good, 1), LookupLine(3, "Tránh", t.bad, -2)))
        }
        rows += term(i.jd)
        chinaDiff(i.jd)?.let { rows += LookupRow("Lịch Trung Hoa", "Ghi khác lịch Việt Nam một ngày", 0, listOf(LookupLine(0, "", it))) }
        rows += LookupRow("Sao Ngọc Hạp", "${i.catTinh.size} sao tốt · ${i.hungSat.size} sao xấu", 0, buildList {
            add(LookupLine(2, "", "Sao Hoàng đạo, Hắc đạo tính theo tháng âm như lịch phổ thông. Các sao khác theo tháng tiết khí (nguyệt kiến) như Hiệp Kỷ Biện Phương Thư, cùng cách tính trực, nên có ngày khác lịch phổ thông."))
            i.catTinh.forEach { add(LookupLine(5, StarNames.display(it.name), SoftCopy.star(it.name, it.description), 1)) }
            i.hungSat.forEach { add(LookupLine(5, StarNames.display(it.name), SoftCopy.star(it.name, it.description), -2)) }
        })
        rows += LookupRow("Lục diệu (Tiểu Lục Nhâm)", "Ngày ${d.lucDieu.name} · ${d.lucDieu.rating}", ratingTone(d.lucDieu.rating), buildList {
            add(LookupLine(0, "", d.lucDieu.description))
            if (d.lucDieu.extra.isNotEmpty()) add(LookupLine(6, "", d.lucDieu.extra))
            add(LookupLine(2, "", "Theo phép Tiểu Lục Nhâm, sáu cung tính theo tháng và ngày âm lịch, xếp Đại An, Lưu Liên, Tốc Hỷ, Xích Khẩu, Tiểu Cát, Không Vong. Giờ đi Lý Thuần Phong (thẻ Xuất hành → Giờ đi) theo bảng của lịch Việt, xếp Tốc Hỷ trước Lưu Liên, nên hai bảng có giờ gọi tên khác nhau. Bảng ngày xuất hành Khổng Minh cũng là một cách tính khác, có ngày bên này tốt, bên kia xấu."))
        })
        fun banhTo(head: String, raw: String): LookupLine? {
            if (raw.isEmpty()) return null
            val han = raw.substringBefore(" - ").trim().replaceFirstChar { it.lowercase() }
            val nghia = raw.substringAfter(" - ", "").trim()
            return LookupLine(9, head, han, hint = nghia)
        }
        rows += LookupRow("Bành Tổ bách kỵ", d.banhToHead.substringAfter(" - ").ifBlank { "Ngày ${i.canChiDay.label}" }, 0,
            listOfNotNull(banhTo(i.canChiDay.can.label, d.banhToHead), banhTo(i.canChiDay.chi.label, d.banhToBody)))
        return rows
    }

    /** Tiết khí của ngày theo lệ lịch giấy (tiết lúc cuối ngày): giờ giao tiết, khung tiết, tiết kế, ý nghĩa mùa. */
    fun term(jd: Int): LookupRow {
        val term = SolarTermNotes.termOf(jd)
        val startAt = SolarTermNotes.startMoment(jd)
        val win = SolarTerms.termWindow(SolarTerms.startOfDayEpoch(jd) + 86_399)
        val next = SolarTerm.ofLongitude(term.longitude + 15)
        val sub = when {
            startAt != null -> "Hôm nay ${momentVn(startAt, false)} giao tiết ${term.label}"
            win != null -> "Tiết ${term.label} · đến ${momentVn(win.second)}"
            else -> "Tiết ${term.label}"
        }
        return LookupRow("Tiết khí", sub, if (startAt != null) 2 else 0, buildList {
            add(LookupLine(0, "", SoftCopy.TERM[term.label] ?: ""))
            if (win != null) add(LookupLine(1, "", "Tiết ${term.label} từ ${momentVn(win.first)} đến ${momentVn(win.second)}, sau đó là tiết ${next.label}."))
            if (startAt != null) add(LookupLine(2, "", "Ngày giao tiết là ngày đầu tiết mới, như lịch giấy; trực cũng tính theo tiết mới ngay trong ngày."))
            add(LookupLine(2, "", "Giờ giao tiết tính theo giờ Việt Nam."))
        })
    }

}
