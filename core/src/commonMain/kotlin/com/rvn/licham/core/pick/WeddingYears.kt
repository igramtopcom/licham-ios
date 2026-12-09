package com.rvn.licham.core.pick

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.SolarTerm
import com.rvn.licham.core.calendar.SolarTerms
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.YearAgeChecks

/**
 * Thẻ "Chọn năm cưới" (PLAN-8-DIEM CN3): năm âm hiện tại và 2 năm tới, xét theo tuổi hai người.
 *
 * Căn cứ (docs/CONVENTIONS.md T1, T5, T9; docs/design/cham-diem-v2/research/hoa_giai_cuoi.md):
 * - **Kim Lâu** theo tuổi mụ cô dâu (tục Việt, sách xưa không có). Đổi tuổi vào Tết âm. Chú rể chỉ nói nhẹ: lệ phổ biến
 *   xét Kim Lâu nữ cho cưới hỏi, Kim Lâu nam cho đứng tên làm nhà; có nơi xét cả chú rể.
 *   Khung hóa giải theo research mục 2.2 và V16: cưới sau tiết Đông Chí đến trước Tết, hoặc lễ xin dâu (đón dâu hai lần).
 *   Không nói "sau sinh nhật" (mâu thuẫn với tuổi mụ).
 * - **Năm xung tuổi**: chi năm lục xung chi tuổi một trong hai người (xung Thái Tuế). Can năm khắc can tuổi thì gọi
 *   "thiên khắc địa xung", nặng hơn. Bảng tuổi xung của app là bảng theo ngày (Ngọc Hạp), không áp cho năm.
 * - **Tam Tai, năm tuổi**: chỉ là dòng thông tin, app không loại (docs/design/wedding-v4 "chỉ làm dòng thông tin").
 * - **Hoang Ốc** chỉ xét làm nhà (T9; research: mượn tuổi Kim Lâu, Hoang Ốc làm nhà không áp cho cưới): không đưa vào.
 *
 * Kết luận: không vướng gì là "Nên"; vướng một điều (Kim Lâu cô dâu, hoặc năm lục xung tuổi một người) là "Được, nếu…"
 * kèm cách làm; vướng từ hai điều, hoặc thiên khắc địa xung, là "Nên tránh" (vẫn nói khung nếu nhà vẫn cưới).
 * Toàn bộ thẻ miễn phí: là lời cảnh báo năm phạm và lời khuyên hóa giải (SPEC-033 §1); danh sách ngày trong năm vẫn ở bản đầy đủ.
 *
 * Kế hoạch hai bước (CN-b1, [TwoStep]): năm Kim Lâu mà trước Tết năm đó cô dâu còn chưa phạm thì dựng sẵn lễ xin dâu trước Tết
 * (nhà trai đón dâu lần đầu; nhà tính tuổi từ Đông Chí thì trước Đông Chí) và lễ cưới chính trong năm (đón dâu lần hai).
 * Căn cứ: research/hoa_giai_cuoi.md mục 2.2 "Xin dâu, rước dâu hai lần", phổ biến ở miền Bắc, lệ bất thành văn. Bản miễn phí nói
 * khung và số ngày; bản đầy đủ nêu ngày, giờ cụ thể.
 */
object WeddingYears {
    /** Mức năm (dùng chung với [HouseYears]). Thẻ năm cưới hiện nhãn đủ ý [label], không hiện nhãn cụt "Dùng được nếu…". */
    enum class Verdict(val label: String) { NEN("Tốt"), DUOC_NEU("Dùng được nếu…"), NEN_TRANH("Nên tránh") }

    /**
     * Kế hoạch hai bước cho năm Kim Lâu. [xinFrom]..[tet]−1: khung lễ xin dâu (trước Tết năm Kim Lâu, cách hôm nay ít nhất 7 ngày);
     * [dc]: Đông Chí trước Tết đó. [xin], [main]: ngày gợi ý (bản đầy đủ), kèm giờ đón dâu.
     */
    data class TwoStep(
        /** [tet]: mốc cô dâu sang tuổi Kim Lâu, là Tết; nhà tính tuổi từ Đông Chí ([dcMode]) thì là Đông Chí trước Tết đó. */
        val xinFrom: Int, val tet: Int, val dc: Int,
        val xinGood: Int, val xinGoodBeforeDc: Int,
        val xin: PickDay?, val xinHour: com.rvn.licham.core.calendar.Chi?,
        val main: PickDay?, val mainHour: com.rvn.licham.core.calendar.Chi?,
        val dcMode: Boolean = false,
        /** Khung xin dâu bắt đầu từ tuần sau (cách hôm nay đúng 7 ngày, để kịp chuẩn bị). */
        val fromNextWeek: Boolean = false,
    )

