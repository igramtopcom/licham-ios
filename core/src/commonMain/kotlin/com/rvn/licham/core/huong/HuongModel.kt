// Chép từ androidApp ui/huong/HuongModel.kt (origin/main) cho app iOS dùng chung lời; sửa lời thì sửa cả hai nơi.
package com.rvn.licham.core.huong

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.score.BatTrach
import com.rvn.licham.core.score.BatTrach.Star
import com.rvn.licham.core.score.HuongHopTuoi
import com.rvn.licham.core.score.HuongHopTuoi.Room
import com.rvn.licham.core.score.PersonalFacts
import com.rvn.licham.core.home.Family
import com.rvn.licham.core.home.FamilyMember

/** Một người xem hướng: năm sinh âm + giới tính → cung phi. [id] "me" = chủ máy, "q:<năm>:<m|f>" = tuổi khác. */
data class HPerson(val id: String, val name: String, val year: Int, val male: Boolean, val relation: String? = null) {
    val self: Boolean get() = id == "me"
    val quick: Boolean get() = id.startsWith("q:")
    val cung: PersonalFacts.CungPhi get() = PersonalFacts.cungPhi(year, male)
    val kua: String get() = cung.name
    val dong: Boolean get() = HuongHopTuoi.isDong(kua)
    val canChi: String get() = "${CanChiCalculator.year(year).label} $year"
    /** Trong câu: "bạn", "Thu Hà", "tuổi Ất Mão". */
    val who: String get() = when { self -> "bạn"; quick -> "tuổi ${CanChiCalculator.year(year).label}"; else -> name }
    /** Đầu câu / danh sách: "Bạn", "Thu Hà". */
    /** "tuổi Ất Sửu", "tuổi bạn", "tuổi Lan" (tránh lặp chữ "tuổi tuổi" với người nhập nhanh). */
    val tuoi: String get() = if (quick) who else "tuổi $who"
    val title: String get() = when { self -> "Bạn"; quick -> "Tuổi ${CanChiCalculator.year(year).label}"; else -> name }
    /** Giữa câu: "bạn", "Thu Hà", "Tuổi Ất Mão" (danh xưng "Bạn" chỉ viết hoa ở đầu câu, nhãn, chip). */
    val mid: String get() = if (self) "bạn" else title
    /** Trong ngoặc sau chữ "tuổi": "tuổi chủ nhà (Canh Ngọ)", "tuổi chủ nhà (bạn)", không lặp "(Tuổi Canh Ngọ)". */
    val bare: String get() = if (quick) CanChiCalculator.year(year).label else mid
    /** Trong ngoặc sau vai: "người nấu (tuổi Nhâm Thân)", "chủ nhà (bạn)", "chủ nhà (Thu Hà)". */
    val named: String get() = if (quick) who else mid

    companion object {
        fun quick(year: Int, male: Boolean) = HPerson("q:$year:${if (male) "m" else "f"}", "Tuổi ${CanChiCalculator.year(year).label}", year, male)
        /** "q:<năm>:<m|f>" → người nhập nhanh (người nấu chính không có trong hồ sơ). */
        fun parseQuick(id: String): HPerson? = id.split(":").takeIf { it.size == 3 && it[0] == "q" }?.let { a ->
            a[1].toIntOrNull()?.takeIf { it in 1900..2100 }?.let { y -> quick(y, a[2] == "m") }
        }
    }
}

/** Người đủ năm sinh + giới tính (chủ máy trước), và người thân còn thiếu giới tính. [selfFemale] null là chưa rõ. */
fun buildPeople(selfYear: Int?, selfFemale: Boolean?, family: List<FamilyMember>): Pair<List<HPerson>, List<FamilyMember>> {
    val ok = buildList {
        if (selfYear != null && selfFemale != null) add(HPerson("me", "Bạn", selfYear, !selfFemale))
        family.filter { it.year > 0 && Family.genderOf(it) >= 0 }.forEach { add(HPerson(it.id, Family.display(it), it.year, Family.genderOf(it) == 0, it.relation)) }
    }
    return ok to family.filter { Family.genderOf(it) < 0 }
}

