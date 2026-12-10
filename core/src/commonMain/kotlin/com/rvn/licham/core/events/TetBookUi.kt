package com.rvn.licham.core.events

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.DayType
import com.rvn.licham.core.day.XuatHanhDirections
import com.rvn.licham.core.home.LeDay
import com.rvn.licham.core.home.WEEKDAY_NAMES
import com.rvn.licham.core.home.chiHourRange
import com.rvn.licham.core.home.lunarMonthName
import com.rvn.licham.core.home.weekdayIndex
import com.rvn.licham.core.pick.Person
import com.rvn.licham.core.pick.PickDay
import com.rvn.licham.core.pick.Picks
import com.rvn.licham.core.pick.clockHours
import com.rvn.licham.core.pick.verdictOf
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.TuoiHop
import com.rvn.licham.core.score.TuoiUi

/**
 * Sổ Tết cho iOS: chép từ Android (ui/tet TetBook, TetShare; ui/pick TetTravel) để hai bên cùng việc, cùng ngày, cùng lời nhắc.
 * TetBookUiParityTest (androidApp) so với bản Android. Lời nhắc giao thừa ở đây là bản ở Việt Nam (21 giờ đêm cuối năm).
 */
object TetBookUi {
    /** Ba chặng: Đón Tết, Ăn Tết, Vào năm. */
    data class Stage(val code: Int, val label: String, val ordinalName: String, val verse: String)

    val STAGES = listOf(
        Stage(0, "Đón Tết", "Chặng một", "Thịt mỡ, dưa hành, câu đối đỏ\nCây nêu, tràng pháo, bánh chưng xanh"),
        Stage(1, "Ăn Tết", "Chặng hai", "Mùng một Tết cha, mùng hai Tết mẹ,\nmùng ba Tết thầy"),
        Stage(2, "Vào năm", "Chặng ba", "Lễ Phật quanh năm\nkhông bằng rằm tháng Giêng"),
    )

    /** Lối mở từ một việc: [kind] 0 bài khấn (id), 1 Xem ngày (mã việc), 2 trang công cụ (mã trang). */
    data class Link(val kind: Int, val label: String, val code: String)

    data class Task(
        val id: String, val stage: Int, val title: String, val from: Int, val to: Int, val whenText: String, val hint: String,
        val links: List<Link> = emptyList(), val forSome: String? = null, val day: Int = from,
    )

    const val VK_TAO = "67ee13c5878d0e333dbf8960"
    const val VK_MO = "67ee61981b11fd150b833406"
    const val VK_TAT_NIEN = "698c472b9975163d4307ca9f"
    const val VK_GT_NGOAI = "67ee38a81b11fd150b832f5c"
    const val VK_GT_TRONG = "67ee36801b11fd150b832f30"
    const val VK_MUNG1 = "67ee3ca91b11fd150b832f98"
    const val VK_LE_TA = "67ee41801b11fd150b832ff3"
    const val VK_KHAI_TRUONG = "67ee537b1b11fd150b83326f"
    const val VK_GIAI_HAN = "67ee5e361b11fd150b83338c"
    const val VK_THAN_TAI = "67ecff66fa281828eb64da35"
    const val VK_LE_CHUA = "new_le_chua_dau_nam"
    const val VK_RAM_GIENG = "67ee43c51b11fd150b83302c"

    const val LEAD = "Việc Tết theo phong tục, từ giữa tháng Chạp đến Rằm tháng Giêng. Mỗi nơi, mỗi nhà một khác: việc nào nhà mình không làm thì để riêng ra. Chạm vào tờ lịch để đánh dấu việc đã làm."

    fun stripYear(today: Int): Int? {
        val l = LunarCalendar.jdToLunar(today)
        return when {
            l.month == 12 -> l.year + 1
            l.month == 1 && !l.isLeap && l.day <= 15 -> l.year
            else -> null
        }
    }

