// Chép từ androidApp ui/huong/HuongHousePlan.kt (origin/main) cho app iOS dùng chung lời; sửa lời thì sửa cả hai nơi.
package com.rvn.licham.core.huong

import com.rvn.licham.core.score.BatTrach
import com.rvn.licham.core.score.BatTrach.Star
import com.rvn.licham.core.score.CompassMath
import com.rvn.licham.core.score.HuongHopTuoi
import com.rvn.licham.core.score.HuongHopTuoi.Room
import com.rvn.licham.core.huong.HuongStore.Mark

/*
 * Sơ đồ 9 ô căn nhà (SPEC-033, kế hoạch 8 điểm XH4), phần lời tách khỏi giao diện để test và in mẫu.
 * - Sơ đồ nhìn từ trên xuống, cửa chính ở cạnh dưới; ô ra phương vị theo hướng nhà đã chọn hoặc đã đo ([HuongHopTuoi.cellDir]).
 * - Tô 8 ô quanh trung cung theo 8 sao Bát Trạch của chủ nhà (mệnh quái); trung cung không tô.
 * - Mỗi thứ đánh dấu (cửa chính, bếp, phòng ngủ, bàn thờ, bàn làm việc) có lời: hợp hay chưa cho đúng việc đó,
 *   ô nên dời tới nếu muốn đổi, cách hóa giải nhẹ của XH3 nếu không đổi được. Bếp theo lệ "tọa hung, hướng cát".
 * - Lời cảnh báo an toàn ([planSafety]) và các chỗ "tùy nhà" ([planSchoolNotes]) không khóa.
 */

/** Thứ đánh dấu được trên sơ đồ; [room] là việc tương ứng của Xem hướng (quyền mở theo việc đó). */
enum class PlanKind(val code: String, val room: Room, val label: String, val multi: Boolean) {
    CUA("cua", Room.NHA, "Cửa chính", false),
    BEP("bep", Room.BEP, "Bếp", false),
    NGU("ngu", Room.GIUONG, "Phòng ngủ", true),
    THO("tho", Room.BAN_THO, "Bàn thờ", false),
    LAM("lam", Room.BAN_LAM_VIEC, "Bàn làm việc", true);

    companion object { fun of(code: String): PlanKind? = entries.firstOrNull { it.code == code } }
}

/** Tên vị trí trong nhà của 9 ô; trái, phải tính khi bước từ cửa chính vào nhà. */
val CELL_NAME = HuongHopTuoi.CELL_NAME

/** "Tây Bắc" hoặc "Giữa nhà". */
fun cellLabel(houseDir: Int, cell: Int): String = HuongHopTuoi.cellDir(houseDir, cell)?.let { DIRS[it] } ?: "Giữa nhà"

/** Cửa chính chưa đánh dấu thì mặc định ở ô giữa phía trước (cửa nằm giữa mặt tiền). */
fun effectiveMarks(marks: List<Mark>): List<Mark> =
    if (marks.none { it.kind == PlanKind.CUA.code }) listOf(Mark(PlanKind.CUA.code, 7)) + marks else marks

/**
 * Bật / tắt một thứ ở ô [cell]. Cửa chính chỉ ở hàng trước. Bếp, bàn thờ: một chỗ (đánh dấu ô khác là dời sang).
 * Phòng ngủ, bàn làm việc: mỗi người một chỗ ([who]), nhiều người thì nhiều ô.
 */
fun toggleMark(marks: List<Mark>, kind: PlanKind, cell: Int, who: String? = null): List<Mark> {
    if (kind == PlanKind.CUA && cell !in HuongHopTuoi.FRONT) return marks
    val w = if (kind.multi) who else null
    val same = marks.firstOrNull { it.kind == kind.code && it.who == w }
    val rest = marks - listOfNotNull(same).toSet()
    return if (same?.cell == cell) rest else rest + Mark(kind.code, cell, w)
}

enum class Tone(val label: String) { GOOD("Hợp"), OK("Dùng được"), MOVE("Nên dời khi tiện"), MID("Tùy nhà") }

/**
 * Lời cho một thứ đã đánh dấu. [head]: "Bếp · góc trong cùng bên trái"; [where]: "Ô Tây Bắc · Ngũ Quỷ với tuổi bạn";
 * [better]: ô nên dời tới; [fix]: chưa dời được thì làm gì; [notes]: miệng bếp, người nằm cùng, người lớn tuổi…
 */
data class PlanLine(
    val mark: Mark, val kind: PlanKind, val dir: Int?, val star: Star?, val who: HPerson, val tone: Tone,
    val head: String, val where: String, val verdict: String, val better: String?, val fix: String?, val notes: List<String>,
    /** Bếp: trọn khuyến nghị bếp ([HuongHopTuoi.kitchenAdvice]) để Chọn ngày sửa bếp đọc đúng lời của sơ đồ. */
    val kitchen: HuongHopTuoi.KitchenAdvice? = null,
)