    data class Clash(val person: Person, /** Thiên khắc địa xung (can năm khắc can tuổi). */ val heavy: Boolean)

    data class Year(
        val lunarYear: Int,
        /** Ngày đầu năm âm (Tết), ngày cuối năm (trước Tết năm sau). */
        val startJd: Int, val endJd: Int,
        /** Năm âm đang diễn ra. */
        val current: Boolean,
        val bride: Person?, val brideAge: Int?, val brideKimLau: YearAgeChecks.KimLau?,
        val groom: Person?, val groomAge: Int?, val groomKimLau: YearAgeChecks.KimLau?,
        val clashes: List<Clash>,
        /** Người vào năm Tam Tai, năm thứ mấy. */
        val tamTai: List<Pair<Person, Int>>,
        /** Người gặp năm tuổi (trùng chi năm). */
        val namTuoi: List<Person>,
        /** Kim Lâu cô dâu: khung sau Đông Chí đến trước Tết (đã cắt từ ngày mai). */
        val khung: IntRange?,
        /** Năm sau cô dâu vào Kim Lâu: ngày Đông Chí năm này (nhà tính tuổi đổi từ Đông Chí nên cưới trước ngày này). */
        val dongChiLimit: Int?,
        val verdict: Verdict,
        /** Số ngày cưới Tốt trở lên, hợp tuổi hai người, từ ngày mai đến hết năm (bỏ tháng 7 âm nếu nhà tránh). */
        val goodDays: Int,
        /** Số ngày Tốt trong khung hóa giải Kim Lâu, và ngày sớm nhất. */
        val khungGood: Int? = null, val khungFirst: Int? = null,
        /** Số ngày còn lại của năm, tính từ ngày mai (năm đang diễn ra). */
        val daysLeft: Int = 0,
        /** Năm sau Kim Lâu, nhà tính tuổi từ Đông Chí: số ngày còn đến trước Đông Chí và số ngày Tốt trong đó. */
        val dongChiDays: Int = 0, val dongChiGood: Int = 0,
        val twoStep: TwoStep? = null,
        /** Nhà tính tuổi từ Đông Chí (CN-c): năm này tính từ Đông Chí đến trước Đông Chí năm sau. */
        val dcMode: Boolean = false,
    ) {
        val name: String get() = CanChiCalculator.year(lunarYear).label
    }

    private fun bride(persons: List<Person>) = persons.firstOrNull { it.role == "Cô dâu" }
    private fun groom(persons: List<Person>) = persons.firstOrNull { it.role == "Chú rể" }

    /** Kim Lâu theo tuổi mụ; quá 75 tuổi mụ không nói (thường chọn nhầm năm sinh), như màn Cưới hỏi. */
    private fun kimLau(p: Person?, lunarYear: Int): YearAgeChecks.KimLau? =
        p?.let { YearAgeChecks.lunarAge(it.year, lunarYear) }?.takeIf { it in 1..75 }?.let(YearAgeChecks::kimLau)

    fun clashes(persons: List<Person>, lunarYear: Int): List<Clash> {
        val y = CanChiCalculator.year(lunarYear)
        return persons.mapNotNull { p ->
            val a = CanChiCalculator.year(p.year)
            if ((y.chi.ordinal - a.chi.ordinal).mod(12) != 6) null
            else Clash(p, (y.can.ordinal / 2 + 2).mod(5) == a.can.ordinal / 2)
        }
    }

    /** Năm "Nên" (cô dâu không Kim Lâu, không xung tuổi ai): dùng chung với lời báo năm ở màn Cưới hỏi ([yearWarning]). */
    fun clear(persons: List<Person>, lunarYear: Int): Boolean = kimLau(bride(persons), lunarYear) == null && clashes(persons, lunarYear).isEmpty()

    /** Bảng nhớ (đổi cả bảng khi thêm, đọc không cần khóa; tính trùng khi chạy song song cũng ra cùng kết quả). */
    @kotlin.concurrent.Volatile private var dongChiCache: Map<Int, Int> = emptyMap()

