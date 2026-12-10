package com.rvn.licham.core.huong

import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.score.BatTrach
import com.rvn.licham.core.score.BatTrach.Star
import com.rvn.licham.core.score.CompassMath
import com.rvn.licham.core.score.HuongHopTuoi
import com.rvn.licham.core.score.HuongHopTuoi.Room

/**
 * Lời của màn Xem hướng hợp tuổi cho app iOS: chép từ các hàm Compose của androidApp ui/huong/HuongScreen.kt (origin/main),
 * trả chữ thuần để SwiftUI vẽ. Chữ đậm đánh dấu bằng "**…**" (như boldDir / boldDirs của Android). Sửa lời thì sửa cả hai nơi.
 */
object HuongUi {
    val ROOMS: List<Room> = Room.entries

    fun tab(r: Room): String = when (r) { Room.NHA -> "Nhà"; Room.GIUONG -> "Giường"; Room.BAN_THO -> "Bàn thờ"; Room.BEP -> "Bếp"; Room.BAN_LAM_VIEC -> "Làm việc" }

    fun what(r: Room): String = when (r) {
        Room.NHA -> "Hướng cửa chính, nhìn từ trong nhà ra"; Room.GIUONG -> "Hướng đỉnh đầu khi nằm"; Room.BAN_THO -> "Hướng mặt bàn thờ nhìn ra"
        Room.BEP -> "Hướng miệng bếp, sau lưng người nấu"; Room.BAN_LAM_VIEC -> "Hướng mặt người ngồi"
    }

    /** Việc miễn phí mãi: hướng nhà, bàn thờ (thờ cúng không khóa). Giường, bếp, bàn làm việc: lượt xem đầy đủ miễn phí hoặc Plus. */
    fun free(r: Room): Boolean = r == Room.NHA || r == Room.BAN_THO

    fun noun(r: Room): String = when (r) { Room.NHA -> "nhà"; Room.GIUONG -> "giường"; Room.BAN_THO -> "bàn thờ"; Room.BEP -> "bếp"; Room.BAN_LAM_VIEC -> "bàn làm việc" }

    fun avoidTitle(r: Room, locked: Boolean): String = if (!locked) "Nên tránh" else when (r) {
        Room.GIUONG -> "Khi kê giường, nên tránh"; Room.BEP -> "Khi đặt bếp, nên tránh"; Room.BAN_LAM_VIEC -> "Khi kê bàn làm việc, nên tránh"; else -> "Nên tránh"
    }

    /** Tên các mục có trong phần đầy đủ của từng việc (chỉ liệt kê tên, không lộ hướng). */
    fun fullItems(r: Room): List<String> = when (r) {
        Room.GIUONG -> listOf(
            "Hướng đầu giường tốt nhất theo tuổi", "Giường hai người: hướng chung hoặc hướng dung hòa, kèm vì sao",
            "Đầu giường tựa tường nào: đủ 4 phía, hợp hay chưa", "Đứng ở chân giường đo bằng la bàn, biết nên xoay về đâu",
        )
        Room.BEP -> listOf(
            "Hướng miệng bếp tốt nhất theo tuổi người nấu", "Ai nấu chính: xem đúng tuổi người đó, cách dung hòa với chủ nhà",
            "Kê bếp sát tường nào: đủ 4 phía, hợp hay chưa", "Đứng ở bếp đo bằng la bàn, biết nên xoay về đâu", "Góc nên đặt bếp trong nhà",
        )
        Room.BAN_LAM_VIEC -> listOf(
            "Hướng ngồi tốt nhất theo tuổi người ngồi", "Lưng ghế tựa tường nào: đủ 4 phía, hợp hay chưa",
            "Ngồi vào bàn đo bằng la bàn, biết nên xoay về đâu", "Hướng nên quay lưng ghế",
        )
        else -> emptyList()
    }

    fun inviteTitle(r: Room): String = "Hướng ${noun(r)} hợp tuổi"

    fun inviteBody(p: HPerson, r: Room): String = "${what(r)}. Phần đầy đủ chỉ rõ hướng tốt nhất theo ${p.tuoi} và cách đặt cụ thể."

