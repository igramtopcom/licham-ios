// Chép từ androidApp ui/huong/HuongWalls.kt (origin/main) cho app iOS dùng chung lời; sửa lời thì sửa cả hai nơi.
package com.rvn.licham.core.huong

import com.rvn.licham.core.score.BatTrach
import com.rvn.licham.core.score.BatTrach.Star
import com.rvn.licham.core.score.CompassMath
import com.rvn.licham.core.score.HuongHopTuoi
import com.rvn.licham.core.score.HuongHopTuoi.Room

/*
 * Lời cho phần đầy đủ của Xem hướng hợp tuổi (SPEC-033, kế hoạch 8 điểm XH1, XH2), tách khỏi giao diện để test và in mẫu:
 * - Kê theo tường thật: kê sát tường phía nào thì hướng của việc quay về đâu, hợp hay chưa hợp tuổi người dùng.
 * - Đo tại chỗ bằng la bàn: đồ đang quay về đâu, nên xoay sang tường nào.
 * - Theo tuổi ai: người nấu khác chủ nhà thì dung hòa thế nào; giường hai người.
 */

/** "Kê bếp sát tường phía Bắc", "Đầu giường tựa tường phía Bắc"… */
fun wallLabel(room: Room, wall: Int): String = when (room) {
    Room.BEP -> "Kê bếp sát tường phía ${DIRS[wall]}"
    Room.GIUONG -> "Đầu giường tựa tường phía ${DIRS[wall]}"
    Room.BAN_THO -> "Lưng bàn thờ tựa tường phía ${DIRS[wall]}"
    Room.BAN_LAM_VIEC -> "Lưng ghế tựa tường phía ${DIRS[wall]}"
    Room.NHA -> "Cửa chính ở phía ${DIRS[wall]}"
}

/** Tên hướng của việc trong câu: "miệng bếp quay về Nam", "đỉnh đầu chỉ về Bắc"… */
fun dirPhrase(room: Room, dir: Int): String = when (room) {
    Room.BEP -> "miệng bếp quay về ${DIRS[dir]}"
    Room.GIUONG -> "đỉnh đầu chỉ về ${DIRS[dir]}"
    Room.BAN_THO -> "mặt bàn thờ nhìn ra ${DIRS[dir]}"
    Room.BAN_LAM_VIEC -> "mặt người ngồi nhìn về ${DIRS[dir]}"
    Room.NHA -> "nhà hướng ${DIRS[dir]}"
}

fun wallTitle(room: Room): String = when (room) {
    Room.BEP -> "Kê bếp sát tường nào"
    Room.GIUONG -> "Đầu giường tựa tường nào"
    Room.BAN_THO -> "Bàn thờ tựa tường nào"
    else -> "Lưng ghế tựa tường nào"
}

/** Một câu giải thích cách quy từ tường ra hướng, cho người chưa quen. */
fun wallIntro(room: Room): String = when (room) {
    Room.BEP -> "Bếp kê sát tường phía nào thì người nấu đứng nhìn vào tường đó. Miệng bếp là phía sau lưng người nấu, nên quay về phía ngược lại."
    Room.GIUONG -> "Đầu giường tựa tường phía nào thì nằm xuống, đỉnh đầu chỉ về đúng phía đó."
    Room.BAN_THO -> "Lưng bàn thờ tựa tường phía nào thì mặt bàn thờ nhìn ra phía ngược lại, cũng là phía sau lưng người đứng khấn."
    else -> "Lưng ghế tựa tường phía nào thì người ngồi nhìn về phía ngược lại. Bàn áp tường, ngồi nhìn vào tường thì mặt nhìn đúng về phía tường đó."
}

/** Lời ngắn của sao trong một dòng tường: "Diên Niên, hợp tuổi bạn", "Họa Hại, chưa hợp, nhẹ nhất". */
fun starNote(p: HPerson, s: Star): String = when {
    s.good -> "${starName(s)}, hợp ${p.tuoi}"
    s == Star.HOA_HAI -> "Họa Hại, chưa hợp ${p.tuoi}, nhẹ nhất"
    s == Star.TUYET_MENH -> "Tuyệt Mệnh, chưa hợp ${p.tuoi}, nên tránh"
    else -> "${s.label}, chưa hợp ${p.tuoi}"
}

