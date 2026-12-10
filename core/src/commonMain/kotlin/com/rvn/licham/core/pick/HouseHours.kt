package com.rvn.licham.core.pick

import com.rvn.licham.core.tuvi.HouseYears
import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.HoangDao
import com.rvn.licham.core.day.Traditions
import com.rvn.licham.core.score.BatTrach
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.PurposeRules
import com.rvn.licham.core.huong.yearAvoid

/**
 * Lịch giờ ngày làm nhà đã chọn (PLAN-8-DIEM CN7, như CN4 của ngày cưới): động thổ hoặc nhập trạch. Phần của bản đầy đủ.
 *
 * Căn cứ:
 * - **Giờ** hoàng đạo trong khung của việc ([Picks.profile]: động thổ 5h–17h, nhập trạch 5h–13h), bỏ giờ lục xung, tự hình tuổi
 *   gia chủ ([Picks.hours], như danh sách ngày). Ưu tiên giờ tam hợp, lục hợp tuổi gia chủ, rồi giờ sớm (văn khấn động thổ của app:
 *   "sáng sớm là tốt nhất"; nhập trạch: "nên dọn vào buổi sáng hoặc trưa").
 * - **Hướng khởi công** (CONVENTIONS T9): tránh phía Thái Tuế, Tuế Phá, Tam Sát của năm; thêm Ngũ Hoàng, Nhị Hắc cho khớp thẻ
 *   "Động thổ, sửa nhà theo năm" ở Xem hướng ([yearAvoid]).
 * - **Các bước nhập trạch** theo văn khấn của app (assets/vankhan.json, mục Nhập trạch, Gia tiên khi về nhà mới): gia chủ, người trụ
 *   cột vào trước; mang bếp lửa, gạo, muối, nước vào trước, có nơi thêm chổi mới, ấm nước; khấn thần linh trước, gia tiên sau; sau lễ
 *   đun nước, nấu cơm, mở cửa sổ; ngày đầu kê đồ tượng trưng.
 * - **Năm phạm** ([HouseYears]): người được mượn tuổi đứng lễ. Tuổi mượn lọc thêm theo ngày: không xung ngày (lục xung hoặc có trong
 *   bảng tuổi xung của ngày), không xung giờ làm lễ.
 * - **Tuổi tạm tránh** đứng lễ hoặc vào nhà đầu tiên: tuổi xung ngày theo dòng "Tuổi xung" của màn Chi tiết ngày
 *   ([Traditions.ageConflict]) và tuổi lục xung giờ làm lễ; nói nhẹ, "nếu nhà để ý" (như [WeddingHours.avoidText]).
 * - **Đã chọn người đứng lễ** (CN-b2, vai [DUNG_LE] đứng đầu danh sách tuổi): giờ ưu tiên hợp tuổi người đó, vẫn bỏ giờ xung tuổi
 *   gia chủ; các bước nêu đúng tuổi người đứng lễ. Năm vẫn xét theo tuổi gia chủ (để nói năm phạm).
 */
object HouseHours {
    data class Plan(
        val purpose: Purpose,
        val jd: Int,
        val dayChi: Chi,
        val lunarYear: Int,
        val owner: Person?,
        /** Giờ chính và giờ dự phòng. */
        val main: Chi?, val alt: Chi?,
        val mainHops: List<WeddingHours.Hop>,
        /** Ngày này nên tránh cho việc (xung tuổi gia chủ, ngày kỵ): lý do; null nếu không. */
        val dayAvoid: String?,
        /** Tuổi xung ngày (trừ gia chủ): "Mậu Ngọ (1978)". */
        val avoidDay: List<String>,
        val avoidHour: Chi?,
        /** Năm của ngày theo tuổi gia chủ; null nếu không tuổi. */
        val year: HouseYears.Year?,
        /** Năm phạm: tuổi mượn hợp cả năm và ngày giờ này. */
        val borrowers: List<HouseYears.Borrower>,
        /** Phía nên tránh khởi công (động thổ), như thẻ ở Xem hướng: nhãn năm, dòng sát, dòng phi tinh, các phía. */
        val avoidDirs: Dirs?,
        /** Người được mượn tuổi đã chọn (đứng lễ); null nếu chưa chọn. */
        val leader: Person? = null,
        /** Tuổi người đứng lễ còn vướng năm này (Kim Lâu, Hoang Ốc, Tam Tai, Thái Tuế). */
        val leaderBusy: Boolean = false,
    ) {
        val borrow: Boolean get() = year?.borrow == true
        val leaderLabel: String? get() = leader?.let { "${CanChiCalculator.year(it.year).label} ${it.year}" }
    }