    /** Điều nên tránh của từng việc: (điều, vì sao). */
    fun avoid(r: Room): List<Pair<String, String>> = when (r) {
        Room.GIUONG -> listOf(
            "Gương chiếu thẳng vào giường" to "dễ giật mình, khó ngủ", "Giường dưới xà ngang, dầm trần" to "nằm thấy nặng nề, bí bách",
            "Đầu giường sát cửa sổ hoặc để trống" to "thiếu chỗ dựa, ngủ không yên", "Giường thẳng cửa phòng, cửa nhà vệ sinh" to "gió, mùi lùa vào chỗ nằm",
        )
        Room.BAN_THO -> listOf(
            "Gió từ cửa thổi thẳng vào bàn thờ" to "dễ tắt hương; nên có khoảng lùi hoặc bình phong", "Dưới xà ngang, gầm cầu thang" to "chật, thiếu tôn nghiêm",
            "Sát bếp hoặc nhà vệ sinh" to "nóng, ẩm, không sạch sẽ", "Lưng tựa cửa sổ, vách kính" to "thiếu chỗ dựa vững",
        )
        Room.BEP -> listOf(
            "Bếp đối diện cửa chính" to "người xưa gọi “khai môn kiến táo”, lửa gió thất thường", "Sát bồn rửa, tủ lạnh" to "nước – lửa gần nhau; nên cách 40–60 cm hoặc có vách ngăn",
            "Đối diện cửa nhà vệ sinh" to "không sạch sẽ cho đồ ăn", "Dưới xà ngang" to "người nấu thấy nặng nề",
        )
        Room.BAN_LAM_VIEC -> listOf(
            "Quay lưng ra cửa" to "dễ giật mình, khó tập trung", "Ngồi đối diện thẳng cửa" to "người qua lại, khó yên",
            "Ngồi dưới xà ngang" to "thấy nặng đầu", "Gương chiếu vào bàn" to "dễ phân tán",
        )
        Room.NHA -> emptyList()
    }

    /** Tô đậm tên hướng trong câu (boldDirs Android): tên dài khớp trước ("Đông Nam" trước "Đông"). */
    fun bold(t: String): String {
        val names = DIRS.sortedByDescending { it.length }
        val sb = StringBuilder()
        var i = 0
        while (i < t.length) {
            val hit = names.firstOrNull { n -> t.startsWith(n, i) && (i == 0 || !t[i - 1].isLetter()) && (i + n.length == t.length || !t[i + n.length].isLetter()) }
            if (hit != null) { sb.append("**").append(hit).append("**"); i += hit.length } else { sb.append(t[i]); i++ }
        }
        return sb.toString()
    }

    private fun boldDir(prefix: String, dir: String, rest: String) = "$prefix**$dir**$rest"

    // ------------------------------------------------------------ đầu màn (Hero)

    data class Hero(
        val best: Int, val eyebrow: String, val dir: String, val seal: String, val tag: String,
        /** Hướng "cũng tốt" (đậm từng hướng); rỗng thì không có dòng. */
        val also: List<String>, val alsoWhy: String?, val note: String?,
    )

    /**
     * [pick]: hướng "nên chọn" khác hướng tốt nhất (bếp dung hòa, tường thật); [pickNote] nói vì sao. [houseDir]: biết hướng nhà thì
     * "Cũng tốt" chỉ nêu hướng có tường thật.
     */
    fun hero(p: HPerson, room: Room, pick: Int?, pickNote: String?, houseDir: Int?): Hero {
        val good = HuongHopTuoi.goodDirs(p.kua, room)
        val best = pick ?: good.first().first
        val bs = star(p, best)
        val differs = best != good.first().first
        val tag = if (pick != null && pick != good.first().first) "nên chọn" else "tốt nhất"
        val (also, why) = if (pickNote != null) emptyList<Int>() to null else alsoGood(p, room, best, houseDir)
        return Hero(
            best, "${heroEyebrow(room, differs)} · ${p.tuoi}", DIRS[best], "${bs.label} · ${meaning(bs)}", tag,
            also.map { DIRS[it] }, why, pickNote,
        )
    }

    /** Ô của mặt bát quái: tên hướng, sao, tốt hay chưa hợp. */
    data class Cell(val dir: Int, val name: String, val star: String, val good: Boolean, val a11y: String)

    fun cells(p: HPerson): List<Cell> = (0 until 8).map { d ->
        val s = star(p, d)
        Cell(d, DIRS[d], s.label, s.good, "${DIRS[d]}, ${s.label}, ${if (s.good) "tốt" else "chưa hợp"}")
    }