/** Một dòng trong thẻ "kê sát tường nào". [pick] = tường nên chọn; [current] = tường đồ đang kê (đã đo). */
data class WallRow(val wall: Int, val dir: Int, val star: Star, val pick: Boolean, val current: Boolean, val label: String, val text: String)

/**
 * 4 dòng tường của [p] cho việc [room], từ nên chọn đến nên tránh. [currentDir] = hướng đã đo của đồ đó (nếu có).
 * [frontWall]: tường mặt tiền có cửa chính (biết hướng nhà), không bao giờ là "nên chọn" và xếp cuối; [pickWall]: tường nên chọn
 * đã tính sẵn ([roomWallPick], khớp sơ đồ 9 ô), null thì lấy tường đầu tiên cho hướng tốt.
 */
fun wallRows(p: HPerson, room: Room, diagonal: Boolean, currentDir: Int? = null, frontWall: Int? = null, pickWall: Int? = null): List<WallRow> {
    val opts = HuongHopTuoi.walls(p.kua, room, diagonal).sortedBy { if (it.wall == frontWall) 1 else 0 }
    // Tường nên chọn: tường cho hướng tốt, không phải mặt tiền; nếu mọi tường còn lại đều chưa hợp (mặt tiền là tường tốt duy nhất)
    // thì vẫn không chọn mặt tiền, lấy tường nhẹ nhất trong các tường còn lại.
    val pw = pickWall?.takeIf { it != frontWall } ?: opts.firstOrNull { it.wall != frontWall && it.star.good }?.wall
        ?: opts.firstOrNull { it.wall != frontWall }?.wall
    return opts.sortedBy { if (it.wall == pw) 0 else 1 }.map { o ->
        val head = dirPhrase(room, o.dir).replaceFirstChar { it.uppercase() }
        val front = o.wall == frontWall
        WallRow(
            o.wall, o.dir, o.star, pick = o.wall == pw, current = currentDir == o.dir,
            label = wallLabel(room, o.wall) + if (front) " (mặt tiền)" else "",
            text = "$head · ${starNote(p, o.star)}" + if (front) " · tường có cửa chính, không nên tựa vào" else "",
        )
    }
}

/**
 * 4 dòng tường kê bếp, cùng cách xếp với [HuongHopTuoi.kitchenWalls] (một nguồn với tab Bếp, sơ đồ, Chọn ngày): người nấu khác chủ nhà
 * thì ghi thêm sao với chủ nhà, dòng "nên chọn" là hướng dung hòa.
 */
fun kitchenRows(owner: HPerson, cook: HPerson, diagonal: Boolean, currentDir: Int? = null): List<WallRow> {
    val same = owner.kw() == cook.kw()
    return HuongHopTuoi.kitchenWalls(owner.kw(), cook.kw(), diagonal).mapIndexed { i, w ->
        val head = dirPhrase(Room.BEP, w.mouth).replaceFirstChar { it.uppercase() }
        WallRow(
            w.wall, w.mouth, w.cookStar, pick = i == 0 && w.cookStar.good, current = currentDir == w.mouth, label = wallLabel(Room.BEP, w.wall),
            text = "$head · ${starNote(cook, w.cookStar)}" + if (same) "" else " · chủ nhà: ${w.ownerStar.label}",
        )
    }
}

/**
 * Bộ tường mặc định: theo hướng đã đo của đồ đó, không có thì theo hướng cửa nhà, không có nữa thì theo hướng nên chọn [pickDir]
 * (bếp chưa biết tường: bộ tường chứa hướng nên chọn, để dòng "nên chọn" khớp đầu tab), cuối cùng là 4 hướng chính.
 */
fun diagonalDefault(spotDir: Int?, houseDir: Int?, pickDir: Int? = null): Boolean = (spotDir ?: houseDir ?: pickDir)?.let { it % 2 == 1 } ?: false

