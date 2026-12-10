package com.rvn.licham.core.score

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.XuatHanhDirections
import com.rvn.licham.core.score.BatTrach.Star
import kotlin.math.roundToInt

/**
 * Lời và luật La bàn phong thủy cho app iOS (Swift đọc thẳng được).
 * Chép từ androidApp ui/compass/CompassText.kt và CompassScreen.kt (origin/main); test LaBanUiParityTest giữ hai bên khớp.
 */
object CompassUi {
    val MODES = listOf("Đo hướng", "Hợp tuổi", "Xuất hành")
    const val READING_FIRST = "Đang đọc la bàn…"
    const val TILT = "Để máy nằm ngang hơn"

    /** Người để xem hợp tuổi: năm sinh âm + giới tính → cung phi. */
    data class Person(val name: String, val lunarYear: Int, val male: Boolean, val own: Boolean = false, val quick: Boolean = false) {
        val cung: PersonalFacts.CungPhi get() = PersonalFacts.cungPhi(lunarYear, male)
        val who: String get() = when { own -> "bạn"; quick -> name.replaceFirstChar { it.lowercase() }; else -> name }
        val ageWho: String get() = when { own -> "bạn"; quick -> CanChiCalculator.year(lunarYear).label; else -> name }
        val chipSub: String get() = if (quick) "$lunarYear · ${if (male) "Nam" else "Nữ"} · ${cung.name}" else "${CanChiCalculator.year(lunarYear).label} $lunarYear · ${cung.name}"
        /** Dòng tiêu đề thanh tuổi trên la bàn Hợp tuổi. */
        val barTitle: String get() = CanChiCalculator.year(lunarYear).label.let { if (quick) "Tuổi $it $lunarYear" else "$name · $it $lunarYear" }
    }

    /** Người xem được: chính chủ (đủ năm sinh, giới tính) rồi người thân có năm sinh và giới tính (gender 0 nam, 1 nữ). */
    fun people(selfYear: Int, selfFemale: Int, family: List<com.rvn.licham.core.home.FamilyMember>): List<Person> = buildList {
        if (selfYear > 0 && selfFemale >= 0) add(Person("Bạn", selfYear, selfFemale == 0, own = true))
        family.filter { it.year > 0 && (it.gender == 0 || it.gender == 1) }.forEach { add(Person(it.name, it.year, it.gender == 0)) }
    }

    /** Dòng ngày của thẻ Hướng xuất hành: "Hôm nay · Thứ Năm 10/12/2026 · 1/11 âm · ngày Giáp Tý". */
    fun travelHead(jd: Int, today: Int, canChi: String): String {
        val s = com.rvn.licham.core.calendar.LunarCalendar.jdToDate(jd)
        val l = com.rvn.licham.core.calendar.LunarCalendar.jdToLunar(jd)
        return (if (jd == today) "Hôm nay · " else "") + "${com.rvn.licham.core.home.WEEKDAY_NAMES[com.rvn.licham.core.home.weekdayIndex(jd)]} ${s.day}/${s.month}/${s.year} · ${l.day}/${l.month} âm · ngày $canChi"
    }

    fun quick(year: Int, male: Boolean): Person = Person("Tuổi ${CanChiCalculator.year(year).label}", year, male, quick = true)

    fun yearLabel(year: Int): String = CanChiCalculator.year(year).label

    fun mountainLine(deg: Float): String =
        "Hướng ${BatTrach.MOUNTAINS[BatTrach.mountainIndex(deg)]} (${BatTrach.DIRECTIONS[BatTrach.directionIndex(deg)]})"

    fun houseLine(deg: Float): String {
        val s = BatTrach.mountainIndex(deg)
        val back = BatTrach.DIRECTIONS[(BatTrach.directionIndex(deg) + 4) % 8]
        return "${mountainLine(deg)} · tọa ${BatTrach.MOUNTAINS[(s + 12) % 24]}, lưng nhà về $back"
    }

    /** Ô kết luận: tone 0 tốt, 1 chưa hợp, 2 trung tính. */
    data class Badge(val text: String, val tone: Int)