    fun upcomingYear(today: Int): Int {
        val l = LunarCalendar.jdToLunar(today)
        return if (l.month == 1 && !l.isLeap && l.day <= 15) l.year else l.year + 1
    }

    fun ongTao(year: Int): Int? {
        val tet = Picks.lunarNewYear(year) ?: return null
        return (1..40).map { tet - it }.firstOrNull { LunarCalendar.jdToLunar(it).let { l -> l.month == 12 && !l.isLeap && l.day == 23 } }
    }

    fun chapDay(year: Int, d: Int): Int? {
        val tet = Picks.lunarNewYear(year) ?: return null
        return (1..70).map { tet - it }.firstOrNull { LunarCalendar.jdToLunar(it).let { l -> l.month == 12 && !l.isLeap && l.day == d } }
    }

    private fun dm(jd: Int): String = LunarCalendar.jdToDate(jd).let { "${it.day}/${it.month}" }

    fun lunarName(jd: Int): String {
        val l = LunarCalendar.jdToLunar(jd)
        return when {
            l.month == 1 && l.day <= 7 -> "Mùng ${l.day} Tết"
            l.month == 1 && l.day == 15 -> "Rằm tháng Giêng"
            l.month == 1 && l.day <= 10 -> "Mùng ${l.day} tháng Giêng"
            l.month == 1 -> "${l.day} tháng Giêng"
            else -> "${l.day} tháng Chạp"
        }
    }

    fun rangeName(a: Int, b: Int): String {
        val la = LunarCalendar.jdToLunar(a); val lb = LunarCalendar.jdToLunar(b)
        return if (la.month == 12 && lb.month == 12) "${la.day} → ${lb.day} tháng Chạp" else "${lunarName(a)} → ${lunarName(b)}"
    }

    fun tasks(year: Int): List<Task> = rawTasks(year).sortedWith(compareBy({ it.stage }, { it.day }))

    private fun pr(label: String, id: String) = Link(0, label, id)
    private fun pk(label: String, code: String) = Link(1, label, code)
    private fun pg(label: String, code: String) = Link(2, label, code)