/** Dòng dưới hướng lớn ở đầu tab Bếp: hướng dung hòa thì nói rõ với chủ nhà ra sao, hướng tốt nhất riêng của người nấu là gì. */
fun heroKitchenNote(k: HuongHopTuoi.KitchenAdvice): String? {
    val best = k.cookBest
    val bs = BatTrach.star(k.cook.cung, best)
    val os = k.pick.ownerStar
    val owner = "chủ nhà (${k.owner.named})"
    return when {
        k.compromise -> "Hướng dung hòa: với $owner là ${os.label}${if (os == Star.HOA_HAI) ", nhẹ nhất" else ""}." +
            if (best != k.pick.mouth) " Tốt nhất riêng cho người nấu: ${DIRS[best]} (${bs.label})." else ""
        best != k.pick.mouth -> "Tốt nhất riêng: ${DIRS[best]} (${bs.label}), nhưng " +
            (k.houseDir?.let { "nhà hướng ${DIRS[it]} không có tường để kê bếp quay về đó." } ?: "bếp đã đo kê theo tường không quay về đó được.")
        else -> null
    }
}

/**
 * Dòng dưới hướng lớn ở đầu tab Bàn thờ, Giường, Làm việc khi hướng nên chọn ([pickWall]) khác hướng tốt nhất vì tường của nhà.
 * [cell]: ô đã đánh dấu trên sơ đồ (nếu có), để nói rõ ô đó chỉ có tường ngoài phía nào (XH-d: không dùng "hướng này" mơ hồ).
 */
fun roomPickNote(p: HPerson, room: Room, houseDir: Int, pickWall: Int, cell: Int? = null): String? {
    val (best, bs) = HuongHopTuoi.best(p.kua, room)
    val pickDir = HuongHopTuoi.dirFromWall(room, pickWall)
    if (pickDir == best) return null
    val bw = HuongHopTuoi.wallFor(room, best)
    val ps = star(p, pickDir)
    val head = "${DIRS[best]} (${bs.label}) hợp nhất"
    if (bw == houseDir || bw % 2 != houseDir % 2) {
        val why = if (bw == houseDir) when (room) {
            Room.BAN_THO -> "phải tựa lưng vào tường mặt tiền có cửa chính (bàn thờ quay lưng ra cửa)"
            Room.GIUONG -> "đầu giường phải tựa tường mặt tiền có cửa chính"
            else -> "lưng ghế phải tựa tường mặt tiền có cửa chính"
        } else "nhà hướng ${DIRS[houseDir]} không có tường quay về phía đó"
        val tail = if (ps.good) "" else " Các tường còn lại đều chưa hợp; tường này nhẹ nhất (${ps.label}). Có thể kê lệch, đặt vách ngăn hoặc bình phong làm chỗ tựa để quay về hướng tốt."
        return "$head, nhưng $why.$tail"
    }
    // Tường của hướng hợp nhất có thật nhưng không phải tường ngoài của ô đã đánh dấu: app chọn tường ngoài của ô.
    val noun = when (room) { Room.GIUONG -> "phòng"; Room.BAN_THO -> "bàn thờ"; else -> "bàn làm việc" }
    val outer = cell?.let { c -> HuongHopTuoi.cellWalls(houseDir, c).filter { it != houseDir } }.orEmpty()
    val where = if (cell != null && outer.isNotEmpty()) "$noun ở ${CELL_NAME[cell]} chỉ có tường ngoài ${outer.joinToString(", ") { "phía ${DIRS[it]}" }}"
    else "chỗ đã đánh dấu trên sơ đồ không có tường ngoài phía ${DIRS[bw]}"
    val lean = when (room) {
        Room.GIUONG -> "Tựa tường ${DIRS[pickWall]} thì đầu chỉ về ${DIRS[pickDir]} (${ps.label})"
        Room.BAN_THO -> "Tựa tường ${DIRS[pickWall]} thì bàn thờ nhìn ra ${DIRS[pickDir]} (${ps.label})"
        else -> "Lưng ghế tựa tường ${DIRS[pickWall]} thì người ngồi nhìn về ${DIRS[pickDir]} (${ps.label})"
    } + if (ps.good) ", cũng tốt." else "."
    val better = when (room) {
        Room.GIUONG -> "Có vách phía ${DIRS[bw]} chắc chắn thì kê đầu về ${DIRS[best]} càng tốt."
        Room.BAN_THO -> "Có vách phía ${DIRS[bw]} chắc chắn thì tựa vào đó, bàn thờ nhìn ra ${DIRS[best]}, càng tốt."
        else -> "Có vách phía ${DIRS[bw]} để tựa lưng ghế thì ngồi nhìn về ${DIRS[best]} càng tốt."
    }
    return "$head, nhưng $where. $lean $better"
}