/**
 * Bối cảnh của sơ đồ: hướng nhà [houseDir], chủ nhà [host] (tô sao theo người này), người trong nhà [people],
 * người nấu chính [cook], hướng miệng bếp đã đo [bepDeg], các năm đang xét để tránh phía kỵ khi sửa lớn [years].
 */
data class PlanCtx(
    val houseDir: Int, val host: HPerson, val people: List<HPerson> = listOf(host), val cook: HPerson? = null,
    val bepDeg: Float? = null, val years: List<YearAvoid> = emptyList(), val nowYear: Int = 2026,
) {
    val pairs: List<Couple> by lazy { couples(people) }
    fun person(id: String?): HPerson = people.firstOrNull { it.id == id } ?: host
}

// ------------------------------------------------------------ lời theo ô

private val LOC: Map<PlanKind, Map<Star, String>> = mapOf(
    PlanKind.CUA to mapOf(
        Star.SINH_KHI to "cửa đón Sinh Khí, phía người xưa ưa nhất cho cửa: nhà dễ có lộc, người ra vào hăng hái.",
        Star.THIEN_Y to "cửa ở phía Thiên Y: nhà yên, người trong nhà khỏe, hay gặp người tốt giúp.",
        Star.DIEN_NIEN to "cửa ở phía Diên Niên: trong nhà êm ấm, làm ăn bền chứ không vội.",
        Star.PHUC_VI to "cửa ở phía Phục Vị: nhà vững, ít biến động, tiền vào đều.",
        Star.HOA_HAI to "cửa ở phía Họa Hại, nhẹ nhất trong bốn phía chưa hợp: theo lệ hay vướng việc vặt, giấy tờ lôi thôi.",
        Star.LUC_SAT to "cửa ở phía Lục Sát: người xưa cho là trong nhà dễ lời qua tiếng lại.",
        Star.NGU_QUY to "cửa ở phía Ngũ Quỷ: người xưa dặn giữ cửa nẻo, tiền bạc cẩn thận.",
        Star.TUYET_MENH to "cửa ở phía Tuyệt Mệnh, kém nhất trong bốn phía chưa hợp; không cần đổi cửa, thường chỉ cần đặt bếp, giường, bàn thờ cho hợp.",
    ),
    PlanKind.NGU to mapOf(
        Star.SINH_KHI to "phòng đón Sinh Khí: sáng dậy hăng hái, hợp người đang lo công việc, làm ăn.",
        Star.THIEN_Y to "phòng ở phía Thiên Y: ngủ sâu, mau lại sức; hợp nhất cho người lớn tuổi, người hay mệt.",
        Star.DIEN_NIEN to "phòng ở phía Diên Niên: chủ về hòa thuận, bền lâu; hợp phòng vợ chồng, người lớn tuổi.",
        Star.PHUC_VI to "phòng ở phía Phục Vị: yên tĩnh, dễ ngủ; hợp trẻ nhỏ, người hay lo nghĩ.",
        Star.HOA_HAI to "phòng ở phía Họa Hại, nhẹ nhất trong bốn phía chưa hợp: theo lệ giấc ngủ dễ chập chờn.",
        Star.LUC_SAT to "phòng ở phía Lục Sát: người xưa cho là dễ hiểu lầm nhau vì chuyện nhỏ.",
        Star.NGU_QUY to "phòng ở phía Ngũ Quỷ: theo lệ dễ trằn trọc, nghĩ ngợi chuyện tiền nong.",
        Star.TUYET_MENH to "phòng ở phía Tuyệt Mệnh, kém nhất trong bốn phía chưa hợp: theo lệ sáng dậy dễ uể oải.",
    ),
    PlanKind.THO to mapOf(
        Star.SINH_KHI to "bàn thờ ở phía Sinh Khí: cầu con cháu làm ăn phát đạt.",
        Star.THIEN_Y to "bàn thờ ở phía Thiên Y: cầu ông bà, cha mẹ mạnh khỏe, gặp quý nhân.",
        Star.DIEN_NIEN to "bàn thờ ở phía Diên Niên: cầu gia đạo thuận hòa, họ hàng gắn bó.",
        Star.PHUC_VI to "bàn thờ ở phía Phục Vị: giữ nếp nhà, cầu bình an; app xếp phía này đầu cho bàn thờ.",
        Star.HOA_HAI to "bàn thờ ở phía Họa Hại, nhẹ nhất trong bốn phía chưa hợp: theo lệ việc cúng lễ hay vướng, dễ lỡ dịp.",
        Star.LUC_SAT to "bàn thờ ở phía Lục Sát: người xưa cho là con cháu dễ bất đồng.",
        Star.NGU_QUY to "bàn thờ ở phía Ngũ Quỷ: theo lệ dễ hao tốn, lời ra tiếng vào.",
        Star.TUYET_MENH to "bàn thờ ở phía Tuyệt Mệnh, phía người xưa kiêng nhất cho bàn thờ; có dịp thì chỉnh, không cần vội.",
    ),
    PlanKind.LAM to mapOf(
        Star.SINH_KHI to "chỗ ngồi ở phía Sinh Khí: việc có đà, dễ nảy ý hay.",
        Star.THIEN_Y to "chỗ ngồi ở phía Thiên Y: làm lâu ít mỏi, hay gặp người chỉ dẫn.",
        Star.DIEN_NIEN to "chỗ ngồi ở phía Diên Niên: hợp việc cần giữ khách, làm cùng người khác.",
        Star.PHUC_VI to "chỗ ngồi ở phía Phục Vị: dễ tập trung; nhiều nhà chọn cho bàn học, ôn thi.",
        Star.HOA_HAI to "chỗ ngồi ở phía Họa Hại, nhẹ nhất trong bốn phía chưa hợp: theo lệ việc hay vướng thủ tục.",
        Star.LUC_SAT to "chỗ ngồi ở phía Lục Sát: dễ phân tâm, lắm lời ra tiếng vào.",
        Star.NGU_QUY to "chỗ ngồi ở phía Ngũ Quỷ: theo lệ dễ va chạm với người cùng làm.",
        Star.TUYET_MENH to "chỗ ngồi ở phía Tuyệt Mệnh, kém nhất trong bốn phía chưa hợp: theo lệ dễ nản, việc chậm thành.",
    ),
)