    /** Ngày (jd) tiết Đông Chí của năm dương [solarYear] (khoảng 21–22/12). Nhớ sẵn: danh sách ngày cưới gọi cho từng ngày. */
    fun dongChi(solarYear: Int): Int = dongChiCache[solarYear] ?: run {
        val from = LunarCalendar.jdFromDate(15, 12, solarYear)
        (from..from + 16).first { jd -> SolarTerms.termAt(SolarTerms.startOfDayEpoch(jd + 1) - 1) == SolarTerm.DONG_CHI }
            .also { dongChiCache = dongChiCache + (solarYear to it) }
    }

    private fun yearStart(lunarYear: Int): Int = Picks.lunarNewYear(lunarYear)!!

    fun years(persons: List<Person>, today: Int, count: Int = 3, avoid7: Boolean = true, dongChiAge: Boolean = AgeReckon.dongChi): List<Year> {
        val b = bride(persons)
        val g = groom(persons)
        // Nhà tính tuổi từ Đông Chí (CN-c): năm tuổi đổi ở Đông Chí; không còn khung "sau Đông Chí đến trước Tết".
        val dcm = dongChiAge && b != null
        val now = Picks.ageYear(today, LunarCalendar.jdToLunar(today), dcm)
        val prof = Picks.profile(Purpose.CUOI_HOI)
        // Ngày cưới Tốt (chấm như màn Cưới hỏi), để so các năm bằng số ngày chọn được, không chỉ bằng tên hạn.
        fun dayAt(jd: Int) = Picks.day(DayCalculator.of(jd), Purpose.CUOI_HOI, prof, persons, jd - today, null)
        fun good(range: IntRange): List<Int> = range.filter { jd -> dayAt(jd).let { it.good && Picks.visible(it, avoid7) } }
        return (now until now + count).map { ly ->
            val start = if (dcm) dongChi(ly - 1) else yearStart(ly)
            val end = (if (dcm) dongChi(ly) else yearStart(ly + 1)) - 1
            val bk = kimLau(b, ly)
            val cl = clashes(persons, ly)
            val chi = CanChiCalculator.year(ly).chi
            // Đông Chí của năm âm ly rơi vào tháng 12 dương của năm dương cùng số.
            val dc = dongChi(ly)
            val strong = listOfNotNull(bk).size + cl.size
            val khung = if (bk == null || dcm) null else maxOf(dc, today + 1)..end
            val kg = khung?.let(::good)
            val goodAll = good(maxOf(start, today + 1)..end)
            val dcLimit = if (!dcm && bk == null && kimLau(b, ly + 1) != null && dc > today) dc else null
            // Kế hoạch hai bước: năm Kim Lâu, không xung tuổi, năm trước cô dâu chưa phạm, trước mốc sang tuổi còn ít nhất 2 tuần.
            val two = if (bk != null && cl.isEmpty() && kimLau(b, ly - 1) == null && start - (today + 7) >= 7) {
                val dcPrev = dongChi(ly - 1)
                // Lễ xin dâu sát trước mốc sang tuổi Kim Lâu (Tết, hoặc Đông Chí khi tính tuổi từ Đông Chí), trong [XIN_DAYS] ngày.
                val xinFrom = maxOf(today + 7, start - XIN_DAYS)
                val xinRange = xinFrom until start
                val xinDays = xinRange.map(::dayAt).filter { it.good && Picks.visible(it, avoid7) }
                // Lễ xin dâu: có giờ đón dâu trong khung (không phải giờ Nhật Phá), mức cao, cuối tuần, sớm hơn.
                val xin = xinDays.sortedWith(
                    compareBy<PickDay> { !Picks.hoursFine(it) }.thenByDescending { Picks.rankGrade(it) }.thenBy { !it.weekend }.thenBy { it.jd },
                ).firstOrNull()
                // Cưới chính: trong năm Kim Lâu, cuối tuần có giờ đón dâu trước (khách mời), rồi mức cao, sớm hơn.
                val main = goodAll.map(::dayAt).sortedWith(
                    compareBy<PickDay> { !(it.weekend && Picks.hoursFine(it)) }
                        .thenByDescending { Picks.rankGrade(it) }.thenBy { it.warns.isNotEmpty() }.thenBy { it.jd },
                ).firstOrNull()
                TwoStep(
                    xinFrom = xinFrom, tet = start, dc = dcPrev,
                    xinGood = xinDays.size, xinGoodBeforeDc = xinDays.count { it.jd < dcPrev },
                    xin = xin, xinHour = xin?.let { WeddingHours.plan(it.jd, persons).fetch },
                    main = main, mainHour = main?.let { WeddingHours.plan(it.jd, persons).fetch },
                    dcMode = dcm, fromNextWeek = xinFrom == today + 7,
                )
            } else null
            Year(
                lunarYear = ly, startJd = start, endJd = end, current = ly == now, dcMode = dcm,
                bride = b, brideAge = b?.let { YearAgeChecks.lunarAge(it.year, ly) }, brideKimLau = bk,
                groom = g, groomAge = g?.let { YearAgeChecks.lunarAge(it.year, ly) }, groomKimLau = kimLau(g, ly),
                clashes = cl,
                tamTai = persons.mapNotNull { p -> YearAgeChecks.tamTai(p.year, ly)?.let { p to it } },
                namTuoi = persons.filter { CanChiCalculator.year(it.year).chi == chi },
                khung = khung,
                dongChiLimit = dcLimit,
                verdict = when {
                    strong == 0 -> Verdict.NEN
                    strong == 1 && cl.none { it.heavy } -> Verdict.DUOC_NEU
                    else -> Verdict.NEN_TRANH
                },
                goodDays = goodAll.size,
                khungGood = kg?.size, khungFirst = kg?.firstOrNull(),
                daysLeft = end - maxOf(start, today + 1) + 1,
                dongChiDays = dcLimit?.let { it - (today + 1) } ?: 0,
                dongChiGood = dcLimit?.let { l -> goodAll.count { it < l } } ?: 0,
                twoStep = two,
            )
        }
    }