/** Nhãn nhỏ trên hướng lớn đầu tab (XH-d): hướng nên chọn khác hướng hợp nhất thì không gọi là "tốt nhất". */
fun heroEyebrow(room: Room, pickDiffers: Boolean): String = when (room) {
    Room.NHA -> if (pickDiffers) "Cửa chính nên chọn" else "Cửa chính tốt nhất"
    Room.GIUONG -> if (pickDiffers) "Đầu giường nên chọn" else "Đầu giường tốt nhất"
    Room.BAN_THO -> "Bàn thờ quay về"
    Room.BEP -> "Miệng bếp quay về"
    Room.BAN_LAM_VIEC -> "Ngồi quay mặt về"
}

/**
 * Dòng "Cũng tốt" dưới hướng lớn (XH-d): các hướng tốt khác của [p] cho việc [room], trừ [shown] (hướng đang hiện lớn). Biết hướng nhà
 * [houseDir] thì chỉ nêu hướng có tường thật để kê (cùng trục với nhà; giường, bàn thờ, bàn làm việc không tựa tường mặt tiền).
 * Trả (các hướng, câu giải thích hướng tốt bị bỏ vì không có tường hoặc null).
 */
fun alsoGood(p: HPerson, room: Room, shown: Int, houseDir: Int?): Pair<List<Int>, String?> {
    val good = HuongHopTuoi.goodDirs(p.kua, room).map { it.first }.filter { it != shown }
    if (houseDir == null || room == Room.NHA) return good to null
    fun real(d: Int): Boolean {
        val w = HuongHopTuoi.wallFor(room, d)
        return w % 2 == houseDir % 2 && (room == Room.BEP || w != houseDir)
    }
    val (keep, drop) = good.partition(::real)
    if (drop.isEmpty()) return keep to null
    val noun = when (room) { Room.BEP -> "Miệng bếp"; Room.GIUONG -> "Đầu giường"; Room.BAN_THO -> "Bàn thờ"; else -> "Hướng ngồi" }
    val prio = room.priority.take(2).joinToString(", ") { it.label }
    val offAxis = drop.filter { HuongHopTuoi.wallFor(room, it) % 2 != houseDir % 2 }
    val front = drop - offAxis.toSet()
    val parts = buildList {
        if (offAxis.isNotEmpty()) add("${offAxis.joinToString(", ") { "${DIRS[it]} (${star(p, it).label})" }} cũng tốt nhưng nhà hướng ${DIRS[houseDir]} không có tường quay về đó")
        if (front.isNotEmpty()) add("${front.joinToString(", ") { "${DIRS[it]} (${star(p, it).label})" }} phải tựa tường mặt tiền có cửa chính")
    }
    val lead = if (drop.none { star(p, it) in room.priority.take(2) }) "$noun ưu tiên $prio; " else ""
    return keep to (lead + parts.joinToString("; ")).replaceFirstChar { it.uppercase() } + "."
}