private fun cap(s: String) = s.replaceFirstChar { it.uppercase() }

private fun cellPhrase(h: Int, cell: Int, p: HPerson): String =
    HuongHopTuoi.cellDir(h, cell)?.let { d -> "${CELL_NAME[cell]} (ô ${DIRS[d]}, ${star(p, d).label})" } ?: CELL_NAME[cell]

/** Các ô có thể dời tới (không tính trung cung; cửa chính chỉ hàng trước). */
private fun candidates(kind: PlanKind): List<Int> = if (kind == PlanKind.CUA) HuongHopTuoi.FRONT else (0..8).filter { it != HuongHopTuoi.CENTER }

/** Lời về phía kỵ của năm cho ô [c] (việc sửa lớn: cửa, bếp); null nếu không trùng năm nào đang xét. */
private fun yearClash(ctx: PlanCtx, c: Int): String? {
    val dir = DIRS[HuongHopTuoi.cellDir(ctx.houseDir, c)!!]
    val hit = ctx.years.filter { dir in it.dirs }
    if (hit.isEmpty()) return null
    val ys = ctx.years
    // Năm phong thủy đổi ở Lập Xuân (4/2/2027), không phải Tết.
    fun lx(y: Int) = HuongHopTuoi.dmy(HuongHopTuoi.lapXuanJd(y))
    return when {
        hit.size == ys.size && ys.size == 2 -> "Phía này trùng phía kỵ của cả năm ${ys[0].label} và ${ys[1].label}: nếu sửa lớn thì đợi qua Lập Xuân ${lx(ys[1].lunarYear + 1)}."
        ys.size == 2 && hit[0] == ys[1] -> "Phía này trùng phía kỵ của năm ${ys[1].label}: sửa xong trước Lập Xuân ${lx(ys[1].lunarYear)} thì được, không thì đợi qua năm đó."
        ys.size == 2 -> "Phía này trùng phía kỵ của năm ${ys[0].label}: nên đợi qua Lập Xuân ${lx(ys[1].lunarYear)} rồi hãy sửa."
        else -> "Phía này trùng phía kỵ của năm ${hit[0].label}: nếu sửa lớn thì đợi qua Lập Xuân ${lx(hit[0].lunarYear + 1)}."
    }
}

/**
 * Chọn ô dời tới theo [order] (đã xếp từ nên chọn nhất), bỏ ô đang ở. Cửa chính, bếp là việc sửa lớn: tránh phía kỵ của năm,
 * nếu ô tốt nhất trùng phía kỵ thì nói thêm. Trả (ô, câu), hoặc null nếu không có ô nào.
 */