private val LIVE_BY_DEFAULT = setOf("vo", "chong", "ct", "cg", "cd", "cr")
private val ELDERS = setOf("bo", "me", "ong", "ba")

/** Thiết lập cả nhà đã điền mặc định: chưa lưu thì tích sẵn chủ máy + vợ / chồng / con; có bố mẹ ở cùng thì không chọn sẵn chủ nhà. */
data class FamilyView(val live: List<HPerson>, val host: HPerson?, val cook: HPerson?)

fun familyView(people: List<HPerson>, f: HuongStore.Family): FamilyView {
    val liveIds = f.live ?: people.filter { it.self || it.relation in LIVE_BY_DEFAULT }.map { it.id }.toSet()
    val live = people.filter { it.id in liveIds }
    val host = live.firstOrNull { it.id == f.host }
        ?: if (f.host == null && live.none { it.relation in ELDERS }) live.firstOrNull { it.self } ?: live.firstOrNull() else null
    val cook = live.firstOrNull { it.id == f.cook }
        ?: f.cook?.let { HPerson.parseQuick(it) }
        ?: live.firstOrNull { it.relation == "vo" }
        ?: live.firstOrNull { it.self && !it.male }
        ?: live.firstOrNull { it.relation == "me" }
        ?: live.firstOrNull { it.relation == "cd" }
        ?: host
    return FamilyView(live, host, cook)
}

/** Tìm người theo id: người trong hồ sơ, hoặc tuổi nhập nhanh "q:<năm>:<m|f>". */
fun resolvePerson(people: List<HPerson>, id: String?): HPerson? = id?.let { i -> people.firstOrNull { it.id == i } ?: HPerson.parseQuick(i) }

/**
 * Người nấu của tab Bếp, tách khỏi người xem chính [main] (chủ nhà, đầu màn, các tab khác, sơ đồ): người vừa chọn trong phiên [picked],
 * rồi người nấu đã lưu hoặc đoán theo thiết lập cả nhà ([FamilyView.cook]), cuối cùng là chính [main].
 */
fun cookFor(people: List<HPerson>, main: HPerson, fam: FamilyView, picked: String?): HPerson =
    resolvePerson(people, picked) ?: fam.cook ?: main

/**
 * Mở bằng lệnh có tuổi [wanted]. Mở thẳng tab Bếp (từ Chọn ngày sửa bếp) thì tuổi đó là người nấu; người xem chính vẫn là chủ nhà
 * (thiết lập cả nhà, chủ máy, hoặc người xem lần trước [owner]); không có ai thì đành xem theo chính tuổi đó.
 * Trả (id người xem chính, id người nấu hoặc null).
 */
fun openWith(room: Room, wanted: HPerson, people: List<HPerson>, fam: FamilyView, owner: String?): Pair<String, String?> {
    if (room != Room.BEP) return wanted.id to null
    val main = fam.host ?: people.firstOrNull { it.self } ?: resolvePerson(people, owner)
    return (main ?: wanted).id to wanted.id
}

fun names(xs: List<String>): String = when (xs.size) { 0 -> ""; 1 -> xs[0]; else -> xs.dropLast(1).joinToString(", ") + " và " + xs.last() }

fun star(p: HPerson, d: Int): Star = BatTrach.star(p.kua, d)

fun sev(p: HPerson, d: Int): Int = HuongHopTuoi.severity(star(p, d))

/** "Tốt cho A và B · chưa hợp C"; một người thì là nghĩa của hướng. */
fun fitLine(d: Int, people: List<HPerson>): String {
    if (people.size == 1) return meaning(star(people[0], d)).replaceFirstChar { it.uppercase() }
    val good = people.filter { star(it, d).good }
    val bad = people - good.toSet()
    var t = if (good.isNotEmpty()) "Tốt cho ${names(good.map { it.mid })}" else ""
    if (bad.isNotEmpty()) {
        val mild = bad.all { sev(it, d) == 1 }
        t += (if (t.isNotEmpty()) " · " else "") + if (mild) "với ${names(bad.map { it.mid })} là hướng chưa hợp nhẹ nhất" else "chưa hợp ${names(bad.map { it.mid })}"
    }
    return t
}