    /** Hộp khi chạm một ô: (tiêu đề, lời). */
    fun cellDialog(q: HPerson, room: Room, d: Int): Pair<String, String> {
        val s = star(q, d)
        return "${DIRS[d]} · ${starName(s)}" to "${starText(room, s)} ${if (s.good) "Hướng tốt" else "Hướng chưa hợp"} theo ${q.tuoi}." +
            if (s.good) "" else " Cách hóa giải nhẹ ở thẻ “${meaningTitle(room)}” bên dưới."
    }

    /** Lời dưới mặt bát quái khi người xem không phải chủ nhà (nhà, bàn thờ); null là không hiện. */
    fun hostNote(p: HPerson, room: Room, host: HPerson?): Pair<String, String>? {
        if (!((room == Room.NHA || room == Room.BAN_THO) && host != null && host.id != p.id && !p.quick)) return null
        return "${if (room == Room.NHA) "Hướng nhà" else "Bàn thờ"} thường xét theo tuổi chủ nhà (${host.bare}). Đây là hướng theo ${p.tuoi}." to
            "Xem theo chủ nhà (${host.named})"
    }

    // ------------------------------------------------------------ nhà bạn đang hướng gì

    data class Check(val src: String, val head: String, val starName: String, val good: Boolean, val verdict: String, val fix: String?, val boundary: Boolean)

    /** Kết luận hướng nhà đã chọn hoặc đã đo. [todayJd] để nói "hôm nay"; [timeLabel] giờ đo (đã định dạng), null là không nói. */
    fun check(p: HPerson, h: HuongStore.House, todayJd: Int, timeLabel: String?): Check {
        val s = star(p, h.dir)
        val src = if (h.deg != null) {
            val today = h.jd == todayJd
            val dd = h.jd?.let { jd -> LunarCalendar.jdToDate(jd).let { "${it.day}/${it.month}/${it.year}" } + LunarCalendar.jdToLunar(jd).let { " (${it.day}/${it.month} âm)" } } ?: ""
            "Đo bằng la bàn ${if (today) "hôm nay" else "ngày $dd"}${timeLabel?.let { ", $it" } ?: ""} · ${h.deg.toInt()}°"
        } else "Bạn chọn"
        val verdict = if (s.good) "Hợp ${p.tuoi}. ${meaning(s).replaceFirstChar { it.uppercase() }}." else "Chưa hợp ${p.tuoi}. " + when (s) {
            Star.HOA_HAI -> "Nhẹ nhất trong 4 hướng chưa hợp."
            Star.TUYET_MENH -> "Kém nhất trong 4 hướng chưa hợp, nhưng không cần đổi cửa; xem cách sắp xếp lại bên dưới."
            else -> "${meaning(s).replaceFirstChar { it.uppercase() }}; xem cách sắp xếp lại bên dưới."
        }
        val fix = starFix(p, Room.NHA, h.dir)?.let { "**Nếu muốn liệu thêm: **" + it.now.replaceFirstChar { ch -> ch.lowercase() } }
        return Check(src, "Hướng ${DIRS[h.dir]} · ", starName(s), s.good, verdict, fix, h.deg != null && CompassMath.nearBoundary(h.deg))
    }

    /** "Nhà chưa hợp hướng thì sao?": (tiêu đề bước, lời). */
    fun fixSteps(p: HPerson): List<Pair<String, String>> {
        val good = HuongHopTuoi.goodDirs(p.kua, Room.NHA).map { DIRS[it.first] }
        return listOf(
            "Đặt bên trong theo hướng tốt" to "Bàn thờ, bàn làm việc quay về ${names(good).replace(" và ", " hoặc ")}; giường kê để đỉnh đầu về các hướng đó; bếp nằm ở phía chưa hợp để lửa bếp đè lên (tọa hung), miệng bếp quay về hướng tốt. Phần này quan trọng không kém hướng nhà.",
            "Làm lối vào rẽ hướng" to "Đặt bình phong, kệ hoặc chậu cây sau cửa chính để lối đi vào nhà không thẳng một mạch.",
            "Khi sửa nhà" to "Nếu làm lại cửa, có thể xoay cửa chính về một hướng tốt của chủ nhà.",
        )
    }