private fun pickBetter(ctx: PlanCtx, kind: PlanKind, current: Int, order: List<Int>, p: HPerson, lead: String): Pair<Int, String>? {
    val cand = order.filter { it != current }
    if (cand.isEmpty()) return null
    val big = kind == PlanKind.CUA || kind == PlanKind.BEP
    val top = cand.first()
    val pick = if (big) cand.firstOrNull { yearClash(ctx, it) == null } ?: top else top
    var t = "$lead ${cellPhrase(ctx.houseDir, pick, p)}."
    if (big) {
        if (pick != top) t += " Ô ${DIRS[HuongHopTuoi.cellDir(ctx.houseDir, top)!!]} hợp hơn nhưng trùng phía kỵ của năm, nên để sau."
        else yearClash(ctx, pick)?.let { t += " $it" }
    }
    return pick to t
}

/**
 * Các ô tốt của [p] cho việc [kind], xếp theo thứ tự của việc đó; bỏ ô [avoid] (ô có bếp), ô có cửa chính [back] đẩy xuống cuối.
 * Có người nằm cùng [partner] thì ô nhẹ nhất với người đó lên trước.
 */
private fun goodOrder(ctx: PlanCtx, kind: PlanKind, p: HPerson, avoid: Set<Int>, back: Set<Int>, partner: HPerson? = null): List<Int> {
    fun dir(c: Int) = HuongHopTuoi.cellDir(ctx.houseDir, c)!!
    return candidates(kind).filter { c -> star(p, dir(c)).good && c !in avoid }
        .sortedWith(compareBy({ c -> if (c in back) 1 else 0 }, { c -> partner?.let { sev(it, dir(c)) } ?: 0 }, { c -> HuongHopTuoi.rank(p.kua, kind.room, dir(c)) }))
}

/**
 * Cách kê ngay trong ô [cell] cho việc [room] theo tuổi [p]: thử các tường ngoài của ô trước (kê áp tường ngoài là tự nhiên nhất),
 * không tường nào cho hướng tốt thì chỉ vách trong theo trục nhà ([HuongHopTuoi.walls]). Quy tường ra hướng như XH1.
 */
fun placeTip(ctx: PlanCtx, room: Room, cell: Int, p: HPerson): String {
    val h = ctx.houseDir
    fun dirOf(w: Int) = HuongHopTuoi.dirFromWall(room, w)
    fun say(w: Int) = "${wallLabel(room, w).replaceFirstChar { it.lowercase() }}${if (w in HuongHopTuoi.cellWalls(h, cell)) " (tường ngoài)" else " (vách trong hoặc vách ngăn)"} thì ${dirPhrase(room, dirOf(w))}, ${star(p, dirOf(w)).label}"
    val w = roomWallPick(p, room, h, cell)
    val outer = w in HuongHopTuoi.cellWalls(h, cell)
    if (outer) return "Trong ô này: ${say(w)}, hợp ${p.tuoi}."
    val lead = when {
        cell == HuongHopTuoi.CENTER -> "Ô giữa không có tường ngoài"
        HuongHopTuoi.cellWalls(h, cell).all { it == h } -> "Tường ngoài của ô này là mặt tiền có cửa chính, không nên tựa vào"
        else -> "Tường ngoài của ô này chưa cho hướng hợp ${p.tuoi}"
    }
    return "$lead: ${say(w)}, " + if (star(p, dirOf(w)).good) "hợp hơn." else "nhẹ nhất trong các tường không phải mặt tiền; có vách ngăn, bình phong làm chỗ tựa thì quay được về hướng tốt."
}

/**
 * Tường nên tựa cho bàn thờ, giường, bàn làm việc ([room]) theo tuổi [p] khi nhà hướng [houseDir] (XH-c): chỉ các tường có thật theo trục nhà,
 * **không bao giờ tường mặt tiền có cửa chính** (bàn thờ không quay lưng ra cửa). Biết ô trên sơ đồ [cell] thì tường ngoài của ô cho hướng tốt
 * được ưu tiên (kê áp tường ngoài là tự nhiên nhất), không có thì vách trong theo thứ tự hướng tốt của việc. Tab và sơ đồ cùng dùng hàm này.
 */
fun roomWallPick(p: HPerson, room: Room, houseDir: Int, cell: Int?): Int {
    fun r(w: Int) = HuongHopTuoi.rank(p.kua, room, HuongHopTuoi.dirFromWall(room, w))
    cell?.let { c ->
        HuongHopTuoi.cellWalls(houseDir, c).filter { it != houseDir && star(p, HuongHopTuoi.dirFromWall(room, it)).good }.minByOrNull(::r)?.let { return it }
    }
    return (0..3).map { it * 2 + houseDir % 2 }.filter { it != houseDir }.minBy(::r)
}

fun HPerson.kw(): HuongHopTuoi.Who = HuongHopTuoi.Who(kua, title)

/**
 * Trọn khuyến nghị bếp từ dữ liệu Xem hướng (một nguồn cho tab Bếp, sơ đồ, Chọn ngày sửa bếp): chủ nhà [owner], người nấu [cook],
 * hướng nhà [houseDir], các ô đã đánh dấu [marks] (ô bếp, cửa chính, bàn thờ, phòng ngủ), miệng bếp đã đo [bepDeg], năm phong thủy [years].
 */