    private fun rawTasks(year: Int): List<Task> {
        val tet = Picks.lunarNewYear(year) ?: return emptyList()
        val tao = ongTao(year) ?: (tet - 7)
        val last = tet - 1
        val lastName = lunarName(last)
        val invite = chapDay(year, 15)?.takeIf { it < tao } ?: (tao - 8)
        val xt = TuoiUi.xongTime(year)
        return listOf(
            Task("tao", 0, "Cúng ông Công ông Táo", tao - 3, tao, "${lunarName(tao)} · ${dm(tao)}, nên xong trước 12 giờ trưa",
                "Tiễn Táo Quân về trời. Có thể cúng từ 20 tháng Chạp; thả cá chép ở ao hồ sạch.", listOf(pr("Bài khấn", VK_TAO)), day = tao),
            Task("taomo", 0, "Tảo mộ, mời ông bà về ăn Tết", tao + 1, last - 1, rangeName(tao + 1, last - 1),
                "Dọn cỏ, sửa sang mộ, thắp hương mời ông bà về ăn Tết cùng con cháu.", listOf(pr("Bài khấn ngoài mộ", VK_MO))),
            Task("baosai", 0, "Dọn nhà, bao sái bàn thờ", tao, last - 1, "Sau lễ ông Táo, trước tất niên",
                "Dọn dẹp nhà cửa, treo câu đối. Lau đồ thờ bằng nước thơm; rút tỉa chân hương, để lại số lẻ 3 hoặc 5 chân."),
            Task("banhchung", 0, "Gói bánh chưng, bánh tét", last - 3, last - 1, rangeName(last - 3, last - 1),
                "Miền Bắc gói bánh chưng vuông; miền Trung, miền Nam gói bánh tét dài. Cả nhà quây quần, thức canh nồi bánh những đêm cuối năm."),
            Task("mamqua", 0, "Bày mâm ngũ quả, cắm hoa", last - 1, last, "Một hai ngày trước giao thừa",
                "Ngoài Bắc hay có chuối, bưởi, phật thủ, quýt, hồng; trong Nam mãng cầu, dừa, đu đủ, xoài, sung, ý \"cầu vừa đủ xài\". Bắc chơi đào, quất; Trung, Nam chưng mai."),
            Task("xongdat", 0, "Chọn người xông đất", invite, tao, "${rangeName(invite, tao)}, mời sớm để người ta kịp sắp xếp",
                "Mời người hợp tuổi gia chủ đến nhà đầu tiên: ngay sau giao thừa (nhiều nhà không xét giờ), hoặc sáng mùng 1" +
                    (xt?.morning?.takeIf { it.isNotEmpty() }?.let { " vào giờ Hoàng đạo ${xt.morningText}." } ?: "."),
                listOf(pg("Tuổi xông đất", "xongdat"))),
            Task("tatnien", 0, "Cúng tất niên", last - 2, last, "$lastName · ${dm(last)}, thường vào buổi chiều",
                "Mâm cơm cuối năm dâng gia tiên, rước ông bà về ăn Tết; nhiều nhà làm sớm từ 27, 28.", listOf(pr("Bài khấn", VK_TAT_NIEN)), day = last),
            Task("giaothua", 0, "Cúng giao thừa", last, last, "Đêm $lastName, khoảng 23h đến 1h (giờ Tý)",
                "Cúng ngoài trời trước, trong nhà sau, tiễn năm cũ đón năm mới.", listOf(pr("Ngoài trời", VK_GT_NGOAI), pr("Trong nhà", VK_GT_TRONG))),
            Task("mung1", 1, "Cúng mùng 1, đón người xông đất", tet, tet, "Mùng 1 Tết · ${dm(tet)}",
                "Sáng mùng 1 dâng hương thần linh, gia tiên. Mấy ngày Tết kiêng quét nhà đổ rác, kiêng cãi cọ.", listOf(pr("Bài khấn", VK_MUNG1))),
            Task("xuathanh", 1, "Xuất hành đầu năm", tet, tet + 2, "Mùng 1 → mùng 3",
                "Ra khỏi nhà lần đầu trong năm vào giờ tốt, đi về hướng Hỷ Thần hoặc Tài Thần. ${TuoiUi.HY_TAI_NOTE}", listOf(pk("Giờ, hướng theo tuổi", "XUAT_HANH"))),
            Task("khaibut", 1, "Khai bút đầu xuân", tet, tet + 6, "Những ngày đầu năm, chọn giờ tốt",
                "Viết vài chữ đầu năm cầu học hành tấn tới; nhiều nơi có lệ xin chữ ông đồ.", forSome = "nhà có con đi học"),
            Task("chuctet", 1, "Chúc Tết ông bà, thầy cô", tet, tet + 2, "Mùng 1 → mùng 3",
                "Mùng 1 bên nội, mùng 2 bên ngoại, mùng 3 thăm thầy; mừng tuổi con trẻ."),
            Task("hoavang", 1, "Lễ tạ, hóa vàng", tet + 2, tet + 6, "Thường mùng 3, có nhà đến mùng 7",
                "Tạ ơn tổ tiên, tiễn ông bà sau mấy ngày Tết; hóa vàng mã đã cúng.", listOf(pr("Bài khấn", VK_LE_TA))),
            Task("mohang", 1, "Mở hàng đầu năm", tet + 3, tet + 9, "Từ mùng 4, chọn ngày giờ hợp tuổi",
                "Mở cửa hàng, khai trương lại sau Tết vào ngày giờ tốt.", listOf(pk("Xem ngày", "KHAI_TRUONG"), pr("Bài khấn", VK_KHAI_TRUONG)), forSome = "nhà buôn bán"),
            Task("cungsao", 2, "Cúng sao giải hạn", tet + 7, tet + 14, "Mùng 8 → Rằm tháng Giêng",
                "Xem sao chiếu mệnh năm nay của cả nhà; nhiều nhà cúng sao đầu năm tại nhà hoặc ở chùa.",
                listOf(pk("Sao của bạn", "CUNG_SAO_GIAI_HAN"), pr("Bài khấn", VK_GIAI_HAN))),
            Task("thantai", 2, "Cúng vía Thần Tài", tet + 9, tet + 9, "Mùng 10 tháng Giêng · ${dm(tet + 9)}",
                "Cầu một năm làm ăn thuận lợi.", listOf(pr("Bài khấn", VK_THAN_TAI)), forSome = "nhà buôn bán"),
            Task("lechua", 1, "Đi lễ chùa, xin quẻ đầu năm", tet, tet + 14, "Những ngày đầu năm, đến Rằm tháng Giêng",
                "Lễ Phật, cầu bình an cho cả nhà; ăn mặc kín đáo, không chen lấn. Xin một quẻ khai xuân để vui đầu năm.",
                listOf(pr("Bài khấn", VK_LE_CHUA), pg("Xin quẻ", "gieoque"))),
            Task("ramgieng", 2, "Cúng Rằm tháng Giêng", tet + 14, tet + 14, "Rằm tháng Giêng · ${dm(tet + 14)}",
                "Rằm đầu tiên của năm, cầu bình an cả năm.", listOf(pr("Bài khấn", VK_RAM_GIENG))),
        )
    }