    data class Dirs(val label: String, val shaLine: String, val starLine: String, val dirs: Set<String>)

    private fun lucXung(a: Chi, b: Chi) = (a.ordinal - b.ordinal).mod(12) == 6
    private val SELF_PUNISH = setOf(Chi.THIN, Chi.NGO, Chi.DAU, Chi.HOI)

    fun plan(purpose: Purpose, jd: Int, persons: List<Person>, female: Boolean?): Plan {
        val info = DayCalculator.of(jd)
        val prof = Picks.profile(purpose)
        val owner = persons.firstOrNull { it.role != DUNG_LE }
        val ly = info.lunar.year
        val year = HouseYears.year(listOfNotNull(owner), ly, female.takeIf { owner != null }, jd)
        // CN-c: người đứng lễ chỉ thay gia chủ ở năm gia chủ phạm (như danh sách ngày, [Picks.plan]); năm không phạm gia chủ tự đứng.
        val leader = persons.firstOrNull { it.role == DUNG_LE }?.takeIf { owner == null || year?.borrow == true }
        val ps = if (leader == null) persons.filter { it.role != DUNG_LE } else persons
        // Người làm lễ: người đứng lễ khi đã chọn mượn tuổi, không thì gia chủ.
        val keyChi = (leader ?: owner)?.let { CanChiCalculator.year(it.year).chi }
        val day = Picks.day(info, purpose, prof, ps, 0, null)
        // Giờ hoàng đạo trong khung, không xung, không tự hình tuổi gia chủ (và người đứng lễ); hợp tuổi người làm lễ trước, rồi giờ sớm.
        val ranked = Picks.hours(info, prof, ps.map { it.year })
            .sortedWith(compareByDescending<Chi> { h -> keyChi?.let { WeddingHours.hop(h, it) } != null }.thenBy { it.ordinal })
        val main = ranked.firstOrNull()
        val alt = ranked.getOrNull(1)
        val borrowers = if (year?.borrow != true) emptyList() else year.borrowers.filter { b ->
            val c = CanChiCalculator.year(b.year).chi
            !lucXung(c, info.canChiDay.chi) && !PurposeRules.tableClash(info, b.year) && !(c == info.canChiDay.chi && c in SELF_PUNISH) &&
                (main == null || (!lucXung(c, main) && !(c == main && c in SELF_PUNISH)))
        }
        val mine = ps.map { CanChiCalculator.year(it.year).label }.toSet()
        val solarYear = LunarCalendar.jdToDate(jd).year
        val avoidDay = Traditions.ageConflict(info.canChiDay).split(',').map { it.trim() }.filter { it.isNotEmpty() && it !in mine }
            .map { label ->
                val ys = (solarYear - 80..solarYear - 12).filter { CanChiCalculator.year(it).label == label }
                if (ys.isEmpty()) label else "$label (${ys.joinToString(", ")})"
            }
        return Plan(
            purpose = purpose, jd = jd, dayChi = info.canChiDay.chi, lunarYear = ly, owner = owner,
            main = main, alt = alt, mainHops = if (main != null && (leader ?: owner) != null) listOfNotNull(
                keyChi?.let { c -> WeddingHours.hop(main, c)?.let { WeddingHours.Hop(it, if (leader != null) "người đứng lễ" else "gia chủ", c) } },
            ) else emptyList(),
            dayAvoid = day.avoidReason,
            avoidDay = avoidDay, avoidHour = main?.let { Chi.of(it.ordinal + 6) },
            year = year, borrowers = borrowers,
            avoidDirs = if (purpose == Purpose.DONG_THO) yearAvoid(ly).let { Dirs(it.label, it.shaLine, it.starLine, it.dirs) } else null,
            leader = leader, leaderBusy = leader != null && !HouseYears.freeYear(leader.year, ly),
        )
    }

    // ───────── Chữ (dùng chung giao diện, phiếu ngày và mẫu đầu ra) ─────────

    fun heading(purpose: Purpose): String = if (purpose == Purpose.NHAP_TRACH) "LỊCH NGÀY NHẬP TRẠCH" else "LỊCH NGÀY ĐỘNG THỔ"

    /** "Lịch ngày động thổ" (tiêu đề phần trên phiếu ngày). */
    fun title(purpose: Purpose): String = if (purpose == Purpose.NHAP_TRACH) "Lịch ngày nhập trạch" else "Lịch ngày động thổ"

    private fun deity(p: Plan, h: Chi): String? = HoangDao.ofHour(p.dayChi, h).takeIf { it.classicalGood }?.name