fun kitchenAdviceFor(
    owner: HPerson, cook: HPerson, houseDir: Int?, marks: List<Mark>?, bepDeg: Float?, years: List<Int>,
): HuongHopTuoi.KitchenAdvice {
    val all = marks?.let { effectiveMarks(it) }.orEmpty()
    fun cells(k: PlanKind) = all.filter { it.kind == k.code }.map { it.cell }.toSet()
    val cell = if (houseDir != null) all.firstOrNull { it.kind == PlanKind.BEP.code }?.cell else null
    return HuongHopTuoi.kitchenAdvice(
        owner.kw(), cook.kw(), houseDir, cell, cells(PlanKind.CUA).ifEmpty { setOf(7) }, cells(PlanKind.THO), cells(PlanKind.NGU),
        bepDeg?.let { BatTrach.directionIndex(it) }, years,
    )
}

/**
 * Dòng Bếp ở trang Xem hướng (Tiện ích), PX-1: cùng nguồn với tab Bếp. [cook] người nấu đã lưu hoặc đoán theo cả nhà,
 * [mouth] hướng miệng bếp nên chọn (khuyến nghị bếp đầy đủ), [star] sao của hướng đó với người nấu, [byCook] người nấu khác [me].
 */
data class HubKitchen(val cook: HPerson, val mouth: Int, val star: Star, val byCook: Boolean)

/** Như màn Xem hướng mở từ trang tổng: người xem chính là [me], chủ nhà theo thiết lập cả nhà, người nấu đã lưu ([HuongStore.Family.cook]). */
fun hubKitchen(
    people: List<HPerson>, me: HPerson, setup: HuongStore.Family, houseDir: Int?, marks: List<Mark>?, bepDeg: Float?, years: List<Int>,
): HubKitchen {
    val fam = familyView(people, setup)
    val owner = fam.host ?: me
    val cook = cookFor(people, me, fam, null)
    val mouth = kitchenAdviceFor(owner, cook, houseDir, marks, bepDeg, years).pick.mouth
    return HubKitchen(cook, mouth, star(cook, mouth), cook.id != me.id)
}

/** Lời cho từng thứ đã đánh dấu (cửa chính mặc định giữa phía trước), theo thứ tự: cửa, bếp, phòng ngủ, bàn thờ, bàn làm việc. */
fun planLines(ctx: PlanCtx, marks: List<Mark>): List<PlanLine> {
    val all = effectiveMarks(marks)
    return all.mapNotNull { m -> PlanKind.of(m.kind)?.let { k -> m to k } }
        .sortedWith(compareBy({ it.second.ordinal }, { it.first.cell }))
        .map { (m, k) -> planLine(ctx, all, m, k) }
}

private fun cellOfKind(all: List<Mark>, k: PlanKind): Set<Int> = all.filter { it.kind == k.code }.map { it.cell }.toSet()