    // ───────── Chữ (dùng chung thẻ, bảng Kim Lâu và mẫu đầu ra) ─────────

    private fun who(p: Person) = "${p.role.lowercase()} (${CanChiCalculator.year(p.year).label})"
    private fun ordinal(n: Int) = when (n) { 1 -> "thứ nhất"; 2 -> "thứ hai"; else -> "thứ ba" }

    fun title(y: Year): String = title(y.lunarYear)

    fun span(y: Year): String = if (!y.dcMode) span(y.lunarYear, y.startJd, y.endJd, y.current)
    else if (y.current) "Từ nay đến ${Picks.dmy(y.endJd)}, trước Đông Chí"
    else "Từ Đông Chí ${Picks.dmy(y.startJd)} đến ${Picks.dmy(y.endJd)}"

    /** Mốc năm tuổi đổi: "Tết", hoặc "Đông Chí" khi nhà tính tuổi từ Đông Chí. */
    private fun turn(y: Year) = if (y.dcMode) "Đông Chí" else "Tết"

    /** Câu hỏi một lần ở thẻ năm (CN-c), lời giải ngắn dưới hai nút. */
    const val AGE_ASK = "Nhà mình tính tuổi sang năm mới từ Tết hay từ Đông Chí?"
    const val AGE_HINT = "Phần đông tính từ Tết. Có nhà, có thầy tính từ tiết Đông Chí (khoảng 22/12 dương lịch), tùy nhà; không rõ thì chọn Tết. Chọn rồi, mọi ngày trên màn lọc theo cách này."

    /** Dùng chung với thẻ "Chọn năm làm nhà" ([HouseYears]). */
    fun title(lunarYear: Int): String = "Năm ${CanChiCalculator.year(lunarYear).label} $lunarYear"

    fun span(lunarYear: Int, startJd: Int, endJd: Int, current: Boolean): String =
        if (current) "Từ nay đến ${Picks.dmy(endJd)}, trước Tết ${CanChiCalculator.year(lunarYear + 1).label}"
        else "Từ Tết ${Picks.dmy(startJd)} đến ${Picks.dmy(endJd)}"

    /** Khung hóa giải Kim Lâu có ngày: "từ Đông Chí (22/12/2027) đến trước Tết (26/1/2028)" (tính cả ngày Đông Chí). */
    fun khungText(y: Year): String? = y.khung?.let { khungText(y.lunarYear, it.first - 1) }

    /** Khung hóa giải Kim Lâu của năm âm [lunarYear], tính từ sau [today] (bảng "Kim Lâu là gì?" dùng chung). */
    fun khungText(lunarYear: Int, today: Int): String {
        val dc = dongChi(lunarYear)
        val tet = yearStart(lunarYear + 1)
        return (if (today >= dc) "từ nay" else "từ Đông Chí (${Picks.dmy(dc)})") + " đến trước Tết (${Picks.dmy(tet)})"
    }

