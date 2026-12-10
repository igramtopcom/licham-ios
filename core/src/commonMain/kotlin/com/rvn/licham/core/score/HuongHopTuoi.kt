package com.rvn.licham.core.score

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.SolarTerm
import com.rvn.licham.core.calendar.SolarTerms
import com.rvn.licham.core.score.BatTrach.Star
import com.rvn.licham.core.tuvi.PhiTinhNam
import com.rvn.licham.core.tuvi.YearlyTuVi

/**
 * Xem hướng hợp tuổi (mockup huong-hop-tuoi-v1): hướng tốt theo từng việc + gợi ý cho cả nhà.
 *
 * Thứ tự 4 hướng tốt của mỗi việc giữ như app 2.x (chủ sản phẩm chốt 15/11/2026, kể cả bàn thờ Phục Vị đứng đầu).
 */
object HuongHopTuoi {
    enum class Room(val code: String, val priority: List<Star>) {
        NHA("nha", listOf(Star.SINH_KHI, Star.THIEN_Y, Star.DIEN_NIEN, Star.PHUC_VI)),
        GIUONG("giuong", listOf(Star.THIEN_Y, Star.DIEN_NIEN, Star.SINH_KHI, Star.PHUC_VI)),
        BAN_THO("bantho", listOf(Star.PHUC_VI, Star.SINH_KHI, Star.THIEN_Y, Star.DIEN_NIEN)),
        BEP("bep", listOf(Star.DIEN_NIEN, Star.THIEN_Y, Star.SINH_KHI, Star.PHUC_VI)),
        BAN_LAM_VIEC("blv", listOf(Star.SINH_KHI, Star.THIEN_Y, Star.DIEN_NIEN, Star.PHUC_VI));

        companion object { fun of(code: String?): Room? = entries.firstOrNull { it.code == code } }
    }

    /** 4 sao chưa hợp, từ nhẹ đến nặng. */
    val BAD = listOf(Star.HOA_HAI, Star.LUC_SAT, Star.NGU_QUY, Star.TUYET_MENH)

    /** Mức chưa hợp: 0 = hướng tốt, 1 Họa Hại … 4 Tuyệt Mệnh. */
    fun severity(s: Star): Int = if (s.good) 0 else BAD.indexOf(s) + 1

    fun dirOf(cung: String, s: Star): Int = BatTrach.directionsOf(cung).first { it.second == s }.first

    /** 4 hướng tốt của [cung] theo thứ tự ưu tiên của [room]. */
    fun goodDirs(cung: String, room: Room): List<Pair<Int, Star>> = room.priority.map { dirOf(cung, it) to it }

    fun best(cung: String, room: Room): Pair<Int, Star> = goodDirs(cung, room).first()

    /** 4 hướng chưa hợp của [cung] (để đặt bếp "tọa hung", lưng ghế làm việc). */
    fun badDirs(cung: String): List<Int> = BAD.map { dirOf(cung, it) }

    /**
     * Hướng dung hòa: trong 4 hướng tốt của người chính [main] (theo ưu tiên của [room]), chọn hướng mà những người còn lại
     * [others] gặp hướng chưa hợp nhẹ nhất; hòa thì theo thứ tự ưu tiên. Hai người khác nhóm luôn ra được Họa Hại của người kia.
     */
    fun dungHoa(main: String, others: List<String>, room: Room): Int {
        val cand = goodDirs(main, room).map { it.first }
        return cand.minWith(compareBy<Int>({ d -> others.maxOfOrNull { severity(BatTrach.star(it, d)) } ?: 0 }, { cand.indexOf(it) }))
    }

    /** Hướng tốt chung của mọi cung trong [cungs] (rỗng nếu có cả Đông và Tây tứ mệnh). */
    fun commonGood(cungs: List<String>): List<Int> =
        (0..7).filter { d -> cungs.all { BatTrach.star(it, d).good } }

    fun isDong(cung: String): Boolean = BatTrach.star(cung, 0).good // Đông tứ mệnh: Bắc là hướng tốt

    // ------------------------------------------------------------ kê theo tường thật (XH1)

    /**
     * Đồ kê sát / tựa vào tường phía [wall] (0–7, phía của căn phòng) thì hướng tính của việc đó quay về đâu:
     * - Giường: đầu giường tựa tường phía X → nằm xuống, đỉnh đầu chỉ về X.
     * - Bếp: bếp kê sát tường phía X → người nấu nhìn vào tường X, miệng bếp (sau lưng người nấu) quay về phía ngược lại.
     * - Bàn thờ: lưng bàn thờ tựa tường phía X → mặt bàn thờ nhìn ra phía ngược lại.
     * - Bàn làm việc: lưng ghế tựa tường phía X → mặt người ngồi nhìn về phía ngược lại.
     * - Nhà: cửa chính ở tường phía X → nhà hướng X.
     */
    fun dirFromWall(room: Room, wall: Int): Int = when (room) {
        Room.GIUONG, Room.NHA -> wall
        Room.BEP, Room.BAN_THO, Room.BAN_LAM_VIEC -> (wall + 4) % 8
    }

    /** Ngược của [dirFromWall]: muốn hướng [dir] thì kê / tựa vào tường phía nào. */
    fun wallFor(room: Room, dir: Int): Int = dirFromWall(room, dir) // phép lấy đối diện là tự nghịch đảo

    /**
     * Đo bằng la bàn tại chỗ: đầu máy chỉ về [heading] độ → hướng của việc (độ).
     * Bếp: đứng chỗ nấu, đầu máy chỉ vào bếp → miệng bếp ngược lại. Bàn thờ: đứng trước bàn thờ như khi khấn → mặt bàn thờ ngược lại.
     * Giường: đứng ở chân giường, đầu máy chỉ về đầu giường → đỉnh đầu. Bàn làm việc: ngồi vào bàn, đầu máy chỉ ra trước mặt.
     */
    fun dirFromHeading(room: Room, heading: Float): Float = when (room) {
        Room.BEP, Room.BAN_THO -> BatTrach.normalize(heading + 180f)
        else -> BatTrach.normalize(heading)
    }