fun meaning(s: Star): String = s.meaning

fun starName(s: Star): String = if (s == Star.DIEN_NIEN) "Diên Niên (Phúc Đức)" else s.label

val DIRS = BatTrach.DIRECTIONS

/** Một dòng gợi ý trong "Cả nhà". [open] = người + việc mở ra khi chạm. */
data class PlanRow(
    val room: Room, val title: String, val who: String, val dir: Int, val people: List<HPerson>,
    val notes: List<String> = emptyList(), val open: HPerson,
)

data class Couple(val a: HPerson, val b: HPerson, val title: String)

/** Các cặp ngủ chung: chủ máy + vợ / chồng; bố + mẹ; ông + bà; con trai + con dâu; con gái + con rể. */
fun couples(live: List<HPerson>): List<Couple> {
    val out = mutableListOf<Couple>()
    val used = mutableSetOf<String>()
    fun pair(a: HPerson?, b: HPerson?, title: String) {
        if (a != null && b != null && a.id !in used && b.id !in used) { out += Couple(a, b, title); used += a.id; used += b.id }
    }
    val me = live.firstOrNull { it.self }
    pair(me, live.firstOrNull { it.relation == "vo" || it.relation == "chong" }, "Giường vợ chồng")
    pair(live.firstOrNull { it.relation == "bo" }, live.firstOrNull { it.relation == "me" }, "Giường bố mẹ")
    pair(live.firstOrNull { it.relation == "ong" }, live.firstOrNull { it.relation == "ba" }, "Giường ông bà")
    live.filter { it.relation == "ct" }.zip(live.filter { it.relation == "cd" }).forEach { (a, b) -> pair(a, b, "Giường ${a.title} và ${b.title}") }
    live.filter { it.relation == "cg" }.zip(live.filter { it.relation == "cr" }).forEach { (a, b) -> pair(a, b, "Giường ${a.title} và ${b.title}") }
    return out
}

fun ageOf(p: HPerson, nowYear: Int): Int = nowYear - p.year