    /**
     * F-XT-a: nhãn năm cho người đọc, không dùng nhãn cụt "Dùng được nếu…".
     * "Tốt": không vướng gì; "Cưới được": lệ chính không vướng nhưng có điều tùy nhà (Tam Tai, năm tuổi, Kim Lâu chú rể);
     * "Được nếu xin dâu": cô dâu Kim Lâu; "Được nếu chọn kỹ ngày": năm xung tuổi một người; "Nên tránh".
     */
    fun label(y: Year): String = when (y.verdict) {
        Verdict.NEN -> if (softNotes(y) == 0) "Tốt" else "Cưới được"
        Verdict.DUOC_NEU -> if (y.brideKimLau != null) "Được nếu xin dâu" else "Được nếu chọn kỹ ngày"
        Verdict.NEN_TRANH -> Verdict.NEN_TRANH.label
    }

    /** Số điều tùy nhà (không hạ mức): Tam Tai, năm tuổi, Kim Lâu chú rể, năm hại tuổi. */
    private fun softNotes(y: Year): Int = y.tamTai.size + y.namTuoi.size + (if (y.groomKimLau != null) 1 else 0) + haiYear(y).size

    /** Người có tuổi tương hại với chi năm (Thân hại Hợi…): chỉ là dòng thông tin, phần đông chỉ kiêng năm xung. */
    fun haiYear(y: Year): List<Person> {
        val chi = CanChiCalculator.year(y.lunarYear).chi
        return listOfNotNull(y.groom, y.bride).filter { com.rvn.licham.core.score.TuoiHop.chiRelation(chi, CanChiCalculator.year(it.year).chi) == "Tương hại" }
    }

    /** Các căn cứ chính: Kim Lâu cô dâu, xung tuổi; năm không xung mà là năm tuổi thì nói gộp một câu. */
    fun reasons(y: Year): List<String> = buildList {
        if (y.bride != null && y.brideAge != null) add(
            if (y.brideKimLau != null) "Cô dâu ${y.brideAge} tuổi mụ, vào ${y.brideKimLau.label}."
            else "Cô dâu ${y.brideAge} tuổi mụ, không phạm Kim Lâu.",
        )
        val chi = CanChiCalculator.year(y.lunarYear).chi.label
        if (y.clashes.isEmpty()) add(
            if (y.namTuoi.isEmpty()) "Năm $chi không xung tuổi hai người."
            else "Năm $chi không xung tuổi hai người; là năm tuổi của ${y.namTuoi.joinToString(" và ") { who(it) }}, có nhà kiêng.",
        )
        y.clashes.forEach { c ->
            add(
                if (c.heavy) "Năm ${y.name} thiên khắc địa xung với tuổi ${who(c.person)}."
                else "Năm $chi xung tuổi ${CanChiCalculator.year(c.person.year).chi.label} của ${who(c.person)}.",
            )
        }
    }

    /** Lời kết ngắn cho năm. */
    /**
     * Lời kết ngắn cho năm. [showDay]: nêu ngày tốt sớm nhất trong khung (bản đầy đủ; bản miễn phí chỉ nêu số ngày,
     * danh sách ngày vẫn ở phần đầy đủ).
     */
    fun advice(y: Year, showDay: Boolean = true): String = when (y.verdict) {
        // Năm đang diễn ra: nói số ngày còn lại để thấy gấp (năm âm có thể chỉ còn vài tuần).
        Verdict.NEN -> (if (y.current) "Năm hợp để cưới, còn ${y.daysLeft} ngày (đến ${Picks.dmy(y.endJd)})." else "Năm hợp để cưới.") + " " + countText(y)
        Verdict.DUOC_NEU -> if (y.brideKimLau != null) {
            val ways = when {
                // Tính tuổi từ Đông Chí: không còn khung "sau Đông Chí đến trước Tết", chỉ còn lễ xin dâu trước Đông Chí.
                y.dcMode && y.twoStep != null -> "làm lễ xin dâu theo kế hoạch hai bước dưới đây."
                y.dcMode -> "làm lễ xin dâu (nhà trai đón dâu hai lần) trước Đông Chí năm trước, hoặc chọn năm khác."
                y.twoStep != null -> "làm lễ xin dâu theo kế hoạch hai bước dưới đây."
                else -> "làm lễ xin dâu (nhà trai đón dâu hai lần)."
            }
            // F-XT-a: nhà đang tính tuổi từ Tết thì khung sau Đông Chí vẫn là năm Kim Lâu; chỉ nói nó là cách của nhà coi Đông Chí
            // đã sang tuổi, để không trái với lựa chọn "Từ Tết" ở trên.
            val dcWay = khungText(y)?.takeIf { !y.dcMode }?.let { k ->
                "Có nhà coi từ Đông Chí đã sang tuổi mới: cưới $k. ${khungCount(y, showDay)}"
            }
            listOfNotNull("Nhiều nhà vẫn cưới: $ways", dcWay).joinToString(" ").trim()
        } else {
            val p = y.clashes.first().person
            "Chọn ngày, giờ hợp tuổi ${p.role.lowercase()} là được; app đã bỏ các ngày xung tuổi. ${countText(y)} Có nhà kiêng cả năm xung tuổi."
        }
        Verdict.NEN_TRANH -> buildString {
            val n = listOfNotNull(y.brideKimLau).size + y.clashes.size
            append(if (n >= 2) "Năm này vướng $n điều cùng lúc, nhiều nhà chọn năm khác." else "Thiên khắc địa xung là xung nặng, nhiều nhà chọn năm khác.")
            khungText(y)?.let { append(" Nếu vẫn cưới trong năm: có nhà coi từ Đông Chí đã sang tuổi mới, chọn ngày $it. ${khungCount(y, showDay)}") }
        }
    }