    /** Khoảng ngày của một chặng: [first, last] (jd), rỗng nếu không tính được. */
    fun stageRange(year: Int, stage: Int): List<Int> {
        val tet = Picks.lunarNewYear(year) ?: return emptyList()
        return when (stage) {
            0 -> listOf(rawTasks(year).filter { it.stage == 0 }.minOf { it.from }, tet - 1)
            1 -> listOf(tet, tet + 6)
            else -> listOf(tet + 7, tet + 14)
        }
    }

    fun stageText(year: Int, stage: Int): String? {
        val r = stageRange(year, stage).takeIf { it.size == 2 } ?: return null
        val a = LunarCalendar.jdToLunar(r[0]); val b = LunarCalendar.jdToLunar(r[1])
        val lunar = when (stage) {
            0 -> "${a.day} – ${b.day} tháng Chạp"
            1 -> "Mùng 1 – mùng 7 Tết"
            else -> "Mùng 8 – Rằm tháng Giêng"
        }
        return "$lunar · ${dm(r[0])} – ${dm(r[1])}"
    }

    fun todayTask(tasks: List<Task>, today: Int, done: Set<String>, hidden: Set<String>): Task? =
        tasks.filter { it.id !in done && it.id !in hidden && today in it.from..it.to }.minByOrNull { it.to - it.from + (it.to - today) }

    fun nextTask(tasks: List<Task>, today: Int, done: Set<String>, hidden: Set<String>): Task? =
        tasks.filter { it.id !in done && it.id !in hidden && it.from > today }.minByOrNull { it.day }

    private fun countdownName(t: Task): String = when (t.id) {
        "xongdat" -> "lúc mời người xông đất"
        "tao" -> "lễ ông Công ông Táo"
        "taomo" -> "dịp tảo mộ cuối năm"
        "mung1" -> "mùng 1 Tết"
        "giaothua" -> "giao thừa"
        else -> t.title.replaceFirstChar { it.lowercase() }
    }

    fun countdown(t: Task, today: Int): String {
        val n = t.day - today
        return if (n == 1) "Mai là ${countdownName(t)}" else "Còn $n ngày đến ${countdownName(t)}"
    }

    /** Dòng việc trên bìa: việc lúc này, không có thì đếm ngược, hết mùa thì lời chúc. */
    fun coverLine(tasks: List<Task>, today: Int, done: Set<String>, hidden: Set<String>): String {
        val focus = todayTask(tasks, today, done, hidden)
        val next = nextTask(tasks, today, done, hidden)
        return when {
            focus != null -> (if (focus.from == focus.to) "Việc hôm nay: " else "Việc lúc này: ") + focus.title
            next != null -> countdown(next, today)
            else -> "Chúc nhà mình năm mới an khang"
        }
    }