/** Bàn thờ: nhiều nhà đặt ở tường sau, nhìn cùng hướng cửa chính; nói hướng đó với tuổi chủ nhà nếu khác tường nên chọn. */
fun altarBackNote(p: HPerson, houseDir: Int, pickWall: Int?): String? {
    val back = (houseDir + 4) % 8
    val s = star(p, HuongHopTuoi.dirFromWall(Room.BAN_THO, back))
    // Tường sau là tường nên chọn chỉ vì nhẹ nhất (mọi tường đặt được đều xấu): không gọi là hợp tuổi (issue #34).
    if (back == pickWall) return "Bàn thờ tựa tường sau, nhìn cùng hướng cửa chính như nhiều nhà vẫn đặt: " +
        if (s.good) "hợp ${p.tuoi}." else "nhìn ${DIRS[houseDir]} (${s.label}), chưa hợp ${p.tuoi} nhưng là chỗ nhẹ nhất trong các tường đặt được."
    return "Nhiều nhà đặt bàn thờ ở tường sau, nhìn cùng hướng cửa chính: nhà này là tựa tường ${DIRS[back]}, nhìn ${DIRS[houseDir]} (${s.label}), " +
        if (s.good) "cũng hợp ${p.tuoi}." else "chưa hợp ${p.tuoi}, nên tựa tường khác như trên."
}

/** Lời trên nút đo tại chỗ. */
fun measureButton(room: Room): String = when (room) {
    Room.BEP -> "Đứng ở bếp, đo hướng"
    Room.GIUONG -> "Đứng ở chân giường, đo hướng"
    Room.BAN_THO -> "Đứng trước bàn thờ, đo hướng"
    else -> "Ngồi vào bàn, đo hướng"
}

data class SpotVerdict(val head: String, val verdict: String, val advice: String, val good: Boolean, val boundary: Boolean)

/**
 * Kết luận sau khi đo bằng la bàn: đồ [room] đang quay về [deg] độ (đã quy ra hướng của việc).
 * Gợi ý xoay chỉ trong 4 tường của chính căn phòng đó (cách nhau 90°), vì đồ thường kê áp tường.
 */
fun spotVerdict(p: HPerson, room: Room, deg: Float): SpotVerdict {
    val d = BatTrach.directionIndex(deg)
    val s = star(p, d)
    val best = HuongHopTuoi.bestTurn(p.kua, room, d)
    val turn = "${wallLabel(room, HuongHopTuoi.wallFor(room, best)).replaceFirstChar { it.lowercase() }}, ${dirPhrase(room, best)} (${star(p, best).label})"
    val head = dirPhrase(room, d).replaceFirstChar { it.uppercase() }.replace(" quay về ", " đang quay về ").replace(" chỉ về ", " đang chỉ về ")
        .replace(" nhìn ra ", " đang nhìn ra ").replace(" nhìn về ", " đang nhìn về ")
    val verdict: String
    val advice: String
    if (s.good) {
        verdict = "${starName(s)}, hợp ${p.tuoi}. ${meaning(s).replaceFirstChar { it.uppercase() }}."
        advice = if (best != d) "Đã hợp, giữ nguyên được. Khi tiện sửa có thể xoay: $turn, hợp việc này hơn."
        else "Đây là hướng tốt nhất trong 4 tường của phòng này, giữ nguyên."
    } else {
        verdict = "${s.label}, chưa hợp ${p.tuoi}" + when (s) {
            Star.HOA_HAI -> ", nhẹ nhất trong 4 hướng chưa hợp."
            Star.TUYET_MENH -> ", kém nhất trong 4 hướng chưa hợp."
            else -> ". ${meaning(s).replaceFirstChar { it.uppercase() }}."
        }
        advice = "Nên xoay: $turn."
    }
    return SpotVerdict(head, verdict, advice, s.good, CompassMath.nearBoundary(deg))
}