fun planLine(ctx: PlanCtx, all: List<Mark>, m: Mark, k: PlanKind): PlanLine {
    val h = ctx.houseDir
    val host = ctx.host
    val who = when (k) { PlanKind.NGU, PlanKind.LAM -> ctx.person(m.who); else -> host }
    val d = HuongHopTuoi.cellDir(h, m.cell)
    val s = d?.let { star(who, it) }
    val whoWord = if (who.id == host.id && (k == PlanKind.CUA || k == PlanKind.THO || k == PlanKind.BEP)) "tuổi chủ nhà (${host.bare})" else who.tuoi
    val head = "${k.label}${if (k.multi && ctx.people.size > 1) " của ${who.who}" else ""} · ${CELL_NAME[m.cell]}"
    val where = if (d == null) "Giữa nhà · không tô sao" else "Ô ${DIRS[d]} · ${s!!.label} với $whoWord"
    val notes = mutableListOf<String>()
    val bepCells = cellOfKind(all, PlanKind.BEP)
    val doorCells = cellOfKind(all, PlanKind.CUA)

    if (k == PlanKind.BEP) return bepLine(ctx, all, m, head, where)

    val room = k.room
    val tip = if (k == PlanKind.CUA) "" else placeTip(ctx, k.room, m.cell, who)
    // Người nằm cùng phòng (giường đôi): xét thêm người kia.
    val partner = if (k == PlanKind.NGU) ctx.pairs.firstOrNull { it.a.id == who.id || it.b.id == who.id }?.let { if (it.a.id == who.id) it.b else it.a } else null

    if (d == null) {
        val verdict = when (k) {
            PlanKind.THO -> "Nhiều nhà đặt bàn thờ ở gian giữa cho trang trọng. Bát Trạch không tô sao ô giữa, nên chỉ cần xét hướng."
            PlanKind.NGU -> "Bát Trạch không tô sao ô giữa. Có nhà thích phòng ngủ ở giữa cho kín, có nhà để giữa nhà thoáng, tùy nhà."
            else -> "Bát Trạch không tô sao ô giữa, nên chỉ cần xét hướng ngồi."
        }
        return PlanLine(m, k, null, null, who, Tone.MID, head, where, "$verdict $tip", null, null, notes)
    }
    s!!
    // Không dời bàn thờ, phòng ngủ sang ô có bếp (khói, lửa).
    val avoid = if (k == PlanKind.CUA) emptySet() else bepCells
    val order = goodOrder(ctx, k, who, avoid, if (k == PlanKind.CUA) emptySet() else doorCells, partner)
    val tone: Tone
    var better: String? = null
    var fix: String? = null
    if (s.good) {
        tone = Tone.GOOD
    } else {
        tone = Tone.MOVE
        val lead = when (k) {
            PlanKind.CUA -> "Nếu làm lại cửa: mở ở"
            PlanKind.THO -> "Khi tiện dời (chọn ngày lành): đặt ở"
            PlanKind.NGU -> "Nếu đổi phòng được:"
            else -> "Nếu kê lại được:"
        }
        val bp = pickBetter(ctx, k, m.cell, order, who, lead)
        better = bp?.second
        if (bp != null && partner != null) star(partner, HuongHopTuoi.cellDir(h, bp.first)!!).let { ps ->
            better += if (ps.good) " Ô này cũng hợp ${partner.mid} (${ps.label})." else " Với ${partner.mid} ô này là ${ps.label}."
        }
        if (better == null && k == PlanKind.CUA) better = "Hàng trước không có ô hợp ${host.tuoi}; giữ cửa, dùng cách nhẹ bên dưới."
        fix = HuongStarText.FIX.getValue(room).getValue(s).now + if (tip.isNotEmpty()) " $tip" else ""
    }
    var verdict = cap(LOC.getValue(k).getValue(s))
    if (k == PlanKind.CUA && m.cell != 7) verdict += " Hướng nhà ${DIRS[h]} là ${star(host, h).label}, ở đây xét chỗ cửa nằm ở góc mặt tiền. Có thầy coi trọng hướng nhà, có thầy coi trọng chỗ mở cửa, tùy nhà."
    if (k == PlanKind.NGU) {
        partner?.let { pt ->
            val ps = star(pt, d)
            notes += if (ps.good) "Cũng hợp ${pt.mid} (${ps.label}), người nằm cùng."
            else "Với ${pt.mid}, người nằm cùng, ô này là ${ps.label}. " + if (who.dong != pt.dong) "Hai người khác nhóm nên không có ô tốt cho cả hai; đầu giường lấy hướng dung hòa ở tab Giường." else "Hai người cùng nhóm, nên chọn ô hợp cả hai."
        }
        if (ageOf(who, ctx.nowYear) >= 60 && s != Star.THIEN_Y) {
            val ty = HuongHopTuoi.cellOf(h, HuongHopTuoi.dirOf(who.kua, Star.THIEN_Y))
            if (ty !in bepCells) notes += "${who.title} đã ngoài 60: nếu được chọn phòng, ${CELL_NAME[ty]} (ô ${DIRS[HuongHopTuoi.cellDir(h, ty)!!]}, Thiên Y) hợp sức khỏe nhất."
        }
    }
    if (k == PlanKind.LAM && ageOf(who, ctx.nowYear) in 6..17 && s != Star.PHUC_VI) {
        val pv = HuongHopTuoi.cellOf(h, HuongHopTuoi.dirOf(who.kua, Star.PHUC_VI))
        notes += "Bàn học: nhiều nhà chọn ô Phục Vị cho con ôn thi, nhà này là ${CELL_NAME[pv]} (ô ${DIRS[HuongHopTuoi.cellDir(h, pv)!!]})."
    }
    if (tone == Tone.GOOD && tip.isNotEmpty()) notes += tip
    if (k == PlanKind.CUA && m.cell in bepCells) notes += "Bếp cũng ở ô này, xem lưu ý an toàn bên dưới."
    if (k == PlanKind.NGU && m.cell in doorCells) notes += "Phòng sát cửa chính hay ồn; nếu khó ngủ, kê giường xa phía cửa."
    return PlanLine(m, k, d, s, who, tone, head, where, verdict, better, fix, notes)
}