    // ------------------------------------------------------------ cách kê, cách đặt (HowCard)

    data class How(val title: String, val items: List<String>, val drawFace: String, val drawDir: Int)

    fun how(p: HPerson, room: Room, host: HPerson?, kitchen: HuongHopTuoi.KitchenAdvice? = null, roomPick: Int? = null, houseDir: Int? = null): How {
        val g0 = HuongHopTuoi.goodDirs(p.kua, room).map { DIRS[it.first] }
        val pickDir = kitchen?.pick?.mouth ?: roomPick?.let { HuongHopTuoi.dirFromWall(room, it) }
        val g = pickDir?.let { d -> listOf(DIRS[d]) + g0.filter { it != DIRS[d] } } ?: g0
        val bad = HuongHopTuoi.badDirs(p.kua).map { DIRS[it] }
        val seatBy = if (room == Room.BEP && host != null && host.id != p.id) host else p
        val seat = seatDirs(seatBy).map { DIRS[it] }
        val seatWho = if (seatBy.id != p.id) " theo tuổi chủ nhà (${seatBy.bare})" else ""
        val mouthWho = if (seatBy.id != p.id) " theo tuổi người nấu (${p.bare})" else ""
        val real = houseDir?.let { h -> (0..3).map { it * 2 + h % 2 }.filter { room == Room.BEP || it != h }.map { DIRS[HuongHopTuoi.dirFromWall(room, it)] }.toSet() }
        val alsoList = g.drop(1).filter { real == null || it in real }
        val also = alsoList.joinToString(", ")
        val alsoTail = if (alsoList.isEmpty()) "." else "; $also cũng tốt."
        val topWord = if (pickDir != null && DIRS[pickDir] != g0[0]) "nên chọn" else "tốt nhất"
        val mouthWhoK = if (kitchen?.compromise == true) ", hướng dung hòa giữa người nấu và chủ nhà" else mouthWho
        val faceIdx = ((pickDir ?: HuongHopTuoi.goodDirs(p.kua, room).first().first) + 4) % 8
        val yearLines = kitchen?.yearLines.orEmpty().map { bold(it) }
        val drawDir = pickDir ?: HuongHopTuoi.best(p.kua, room).first
        val (title, items) = when (room) {
            Room.GIUONG -> "Cách kê giường" to listOf(
                boldDir("Nằm xuống, đỉnh đầu chỉ về ", g[0], " là $topWord$alsoTail"),
                "Đầu giường tựa vào tường chắc, không kê sát cửa sổ.",
                "Xem theo tuổi người ngủ. Giường hai người: chọn người nằm cùng ở thẻ “Ngủ cùng ai?” để xem hướng chung hoặc hướng dung hòa.",
            )
            Room.BAN_THO -> "Cách đặt bàn thờ" to listOfNotNull(
                boldDir("Mặt bàn thờ nhìn ra ", g[0], alsoTail),
                houseDir?.let { "Không đặt bàn thờ tựa lưng vào tường mặt tiền có cửa chính (bàn thờ quay lưng ra cửa)." },
                houseDir?.let { h -> altarBackNote(p, h, roomPick)?.let { bold(it) } },
                "Hướng bàn thờ là hướng mặt bàn thờ nhìn ra, ngược với hướng người đứng khấn.",
                "Lưng bàn thờ tựa tường chắc. Xét theo tuổi chủ nhà, người lo việc thờ cúng.",
            )
            Room.BEP -> "Cách đặt bếp" to listOfNotNull(
                if (kitchen != null) bold("Nên chọn: ${kitchen.headline.replaceFirstChar { it.lowercase() }}$mouthWhoK. Hướng bếp là hướng sau lưng người đứng nấu.")
                else boldDir("Miệng bếp (phía núm vặn) quay về ", g[0], "$mouthWho; $also cũng tốt. Hướng bếp là hướng sau lưng người đứng nấu."),
                kitchen?.whyLine?.takeIf { seatBy.id == p.id }?.let { bold(it) },
                boldDir("Đứng nấu: mặt nhìn về ", DIRS[faceIdx], ", lưng về ${g[0]}."),
                "Bếp nên đặt ở cung xấu của nhà$seatWho để lửa bếp đè lên cái xấu, miệng bếp quay về hướng tốt (người xưa gọi “tọa hung, hướng cát”): tốt nhất phía ${seat[0]}, ${seat[1]}; phía ${seat[2]}, ${seat[3]} cũng được.",
            ) + yearLines + "Không chọn được góc thì chỉ cần miệng bếp quay hướng tốt."
            else -> "Cách kê bàn làm việc" to listOf(
                boldDir("Ngồi quay mặt về ", g[0], " là $topWord$alsoTail"),
                "Lưng ghế tựa tường; quay lưng về hướng chưa hợp (${bad.joinToString(", ")}) càng tốt.",
                "Ngồi nhìn thấy cửa ra vào, không quay lưng ra cửa. Xem theo tuổi người ngồi.",
            )
        }
        return How(title, items, g[0], drawDir)
    }