    fun coverDay(year: Int): String? = Picks.lunarNewYear(year)?.let { jd ->
        val d = LunarCalendar.jdToDate(jd); "Mùng 1 Tết: ${WEEKDAY_NAMES[weekdayIndex(jd)]}, ${d.day}/${d.month}/${d.year}"
    }

    /** Tờ lịch nhỏ: ngày âm và chữ tháng ("Chạp", "Tết", "Giêng"). */
    fun tileDay(t: Task) = LunarCalendar.jdToLunar(t.day).day
    fun tileMonth(t: Task) = LunarCalendar.jdToLunar(t.day).let { l -> when { l.month == 12 -> "Chạp"; l.day <= 7 -> "Tết"; else -> "Giêng" } }

    fun xongPicks(year: Int, host: Int): List<TuoiHop.XongResult> =
        TuoiHop.xongCandidates(host, year).filter { it.grade.ordinal <= TuoiHop.XongGrade.HOP.ordinal && it.ageMu in 25..60 }.take(2)

    /** "Hợp tuổi gia chủ Kỷ Tỵ: Tân Dậu 1981, Canh Thân 1980"; null nếu không có. */
    fun xongPicksLine(year: Int, host: Int): String? =
        xongPicks(year, host).takeIf { it.isNotEmpty() }?.let { p -> "Hợp tuổi gia chủ ${CanChiCalculator.year(host).label}: " + p.joinToString(", ") { "${it.canChi.label} ${it.year}" } }

    fun hoangDaoDays(from: Int, to: Int): List<Int> = (from..to).filter { DayCalculator.of(it).dayType == DayType.HOANG_DAO }

    /** "Ngày Hoàng đạo: 25 tháng Chạp (2/2), …" cho việc tảo mộ; null nếu không có. */
    fun hoangDaoLine(t: Task): String? = hoangDaoDays(t.from, t.to).takeIf { it.isNotEmpty() }
        ?.let { g -> "Ngày Hoàng đạo: " + g.joinToString(", ") { lunarName(it) + " (" + dm(it) + ")" } }

    fun inviteText(year: Int): String {
        val cc = CanChiCalculator.year(year).label
        val tet = Picks.lunarNewYear(year)
        val xt = TuoiUi.xongTime(year)
        val day = tet?.let { jd -> LunarCalendar.jdToDate(jd).let { " (${WEEKDAY_NAMES[weekdayIndex(jd)]} ${it.day}/${it.month})" } }.orEmpty()
        val hours = xt?.morning?.takeIf { it.isNotEmpty() }?.let { " trong giờ ${xt.morningText}" }.orEmpty()
        return "Tết $cc sắp tới, nhà mình rất mong anh/chị đến xông đất đầu năm. " +
            "Anh/chị ghé nhà ngay sau giao thừa, hoặc sáng mùng 1 Tết$day$hours là đẹp. " +
            "Chúc anh/chị và gia đình năm mới an khang, vạn sự như ý!"
    }

    // ---------------------------------------------------------------- xuất hành mùng 1–3 (TetTravel Android)

    data class TetDay(val label: String, val day: PickDay, val hyThan: String, val taiThan: String, val avoidDir: String?, val bestHours: List<Chi>)