    /** "Giờ hoàng đạo Kim Quỹ · tam hợp tuổi gia chủ (Thìn)"; mượn tuổi: "… · tam hợp tuổi Kỷ Dậu, người đứng lễ". */
    private fun why(p: Plan, h: Chi, hops: List<WeddingHours.Hop>): String = buildList {
        add(deity(p, h)?.let { "Giờ hoàng đạo $it" } ?: "Giờ ${h.label}")
        if (hops.isNotEmpty()) hops.forEach { add(if (it.role == "người đứng lễ") "${it.relation} tuổi ${CanChiCalculator.year(p.leader!!.year).label}, người đứng lễ" else "${it.relation} tuổi ${it.role} (${it.chi.label})") }
        else if (p.leader != null) add("không xung tuổi người đứng lễ, gia chủ")
        else if (p.owner != null) add("không xung tuổi gia chủ")
        if (hops.isNotEmpty() && p.leader != null) add("không xung tuổi gia chủ")
    }.joinToString(" · ")

    private fun altText(p: Plan): String? = p.alt?.let { "Lỡ giờ này thì dùng ${clockHours(listOf(it))}" + (deity(p, it)?.let { d -> ", giờ hoàng đạo $d" } ?: "") + "." }

    private fun yearName(ly: Int) = "${CanChiCalculator.year(ly).label} $ly"

    /** Người đứng lễ đã chọn còn vướng năm: nhắc chọn tuổi khác. */
    private fun leaderBusyText(p: Plan): String? = if (!p.leaderBusy) null
    else "Tuổi ${p.leaderLabel} năm ${yearName(p.lunarYear)} còn vướng Kim Lâu, Hoang Ốc, Tam Tai hoặc Thái Tuế; nên chọn tuổi khác trong danh sách tuổi mượn."

    /** Tuổi mượn hợp ngày này: "Kỷ Dậu 1969 (59 tuổi mụ)". */
    internal fun borrowerLine(p: Plan): String = if (p.borrowers.isEmpty())
        "Chưa có tuổi vừa hợp năm vừa không xung ngày, giờ này; nên chọn ngày khác hoặc hỏi thêm thầy."
    else "Tuổi mượn hợp cả năm và ngày này: " + p.borrowers.take(4).joinToString(", ") { HouseYears.borrowerText(it, false) } + "."