    private fun countText(y: Year): String = when (y.goodDays) {
        0 -> if (y.current) "Từ nay đến ${turn(y)} chưa có ngày tốt hợp tuổi hai người." else "Năm này chưa thấy ngày tốt hợp tuổi hai người."
        else -> "${if (y.current) "Từ nay đến ${turn(y)}" else "Cả năm"} có ${y.goodDays} ngày tốt hợp tuổi hai người."
    }

    private fun khungCount(y: Year, showDay: Boolean): String = when (val n = y.khungGood) {
        null -> ""
        0 -> "Khung này chưa có ngày tốt hợp tuổi hai người."
        else -> "Khung này có $n ngày tốt hợp tuổi hai người" + (y.khungFirst?.takeIf { showDay }?.let { ", sớm nhất ${Picks.dmy(it)}." } ?: ".")
    }

    /**
     * Dòng phụ: Kim Lâu chú rể, Đông Chí trước năm Kim Lâu, Tam Tai, năm tuổi. Câu "app không loại, tùy nhà" của Tam Tai, năm tuổi
     * nói một lần ở chân thẻ ([foot]), không lặp mỗi năm.
     */
    fun notes(y: Year): List<String> = buildList {
        if (y.groomKimLau != null && y.groomAge != null)
            add("Có nơi xét cả Kim Lâu chú rể: năm này chú rể ${y.groomAge} tuổi mụ, vào ${y.groomKimLau.label}. Lệ phổ biến chỉ xét cô dâu.")
        // Chỗ duy nhất trên màn nói về cách tính tuổi từ Đông Chí khi nhà để mặc định "từ Tết" (CN-c).
        y.dongChiLimit?.let {
            val good = if (y.dongChiGood == 0) "chưa có ngày tốt hợp tuổi hai người" else "có ${y.dongChiGood} ngày tốt hợp tuổi hai người"
            add(
                "Năm sau cô dâu vào Kim Lâu. Nếu nhà tính tuổi từ Đông Chí (chọn ở trên), nên cưới trước ${Picks.dmy(it)}" +
                    (if (y.current) ": còn ${y.dongChiDays} ngày, $good." else "; trước mốc đó năm này $good."),
            )
        }
        y.tamTai.forEach { (p, k) -> add("${p.role} vào năm Tam Tai ${ordinal(k)}.") }
        // Năm không xung: năm tuổi đã nói gộp trong [reasons].
        if (y.clashes.isNotEmpty()) y.namTuoi.forEach { p -> add("Năm tuổi của ${who(p)}, có nhà kiêng.") }
        haiYear(y).forEach { p ->
            val yc = CanChiCalculator.year(y.lunarYear).chi.label
            add("Năm $yc hại tuổi ${CanChiCalculator.year(p.year).chi.label} của ${p.role.lowercase()}: phần đông chỉ kiêng năm xung, không kiêng năm hại; có nhà xét cả.")
        }
    }

