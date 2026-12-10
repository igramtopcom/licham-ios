package com.rvn.licham.core.score

import com.rvn.licham.core.score.LoBan.Ruler

/**
 * Lối vào [LoBan] cho app iOS: trả kiểu Swift đọc thẳng được (không Pair, không khoảng số Kotlin).
 * Lời màn Thước Lỗ Ban chép từ androidApp ui/loban/LoBanPage.kt (origin/main); sửa lời thì sửa cả hai nơi.
 */
object LoBanUi {
    data class Tab(val ruler: Ruler, val title: String, val sub: String, val measure: String, val how: String)

    val TABS: List<Tab> = listOf(
        Tab(Ruler.THONG_THUY, "Cửa, ô thoáng", "thước 52,2 cm", "Đo lọt lòng cửa: rộng và cao (thông thủy)",
            "Đo lọt lòng: khoảng trống bên trong khung, không tính khung cửa. Đo cả chiều rộng và chiều cao. Dùng cho cửa chính, cửa sổ, ô thoáng, giếng trời. " +
                "Cửa đi cao từ 196 đến 202 cm rơi vào cung Thiên tặc (cung đen); nên chọn 204 cm hoặc từ 210 đến 213 cm."),
        Tab(Ruler.DUONG_TRACH, "Bếp, đồ đạc", "thước 42,9 cm", "Đo phủ bì bếp, bậc, giường, tủ, khung cửa: dài, rộng, cao",
            "Đo phủ bì: kích thước bên ngoài của khối đặc. Dùng cho bệ bếp, bậc thềm, bậc cầu thang, giường, tủ, kệ. " +
                "Khung cửa: đo mép ngoài khung, lớn hơn số lọt lòng bằng bề dày hai bên khung."),
        Tab(Ruler.AM_PHAN, "Bàn thờ", "thước 38,8 cm", "Đo bàn thờ, tủ thờ (ngang, sâu, cao)",
            "Đo kích thước bên ngoài của bàn thờ, tủ thờ, khám thờ: chiều ngang, chiều sâu, chiều cao."),
    )

    /** Khóa lưu, phần thước, số mặc định của 8 ô số đo (thứ tự như Android). */
    val KEYS = listOf("door", "solid", "altarW", "altarD", "altarH", "doorH", "solidW", "solidH")
    val PARTS = listOf(LoBan.Part.DOOR_W, LoBan.Part.SOLID, LoBan.Part.ALTAR_W, LoBan.Part.ALTAR_D, LoBan.Part.ALTAR_H, LoBan.Part.DOOR_H, LoBan.Part.SOLID, LoBan.Part.SOLID)
    val DEFAULTS = listOf(81.0, 197.0, 176.0, 61.0, 127.0, 212.0, 153.0, 82.0)

    /** Điểm ảnh mỗi cm trên thước: thước nhiều cung hẹp thì phóng to để mỗi cung rộng khoảng 64 điểm. */
    fun pxPerCm(r: Ruler): Double = when (r) { Ruler.THONG_THUY -> 10.0; Ruler.DUONG_TRACH -> 12.0; Ruler.AM_PHAN -> 16.0 }

    fun cungs(r: Ruler): List<LoBan.Cung> = LoBan.CUNG.getValue(r)

    fun cungWidth(r: Ruler): Double = LoBan.cungWidth(r)

    fun read(cm: Double, r: Ruler): LoBan.Reading = LoBan.read(cm, r)

    /** Số đẹp gần nhất (dưới, trên), bỏ ô trống; bàn thờ ưu tiên đẹp cả thước 42,9. */
    fun nearest(cm: Double, r: Ruler, altar: Boolean): List<Double> =
        (if (altar) LoBan.nearestGoodBoth(cm, r, Ruler.DUONG_TRACH) else LoBan.nearestGood(cm, r)).toList().filterNotNull()

    fun commonGood(slot: Int): List<Double> = LoBan.commonGood(PARTS[slot])

    fun frame(w: Double, h: Double, t: Double): LoBan.Frame = LoBan.frameOuter(w, h, t)

    data class Span(val from: Double, val to: Double)
    data class RangeRow(val cung: LoBan.Cung, val spans: List<Span>)

    fun goodRanges(r: Ruler): List<RangeRow> = LoBan.goodRanges(r).map { (c, rs) -> RangeRow(c, rs.map { Span(it.start, it.endInclusive) }) }