    /** Hạng của hướng [dir] cho việc [room]: 0–3 theo thứ tự hướng tốt của việc đó, 4–7 hướng chưa hợp từ nhẹ (Họa Hại) đến nặng. */
    fun rank(cung: String, room: Room, dir: Int): Int {
        val s = BatTrach.star(cung, dir)
        return if (s.good) room.priority.indexOf(s) else 3 + severity(s)
    }

    data class WallOption(val wall: Int, val dir: Int, val star: Star)

    /**
     * 4 bức tường của một phòng: nhà vuông hướng chính (Bắc, Nam, Đông, Tây) hoặc nhà xéo góc (Đông Bắc, Đông Nam, Tây Nam, Tây Bắc).
     * Xếp từ tường nên chọn nhất; mỗi bộ 4 tường luôn có ít nhất một tường cho hướng tốt.
     */
    fun walls(cung: String, room: Room, diagonal: Boolean): List<WallOption> =
        (0..3).map { it * 2 + if (diagonal) 1 else 0 }
            .map { w -> dirFromWall(room, w).let { d -> WallOption(w, d, BatTrach.star(cung, d)) } }
            .sortedBy { rank(cung, room, it.dir) }

    /** Đồ đang quay về [current]: xoay trong 4 tường của chính phòng đó (các hướng cách nhau 90°) thì hướng nào tốt nhất cho việc này. */
    fun bestTurn(cung: String, room: Room, current: Int): Int =
        (0..3).map { (current + it * 2) % 8 }.minWith(compareBy({ rank(cung, room, it) }, { (it - current + 8) % 8 }))

    /**
     * Hướng tốt chung cho hai người cùng nhóm (giường đôi): trong các hướng tốt của cả hai, chọn hướng có tổng hạng
     * theo việc nhỏ nhất, hòa thì theo hạng của người chính [main]. Khác nhóm thì null (dùng [dungHoa]).
     */
    fun bestCommon(main: String, other: String, room: Room): Int? =
        commonGood(listOf(main, other)).minWithOrNull(compareBy({ rank(main, room, it) + rank(other, room, it) }, { rank(main, room, it) }))

    // ------------------------------------------------------------ sơ đồ 9 ô căn nhà (XH4)

    /**
     * Sơ đồ 9 ô của căn nhà, nhìn từ trên xuống, **cửa chính ở cạnh dưới** (như khi bước từ cửa vào nhà: trái là trái, phải là phải).
     * Ô đánh số theo hàng: 0 1 2 / 3 4 5 / 6 7 8; ô 4 là trung cung (giữa nhà, không có sao), hàng 6 7 8 là phía trước (có cửa chính).
     * [CELL_ANGLE]: góc của ô trên màn, tính theo bước 45° chiều kim đồng hồ từ cạnh trên (−1 = trung cung).
     */
    private val CELL_ANGLE = intArrayOf(7, 0, 1, 6, -1, 2, 5, 4, 3)
    const val CENTER = 4
    val FRONT = listOf(6, 7, 8)

    /**
     * Phương vị (0–7) của ô [cell] so với tâm nhà khi nhà hướng [houseDir] (hướng cửa chính, nhìn từ trong ra); null = trung cung.
     * Ô giữa cạnh dưới là chính hướng nhà, ô giữa cạnh trên là hướng tọa (đối diện). Bản đồ xoay giữ nguyên chiều: Bắc ở trên thì Đông bên phải.
     */
    fun cellDir(houseDir: Int, cell: Int): Int? {
        val a = CELL_ANGLE[cell]
        return if (a < 0) null else (a + houseDir + 4) % 8
    }

    /** Ngược của [cellDir]: phương vị [dir] nằm ở ô nào khi nhà hướng [houseDir]. */
    fun cellOf(houseDir: Int, dir: Int): Int = CELL_ANGLE.indexOf(((dir - houseDir + 4) % 8 + 8) % 8)

    /** Góc trên màn (độ, chiều kim đồng hồ từ cạnh trên) mà hướng Bắc chỉ tới khi nhà hướng [houseDir] và cửa ở cạnh dưới. */
    fun northAngle(houseDir: Int): Float = (((4 - houseDir) % 8 + 8) % 8) * 45f

    /**
     * Tường ngoài của ô [cell] khi nhà hướng [houseDir] (phía của tường, 0–7, theo trục nhà): hàng trên là tường sau,
     * hàng dưới là tường trước (mặt tiền), cột trái, cột phải là hai tường hông. Trung cung không có tường ngoài.
     */
    fun cellWalls(houseDir: Int, cell: Int): List<Int> = buildList {
        if (cell / 3 == 0) add((houseDir + 4) % 8)
        if (cell % 3 == 0) add((houseDir + 2) % 8)
        if (cell % 3 == 2) add((houseDir + 6) % 8)
        if (cell / 3 == 2) add(houseDir)
    }

    /** Trạch quái theo hướng tọa (phái Bát Trạch xét theo nhà, không theo tuổi): nhà hướng [houseDir] tọa phía đối diện, quẻ của phía đó. */
    fun trachQuai(houseDir: Int): String = BatTrach.TRIGRAMS[(houseDir + 4) % 8]

    // ------------------------------------------------------------ chỗ đặt bếp "tọa hung, hướng cát" (dùng chung Xem hướng, Chọn ngày)