    fun tetDays(lunarYear: Int, persons: List<Person>, today: Int): List<TetDay> {
        val start = Picks.lunarNewYear(lunarYear) ?: return emptyList()
        val prof = Picks.profile(Purpose.XUAT_HANH).copy(window = listOf(Chi.TY, Chi.SUU, Chi.DAN, Chi.MAO, Chi.THIN, Chi.TI, Chi.NGO, Chi.MUI, Chi.THAN))
        return (0..2).map { k ->
            val info = DayCalculator.of(start + k)
            val d = Picks.day(info, Purpose.XUAT_HANH, prof, persons, start + k - today, null)
            TetDay(
                "Mùng ${k + 1} Tết", d, XuatHanhDirections.hyThan(info.canChiDay.can), XuatHanhDirections.taiThan(info.canChiDay.can).direction,
                XuatHanhDirections.hacThan(info.canChiDay), d.hours.filter { it in info.gioHoangDao },
            )
        }
    }

    // Android dùng first {} nên văng khi cả Hỷ Thần lẫn Tài Thần trùng hướng Hạc Thần; ở đây lùi về Hỷ Thần như màn Xông đất.
    private fun goodDir(t: TetDay) = listOf(t.hyThan, t.taiThan).firstOrNull { t.avoidDir == null || !XuatHanhDirections.sameDirection(it, t.avoidDir) } ?: t.hyThan

    // ---------------------------------------------------------------- lịch Tết gửi cả nhà (TetShare Android)

    data class ShareRow(val title: String, val date: String, val lines: List<String>)

    private fun weekdayDm(jd: Int) = LunarCalendar.jdToDate(jd).let { "${WEEKDAY_NAMES[weekdayIndex(jd)]} ${it.day}/${it.month}" }

    fun shareRows(year: Int, host: Int, today: Int): List<ShareRow> {
        val h = host.takeIf { it > 0 }
        val tet = Picks.lunarNewYear(year) ?: return emptyList()
        val tao = ongTao(year) ?: (tet - 7)
        val last = tet - 1
        val out = mutableListOf<ShareRow>()
        val taoHours = LeDay.goodHours(DayCalculator.of(tao), morningOnly = true, optional = false)
        out += ShareRow("Cúng ông Công ông Táo", "${lunarName(tao)} · ${weekdayDm(tao)}", listOfNotNull("Nên cúng xong trước 12 giờ trưa", taoHours))
        out += ShareRow("Tất niên, giao thừa", "${lunarName(last)} · ${weekdayDm(last)}", listOf("Chiều cúng tất niên", "Đêm cúng giao thừa, khoảng 23h đến 1h"))
        if (h != null) {
            val best = TuoiHop.xongCandidates(h, year).filter { it.grade == TuoiHop.XongGrade.RAT_HOP || it.grade == TuoiHop.XongGrade.HOP }.take(4)
            if (best.isNotEmpty()) out += ShareRow(
                "Tuổi xông đất", "Gia chủ ${CanChiCalculator.year(h).label} $h",
                listOfNotNull(
                    "Hợp: " + best.joinToString(", ") { "${it.canChi.label} ${it.year}" },
                    TuoiUi.xongTime(year)?.let { t -> "Đến ngay sau giao thừa" + (if (t.morning.isNotEmpty()) ", hoặc sáng mùng 1 giờ ${t.morningText}" else ", hoặc sáng mùng 1") },
                ),
            )
        }
        val days = tetDays(year, h?.let { listOf(Person("Gia chủ", it)) } ?: emptyList(), today)
        if (days.isNotEmpty()) out += ShareRow(
            "Xuất hành đầu năm", if (h != null) "Theo tuổi gia chủ" else "Giờ và hướng tốt",
            days.map { t ->
                val d = t.day
                val why = verdictOf(d).second
                val hours = (t.bestHours.ifEmpty { d.hours }).take(2)
                val dir = goodDir(t)
                "${t.label.removeSuffix(" Tết")} (${LunarCalendar.jdToDate(d.jd).let { "${it.day}/${it.month}" }}): " + when {
                    why != null -> "nên hạn chế ra ngoài lần đầu"
                    hours.isEmpty() -> "đi hướng $dir"
                    else -> "${clockHours(hours)}, hướng $dir"
                }
            },
        )
        out += ShareRow("Lễ tạ, hóa vàng", "Thường mùng 3, có nhà đến mùng 7", emptyList())
        out += ShareRow("Rằm tháng Giêng", weekdayDm(tet + 14), emptyList())
        return out
    }