    /** Các thước khác để đối chiếu cùng số đo (cửa: bỏ 42,9 vì xem ở thẻ khung). */
    fun others(r: Ruler): List<Ruler> = Ruler.entries.filter { it != r && !(r == Ruler.THONG_THUY && it == Ruler.DUONG_TRACH) }.sortedBy { it != Ruler.DUONG_TRACH }

    fun fmt(v: Double): String {
        val r = kotlin.math.round(v * 10) / 10.0
        return (if (r % 1.0 == 0.0) r.toLong().toString() else r.toString()).replace('.', ',')
    }

    fun num(v: Double, mm: Boolean): String = if (mm) "${kotlin.math.round(v * 10).toLong()}" else fmt(v)
    fun len(v: Double, mm: Boolean): String = "${num(v, mm)} ${if (mm) "mm" else "cm"}"
    fun verdict(x: LoBan.Reading): String = when { !x.good -> "nên tránh"; x.nearEdge -> "tốt nhưng sát mép"; else -> "tốt" }

    fun frameSumW(w: Double, t: Double, mm: Boolean) = "${num(w, mm)} + 2 × ${num(t, mm)} = ${len(LoBan.frameOuter(w, 0.0, t).width, mm)}"
    fun frameSumH(h: Double, t: Double, mm: Boolean) = "${num(h, mm)} + ${num(t, mm)} = ${len(LoBan.frameOuter(0.0, h, t).height, mm)}"

    /** Lời dưới kết luận: sát mép, hoặc cung đen thì dời bao nhiêu; null là không có. */
    fun note(cm: Double, r: Ruler, mm: Boolean): String? {
        val reading = LoBan.read(cm, r)
        return when {
            reading.good && reading.nearEdge -> {
                val left = kotlin.math.floor(reading.toNeighbor * 10 + 1e-6).toInt()
                if (left < 1) "Số này nằm đúng mép cung ${reading.neighbor.name}; nên chọn một số trong mục Số đẹp gần nhất."
                else "Chỉ còn $left mm là sang cung ${reading.neighbor.name}; nên chọn một số trong mục Số đẹp gần nhất."
            }
            !reading.good -> LoBan.nearestGoodCung(cm, r)?.let { f ->
                val verb = if (f.delta < 0) "Bớt" else "Thêm"
                val gap = kotlin.math.floor(LoBan.read(f.target, r).let { minOf(it.toLower, it.toUpper) } * 10 + 1e-6).toInt()
                val use = f.suggest?.let { " Nên dùng ${len(it, mm)} cho chắc." } ?: ""
                "$verb ${len(kotlin.math.abs(f.delta), mm)} (${if (f.delta < 0) "xuống" else "lên"} ${len(f.target, mm)}) là vào hẳn cung ${f.cung.name} (cung đỏ), cách mép $gap mm.$use"
            }
            else -> null
        }
    }

    /** Chữ gửi thợ (shareText Android). [v]: 8 ô số đo theo [KEYS]. */
    fun shareText(tabIndex: Int, v: List<Double>, mm: Boolean, frameT: Double): String {
        val u = if (mm) "mm" else "cm"
        fun names(r: Ruler, vararg xs: Double) = xs.joinToString(", ") { x ->
            LoBan.read(x, r).let { it.cung.name + when { !it.good -> " (nên tránh)"; it.nearEdge -> " (sát mép)"; else -> "" } }
        }
        fun dims(vararg xs: Double) = xs.joinToString(" × ") { num(it, mm) } + " $u"
        val lines = when (tabIndex) {
            0 -> {
                val f = LoBan.frameOuter(v[0], v[5], frameT)
                listOf(
                    "Cửa lọt lòng ${dims(v[0], v[5])} (rộng × cao): ${names(Ruler.THONG_THUY, v[0], v[5])} (thước 52,2)",
                    "Khung phủ bì ${dims(f.width, f.height)}, khung dày ${num(frameT, mm)} $u: ${names(Ruler.DUONG_TRACH, f.width, f.height)} (thước 42,9)",
                )
            }
            1 -> listOf("Đồ đạc ${dims(v[1], v[6], v[7])} (dài × rộng × cao): ${names(Ruler.DUONG_TRACH, v[1], v[6], v[7])} (thước 42,9)")
            else -> listOf(
                "Bàn thờ ${dims(v[2], v[3], v[4])} (ngang × sâu × cao): ${names(Ruler.AM_PHAN, v[2], v[3], v[4])} (thước 38,8)",
                "Trên thước 42,9: ${names(Ruler.DUONG_TRACH, v[2], v[3], v[4])}",
            )
        }
        return (lines + "" + "Lịch Âm · Thước Lỗ Ban").joinToString("\n")
    }
}