    /**
     * F-XT-a: một dòng cho màn Xem tuổi (Cặp đôi): năm này cưới được không, vướng gì. Miễn phí như cả thẻ năm.
     * Vd. "Cô dâu 33 tuổi mụ, vào Kim Lâu Tử; nhiều nhà vẫn cưới nếu làm lễ xin dâu."
     * F-XT-b: mọi nhánh đều nối phần "Tùy nhà xét thêm" (Tam Tai, năm tuổi, Kim Lâu chú rể, năm hại) như màn "Chọn năm, ngày cưới",
     * để dòng tóm tắt không bỏ sót lưu ý. [forShare]: bản cho phiếu gửi đi, nói mốc bằng ngày cụ thể (đọc mấy hôm sau vẫn đúng),
     * không đếm số ngày còn lại.
     */
    fun brief(y: Year, forShare: Boolean = false): String {
        val chi = CanChiCalculator.year(y.lunarYear).chi.label
        val soft = buildList {
            // Hai người cùng vào Tam Tai cùng năm thứ mấy thì nói gộp "cả hai".
            y.tamTai.groupBy({ it.second }, { it.first }).forEach { (k, ps) ->
                add((if (ps.size >= 2) "cả hai" else ps.first().role.lowercase()) + " vào năm Tam Tai ${ordinal(k)}")
            }
            y.namTuoi.forEach { p -> add("năm tuổi của ${p.role.lowercase()}") }
            if (y.groomKimLau != null) add("chú rể vào ${y.groomKimLau.label} (có nơi xét)")
            haiYear(y).forEach { p -> add("năm $chi hại tuổi ${CanChiCalculator.year(p.year).chi.label} của ${p.role.lowercase()}") }
        }
        val tail = (if (soft.isEmpty()) "" else ". Tùy nhà xét thêm: " + soft.joinToString(", ")) + "."
        // Năm đang diễn ra: mốc sang năm (Tết, hoặc Đông Chí khi nhà tính tuổi từ Đông Chí) là ngày sau ngày cuối năm.
        val next = Picks.dmy(y.endJd + 1)
        val left = when {
            !y.current -> ""
            forShare -> " Năm này kéo dài đến trước ${turn(y)} ($next)."
            // Đếm như các ô đếm ngược khác của app (ngày Tết trừ hôm nay).
            else -> " Còn ${y.daysLeft + 1} ngày nữa là ${turn(y)} ($next)."
        }
        return when (y.verdict) {
            Verdict.NEN -> (if (y.brideAge != null) "Cô dâu ${y.brideAge} tuổi mụ, không phạm Kim Lâu; năm $chi không xung tuổi hai người" else "Năm $chi không xung tuổi hai người") +
                tail + left
            Verdict.DUOC_NEU -> if (y.brideKimLau != null) "Cô dâu ${y.brideAge} tuổi mụ, vào ${y.brideKimLau.label}; nhiều nhà vẫn cưới nếu làm lễ xin dâu" +
                (y.twoStep?.let { t -> " trước ${if (t.dcMode) "Đông Chí" else "Tết"} ${Picks.dmy(t.tet)}, cưới chính trong năm" } ?: "") + tail
            else y.clashes.first().let { c -> "Năm $chi xung tuổi ${CanChiCalculator.year(c.person.year).chi.label} của ${c.person.role.lowercase()}; vẫn cưới được nếu chọn ngày, giờ hợp tuổi" + tail }
            Verdict.NEN_TRANH -> {
                val what = listOfNotNull(y.brideKimLau?.let { "cô dâu vào ${it.label}" }) +
                    y.clashes.map { c -> (if (c.heavy) "thiên khắc địa xung tuổi " else "xung tuổi ") + c.person.role.lowercase() }
                what.joinToString(", ").replaceFirstChar { it.uppercase() } + "; nhiều nhà chọn năm khác" + tail
            }
        }
    }