/** Lời hướng dẫn đo tại chỗ cho la bàn (từng bước). */
fun measureSteps(room: Room): List<String> = when (room) {
    Room.BEP -> listOf(
        "Tắt bếp. Đứng ở chỗ nấu như mọi ngày, mặt nhìn vào bếp, lùi lại một bước.",
        "Để máy nằm ngang trước ngực, đầu máy chỉ thẳng vào tường sau bếp.",
        "Tránh để máy sát bếp từ, tủ lạnh, nồi kim loại. Chờ số đứng yên rồi bấm Khóa hướng.",
    )
    Room.GIUONG -> listOf(
        "Đứng ở phía chân giường, mặt nhìn về phía đầu giường.",
        "Để máy nằm ngang trước ngực, đầu máy chỉ về phía đầu giường. Không đặt máy lên đệm lò xo, khung sắt.",
        "Chờ số đứng yên rồi bấm Khóa hướng.",
    )
    Room.BAN_THO -> listOf(
        "Đứng trước bàn thờ như khi khấn, lùi lại một bước.",
        "Để máy nằm ngang trước ngực, đầu máy chỉ thẳng vào bàn thờ.",
        "Tránh xa đồ đồng, chân nến kim loại. Chờ số đứng yên rồi bấm Khóa hướng.",
    )
    else -> listOf(
        "Ngồi vào ghế như khi làm việc, mặt nhìn thẳng ra trước.",
        "Để máy nằm ngang trên tay, đầu máy chỉ thẳng ra trước mặt, cách máy tính, loa ít nhất một gang tay.",
        "Chờ số đứng yên rồi bấm Khóa hướng.",
    )
}

/** Câu nhắc ngắn trên la bàn khi đo tại chỗ. */
fun measureTip(room: Room): String = when (room) {
    Room.BEP -> "Đứng chỗ nấu, đầu máy chỉ vào bếp"
    Room.GIUONG -> "Đứng chân giường, đầu máy chỉ về đầu giường"
    Room.BAN_THO -> "Đứng trước bàn thờ, đầu máy chỉ vào bàn thờ"
    else -> "Ngồi vào bàn, đầu máy chỉ ra trước mặt"
}

/** Dòng phụ trên la bàn theo số đo đầu máy [heading]. */
fun measureLine(room: Room, heading: Float): String {
    val face = BatTrach.directionIndex(heading)
    val d = BatTrach.directionIndex(HuongHopTuoi.dirFromHeading(room, heading))
    return when (room) {
        Room.BEP -> "Bạn nhìn về ${DIRS[face]} · miệng bếp quay về ${DIRS[d]}"
        Room.BAN_THO -> "Bạn nhìn về ${DIRS[face]} · mặt bàn thờ nhìn ra ${DIRS[d]}"
        Room.GIUONG -> "Đỉnh đầu khi nằm chỉ về ${DIRS[d]}"
        else -> "Mặt người ngồi nhìn về ${DIRS[d]}"
    }
}

// ------------------------------------------------------------ theo tuổi ai (XH2)

/**
 * Bếp khi người nấu [cook] khác chủ nhà [host]: miệng bếp theo người nấu, vị trí đặt bếp theo chủ nhà (lệ phổ biến, tùy nhà).
 * Lời lấy từ [HuongHopTuoi.kitchenAdvice] (một nguồn với sơ đồ và Chọn ngày): nên chọn tường nào, vì sao (dung hòa, tường thật).
 * [houseDir] / [bepDeg]: hướng nhà, miệng bếp đã đo (giới hạn trong các tường có thật). Null nếu người nấu chính là chủ nhà.
 */
fun cookLines(cook: HPerson, host: HPerson?, houseDir: Int? = null, bepDeg: Float? = null): List<String>? {
    if (host == null || host.id == cook.id) return null
    val ka = kitchenAdviceFor(host, cook, houseDir, null, bepDeg, emptyList())
    val out = mutableListOf<String>()
    ka.whoLine?.let { out += it }
    when {
        cook.kua == host.kua -> out += "Hai người cùng cung ${cook.kua} nên hướng tốt và chỗ chưa hợp giống hệt nhau."
        cook.dong == host.dong -> out += "Hai người cùng nhóm ${cook.cung.group}: hướng tốt của người nấu cũng tốt với chủ nhà."
        else -> {}
    }
    out += "Nên chọn: " + ka.pickLine.replaceFirstChar { it.lowercase() }
    ka.whyLine?.let { out += it }
    return out
}

/** Chỗ đặt bếp (tọa hung) theo tuổi [seatBy]: 4 phía chưa hợp, nặng trước. */
fun seatDirs(seatBy: HPerson): List<Int> = HuongHopTuoi.badDirs(seatBy.kua).reversed()

data class CoupleAdvice(val dir: Int, val headline: String, val lines: List<String>)