    // ------------------------------------------------------------ chọn người trong tab (bếp, bàn làm việc, giường)

    fun cookHint(cook: HPerson, owner: HPerson, guessed: Boolean): String = when {
        guessed && cook.id != owner.id -> "App đoán người nấu chính là ${cook.who}. Chạm tên khác nếu không đúng; app nhớ cho lần sau."
        cook.id != owner.id -> "Đổi người nấu chỉ đổi hướng miệng bếp. Chủ nhà vẫn là ${owner.who}: chỗ đặt bếp và các tab khác theo tuổi chủ nhà."
        else -> "Chọn người nấu nhiều nhất. App nhớ cho lần sau và cho “Hướng cho cả nhà”."
    }

    fun deskHint(desk: HPerson, p: HPerson): String =
        if (desk.id != p.id) "Đổi người ngồi chỉ đổi tab này. Các tab khác vẫn theo ${p.tuoi}." else "Bàn làm việc, bàn học xem theo tuổi người ngồi."

    fun whoLine(lead: String, p: HPerson): String = "$lead ${p.tuoi} · cung ${p.kua} · ${p.cung.group}"

    /** Người nằm cùng mặc định: vợ / chồng (cặp ngủ chung) trong hồ sơ. */
    fun defaultPartner(p: HPerson, people: List<HPerson>): String? =
        couples(people).firstOrNull { it.a.id == p.id || it.b.id == p.id }?.let { if (it.a.id == p.id) it.b.id else it.a.id }

    // ------------------------------------------------------------ nghĩa 8 hướng

    fun meaningSub(room: Room): String = "Từng sao với ${noun(room)}, cách hóa giải nhẹ khi chưa đổi được"

    fun meaningGroups(room: Room): Pair<String, String> = "Hướng tốt · xếp theo ${tab(room).lowercase()}" to "Chưa hợp · nhẹ đến nặng"

    // ------------------------------------------------------------ kê theo tường

    fun wallHouseLine(room: Room, houseDir: Int, diag: Boolean): String =
        "Nhà hướng ${DIRS[houseDir]}: tường trong nhà chạy theo ${if (diag) "Đông Bắc, Đông Nam, Tây Nam, Tây Bắc" else "Bắc, Nam, Đông, Tây"}." +
            if (room == Room.BEP) "" else " Tường phía ${DIRS[houseDir]} là mặt tiền có cửa chính."

    fun rows(p: HPerson, owner: HPerson, room: Room, diag: Boolean, spotDir: Int?, houseDir: Int?, roomPick: Int?): List<WallRow> =
        if (room == Room.BEP) kitchenRows(owner, p, diag, spotDir) else wallRows(p, room, diag, spotDir, frontWall = houseDir, pickWall = roomPick)

    // ------------------------------------------------------------ người

    /** Tiêu đề, dòng phụ của dải người đang xem. */
    fun strip(p: HPerson): Pair<String, String> =
        (if (p.quick) p.canChi else "${p.title} · ${p.canChi}") to "${if (p.male) "Nam" else "Nữ"} · cung ${p.kua} · ${p.cung.group}"

    /** Hộp xác nhận ở màn chọn người: "Tuổi **Canh Ngọ 1990** · Nam · cung **Khảm** · Đông tứ mệnh". */
    fun formInfo(p: HPerson): String = "Tuổi **${p.canChi}** · ${if (p.male) "Nam" else "Nữ"} · cung **${p.kua}** · ${p.cung.group}"

    fun quick(year: Int, male: Boolean): HPerson = HPerson.quick(year, male)