    fun steps(p: Plan): List<WeddingHours.Step> {
        val main = p.main ?: return emptyList()
        val out = mutableListOf<WeddingHours.Step>()
        val bad = p.year?.bad.orEmpty().joinToString(", ") { it.substringBefore(" (") }
        if (p.purpose == Purpose.NHAP_TRACH) {
            out += WeddingHours.Step(
                "Giờ vào nhà", clockHours(listOf(main)), why(p, main, p.mainHops),
                listOfNotNull("Cả nhà vào nhà mới trong giờ này, đi cửa chính.", altText(p)).joinToString(" "),
            )
            out += WeddingHours.Step(
                "Ai vào trước, mang gì", null,
                when {
                    p.leader != null -> (if (p.borrow) "Năm ${yearName(p.lunarYear)} gia chủ phạm $bad. " else "") + "Người đứng lễ tuổi ${p.leaderLabel} vào trước."
                    p.borrow -> "Năm ${yearName(p.lunarYear)} gia chủ phạm $bad, người được mượn tuổi vào trước."
                    else -> "Gia chủ, người trụ cột trong nhà, bước vào trước."
                },
                listOfNotNull(
                    if (p.borrow || p.leader != null) "Người đó khấn bằng tên tuổi của mình, xong mới mời gia chủ và cả nhà vào. $LEADER_WHO" else null,
                    "Người vào đầu mang bếp lửa (bếp than hoặc bếp gas), gạo, muối, nước sạch; có nơi thêm chổi mới, ấm nước.",
                    leaderBusyText(p),
                ).joinToString(" "),
            )
            out += WeddingHours.Step(
                "Cúng nhập trạch", null, "Khấn thần linh, Thổ Công trước, gia tiên sau.",
                "Bày lễ giữa nhà hoặc trên bàn thờ tạm. Văn khấn nhập trạch có ở mục Văn khấn.",
            )
            out += WeddingHours.Step(
                "Sau lễ", null, "Việc nên làm ngay hôm vào nhà.",
                "Đun nước, nấu bữa cơm đầu, mở cửa sổ cho thoáng. Ngày đầu chỉ cần kê vài đồ chính: bàn ghế, bếp, bàn thờ.",
            )
            if (p.borrow && p.leader == null) out += WeddingHours.Step("Tuổi mượn cho ngày này", null, "Không phạm năm ${yearName(p.lunarYear)}, không xung ngày, giờ vào nhà.", borrowerLine(p))
        } else {
            val who = when {
                p.leader != null -> "người đứng lễ (tuổi ${CanChiCalculator.year(p.leader.year).label})"
                p.borrow -> "người được mượn tuổi"
                else -> "gia chủ"
            }
            out += WeddingHours.Step(
                "Giờ động thổ", clockHours(listOf(main)), why(p, main, p.mainHops),
                listOfNotNull(
                    "Bày lễ ở giữa khu đất hoặc chỗ định đào móng. Khấn xong, $who cuốc vài nhát đất tượng trưng (nhiều nơi làm 3 nhát).",
                    altText(p),
                ).joinToString(" "),
            )
            p.avoidDirs?.let { a ->
                val free = BatTrach.DIRECTIONS.filter { it !in a.dirs }
                // Lời giải ngắn tại chỗ cho tên sao (CN-c): người 50 tuổi không phải ai cũng biết Thái Tuế, Tuế Phá, Tam Sát, phi tinh.
                out += WeddingHours.Step(
                    "Hướng khởi công", null,
                    "Năm ${a.label}, phía nên tránh đục phá: ${a.shaLine.replace(" · ", ", ")}. ${a.starLine.replace("Phi tinh:", "Phi tinh (sao xấu đổi chỗ theo năm):")} " +
                        "(Thái Tuế là phía của sao chủ năm, Tuế Phá là phía đối diện, Tam Sát là ba phía sát khí của năm.)",
                    if (free.isEmpty()) "Năm này phía nào cũng vướng, nên hỏi thêm thầy về chỗ khởi công."
                    else "Nhát cuốc đầu, chỗ đào móng đầu tiên nên ở phía ${free.joinToString(", ")} của khu đất. Hướng nhà, hướng cửa không phải đổi.",
                )
            }
            if (p.leader != null) out += WeddingHours.Step(
                "Người đứng lễ: ${p.leaderLabel}", null,
                (if (p.borrow) "Năm ${yearName(p.lunarYear)} gia chủ phạm $bad, nhà nhờ tuổi này đứng lễ." else "Nhà nhờ tuổi này đứng lễ.") +
                    " Giờ, ngày trên đã lọc theo tuổi người đứng lễ.",
                listOfNotNull(
                    "Người đứng lễ khấn bằng tên tuổi của mình và cuốc nhát đầu; gia chủ tạm đi khỏi chỗ làm lễ, xong lễ mới quay lại.",
                    LEADER_WHO,
                    leaderBusyText(p),
                ).joinToString(" "),
            )
            else if (p.borrow) out += WeddingHours.Step(
                "Người đứng lễ", null, "Năm ${yearName(p.lunarYear)} gia chủ phạm $bad, nên mượn tuổi.",
                "Người được mượn tuổi khấn và cuốc nhát đầu; gia chủ tạm đi khỏi chỗ làm lễ, xong lễ mới quay lại. $LEADER_WHO " + borrowerLine(p),
            )
        }
        return out
    }

    /** Tuổi nên tạm tránh lúc khấn, cuốc nhát đầu (động thổ) hoặc bước vào đầu tiên (nhập trạch); null khi không có. */
    fun avoidText(p: Plan): String? {
        val parts = buildList {
            if (p.avoidDay.isNotEmpty()) add("người tuổi ${p.avoidDay.joinToString(", ")} (${WeddingHours.avoidDayWord(p.dayChi, p.avoidDay)})")
            p.avoidHour?.let { add("người tuổi ${it.label} (xung giờ ${p.main?.label})") }
        }
        if (parts.isEmpty()) return null
        return if (p.purpose == Purpose.NHAP_TRACH) "Nếu nhà để ý: ${parts.joinToString(" và ")} không bước vào nhà đầu tiên; vào sau là được."
        else "Nếu nhà để ý: ${parts.joinToString(" và ")} không đứng khấn, không cầm cuốc nhát đầu. Vẫn có mặt, phụ việc được."
    }

    fun avoidTitle(p: Plan): String = if (p.purpose == Purpose.NHAP_TRACH) "Tuổi nên tạm tránh vào nhà đầu tiên" else "Tuổi nên tạm tránh đứng lễ"

    /** Ngày đã chọn có điều nên tránh (xung tuổi gia chủ, ngày kỵ của việc). */
    fun dayNote(p: Plan): String? = p.dayAvoid?.let {
        "Ngày này nên tránh cho việc ${HouseYears.work(p.purpose).let { w -> if (w == "làm nhà") "động thổ" else w }}: ${it.replaceFirstChar { c -> c.lowercase() }}. " +
            "Lịch giờ vẫn chọn giờ không xung; nên chọn ngày khác hoặc hỏi thêm người xem ngày."
    }