/** Chọn người chính của giường đôi: chủ nhà trước, rồi người chồng (lệ phổ biến), rồi người đang xem. Trả (chính, phụ, lý do). */
fun coupleMain(a: HPerson, b: HPerson, host: HPerson?): Triple<HPerson, HPerson, String> = when {
    host != null && a.id == host.id -> Triple(a, b, "${a.mid} là chủ nhà")
    host != null && b.id == host.id -> Triple(b, a, "${b.mid} là chủ nhà")
    a.male && !b.male -> Triple(a, b, "nhiều nhà lấy tuổi người chồng làm chính")
    b.male && !a.male -> Triple(b, a, "nhiều nhà lấy tuổi người chồng làm chính")
    else -> Triple(a, b, "đang xem theo ${a.tuoi}")
}

/** Hướng đầu giường cho hai người nằm chung: cùng nhóm thì hướng tốt chung, khác nhóm thì hướng dung hòa, kèm vì sao. */
fun coupleAdvice(a: HPerson, b: HPerson, host: HPerson?): CoupleAdvice {
    val (main, other, why) = coupleMain(a, b, host)
    val r = Room.GIUONG
    val ownMain = HuongHopTuoi.best(main.kua, r).first
    val ownOther = HuongHopTuoi.best(other.kua, r).first
    val wall = { d: Int -> wallLabel(r, HuongHopTuoi.wallFor(r, d)) + "." }
    if (main.dong == other.dong) {
        val d = HuongHopTuoi.bestCommon(main.kua, other.kua, r)!!
        val common = HuongHopTuoi.commonGood(listOf(main.kua, other.kua)).joinToString(", ") { DIRS[it] }
        val lines = mutableListOf<String>()
        lines += if (main.kua == other.kua) "Hai người cùng cung ${main.kua} nên 8 hướng giống hệt nhau."
        else "Hai người cùng nhóm ${main.cung.group}: 4 hướng tốt chung là $common."
        lines += "Đỉnh đầu về ${DIRS[d]}: với ${main.mid} là ${starName(star(main, d))}, với ${other.mid} là ${starName(star(other, d))}. ${wall(d)}"
        if (d != ownMain || d != ownOther) lines += "Vì sao chọn ${DIRS[d]}: cộng cả hai người, đây là hướng xếp cao nhất cho việc kê giường. Riêng ${main.mid} hợp nhất ${DIRS[ownMain]}, riêng ${other.mid} hợp nhất ${DIRS[ownOther]}."
        return CoupleAdvice(d, "Tốt cho cả hai: ${DIRS[d]}", lines)
    }
    val d = HuongHopTuoi.dungHoa(main.kua, listOf(other.kua), r)
    val alt = HuongHopTuoi.dungHoa(other.kua, listOf(main.kua), r)
    val lines = mutableListOf(
        "${main.title} thuộc ${main.cung.group}, ${other.mid} thuộc ${other.cung.group}: không có hướng tốt cho cả hai, nên chọn hướng dung hòa.",
        "Đỉnh đầu về ${DIRS[d]}: tốt cho ${main.mid} (${star(main, d).label}); với ${other.mid} là Họa Hại, nhẹ nhất trong 4 hướng chưa hợp. ${wall(d)}",
    )
    if (ownMain != d) lines += "Vì sao không chọn ${DIRS[ownMain]}: hướng đó hợp nhất cho ${main.mid} nhưng với ${other.mid} là ${star(other, ownMain).label}."
    lines += "Lấy ${main.mid} làm chính vì $why. Muốn ưu tiên ${other.mid} (ví dụ người hay khó ngủ hơn): đỉnh đầu về ${DIRS[alt]} (${other.title}: ${star(other, alt).label}, ${main.title}: Họa Hại). Tùy nhà."
    return CoupleAdvice(d, "Hướng dung hòa: ${DIRS[d]}", lines)
}

// ------------------------------------------------------------ lời 8 sao theo việc (XH3)