/**
 * Bếp: chỗ đặt theo tuổi chủ nhà, nên ở cung xấu ("tọa hung"), Tuyệt Mệnh, Ngũ Quỷ trước; miệng bếp theo người nấu ("hướng cát").
 * Mọi lời lấy từ [HuongHopTuoi.kitchenAdvice] (một nguồn với tab Bếp và Chọn ngày sửa bếp): tường kê trong ô, ô dời tới, phương án hai, năm kỵ.
 */
private fun bepLine(ctx: PlanCtx, all: List<Mark>, m: Mark, head: String, where: String): PlanLine {
    val h = ctx.houseDir
    val host = ctx.host
    val cook = ctx.cook ?: host
    val ka = kitchenAdviceFor(host, cook, h, all.filter { it.kind != PlanKind.BEP.code } + m, ctx.bepDeg, ctx.years.map { it.lunarYear })
    val kv = ka.seat!!
    val s = kv.seatStar
    val notes = mutableListOf<String>()
    // Người nấu khác chủ nhà: nói rõ miệng bếp theo tuổi người nấu.
    val cookWho = if (!ka.sameCook) "tuổi người nấu (${cook.bare})" else cook.tuoi
    val inCell = ka.cellLines.joinToString(" ")
    val mouth = ka.measured
    val keep = when {
        mouth == null -> "Giữ chỗ cũ cũng được, miễn miệng bếp quay hướng tốt theo $cookWho: đó là phần “hướng cát”, quan trọng hơn chỗ đặt. $inCell"
        star(cook, mouth).good -> "Giữ chỗ cũ cũng được: ${ka.measuredLine!!.replaceFirstChar { it.lowercase() }} Phần “hướng cát” đã đúng và quan trọng hơn chỗ đặt."
        else -> "Chưa dời bếp thì ưu tiên xoay miệng bếp. ${ka.measuredLine} $inCell"
    }
    val tone = when (kv.seat) {
        HuongHopTuoi.KitchenSeat.BEST -> Tone.GOOD
        HuongHopTuoi.KitchenSeat.OK -> Tone.OK
        else -> Tone.MOVE
    }
    var better: String? = null
    var fix: String? = null
    if (!kv.seat.keep) {
        better = ka.move?.let { mv -> "Nếu có dịp sửa bếp: dời về ${mv.place}. " + mv.lines.joinToString(" ") }
        // Phương án hai: hiện bằng khối có nhãn ([moveBlocks]), không thêm đoạn chữ vào ghi chú.
        fix = keep
    } else if (tone == Tone.OK) {
        // Ô dời tới: phía chưa hợp của chủ nhà, nặng trước; không trùng cửa chính, bàn thờ; phòng ngủ đẩy xuống cuối.
        val door = cellOfKind(all, PlanKind.CUA); val tho = cellOfKind(all, PlanKind.THO); val ngu = cellOfKind(all, PlanKind.NGU)
        candidates(PlanKind.BEP).filter { c -> !star(host, HuongHopTuoi.cellDir(h, c)!!).good && c !in door && c !in tho }
            .sortedWith(compareBy({ c -> if (c in ngu) 1 else 0 }, { c -> -sev(host, HuongHopTuoi.cellDir(h, c)!!) }))
            .firstOrNull { c -> sev(host, HuongHopTuoi.cellDir(h, c)!!) >= 3 && c != m.cell }?.let { c ->
                notes += "Nếu có dịp sửa bếp, ${cellPhrase(h, c, host)} còn hợp hơn."
            }
    }
    // Giữ chỗ: kê tường nào trong ô này (lời giữ chỗ [keep] đã nói thì không nhắc lại).
    if (fix == null) notes += ka.measuredLine ?: "$inCell Đứng ở bếp đo hướng ở tab Bếp để chắc."
    if (!ka.sameCook) {
        notes += "Chỗ đặt bếp xét theo tuổi chủ nhà (${host.bare}), miệng bếp theo tuổi người nấu (${cook.bare}). Lệ phổ biến, tùy nhà."
        ka.whyLine?.let { notes += it }
    }
    return PlanLine(m, PlanKind.BEP, kv.seatDir, s, host, tone, head, where, kv.reason, better, fix, notes, ka)
}

/**
 * Một phương án dời bếp nói bằng dòng có nhãn (XH-d): [title] "Nếu có dịp sửa bếp" / "Phương án khác"; [rows] nhãn đậm và lời
 * ("Chỗ mới", "Kê", "Đừng kê", "Hạn"); [why] lý do dài (tên sao với từng người, tường ngoài, cửa chính, năm kỵ), hiện thu gọn.
 */
data class MoveBlock(val title: String, val rows: List<Pair<String, String>>, val why: List<String>)