    fun badgeFor(tab: Int, d: Int, deg: Float, noisy: Boolean, edge: Boolean, ready: Boolean, p: Person?, hy: Int, tai: Int, hac: Int): Badge? {
        if (tab != 2 && p == null) return null
        if (!ready) return null
        if (noisy) return Badge("Chưa kết luận được", 2)
        if (edge) return Badge("Gần ranh giới ${BatTrach.DIRECTIONS[d]} / ${BatTrach.DIRECTIONS[CompassMath.neighbourAcross(deg)]}", 2)
        if (tab == 0 || tab == 1) {
            val s = BatTrach.star(p!!.cung.name, d)
            val who = if (tab == 0) " ${if (s.good) "hợp" else "chưa hợp"} tuổi ${p.ageWho}" else ""
            return when {
                tab == 0 -> Badge("${s.label} ·$who", if (s.good) 0 else 1)
                s == Star.SINH_KHI -> Badge("Sinh Khí · hướng tốt nhất", 0)
                s.good -> Badge("${s.label} · hợp tuổi", 0)
                else -> Badge("${s.label} · chưa hợp tuổi", 1)
            }
        }
        val good = listOfNotNull("Hỷ Thần".takeIf { hy == d }, "Tài Thần".takeIf { tai == d })
        return when {
            hac == d && good.isNotEmpty() -> Badge("Có cả ${good.joinToString(", ")} và Hạc Thần", 2)
            hac == d -> Badge("Hướng Hạc Thần · nên tránh khi xuất hành", 1)
            good.isNotEmpty() -> Badge("Đúng hướng ${good.joinToString(", ")}", 0)
            else -> Badge("Không trùng hướng thần nào", 2)
        }
    }

    fun dirNames(dirs: List<Int>): String {
        val n = dirs.map { BatTrach.DIRECTIONS[it] }
        return if (n.size <= 1) n.joinToString() else n.dropLast(1).joinToString(", ") + " hoặc " + n.last()
    }

    fun notGoodAdvice(p: Person, dir: Int, door: Boolean): List<String>? {
        val cung = p.cung.name
        if (BatTrach.star(cung, dir).good) return null
        val good = BatTrach.directionsOf(cung).filter { it.second.good }.map { it.first }
        val of = if (p.own) "của bạn" else "của ${p.who}"
        return listOf(
            if (door) "Không cần đổi cửa. Thường chỉ cần đặt đồ trong nhà theo 4 hướng tốt $of: ${dirNames(good)}."
            else "Không sao. Thường chỉ cần đặt đồ trong nhà theo 4 hướng tốt $of: ${dirNames(good)}.",
            "Bếp: đặt ở phía chưa hợp, nhất là ${dirNames(kitchenSides(cung, if (door) dir else null))}; hướng bếp (sau lưng người đứng nấu) quay về hướng tốt. Bếp không nhìn thẳng ra cửa chính.",
            "Giường kê để đỉnh đầu về hướng tốt. Bàn thờ, bàn làm việc quay mặt về hướng tốt.",
            "Có cổng hay cửa phụ ở hướng tốt thì đi lối đó nhiều hơn.",
            "Các thầy xem khác nhau, tùy nhà. Cần kỹ thì nhờ thầy xem tận nơi.",
        )
    }

    fun kitchenSides(cung: String, door: Int?): List<Int> {
        val rows = BatTrach.directionsOf(cung)
        return listOf(Star.TUYET_MENH, Star.NGU_QUY, Star.LUC_SAT, Star.HOA_HAI)
            .map { s -> rows.first { it.second == s }.first }.filter { it != door }.take(2)
    }

    fun savedHouseLine(dir: Int): String = "Đã lưu nhà hướng ${BatTrach.DIRECTIONS[dir]} · Xem cách sắp xếp"

    /** Số độ nhập tay; -1 khi sai. */
    fun parseDegrees(text: String): Float {
        val t = text.trim().removeSuffix("°").trim().replace(',', '.')
        if (t.isEmpty()) return -1f
        val v = t.toFloatOrNull() ?: return -1f
        if (v.isNaN() || v < 0f || v > 360f) return -1f
        return if (v == 360f) 0f else v
    }

    fun mountainDeg(s: Int): Float = (s * 15 % 360).toFloat()
    fun mountainsOf(d: Int): List<Int> = listOf(3 * d - 1, 3 * d, 3 * d + 1).map { (it + 24) % 24 }

    const val MAX_READS = 3
    fun decodeReads(s: String): List<Float> = s.split(';').mapNotNull { it.toFloatOrNull() }
    fun addRead(s: String, deg: Float): String = (decodeReads(s) + BatTrach.normalize(deg)).takeLast(MAX_READS).joinToString(";")

    /** agree: 0 mới một lần, 1 khớp, 2 lệch. */
    data class ReadLog(val text: String, val agree: Int)