/** Lời của sao [s] với việc [room] (soạn ở docs/design/huong/scripts/xh3_star_text.py, sinh ra HuongStarText.kt). */
fun starText(room: Room, s: Star): String = HuongStarText.MEANING.getValue(room).getValue(s)

fun meaningTitle(room: Room): String = HuongStarText.TITLE.getValue(room)

fun meaningIntro(p: HPerson, room: Room): String = HuongStarText.INTRO.getValue(room).replace("{tuoi}", p.tuoi)

/** Hướng tốt ngay sát [dir] (lệch 45°, kê chéo / nắn xéo), tốt nhất theo việc [room]; null nếu hai hướng sát bên đều chưa hợp. */
fun diagonalGood(p: HPerson, room: Room, dir: Int): Int? =
    listOf((dir + 1) % 8, (dir + 7) % 8).filter { star(p, it).good }.minByOrNull { HuongHopTuoi.rank(p.kua, room, it) }

/**
 * Hướng nên xoay tới khi tiện, cùng cách tính với thẻ tường và kết quả đo tại chỗ ([HuongHopTuoi.bestTurn]: xoay trong 4 tường của phòng):
 * "Đông (Thiên Y, quay ngược lại)". Giường, bàn làm việc thêm cách kê chéo, cửa chính thêm cách nắn xéo, nếu hướng sát bên là hướng tốt.
 */
fun ganPhrase(p: HPerson, room: Room, dir: Int): String {
    val d = HuongHopTuoi.bestTurn(p.kua, room, dir)
    var t = "${DIRS[d]} (${star(p, d).label}, ${if ((d - dir + 8) % 8 == 4) "quay ngược lại" else "xoay một góc vuông"})"
    diagonalGood(p, room, dir)?.let { n ->
        when (room) {
            Room.GIUONG, Room.BAN_LAM_VIEC -> t += "; phòng rộng thì kê chéo về ${DIRS[n]} (${star(p, n).label}) cũng được"
            Room.NHA -> t += "; hoặc nắn xéo về ${DIRS[n]} (${star(p, n).label})"
            else -> {} // bếp, bàn thờ kê áp tường, không kê chéo
        }
    }
    return t
}

/** Cách hóa giải nhẹ khi việc [room] đang quay về [dir] mà chưa hợp [p]; null nếu hướng đó tốt. */
fun starFix(p: HPerson, room: Room, dir: Int): HuongStarText.Fix? {
    val s = star(p, dir)
    if (s.good) return null
    val f = HuongStarText.FIX.getValue(room).getValue(s)
    return HuongStarText.Fix(f.now, f.later.replace("{gan}", ganPhrase(p, room, dir)))
}

/** Một dòng trong thẻ "Nghĩa 8 hướng" của một việc: hướng, sao, lời riêng của việc, hóa giải (chỉ hướng chưa hợp). */
data class StarLine(val dir: Int, val star: Star, val text: String, val fix: HuongStarText.Fix?)

/** 4 hướng tốt (theo thứ tự của việc) và 4 hướng chưa hợp (nhẹ đến nặng) của [p] cho việc [room]. */
fun starLines(p: HPerson, room: Room): Pair<List<StarLine>, List<StarLine>> {
    val good = HuongHopTuoi.goodDirs(p.kua, room).map { (d, s) -> StarLine(d, s, starText(room, s), null) }
    val bad = HuongHopTuoi.badDirs(p.kua).map { d -> star(p, d).let { s -> StarLine(d, s, starText(room, s), starFix(p, room, d)) } }
    return good to bad
}

// ------------------------------------------------------------ la bàn đo tại chỗ

private fun noun(room: Room) = when (room) { Room.BEP -> "bếp"; Room.GIUONG -> "giường"; Room.BAN_THO -> "bàn thờ"; Room.BAN_LAM_VIEC -> "bàn làm việc"; Room.NHA -> "nhà" }

/** Lệnh đo một món đồ: "<việc>|<năm>:<m|f>:<tên>" (cùng dạng lệnh mở Xem hướng), để la bàn biết đo gì và xem theo tuổi ai. */
fun spotSpec(room: Room, p: HPerson): String = huongStart(room, p.year, p.male, if (p.quick) null else p.name)