    /** Luật đặt bếp của Bát Trạch, nói bằng lời thường (một câu, dùng chung mọi màn). */
    const val KITCHEN_RULE = "Theo Bát Trạch, bếp “tọa hung, hướng cát”: bếp nên đặt ở cung xấu để đè cái xấu, miệng bếp quay về hướng tốt."

    /**
     * Mức của chỗ đặt bếp. [BEST]: cung xấu nặng (Tuyệt Mệnh, Ngũ Quỷ), đúng luật nhất. [OK]: cung xấu nhẹ (Lục Sát, Họa Hại), vẫn đúng luật.
     * [MOVE]: bếp nằm trên cung tốt, nhiều sách khuyên dời khi có dịp sửa. [CENTER]: giữa nhà, người xưa kiêng.
     */
    enum class KitchenSeat(val label: String, val keep: Boolean) {
        BEST("Hợp", true), OK("Dùng được", true), MOVE("Nên dời khi tiện", false), CENTER("Nên dời khi tiện", false),
    }

    /**
     * Kết luận chỗ đặt bếp: [seat] mức, [seatDir] / [seatStar] phía của bếp và sao của phía đó với chủ nhà (null = giữa nhà),
     * [reason] vì sao (nói theo tuổi chủ nhà, đúng luật [KITCHEN_RULE]), [mouthDir] / [mouthStar] hướng miệng bếp tốt nhất
     * theo người nấu và [mouth] câu nói rõ "theo tuổi người nấu".
     */
    data class KitchenPlacement(
        val seat: KitchenSeat, val seatDir: Int?, val seatStar: Star?, val reason: String,
        val mouthDir: Int, val mouthStar: Star, val mouth: String,
    )

    /**
     * Kết luận chỗ đặt bếp theo Bát Trạch "tọa hung, hướng cát": **chỗ đặt** xét theo tuổi chủ nhà (bếp nên nằm ở cung xấu của chủ nhà
     * để lửa bếp đè cái xấu, Tuyệt Mệnh, Ngũ Quỷ trước), **miệng bếp** xét theo tuổi người nấu (quay về hướng tốt). Lệ phổ biến, tùy nhà.
     *
     * [ownerCung] / [ownerTitle]: cung phi và tên hiện của chủ nhà ("Tuổi Canh Ngọ", "Bạn", "Thu Hà").
     * [seatDir]: phía của bếp so với tâm nhà (0–7), null = giữa nhà; từ sơ đồ 9 ô thì lấy [cellDir] (hướng nhà, ô bếp).
     * [cookCung] / [cookTitle]: người nấu chính; mặc định là chủ nhà.
     */
    fun kitchenPlacementVerdict(
        ownerCung: String, ownerTitle: String, seatDir: Int?,
        cookCung: String = ownerCung, cookTitle: String = ownerTitle,
    ): KitchenPlacement {
        val owner = "tuổi chủ nhà (${midName(ownerTitle)})"
        val (md, ms) = best(cookCung, Room.BEP)
        val sameCook = cookCung == ownerCung && cookTitle == ownerTitle
        val mouth = "Miệng bếp xét theo tuổi người nấu (${midName(cookTitle)}): quay về ${BatTrach.DIRECTIONS[md]} (${ms.label}) là tốt nhất." +
            if (sameCook) "" else " Chỗ đặt bếp xét theo $owner. Lệ phổ biến, tùy nhà."
        if (seatDir == null) return KitchenPlacement(
            KitchenSeat.CENTER, null, null,
            "Bếp ở giữa nhà: người xưa kiêng đặt lửa ở tâm nhà; giữa nhà cũng khó thoát khói, mùi. Bát Trạch không tô sao ô giữa, " +
                "nên khi có dịp sửa, nhiều nhà dời bếp về một cung xấu của $owner.",
            md, ms, mouth,
        )
        val s = BatTrach.star(ownerCung, seatDir)
        val at = "Bếp ở phía ${BatTrach.DIRECTIONS[seatDir]}, là cung ${s.label} theo $owner"
        val (seat, reason) = when (s) {
            Star.TUYET_MENH -> KitchenSeat.BEST to "$at, cung xấu nặng nhất. Đúng luật “tọa hung”: lửa bếp đè lên cái xấu nặng nhất, chỗ đặt bếp được ưu tiên nhất."
            Star.NGU_QUY -> KitchenSeat.BEST to "$at, cung xấu. Đúng luật “tọa hung”: người xưa cho là lửa bếp nén được chuyện hao tài."
            Star.LUC_SAT, Star.HOA_HAI -> KitchenSeat.OK to "$at, cung xấu nhẹ. Vẫn đúng luật “tọa hung” (bếp đè cái xấu), dùng được; cung Tuyệt Mệnh, Ngũ Quỷ còn hợp hơn."
            else -> KitchenSeat.MOVE to "$at. ${s.label} là cung tốt (${s.meaning}), mà bếp nên đặt ở cung xấu để đè cái xấu, miệng bếp quay về hướng tốt (“tọa hung, hướng cát”); " +
                "bếp nằm trên cung tốt thì nhiều sách cho là lửa bếp làm hao phần tốt ấy, nên khuyên dời khi có dịp sửa bếp."
        }
        return KitchenPlacement(seat, seatDir, s, reason, md, ms, mouth)
    }

    // ------------------------------------------------------------ năm phong thủy (đổi ở Lập Xuân, không phải Tết)

    /** Tên vị trí trong nhà của 9 ô ([cellDir]); trái, phải tính khi bước từ cửa chính vào nhà. */
    val CELL_NAME = listOf(
        "góc trong cùng bên trái", "giữa phía trong cùng", "góc trong cùng bên phải",
        "giữa bên trái", "giữa nhà", "giữa bên phải",
        "góc trước bên trái", "giữa phía trước", "góc trước bên phải",
    )