    fun readLog(s: String): ReadLog? {
        val reads = decodeReads(s)
        if (reads.isEmpty()) return null
        val deg = reads.map { "${it.roundToInt() % 360}°" }
        val dirs = reads.map { BatTrach.directionIndex(it) }
        if (reads.size == 1) return ReadLog(
            "Lần 1: ${deg[0]}, ${BatTrach.DIRECTIONS[dirs[0]]}. Nên đo thêm 1–2 lần: bấm Mở khóa, dời sang chỗ khác vài bước rồi khóa lại.", 0,
        )
        val head = "${reads.size} lần: ${deg.joinToString(", ")}"
        val set = dirs.distinct()
        return if (set.size == 1) ReadLog("$head · khớp, ${BatTrach.DIRECTIONS[set[0]]}", 1)
        else ReadLog("$head · lệch hướng (${dirNames(set).replace(" hoặc ", " và ")}). Nên đo lại: đứng giữa cửa, xa đồ sắt, xe máy.", 2)
    }

    fun meaning(s: Star): String = when (s) {
        Star.SINH_KHI -> "tài lộc, công danh · tốt nhất"
        Star.THIEN_Y -> "sức khỏe, quý nhân"
        Star.DIEN_NIEN -> "hòa thuận, bền lâu"
        Star.PHUC_VI -> "bình yên, vững vàng"
        Star.HOA_HAI -> "dễ trắc trở nhỏ"
        Star.LUC_SAT -> "dễ bất hòa, hiểu lầm"
        Star.NGU_QUY -> "dễ hao tài, thị phi"
        Star.TUYET_MENH -> "kém nhất · nên tránh"
    }

    fun starLabel(s: Star): String = if (s == Star.DIEN_NIEN) "Diên Niên (Phúc Đức)" else s.label

    /** Một dòng trong thẻ 8 hướng. */
    data class EightRow(val dir: Int, val name: String, val star: String, val meaning: String, val good: Boolean)

    fun eight(p: Person): List<EightRow> = BatTrach.directionsOf(p.cung.name).map { (d, s) ->
        EightRow(d, BatTrach.DIRECTIONS[d], starLabel(s), meaning(s), s.good)
    }

    fun star(cung: String, d: Int): Star = BatTrach.star(cung, d)

    /** Ô mặt la bàn tô đậm (Sinh Khí, Tuyệt Mệnh). */
    fun strong(s: Star): Boolean = s == Star.SINH_KHI || s == Star.TUYET_MENH

    val HOW_STEPS = listOf(
        "Đứng trong nhà, cách cửa chính 1–2 bước, mặt nhìn thẳng ra ngoài.",
        "Để máy nằm ngang trước ngực, đầu máy chỉ thẳng ra cửa, vuông góc với mặt cửa.",
        "Tránh xa cửa sắt, cửa cuốn, xe máy, tủ lạnh. Chờ số đứng yên rồi bấm Khóa hướng. Nên đo 2–3 lần ở các chỗ khác nhau.",
    )

    // ---- Xuất hành

    /** Hướng thần trong ngày (0 Bắc … 7 Tây Bắc); -1 khi không có. */
    data class Travel(val hy: Int, val tai: Int, val hac: Int, val canChi: String, val note: String?)

    fun travel(jd: Int): Travel {
        val day = DayCalculator.of(jd)
        val hy = BatTrach.directionOfName(XuatHanhDirections.hyThan(day.canChiDay.can)) ?: -1
        val tai = BatTrach.directionOfName(XuatHanhDirections.taiThan(day.canChiDay.can).direction) ?: -1
        val hac = XuatHanhDirections.hacThan(day.canChiDay)?.let { BatTrach.directionOfName(it) } ?: -1
        val note = if (hac >= 0 && (hac == hy || hac == tai))
            XuatHanhDirections.dirs(day.canChiDay).note ?: "${travelDir(hac)} có cả thần tốt và Hạc Thần: nên chọn hướng thần tốt còn lại."
        else null
        return Travel(hy, tai, hac, day.canChiDay.label, note)
    }

    fun travelDir(i: Int): String = BatTrach.DIRECTIONS[i].let { if (' ' in it) it else "Chính $it" }

    /** Gilroy chấm "ỵ" lệch phải: đổi thành "y" để vẽ, trả vị trí cần tự chấm. */
    fun dotlessY(text: String): String = text.replace('ỵ', 'y')
    fun dotBelowY(text: String): List<Int> = text.indices.filter { text[it] == 'ỵ' }
}