    const val CUSTOM = "Theo lệ phổ biến, tùy vùng. Mỗi giờ dài 2 tiếng, làm lễ trong giờ là được."

    /** Người đứng lễ thay gia chủ (CN-c, thẻ ngày đã ghim). */
    const val LEADER_WHO = "Người đứng lễ thường là nam, khoảng 30–70 tuổi mụ, tùy nhà."

    /**
     * Mức của ngày đã ghim theo cách chấm đang dùng (CN-c): đổi người đứng lễ thì thẻ đầu màn đổi mức ngay, kèm ngày tốt hơn sớm nhất
     * cùng năm nếu có. [p]: kế hoạch đang hiện (đã theo người đứng lễ); null khi ngày ngoài kế hoạch.
     * [aged]: đã có tuổi gia chủ; chưa có thì ghi "chấm chung, chưa xét tuổi" (CN-f), không nói "theo tuổi gia chủ".
     */
    fun pinnedLine(p: PickPlan, jd: Int, avoid7: Boolean, aged: Boolean = true): String? {
        val d = p.days.firstOrNull { it.jd == jd } ?: return null
        val by = d.leader?.let { "chấm theo tuổi ${CanChiCalculator.year(it).label} $it, người đứng lễ" }
            ?: if (aged) "chấm theo tuổi gia chủ" else "chấm chung, chưa xét tuổi"
        val v = verdictOf(d).first.let { if (p.profile.tier == Picks.Tier.MAJOR && it == "Dùng được") "Bình thường" else it }
        val tag = d.yearTag?.let { if (d.leader != null) "; $it của người đứng lễ" else "; gia chủ phạm năm, cần mượn tuổi" } ?: ""
        val better = p.days.filter { it.ageYear == d.ageYear && it.good && !it.yearBad && Picks.visible(it, avoid7) && it.grade.ordinal > d.grade.ordinal }
            .minByOrNull { it.jd }
        return "Mức ngày này: $v ($by$tag)." + (better?.let { b -> " Ngày ${b.grade.label} sớm nhất cùng năm: ${WeddingSchedule.dateText(b.jd)}." } ?: "")
    }

    fun noHours(p: Plan): String = "Ngày này không có giờ hoàng đạo${if (p.owner != null || p.leader != null) " hợp tuổi gia chủ" else ""} trong khung ${Picks.profile(p.purpose).windowText}. Nên chọn ngày khác hoặc hỏi thêm người xem ngày."

    /** Các dòng cho phiếu ngày: ngày, giờ, hướng, người đứng lễ, tuổi tạm tránh. */
    fun slipLines(p: Plan): List<DaySlip.Line> = buildList {
        add(DaySlip.Line(if (p.purpose == Purpose.NHAP_TRACH) "Ngày nhập trạch" else "Ngày động thổ", "${WeddingSchedule.dateText(p.jd)} (${lunarWords(DayCalculator.of(p.jd).lunar)})"))
        dayNote(p)?.let { add(DaySlip.Line("Lưu ý", it)) }
        val st = steps(p)
        if (st.isEmpty()) add(DaySlip.Line("Giờ", noHours(p)))
        st.forEach { s -> add(DaySlip.Line(s.title, s.clock ?: s.todo.orEmpty())) }
        if (st.isNotEmpty()) avoidText(p)?.let { add(DaySlip.Line(avoidTitle(p), it)) }
    }

    /** Bản chữ (mẫu đầu ra, kiểm thử). */
    fun text(p: Plan): String = buildString {
        appendLine(heading(p.purpose))
        appendLine("  ${WeddingSchedule.dateText(p.jd)} (${lunarWords(DayCalculator.of(p.jd).lunar)}), ngày ${DayCalculator.of(p.jd).canChiDay.label}")
        dayNote(p)?.let { appendLine("  $it") }
        val st = steps(p)
        if (st.isEmpty()) appendLine("  ${noHours(p)}")
        st.forEach { s ->
            appendLine("  ${s.title}" + (s.clock?.let { ": $it" } ?: ""))
            appendLine("    ${s.why}")
            s.todo?.let { appendLine("    $it") }
        }
        if (st.isNotEmpty()) avoidText(p)?.let { appendLine("  ${avoidTitle(p)}"); appendLine("    $it") }
        appendLine("  $CUSTOM")
    }.replace("⁠", "")
}