    fun shareText(year: Int, host: Int, today: Int): String = buildString {
        append("Lịch Tết ${CanChiCalculator.year(year).label}\n")
        shareRows(year, host, today).forEach { r -> append("\n• ${r.title}: ${r.date}"); r.lines.forEach { append("\n  $it") } }
        append("\n\n— Lịch Âm")
    }

    // ---------------------------------------------------------------- lời nhắc (TetBook.notes Android, bản ở Việt Nam)

    /** Một lời nhắc: báo lúc [minutes] ngày [jd]; [actionTool] màn mở khi bấm ("xongdat", "pick:XUAT_HANH"…), [vanKhan] id bài khấn. */
    data class Note(val key: String, val jd: Int, val minutes: Int, val title: String, val text: String, val eventJd: Int, val vanKhan: String?, val actionTool: String?)

    private val MORNING = listOf(Chi.MAO, Chi.THIN, Chi.TI)

    private fun morningHour(jd: Int): String? =
        DayCalculator.of(jd).gioHoangDao.filter { it in MORNING }.minByOrNull { MORNING.indexOf(it) }?.let { "${it.label} ${chiHourRange(it)}" }

    /** [birthYear] 0 là chưa có; [host] 0 là theo [birthYear]. */
    fun notes(year: Int, birthYear: Int, female: Boolean, today: Int, host: Int): List<Note> {
        val tet = Picks.lunarNewYear(year) ?: return emptyList()
        val tao = ongTao(year) ?: return emptyList()
        val by = birthYear.takeIf { it > 0 }
        val h = host.takeIf { it > 0 } ?: by
        val last = tet - 1
        val newYear = CanChiCalculator.year(year).label
        val oldYear = CanChiCalculator.year(year - 1).label
        val tuoi = by?.let { "tuổi ${CanChiCalculator.year(it).label}" }
        val m1 = tetDays(year, by?.let { listOf(Person("", it)) } ?: emptyList(), today).firstOrNull()
        val m1Text = m1?.let { t ->
            val dir = goodDir(t)
            val why = verdictOf(t.day).second
            val hour = (t.bestHours + (t.day.hours - t.bestHours.toSet())).firstOrNull { it.ordinal in 4..8 }
            when {
                tuoi != null && why != null -> "Mùng 1 chưa thật hợp $tuoi để đi xa; ngày và giờ xuất hành hợp hơn đã có trong app."
                tuoi != null && hour != null ->
                    "${tuoi.replaceFirstChar { it.uppercase() }} xuất hành ${if (hour.ordinal <= 5) "sáng nay" else "hôm nay"} đẹp nhất giờ ${hour.label} ${chiHourRange(hour)}, hướng $dir."
                else -> "Hướng tốt để xuất hành hôm nay: $dir."
            }
        } ?: "Giờ và hướng xuất hành đầu năm đã có trong app."
        val bestMonth = by?.let { b ->
            runCatching { com.rvn.licham.core.tuvi.YearlyTuVi.of(b, year, female).months }.getOrNull()?.let { ms ->
                ms.firstOrNull { it.grade == com.rvn.licham.core.tuvi.YearlyTuVi.MonthGr.RAT_TOT }
                    ?: ms.firstOrNull { it.grade == com.rvn.licham.core.tuvi.YearlyTuVi.MonthGr.TOT }
            }
        }
        val saoText = if (tuoi != null && bestMonth != null)
            "Năm $newYear, tháng thuận nhất của $tuoi là tháng ${lunarMonthName(bestMonth.month)}. Mời bạn xem cả năm và sao chiếu mệnh của cả nhà."
        else "Từ mùng 8 đến Rằm, nhiều nhà cúng sao đầu năm. Mời bạn xem sao chiếu mệnh và tử vi năm $newYear của cả nhà."
        val taoHour = morningHour(tao)
        val ramHour = morningHour(tet + 14)
        val invite = (chapDay(year, 15)?.takeIf { it < tao } ?: (tao - 8)) + 1
        val xongHint = h?.let { hh ->
            xongPicks(year, hh).takeIf { it.isNotEmpty() }
                ?.let { b -> " Hợp tuổi gia chủ ${CanChiCalculator.year(hh).label}: " + b.joinToString(", ") { "${it.canChi.label} ${it.year}" } + "." }
        } ?: " Tuổi hợp gia chủ đã có sẵn trong app."
        return listOf(
            Note("xongdat", invite, 19 * 60, "Đến lúc mời người xông đất", "Mời sớm để người ta kịp sắp xếp.$xongHint", invite, null, "xongdat"),
            Note("tao", tao - 1, 19 * 60, "Mai là ngày tiễn ông Công ông Táo",
                (taoHour?.let { "Giờ đẹp sáng mai: $it, nên cúng xong trước trưa. " } ?: "Nên cúng xong trước trưa mai. ") + "Lễ vật và bài khấn đã có sẵn.", tao, VK_TAO, null),
            Note("taomo", tao + 1, 7 * 60, "Đã vào dịp tảo mộ cuối năm",
                "Từ nay đến ${lunarName(last - 1)}, con cháu về thăm mộ, mời ông bà về ăn Tết. Có gợi ý ngày Hoàng đạo cho nhà mình.", tao + 1, VK_MO, null),
            Note("tatnien", last - 1, 19 * 60, "Mai là ngày cuối năm $oldYear",
                "Chiều cúng tất niên, đêm đón giao thừa. Gửi lịch Tết để cả nhà cùng biết giờ cúng.", last, VK_TAT_NIEN, "sotet"),
            Note("giaothua", last, 21 * 60, "Đêm nay giao thừa", "Lễ giao thừa vào giờ Tý, khoảng 23h đến 1h. Chúc cả nhà năm mới bình an.", last, VK_GT_NGOAI, null),
            Note("xuathanh", tet, 7 * 60, "Chúc mừng năm mới $newYear", m1Text, tet, null, "pick:XUAT_HANH"),
            Note("hoavang", tet + 2, 8 * 60, "Mùng 3 Tết, ngày lễ tạ",
                "Nhiều nhà làm lễ tạ, hóa vàng tiễn ông bà hôm nay. Lễ vật và bài khấn đã có sẵn.", tet + 2, VK_LE_TA, null),
            Note("cungsao", tet + 7, 8 * 60, "Tử vi năm $newYear đã sẵn", saoText, tet + 7, null, "tuvinam"),
            Note("ramgieng", tet + 13, 19 * 60, "Mai là Rằm tháng Giêng",
                "Rằm đầu tiên của năm mới" + (ramHour?.let { ", giờ đẹp sáng mai: $it" } ?: "") + ". Bài khấn đã có sẵn để cả nhà cầu bình an.", tet + 14, VK_RAM_GIENG, null),
        )
    }

    fun noteCount(year: Int): Int = notes(year, 0, false, Picks.lunarNewYear(year) ?: 0, 0).size

    fun remindSub(year: Int) = "${noteCount(year)} lần cả mùa, mỗi ngày nhiều nhất một lần, chỉ vào ngày có việc."

    /** Chương đã qua: "Đã qua · đã làm 3 việc". */
    fun overText(doneCount: Int) = "Đã qua" + if (doneCount > 0) " · đã làm $doneCount việc" else ""

    fun pastTitle(y: Int) = "Xuân ${CanChiCalculator.year(y).label} $y"
    fun coverTitle(y: Int) = "Xuân ${CanChiCalculator.year(y).label}"
    fun chiIndex(y: Int) = CanChiCalculator.year(y).chi.ordinal
    fun chiLabel(y: Int) = CanChiCalculator.year(y).chi.label
}