    /** Ngày (số Julian) bắt đầu tiết Lập Xuân của năm dương [solarYear] (khoảng 3 đến 5/2), giờ Việt Nam. */
    fun lapXuanJd(solarYear: Int): Int {
        val start = LunarCalendar.jdFromDate(28, 1, solarYear)
        return (start..start + 14).firstOrNull { jd -> SolarTerms.termAt(SolarTerms.startOfDayEpoch(jd + 1) - 1) == SolarTerm.LAP_XUAN }
            ?: LunarCalendar.jdFromDate(4, 2, solarYear)
    }

    /** Năm phong thủy của ngày [jd]: năm can chi tính từ Lập Xuân (4/2/2027 sang năm Đinh Mùi), không phải từ Tết. */
    fun fengShuiYear(jd: Int): Int {
        val y = LunarCalendar.jdToDate(jd).year
        return if (jd >= lapXuanJd(y)) y else y - 1
    }

    fun dmy(jd: Int): String = LunarCalendar.jdToDate(jd).let { "${it.day}/${it.month}/${it.year}" }

    /**
     * Phía kỵ sửa lớn của năm phong thủy [year]: Thái Tuế, Tuế Phá, Tam Sát, Ngũ Hoàng, Nhị Hắc ([names]: phía → tên sát).
     * Có hiệu lực từ Lập Xuân [fromJd] đến hết [untilJd] (ngày trước Lập Xuân năm sau).
     */
    data class YearBan(val year: Int, val label: String, val names: Map<Int, List<String>>, val fromJd: Int, val untilJd: Int) {
        val dirs: Set<Int> get() = names.keys
        fun namesAt(dir: Int): String = names[dir].orEmpty().joinToString(", ")
    }

    fun yearBan(year: Int): YearBan {
        val cc = CanChiCalculator.year(year)
        val (tue, pha) = YearlyTuVi.thaiTueDirections(cc)
        val all = listOf(
            tue to "Thái Tuế", pha to "Tuế Phá", YearlyTuVi.tamSat(cc) to "Tam Sát",
            PhiTinhNam.palaceOf(5, year) to "Ngũ Hoàng", PhiTinhNam.palaceOf(2, year) to "Nhị Hắc",
        )
        val names = all.mapNotNull { (d, n) -> BatTrach.directionOfName(d)?.let { it to n } }.groupBy({ it.first }, { it.second })
        return YearBan(year, "${cc.label} $year", names, lapXuanJd(year), lapXuanJd(year + 1) - 1)
    }

    /** Các năm phong thủy cần nói khi tính chuyện sửa từ ngày [todayJd]: năm đang tính, thêm năm sau nếu còn dưới 100 ngày đến Lập Xuân. */
    fun adviceYears(todayJd: Int): List<Int> {
        val y = fengShuiYear(todayJd)
        return if (lapXuanJd(y + 1) - todayJd <= 100) listOf(y, y + 1) else listOf(y)
    }

    /** Tên hiện đặt giữa câu, trong ngoặc: bỏ chữ "Tuổi " đầu, danh xưng "Bạn" viết thường ("chủ nhà (bạn)"). */
    internal fun midName(title: String): String = if (title == "Bạn") "bạn" else title.removePrefix("Tuổi ")

    // ------------------------------------------------------------ một nguồn lời bếp (XH-c)

    /** Một người trong lời bếp: [cung] cung phi, [title] tên hiện ("Tuổi Canh Ngọ", "Bạn", "Thu Hà"). */
    data class Who(val cung: String, val title: String) {
        /** "tuổi Canh Ngọ", "tuổi bạn", "tuổi Thu Hà". */
        val tuoi: String get() = when { title.startsWith("Tuổi ") -> title.replaceFirstChar { it.lowercase() }; title == "Bạn" -> "tuổi bạn"; else -> "tuổi $title" }
        /** Trong ngoặc sau chữ "tuổi": "tuổi chủ nhà (Canh Ngọ)", không lặp "(Tuổi Canh Ngọ)"; giữa câu "Bạn" viết thường. */
        val bare: String get() = midName(title)
        /** Trong ngoặc sau vai: "người nấu (tuổi Nhâm Thân)", "chủ nhà (bạn)", "chủ nhà (Thu Hà)". */
        val named: String get() = if (title.startsWith("Tuổi ")) "tuổi $bare" else bare
        val group: String get() = if (isDong(cung)) "Đông tứ mệnh" else "Tây tứ mệnh"
    }

    /** Một bức tường để kê bếp: kê sát tường phía [wall] thì miệng bếp quay về [mouth]; sao với người nấu và với chủ nhà. */
    data class KitchenWall(val wall: Int, val mouth: Int, val cookStar: Star, val ownerStar: Star)

    /**
     * Ô dời bếp tới: [cell] ô trên sơ đồ, [dir] phía, [star] sao với chủ nhà; [wall] tường hoặc vách kê bếp trong ô mới ([outerWall]: là tường ngoài);
     * [nearDoor]: sát cửa chính; [bans]: các năm phong thủy đang tính mà phía này trùng phía kỵ. [place]: "góc trước bên trái (ô Tây Nam, Tuyệt Mệnh)";
     * [lines]: kê tường nào trong ô mới, lưu ý cửa chính, lưu ý năm (cả đoạn, Chọn ngày đọc).
     * XH-d, cùng nội dung tách thành dòng có nhãn cho sơ đồ: [put] "Kê", [dont] "Đừng kê", [due] "Hạn", [why] "Vì sao" (thu gọn);
     * [easy]: kê thẳng tường ngoài, xa cửa chính (dễ làm nhất, xếp trước).
     */
    data class KitchenMove(
        val cell: Int, val dir: Int, val star: Star, val wall: Int, val outerWall: Boolean,
        val nearDoor: Boolean, val bans: List<YearBan>, val place: String, val lines: List<String>,
        val put: String = "", val dont: String? = null, val due: String? = null, val why: List<String> = emptyList(),
    ) {
        val easy: Boolean get() = outerWall && !nearDoor
    }