/** Các phương án dời bếp của dòng bếp trên sơ đồ, phương án dễ làm (tường ngoài, xa cửa) trước; rỗng nếu bếp giữ chỗ được. */
fun moveBlocks(l: PlanLine): List<MoveBlock> {
    val k = l.kitchen ?: return emptyList()
    if (l.kind != PlanKind.BEP || k.seat?.seat?.keep != false) return emptyList()
    fun block(title: String, mv: HuongHopTuoi.KitchenMove) = MoveBlock(
        title,
        listOfNotNull(
            "Chỗ mới" to (mv.place.replaceFirstChar { it.uppercase() } + if (mv.easy) ", dễ làm nhất." else "."),
            "Kê" to mv.put.replaceFirstChar { it.uppercase() },
            mv.dont?.let { "Đừng kê" to it.replaceFirstChar { c -> c.uppercase() } + "." },
            mv.due?.let { "Hạn" to it },
        ),
        mv.why,
    )
    return listOfNotNull(k.move?.let { block("Nếu có dịp sửa bếp", it) }, k.alt?.let { block("Phương án khác", it) })
}

// ------------------------------------------------------------ an toàn, tùy nhà (miễn phí)

/** Lời cảnh báo an toàn theo chỗ các thứ trùng ô; không khóa. */
fun planSafety(marks: List<Mark>): List<String> {
    val all = effectiveMarks(marks)
    val bep = cellOfKind(all, PlanKind.BEP).firstOrNull() ?: return emptyList()
    val out = mutableListOf<String>()
    if (bep in cellOfKind(all, PlanKind.CUA)) out += "Bếp cùng phía với cửa chính: gió lùa dễ làm lửa ga chập chờn. Nên có vách, tủ hoặc rèm ngăn giữa cửa và bếp."
    if (bep in cellOfKind(all, PlanKind.NGU)) out += "Phòng ngủ chung ô với bếp: nên có tường ngăn kín, đầu giường không sát vách bếp; khóa van ga trước khi đi ngủ."
    if (bep in cellOfKind(all, PlanKind.THO)) out += "Bàn thờ cùng ô với bếp: kê bàn thờ xa bếp, có vách ngăn để khói, dầu mỡ không bám lên bàn thờ."
    if (bep == HuongHopTuoi.CENTER) out += "Bếp ở giữa nhà: cần máy hút mùi tốt và chỗ thoáng để khói, hơi ga thoát ra ngoài."
    return out
}

/** Những chỗ các phái khác nhau: ghi "tùy nhà", không phán. */
fun planSchoolNotes(host: HPerson, house: HuongStore.House): List<String> {
    val h = house.dir
    val tq = HuongHopTuoi.trachQuai(h)
    val tqDong = HuongHopTuoi.isDong(tq)
    val same = tqDong == host.dong
    val out = mutableListOf<String>()
    out += "Có phái tô theo hướng tọa của nhà thay vì theo tuổi: nhà hướng ${DIRS[h]} tọa ${DIRS[(h + 4) % 8]}, gọi là $tq trạch, thuộc nhóm ${if (tqDong) "Đông" else "Tây"} tứ trạch. " +
        if (same) "Cùng nhóm với ${host.tuoi} (${host.cung.group}) nên hai cách ra cùng bốn ô tốt, chỉ khác tên sao."
        else "Khác nhóm với ${host.tuoi} (${host.cung.group}) nên hai cách tô ngược nhau; app theo tuổi chủ nhà, tùy nhà."
    out += "Phái Huyền Không xét thêm năm xây nhà và vận khí từng thời, có thể cho kết quả khác; app chưa tính phần này, tùy nhà."
    out += "Căn hộ chung cư: app lấy cửa căn hộ làm cửa chính, như nhiều thầy; có thầy lấy cửa tòa nhà, tùy nhà."
    if (house.deg != null && CompassMath.nearBoundary(house.deg)) out += "Hướng nhà đo được gần ranh giới hai hướng (${house.deg.toInt()}°): các ô có thể lệch sang sao bên cạnh, nên đo lại ở giữa cửa."
    return out
}

/** Mô tả ô cho trình đọc màn hình: "Ô góc trước bên trái, phía Tây Nam, Ngũ Quỷ, chưa hợp. Có: cửa chính, bếp". */
fun cellSpeech(houseDir: Int, cell: Int, host: HPerson, marks: List<Mark>, nameOf: (Mark) -> String): String {
    val d = HuongHopTuoi.cellDir(houseDir, cell)
    val base = if (d == null) "Ô giữa nhà, không tô sao" else star(host, d).let { s -> "Ô ${CELL_NAME[cell]}, phía ${DIRS[d]}, ${s.label}, ${if (s.good) "tốt" else "chưa hợp"}" }
    val here = effectiveMarks(marks).filter { it.cell == cell }.map(nameOf)
    return base + if (here.isEmpty()) ". Chưa đánh dấu gì" else ". Có: ${here.joinToString(", ")}"
}