/** Gợi ý cho cả nhà: việc chung (cửa chính, bàn thờ, bếp) và chỗ riêng (giường, bàn làm việc / bàn học). */
fun familyPlan(v: FamilyView, nowYear: Int, houseDir: Int? = null): Pair<List<PlanRow>, List<PlanRow>> {
    val host = v.host ?: return emptyList<PlanRow>() to emptyList()
    val live = v.live
    val others = live - host
    val shared = mutableListOf<PlanRow>()
    run {
        val d = HuongHopTuoi.best(host.kua, Room.NHA).first
        val dh = HuongHopTuoi.dungHoa(host.kua, others.map { it.kua }, Room.NHA)
        val notes = if (dh != d) listOf("Muốn hợp cả nhà hơn: ${DIRS[dh]} (${fitLine(dh, listOf(host) + others).replaceFirstChar { it.lowercase() }})") else emptyList()
        shared += PlanRow(Room.NHA, "Cửa chính", "theo tuổi chủ nhà (${host.bare})", d, listOf(host) + others, notes, host)
    }
    // XH-c: biết hướng nhà thì bàn thờ không tựa tường mặt tiền có cửa chính (khớp tab Bàn thờ, sơ đồ).
    val thoDir = houseDir?.let { h -> HuongHopTuoi.dirFromWall(Room.BAN_THO, roomWallPick(host, Room.BAN_THO, h, null)) } ?: HuongHopTuoi.best(host.kua, Room.BAN_THO).first
    shared += PlanRow(Room.BAN_THO, "Bàn thờ", "theo tuổi chủ nhà, người lo việc thờ cúng", thoDir, listOf(host), open = host)
    run {
        val cook = v.cook ?: host
        // XH-c: cùng một khuyến nghị với tab Bếp, sơ đồ, Chọn ngày (hướng dung hòa khi người nấu và chủ nhà khác nhóm).
        val k = kitchenAdviceFor(host, cook, houseDir, null, null, emptyList())
        val d = k.pick.mouth
        val ppl = if (cook.id == host.id) listOf(cook) else listOf(cook, host)
        val notes = mutableListOf<String>()
        if (k.compromise && k.cookBest != d) notes += "Tốt nhất riêng cho ${cook.mid}: ${DIRS[k.cookBest]}, nhưng với chủ nhà là ${star(host, k.cookBest).label}; ${DIRS[d]} là hướng dung hòa (${fitLine(d, ppl).replaceFirstChar { it.lowercase() }})"
        if (live.size > 2 || cook.id != host.id) notes += "Bếp chỉ xét người nấu và chủ nhà; người khác trong nhà không bị ảnh hưởng."
        shared += PlanRow(Room.BEP, "Miệng bếp", if (k.compromise) "dung hòa người nấu chính (${cook.named}) và chủ nhà" else "theo tuổi người nấu chính (${cook.bare})", d, ppl, notes, cook)
    }
    val own = mutableListOf<PlanRow>()
    val cps = couples(live)
    cps.forEach { cp ->
        val main = if (cp.b.id == host.id) cp.b else if (cp.a.id == host.id) cp.a else if (cp.b.male && !cp.a.male) cp.b else cp.a
        val other = if (main === cp.a) cp.b else cp.a
        val dh = HuongHopTuoi.dungHoa(main.kua, listOf(other.kua), Room.GIUONG)
        val ownMain = HuongHopTuoi.best(main.kua, Room.GIUONG).first
        val ownOther = HuongHopTuoi.best(other.kua, Room.GIUONG).first
        val notes = if (main.dong != other.dong) listOf(
            "Nếu theo tuổi ${main.mid}: ${DIRS[ownMain]} · theo tuổi ${other.mid}: ${DIRS[ownOther]}. Riêng hướng ${DIRS[ownMain]} chưa hợp ${other.mid}, nên chọn ${DIRS[dh]}.",
        ) else emptyList()
        val who = if (main.dong != other.dong) "hướng dung hòa cho ${cp.a.mid} và ${cp.b.mid}" else "hợp cả ${cp.a.mid} và ${cp.b.mid}"
        own += PlanRow(Room.GIUONG, cp.title, who, dh, listOf(main, other), notes, main)
    }
    val paired = cps.flatMap { listOf(it.a.id, it.b.id) }.toSet()
    live.filter { it.id !in paired }.forEach { p ->
        val old = ageOf(p, nowYear) >= 60
        own += PlanRow(Room.GIUONG, "Giường của ${p.mid}", "theo tuổi ${p.who}" + if (old) " · Thiên Y, tốt cho sức khỏe" else "",
            HuongHopTuoi.best(p.kua, Room.GIUONG).first, listOf(p), open = p)
    }
    live.filter { ageOf(it, nowYear) in 6..59 }.forEach { p ->
        val study = ageOf(p, nowYear) < 18
        own += PlanRow(Room.BAN_LAM_VIEC, if (study) "Bàn học của ${p.mid}" else "Bàn làm việc của ${p.mid}", "theo tuổi ${p.who}",
            HuongHopTuoi.best(p.kua, Room.BAN_LAM_VIEC).first, listOf(p), open = p)
    }
    return shared to own
}

/** Mở công cụ: "<việc>" hoặc "<việc>|<năm>:<m|f>:<tên>" hoặc "fam". */
data class HuongStart(val room: Room, val year: Int? = null, val male: Boolean? = null, val name: String? = null, val family: Boolean = false)

fun parseStart(s: String): HuongStart {
    if (s == "fam") return HuongStart(Room.NHA, family = true)
    val parts = s.split("|", limit = 2)
    val room = Room.of(parts[0]) ?: Room.NHA
    val who = parts.getOrNull(1)?.split(":", limit = 3) ?: return HuongStart(room)
    return HuongStart(room, who.getOrNull(0)?.toIntOrNull(), when (who.getOrNull(1)) { "m" -> true; "f" -> false; else -> null }, who.getOrNull(2)?.ifBlank { null })
}

fun huongStart(room: Room, year: Int?, male: Boolean?, name: String?): String =
    if (year == null || male == null) room.code else "${room.code}|$year:${if (male) "m" else "f"}:${name.orEmpty()}"