    /** Kế hoạch hai bước (năm Kim Lâu): lễ xin dâu trước Tết, cưới chính trong năm. [showDay]: nêu ngày, giờ (bản đầy đủ). */
    fun twoStep(y: Year, showDay: Boolean): List<String> {
        val t = y.twoStep ?: return emptyList()
        val tet = Picks.dmy(t.tet)
        val turn = if (t.dcMode) "Đông Chí" else "Tết"
        val from = if (t.fromNextWeek) "từ tuần sau (${Picks.dmy(t.xinFrom)})" else "từ ${Picks.dmy(t.xinFrom)}"
        val prof = Picks.profile(Purpose.CUOI_HOI)
        val step1 = when {
            t.xin == null -> "Lễ xin dâu: $from đến trước $turn ($tet) chưa có ngày tốt hợp tuổi hai người. " +
                (khungText(y)?.let { "Nhiều nhà cưới luôn trong khung $it thay cho hai bước." } ?: "Nhiều nhà chọn năm khác.")
            !showDay -> "Lễ xin dâu $from đến trước $turn ($tet), lúc cô dâu chưa vào Kim Lâu. " +
                "Nhà trai sang đón dâu lần đầu, lễ gọn trong hai gia đình. Khung này có ${t.xinGood} ngày tốt hợp tuổi hai người."
            else -> "Lễ xin dâu: ${WeddingSchedule.dateText(t.xin.jd)} (${lunarWords(t.xin.lunar)})" +
                (t.xinHour?.let { h -> ", đón dâu ${clockHours(listOf(h))}" + (hoursAside(t.xin, prof)?.takeIf { t.xin.hours.firstOrNull() == h }?.let { ", $it" } ?: "") } ?: "") + ". " +
                "Nhà trai sang đón dâu lần đầu, lễ gọn trong hai gia đình; sau đó cô dâu về nhà mẹ đẻ chờ ngày cưới."
        }
        val step2 = when {
            t.main == null -> "Cưới chính: năm ${y.name} chưa thấy ngày tốt hợp tuổi hai người, nên hỏi thêm thầy xem ngày."
            !showDay -> "Cưới chính trong năm ${y.name}: nhà trai đón dâu lần hai, đãi khách như thường; nên chọn cuối tuần cho khách mời. Năm này có ${y.goodDays} ngày tốt hợp tuổi hai người."
            else -> "Cưới chính: ${WeddingSchedule.dateText(t.main.jd)} (${lunarWords(t.main.lunar)}), ${t.main.grade.label.lowercase()}" +
                (t.mainHour?.let { h -> ", đón dâu ${clockHours(listOf(h))}" + (hoursAside(t.main, prof)?.takeIf { t.main.hours.firstOrNull() == h }?.let { ", $it" } ?: "") } ?: "") +
                ". Nhà trai đón dâu lần hai, đãi khách như thường."
        }
        return listOf(step1, step2)
    }

    const val TWO_STEP_TITLE = "Kế hoạch hai bước (lệ xin dâu, tùy nhà)"

    /** Lễ xin dâu trong khoảng này trước Tết năm Kim Lâu (ngày). */
    const val XIN_DAYS = 90

    /** Chân thẻ: một lần cho cả thẻ (Tam Tai, năm tuổi chỉ nói khi có năm vướng). */
    fun foot(list: List<Year>): String = buildList {
        add("Kim Lâu và năm xung tuổi là tục Việt, mỗi vùng xét một khác.")
        val tt = list.any { it.tamTai.isNotEmpty() }
        val nt = list.any { it.namTuoi.isNotEmpty() }
        if (tt || nt) add("App không loại năm ${listOfNotNull(if (tt) "Tam Tai" else null, if (nt) "năm tuổi" else null).joinToString(", ")}, tùy nhà.")
        add("Ngày cụ thể vẫn cần chọn riêng, nên hỏi ý người lớn hai bên.")
    }.joinToString(" ")

    fun text(list: List<Year>): String = buildString {
        appendLine("CHỌN NĂM CƯỚI")
        list.forEach { y ->
            appendLine("${title(y)}: ${label(y)}")
            appendLine("  ${span(y)}")
            reasons(y).forEach { appendLine("  - $it") }
            appendLine("  ${advice(y)}")
            twoStep(y, true).takeIf { it.isNotEmpty() }?.let { st -> appendLine("  $TWO_STEP_TITLE"); st.forEachIndexed { i, s -> appendLine("   ${i + 1}. $s") } }
            notes(y).forEach { appendLine("  · $it") }
        }
        appendLine(foot(list))
    }

    /** Bản miễn phí của thẻ (mẫu đầu ra): không nêu ngày cụ thể trong năm Kim Lâu. */
    fun textFree(list: List<Year>): String = buildString {
        appendLine("CHỌN NĂM CƯỚI (bản miễn phí)")
        list.forEach { y ->
            appendLine("${title(y)}: ${label(y)}")
            appendLine("  ${advice(y, false)}")
            twoStep(y, false).takeIf { it.isNotEmpty() }?.let { st -> appendLine("  $TWO_STEP_TITLE"); st.forEachIndexed { i, s -> appendLine("   ${i + 1}. $s") } }
        }
    }
}