    fun people(selfYear: Int, selfFemale: Int, family: List<com.rvn.licham.core.home.FamilyMember>): List<HPerson> =
        buildPeople(selfYear.takeIf { it > 0 }, if (selfFemale < 0) null else selfFemale == 1, family).first

    fun resolve(people: List<HPerson>, id: String?): HPerson? = resolvePerson(people, id)

    // ------------------------------------------------------------ cả nhà, bếp

    fun family(people: List<HPerson>, live: String?, host: String?, cook: String?): FamilyView =
        familyView(people, HuongStore.familyOf(live, host, cook))

    fun cook(people: List<HPerson>, main: HPerson, fam: FamilyView, picked: String?): HPerson = cookFor(people, main, fam, picked)

    fun kitchen(owner: HPerson, cook: HPerson, houseDir: Int, bepDeg: Float, todayJd: Int): HuongHopTuoi.KitchenAdvice =
        kitchenAdviceFor(owner, cook, houseDir.takeIf { it >= 0 }, null, bepDeg.takeIf { it >= 0f }, HuongHopTuoi.adviceYears(todayJd))

    fun cookCardLines(cook: HPerson, host: HPerson?, houseDir: Int, bepDeg: Float): List<String> =
        cookLines(cook, host, houseDir.takeIf { it >= 0 }, bepDeg.takeIf { it >= 0f }).orEmpty().map { bold(it) }

    fun heroKitchen(k: HuongHopTuoi.KitchenAdvice): String? = heroKitchenNote(k)

    // ------------------------------------------------------------ đo tại chỗ (đã có số đo)

    data class Spot(val src: String, val head: String, val verdict: String, val advice: String, val good: Boolean, val fix: String?, val boundary: Boolean)

    fun spot(p: HPerson, room: Room, s: HuongStore.Spot, todayJd: Int, timeLabel: String?): Spot {
        val v = spotVerdict(p, room, s.deg)
        val today = s.jd == todayJd
        val src = "Đo bằng la bàn ${if (today) "hôm nay" else s.jd?.let { jd -> LunarCalendar.jdToDate(jd).let { "ngày ${it.day}/${it.month}/${it.year}" } } ?: ""}" +
            (timeLabel?.let { ", $it" } ?: "") + " · ${s.deg.toInt()}°"
        return Spot(src, bold(v.head), v.verdict, bold(v.advice), v.good, starFix(p, room, BatTrach.directionIndex(s.deg))?.let { "**Chưa xoay được: **${it.now}" }, v.boundary)
    }

    // ------------------------------------------------------------ năm

    /** Dòng đầu của từng năm trong thẻ "Động thổ, sửa nhà theo năm". */
    fun yearHead(years: List<YearAvoid>, i: Int): String {
        val y = years[i]
        val h = HuongHopTuoi
        return if (years.size == 2 && i == 0) "Từ nay đến trước Lập Xuân ${h.dmy(h.lapXuanJd(y.lunarYear + 1))} · năm ${y.label}"
        else if (years.size == 2) "Năm ${y.label} (từ Lập Xuân ${h.dmy(h.lapXuanJd(y.lunarYear))})" else "Năm ${y.label}"
    }

    fun years(todayJd: Int): List<YearAvoid> = shownYears(todayJd).map { yearAvoid(it) }

    val INFO: List<String> = listOf(
        "Mỗi tuổi có một cung phi, thuộc nhóm Đông tứ mệnh hoặc Tây tứ mệnh, với 4 hướng tốt và 4 hướng chưa hợp.",
        "Nhà: hướng cửa chính nhìn từ trong nhà ra. Giường: hướng đỉnh đầu khi nằm. Bàn thờ: hướng mặt bàn thờ nhìn ra. Bếp: hướng sau lưng người nấu. Bàn làm việc: hướng mặt người ngồi.",
        "Cửa chính, bàn thờ xem theo tuổi chủ nhà; bếp theo người nấu chính; giường, bàn làm việc theo người dùng.",
        "App xem theo cách phổ biến: hướng cửa chính trùng hướng tốt của chủ nhà. Có trường phái xét theo hướng nhà tựa lưng (tọa).",
        "Phong thủy để tham khảo; sắp xếp sao cho thuận tiện, dễ chịu là chính.",
    )
}