    /**
     * Trọn khuyến nghị bếp, mọi màn đọc chung (tab Bếp, sơ đồ 9 ô, Chọn ngày sửa bếp, thẻ ngày):
     * [pick] tường nên kê và hướng miệng bếp (chỉ trong các tường có thật: nhà hướng chính thì tường chạy theo Bắc, Nam, Đông, Tây;
     * nhà xéo góc thì theo Đông Bắc, Đông Nam, Tây Nam, Tây Bắc; chưa biết hướng nhà thì cả 8 phía), [walls] 4 tường xếp từ nên chọn,
     * [cookBest] hướng tốt nhất riêng của người nấu, [compromise] người nấu và chủ nhà khác nhóm (hướng dung hòa).
     * Khi biết ô bếp trên sơ đồ: [seat] chỗ đặt theo tuổi chủ nhà, [cellLines] kê tường nào trong ô đó, [move] / [alt] ô nên dời tới.
     */
    data class KitchenAdvice(
        val houseDir: Int?, val diagonal: Boolean?, val owner: Who, val cook: Who, val sameCook: Boolean, val compromise: Boolean,
        val cookBest: Int, val pick: KitchenWall, val walls: List<KitchenWall>,
        /** "Kê bếp sát tường phía Đông, miệng bếp quay về Tây". */
        val headline: String,
        /** Câu nên chọn, kèm sao theo người nấu và theo chủ nhà. */
        val pickLine: String,
        /** Vì sao không lấy hướng tốt nhất riêng của người nấu (dung hòa, tường thật); null nếu trùng. */
        val whyLine: String?,
        /** Người nấu khác chủ nhà: theo tuổi ai (lệ phổ biến, tùy nhà). */
        val whoLine: String?,
        val measured: Int?, val measuredLine: String?,
        val cell: Int?, val seat: KitchenPlacement?, val cellLines: List<String>,
        val move: KitchenMove?, val alt: KitchenMove?,
        /** Nên đặt bếp ở phía nào theo từng năm phong thủy đang tính (đổi năm ở Lập Xuân). */
        val yearLines: List<String>,
    ) {
        /** Ngày [jd] (dương, số Julian) thuộc năm phong thủy mà ô dời tới trùng phía kỵ: câu đánh dấu "không dời bếp về ô X được"; không thì null. */
        fun dayNote(jd: Int): String? {
            val m = move ?: return null
            val ban = yearBan(fengShuiYear(jd))
            if (m.dir !in ban.dirs) return null
            val other = alt?.takeIf { it.dir !in ban.dirs }?.let { " Muốn dời thì về ô ${BatTrach.DIRECTIONS[it.dir]}." } ?: ""
            return "Từ Lập Xuân ${dmy(ban.fromJd)} (năm ${ban.label}), phía ${BatTrach.DIRECTIONS[m.dir]} trùng ${ban.namesAt(m.dir)}: " +
                "ngày này không dời bếp về ô ${BatTrach.DIRECTIONS[m.dir]} được; giữ bếp chỗ cũ, chỉ chỉnh miệng bếp thì vẫn làm được.$other"
        }
    }

    private fun mouthDirs(diagonal: Boolean?): List<Int> = when (diagonal) { null -> (0..7).toList(); true -> listOf(1, 3, 5, 7); false -> listOf(0, 2, 4, 6) }

    /**
     * Các tường kê bếp xếp từ nên chọn: hướng tốt với người nấu trước; người nấu khác chủ nhà thì trong các hướng tốt của người nấu,
     * hướng nhẹ nhất với chủ nhà lên trước (dung hòa); rồi theo thứ tự hướng bếp của người nấu. [diagonal] null = chưa biết tường (8 phía).
     */
    fun kitchenWalls(owner: Who, cook: Who, diagonal: Boolean?): List<KitchenWall> {
        val same = owner == cook
        return mouthDirs(diagonal).sortedWith(
            compareBy<Int>({ severity(BatTrach.star(cook.cung, it)) }, { if (same) 0 else severity(BatTrach.star(owner.cung, it)) }, { rank(cook.cung, Room.BEP, it) }),
        ).map { d -> KitchenWall(wallFor(Room.BEP, d), d, BatTrach.star(cook.cung, d), BatTrach.star(owner.cung, d)) }
    }

    /**
     * Trọn khuyến nghị bếp. [owner] chủ nhà (chỗ đặt bếp), [cook] người nấu chính (miệng bếp); [houseDir] hướng nhà (null = chưa biết);
     * [cell] ô bếp trên sơ đồ 9 ô; [door] ô có cửa chính; [avoid] ô không dời bếp tới (bàn thờ); [back] ô đẩy xuống cuối (phòng ngủ);
     * [measured] hướng miệng bếp đã đo tại chỗ; [years] các năm phong thủy đang tính, năm đầu là năm hiện tại ([adviceYears]).
     */
    fun kitchenAdvice(
        owner: Who, cook: Who = owner, houseDir: Int? = null, cell: Int? = null,
        door: Set<Int> = setOf(7), avoid: Set<Int> = emptySet(), back: Set<Int> = emptySet(),
        measured: Int? = null, years: List<Int> = emptyList(),
    ): KitchenAdvice {
        val D = BatTrach.DIRECTIONS
        val same = owner == cook
        val compromise = !same && isDong(cook.cung) != isDong(owner.cung)
        val diagonal = houseDir?.let { it % 2 == 1 } ?: measured?.let { it % 2 == 1 }
        val walls = kitchenWalls(owner, cook, diagonal)
        val pick = walls.first()
        val cookBest = best(cook.cung, Room.BEP).first
        val cookWho = if (same) cook.tuoi else "người nấu (${cook.named})"
        val ownerWho = "chủ nhà (${owner.named})"
        fun ownerNote(s: Star) = when { s.good -> ", cũng hợp"; s == Star.HOA_HAI -> ", nhẹ nhất trong 4 hướng chưa hợp"; else -> ", chưa hợp" }
        fun stars(w: KitchenWall): String = if (same) "${w.cookStar.label}, ${if (w.cookStar.good) "hợp" else "chưa hợp"} ${cook.tuoi}"
        else "người nấu: ${w.cookStar.label}; chủ nhà: ${w.ownerStar.label}${ownerNote(w.ownerStar)}"
        // XH-d: trong các câu kê theo ô (lặp lại nhiều lần trên một thẻ) chỉ nêu tên sao; "nhẹ nhất trong 4 hướng chưa hợp" nói một lần ở "Vì sao".
        fun starsShort(w: KitchenWall): String = if (same) "${w.cookStar.label}, ${if (w.cookStar.good) "hợp" else "chưa hợp"} ${cook.tuoi}"
        else "người nấu: ${w.cookStar.label}; chủ nhà: ${w.ownerStar.label}"
        val headline = "Kê bếp sát tường phía ${D[pick.wall]}, miệng bếp quay về ${D[pick.mouth]}"
        val pickLine = if (same) "$headline (${pick.cookStar.label}), hợp ${cook.tuoi}."
        else "$headline. Với $cookWho là ${pick.cookStar.label}, hợp; với $ownerWho là ${pick.ownerStar.label}${ownerNote(pick.ownerStar)}."
        val axis = if (diagonal == true) "Đông Bắc, Đông Nam, Tây Nam, Tây Bắc" else "Bắc, Nam, Đông, Tây"
        val bestS = BatTrach.star(cook.cung, cookBest)
        val whyLine = when {
            pick.mouth == cookBest && compromise ->
                "Người nấu thuộc ${cook.group}, chủ nhà thuộc ${owner.group} nên không có hướng bếp tốt cho cả hai. ${D[cookBest]} tốt nhất cho người nấu, " +
                    "với chủ nhà là ${pick.ownerStar.label}${ownerNote(pick.ownerStar)}, nên cũng là hướng dung hòa."
            pick.mouth == cookBest -> null
            cookBest in mouthDirs(diagonal) ->
                "Riêng người nấu thì ${D[cookBest]} (${bestS.label}) tốt nhất, nhưng với chủ nhà là ${BatTrach.star(owner.cung, cookBest).label}. " +
                    "Người nấu thuộc ${cook.group}, chủ nhà thuộc ${owner.group} nên không có hướng bếp tốt cho cả hai; ${D[pick.mouth]} là hướng dung hòa, nhẹ nhất cho chủ nhà."
            else -> "Riêng ${if (same) cook.tuoi else "người nấu"} thì ${D[cookBest]} (${bestS.label}) tốt nhất, nhưng " +
                (if (houseDir != null) "nhà hướng ${D[houseDir]} có tường chạy theo $axis" else "bếp đã đo kê theo tường chạy hướng $axis") +
                ", không kê bếp quay về ${D[cookBest]} được. Trong các tường có thật, tường phía ${D[pick.wall]} là ${if (compromise) "lựa chọn dung hòa tốt nhất" else "tốt nhất"}."
        }
        val whoLine = if (same) null else "Lệ phổ biến: miệng bếp theo tuổi người nấu (${cook.bare}), chỗ đặt bếp trong nhà theo tuổi chủ nhà (${owner.bare}). Có nhà xem cả hai theo chủ nhà, tùy nhà."
        val measuredLine = measured?.let { m ->
            val s = BatTrach.star(cook.cung, m)
            val os = BatTrach.star(owner.cung, m)
            when {
                s.good && m == pick.mouth -> "Miệng bếp đã đo quay ${D[m]} (${s.label}), hợp $cookWho, đúng hướng nên chọn. Đặt lại thì giữ hướng này."
                s.good && !same && severity(os) > severity(pick.ownerStar) ->
                    "Miệng bếp đã đo quay ${D[m]} (${s.label}), hợp người nấu nhưng với chủ nhà là ${os.label}. Giữ được; muốn đỡ cho chủ nhà thì ${headline.replaceFirstChar { it.lowercase() }}."
                s.good -> "Miệng bếp đã đo quay ${D[m]} (${s.label}), hợp $cookWho. Đặt lại thì giữ hướng này."
                else -> "Miệng bếp đã đo quay ${D[m]} (${s.label}), chưa hợp $cookWho. Nhân dịp sửa bếp, ${headline.replaceFirstChar { it.lowercase() }} (${stars(pick)})."
            }
        }
        val bans = years.map { yearBan(it) }
        val seatOrder = badDirs(owner.cung).reversed()
        val yearLines = bans.mapIndexed { i, b ->
            val ok = seatOrder.filter { it !in b.dirs }
            val head = when {
                bans.size == 1 -> "Nếu sửa bếp trong năm ${b.label} (đến trước Lập Xuân ${dmy(b.untilJd + 1)})"
                i == 0 -> "Nếu sửa bếp từ nay đến trước Lập Xuân ${dmy(b.untilJd + 1)} (năm ${b.label})"
                else -> "Nếu sửa bếp từ Lập Xuân ${dmy(b.fromJd)} (năm ${b.label})"
            }
            if (ok.isEmpty()) "$head: các phía trên đều trùng phía kỵ của năm, nên giữ chỗ cũ, chỉ chỉnh miệng bếp."
            else "$head: nên đặt ở phía ${ok.joinToString(", ") { D[it] }}."
        }
        if (houseDir == null || cell == null) return KitchenAdvice(
            houseDir, diagonal, owner, cook, same, compromise, cookBest, pick, walls, headline, pickLine, whyLine, whoLine,
            measured, measuredLine, null, null, emptyList(), null, null, yearLines,
        )

        // ---- biết ô bếp trên sơ đồ
        val h = houseDir
        fun dirOf(c: Int) = cellDir(h, c)!!
        fun place(c: Int) = "${CELL_NAME[c]} (ô ${D[dirOf(c)]}, ${BatTrach.star(owner.cung, dirOf(c)).label})"
        fun wallVerdict(w: KitchenWall): String = when {
            !w.cookStar.good -> "${w.cookStar.label}${if (same) "" else " với người nấu"}, không nên"
            same || severity(w.ownerStar) <= severity(pick.ownerStar) -> "${w.cookStar.label}, cũng hợp nếu tiện hơn"
            else -> "${w.cookStar.label} với người nấu nhưng ${w.ownerStar.label} với chủ nhà, nặng hơn"
        }
        fun inCell(c: Int, moved: Boolean = false): List<String> {
            val outer = cellWalls(h, c)
            val out = mutableListOf<String>()
            val how = if (pick.wall in outer) "kê bếp sát tường ngoài phía ${D[pick.wall]}"
            else "kê bếp sát vách phía ${D[pick.wall]} (vách trong hoặc vách ngăn, xây thêm cũng được)"
            out += (if (c == CENTER) "Ô giữa không có tường ngoài: " else if (moved) "Trong ô mới, " else "Trong ô này, ") + "$how để miệng bếp quay về ${D[pick.mouth]} (${starsShort(pick)})."
            outer.filter { it != pick.wall }.map { w -> walls.first { it.wall == w } }.forEach { w ->
                out += "Kê vào tường ngoài phía ${D[w.wall]} thì miệng bếp quay về ${D[w.mouth]}: ${wallVerdict(w)}."
            }
            return out
        }
        fun nearDoor(c: Int) = c in door || door.any { d -> (c / 3 == d / 3 && kotlin.math.abs(c % 3 - d % 3) == 1) || c == d - 3 }
        val doorLine = "Ô này sát cửa chính: kê bếp sao cho đứng ở cửa không nhìn thẳng thấy bếp, miệng bếp không quay thẳng ra cửa " +
            "(người xưa kiêng “khai môn kiến táo”); có vách, tủ hoặc rèm ngăn càng tốt."
        fun banLine(c: Int, bs: List<YearBan>): String? {
            if (bs.isEmpty()) return null
            val dn = D[dirOf(c)]
            val cur = bans.first()
            return when {
                bs.size >= 2 -> "Phía $dn trùng phía kỵ cả năm ${bs[0].label} (${bs[0].namesAt(dirOf(c))}) và năm ${bs[1].label} (${bs[1].namesAt(dirOf(c))}): " +
                    "muốn dời bếp về đây thì đợi qua Lập Xuân ${dmy(bs.last().untilJd + 1)}."
                bs[0].year == cur.year -> "Phía $dn trùng phía kỵ năm ${cur.label} (${cur.namesAt(dirOf(c))}): muốn dời bếp về đây thì đợi qua Lập Xuân ${dmy(cur.untilJd + 1)}."
                else -> "Phía $dn trùng phía kỵ năm ${bs[0].label} (${bs[0].namesAt(dirOf(c))}): dời bếp về đây thì làm xong trước Lập Xuân ${dmy(bs[0].fromJd)}; " +
                    "từ ngày đó đến trước Lập Xuân ${dmy(bs[0].untilJd + 1)} không dời bếp về ô này."
            }
        }
        fun bansOf(c: Int) = bans.filter { dirOf(c) in it.dirs }
        // 0 = sửa được cả các năm đang tính, 1 = chỉ vướng năm sau (làm trước Lập Xuân được), 2 = vướng năm hiện tại.
        fun tier(c: Int) = bansOf(c).let { b -> when { b.isEmpty() -> 0; b.any { it.year == bans.first().year } -> 2; else -> 1 } }
        /** XH-d: hạn làm của ô [c] theo phía kỵ các năm đang tính, một dòng ngắn; null nếu không xét năm. */
        fun dueLine(c: Int, bs: List<YearBan>): String? {
            if (bans.isEmpty()) return null
            val cur = bans.first()
            return when {
                bs.isEmpty() -> "Không vướng phía kỵ năm ${bans.joinToString(" và ") { it.label }}; chọn ngày lành là làm được."
                bs.size >= 2 -> "Đợi qua Lập Xuân ${dmy(bs.last().untilJd + 1)} (phía này kỵ cả năm ${bs[0].label} và ${bs[1].label})."
                bs[0].year == cur.year -> "Đợi qua Lập Xuân ${dmy(cur.untilJd + 1)} (phía này kỵ năm ${cur.label})."
                else -> "Làm xong trước Lập Xuân ${dmy(bs[0].fromJd)}; từ đó đến trước Lập Xuân ${dmy(bs[0].untilJd + 1)} không dời bếp về ô này."
            }
        }
        fun move(c: Int, withMouth: Boolean): KitchenMove {
            val bs = bansOf(c)
            val outerWalls = cellWalls(h, c)
            val outer = pick.wall in outerWalls
            val near = nearDoor(c)
            val lines = inCell(c, moved = true) + listOfNotNull(doorLine.takeIf { near }, banLine(c, bs))
            val others = outerWalls.filter { it != pick.wall }.map { w -> walls.first { it.wall == w } }
            val okWalls = others.filter { it.cookStar.good && (same || severity(it.ownerStar) <= severity(pick.ownerStar)) }
            val badWalls = others - okWalls.toSet()
            val put = "sát ${if (outer) "tường ngoài" else "vách"} phía ${D[pick.wall]}, miệng bếp quay về ${D[pick.mouth]}." +
                (if (outer) "" else " Dùng vách trong hoặc xây thêm vách đều được.") +
                okWalls.joinToString("") { " Tường ngoài phía ${D[it.wall]} cũng được (miệng bếp về ${D[it.mouth]})." } +
                (if (near) " Đứng ở cửa không nhìn thẳng thấy bếp; có vách, tủ hoặc rèm ngăn." else "")
            val dont = badWalls.takeIf { it.isNotEmpty() }?.joinToString(", ") { "tường ${D[it.wall]}" }
            val s = BatTrach.star(owner.cung, dirOf(c))
            val why = buildList {
                add("Ô ${D[dirOf(c)]} là ${s.label} theo ${if (same) owner.tuoi else "tuổi chủ nhà"}${if (s == Star.TUYET_MENH) ", cung xấu nặng nhất" else ""}: bếp đặt ở cung xấu để đè cái xấu (“tọa hung”).")
                if (withMouth) add(
                    if (same) "Miệng bếp về ${D[pick.mouth]}: ${pick.cookStar.label}, hợp ${cook.tuoi}."
                    else "Miệng bếp về ${D[pick.mouth]}: với người nấu là ${pick.cookStar.label}, hợp; với chủ nhà là ${pick.ownerStar.label}${ownerNote(pick.ownerStar)}.",
                )
                when {
                    outer && !near -> add("Kê thẳng vào tường ngoài, xa cửa chính: không phải xây vách, dễ làm nhất.")
                    !outer -> add("Tường ngoài của ô này không cho miệng bếp quay về ${D[pick.mouth]}, nên phải kê vào vách trong hoặc xây vách.")
                }
                badWalls.forEach { w -> add("Tường ${D[w.wall]}: miệng bếp quay về ${D[w.mouth]}, ${wallVerdict(w)}.") }
                if (near) add("Ô sát cửa chính: người xưa kiêng “khai môn kiến táo”, đứng ở cửa nhìn thẳng thấy bếp.")
                bs.forEach { b -> add("Phía ${D[dirOf(c)]} trùng ${b.namesAt(dirOf(c))} năm ${b.label}.") }
            }
            return KitchenMove(c, dirOf(c), s, pick.wall, outer, near, bs, place(c), lines, put, dont, dueLine(c, bs), why)
        }
        // XH-d: trong cùng mức chỗ đặt (Tuyệt Mệnh, Ngũ Quỷ trước Lục Sát, Họa Hại), ô kê thẳng được tường ngoài và xa cửa chính lên trước:
        // ô sát cửa phải xây vách và ngăn tầm nhìn từ cửa, thầy ngoài đời với nhà ống thường chọn góc sau trước.
        fun seatClass(c: Int) = if (severity(BatTrach.star(owner.cung, dirOf(c))) >= 3) 0 else 1
        fun ease(c: Int) = (if (pick.wall in cellWalls(h, c)) 0 else 1) + (if (nearDoor(c)) 1 else 0)
        val d = cellDir(h, cell)
        val seat = kitchenPlacementVerdict(owner.cung, owner.title, d, cook.cung, cook.title)
        val cellLines = inCell(cell) + listOfNotNull(doorLine.takeIf { nearDoor(cell) && cell != CENTER })
        var mv: KitchenMove? = null
        var alt: KitchenMove? = null
        if (!seat.seat.keep) {
            val cand = (0..8).filter { c -> c != CENTER && c != cell && c !in door && c !in avoid && !BatTrach.star(owner.cung, dirOf(c)).good }
            val order = compareBy<Int>({ if (it in back) 1 else 0 }, { tier(it) }, { seatClass(it) }, { ease(it) }, { -severity(BatTrach.star(owner.cung, dirOf(it))) })
            val main = cand.sortedWith(order).firstOrNull()
            if (main != null) {
                mv = move(main, withMouth = true)
                // Phương án hai khi ô đầu có chỗ vướng, hoặc ô đầu được chọn vì dễ làm mà còn ô xấu nặng hơn (đúng luật "tọa hung" hơn).
                val heavier = cand.any { it != main && tier(it) < 2 && severity(BatTrach.star(owner.cung, dirOf(it))) > severity(mv.star) }
                if (mv.nearDoor || !mv.outerWall || mv.bans.isNotEmpty() || main / 3 == 2 || heavier) {
                    alt = cand.filter { it != main && tier(it) < 2 }.sortedWith(order).firstOrNull()?.let { move(it, withMouth = false) }
                }
            }
        }
        return KitchenAdvice(
            houseDir, diagonal, owner, cook, same, compromise, cookBest, pick, walls, headline, pickLine, whyLine, whoLine,
            measured, measuredLine, cell, seat, cellLines, mv, alt, yearLines,
        )
    }

    /** Câu phương án hai của [alt] (ô góc sau, xa cửa chính…), dùng chung sơ đồ và Chọn ngày. */
    fun altLine(alt: KitchenMove): String {
        val why = buildList {
            if (alt.star == Star.TUYET_MENH) add("cung xấu nặng nhất")
            if (alt.cell / 3 == 0) add("góc phía sau, xa cửa chính, hợp nhà ống")
            if (alt.bans.isEmpty()) add("không vướng phía kỵ của năm")
        }
        return "Phương án khác: ${alt.place}, cũng đúng luật “tọa hung”" + (if (why.isEmpty()) "" else ", ${why.joinToString(", ")}") + ". " + alt.lines.joinToString(" ")
    }
}
