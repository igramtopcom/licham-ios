package com.rvn.licham.core.pick

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.DayInfo
import com.rvn.licham.core.day.HoangDao
import com.rvn.licham.core.day.TabooDay
import com.rvn.licham.core.day.Traditions
import com.rvn.licham.core.day.XuatHanhDirections
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.PurposeRules

/**
 * Lịch giờ trong ngày cưới đã chọn (PLAN-8-DIEM CN4): giờ nhà trai xuất phát, giờ đón dâu (lễ gia tiên nhà gái), giờ cô dâu
 * vào nhà trai (lễ gia tiên nhà trai), hướng xuất hành, tuổi nên tạm tránh lúc cô dâu vào cửa. Phần của bản đầy đủ (thẻ Lịch cả đám).
 *
 * Căn cứ (docs/design/cham-diem-v2/research/hoa_giai_cuoi.md):
 * - **Giờ hoàng đạo** cho mọi mốc: Phan Kế Bính, Việt Nam phong tục, mục Giá thú, "phải chọn giờ hoàng đạo mới đi";
 *   Hiệp Kỷ quyển 10 chỉ giờ hắc đạo mới kỵ mọi việc. Bỏ giờ lục xung hoặc tự hình với tuổi hai người ([Picks.hours]).
 * - **Hợp tuổi**: ưu tiên giờ tam hợp, lục hợp với tuổi hai người; giờ vào cửa ưu tiên hợp tuổi cô dâu. Ngày xung nhẹ một người
 *   (mục 3, dòng 20) thì giờ đón dâu, vào cửa ưu tiên hợp tuổi người đó. Ngày trùng tuổi thì giờ đón dâu theo giờ tam hợp đã gợi ý
 *   ở danh sách ngày ([PickDay.tamHopFor]), để hai chỗ nói giống nhau.
 * - **Khung thường dùng** 7h–13h cho đón dâu (Thìn, Tỵ, Ngọ), như danh sách ngày; không có thì giờ hoàng đạo hợp tuổi gần khung nhất
 *   trong 3h–19h (CN-h, [Picks.outsideHours]: Mão, Mùi, rồi Dần, Thân, rồi Dậu).
 *   Cô dâu vào nhà trai ở giờ tốt kế tiếp, muộn nhất giờ Mùi (13h–15h); không có thì cùng giờ đón dâu (nhà gần).
 *   Xuất phát ở giờ hoàng đạo trước giờ đón dâu (trong 2 giờ liền trước, sớm nhất giờ Mão 5h–7h); ưu tiên giờ cũng tốt theo Lý Thuần Phong.
 * - **Hướng xuất hành**: Hỷ Thần của ngày (thần vui mừng, hợp việc cưới); trùng hướng Hạc Thần thì theo Tài Thần, như màn Chi tiết ngày.
 * - **Tuổi tạm tránh** lúc cô dâu vào cửa (Phan Kế Bính: mẹ chồng tránh đi một lúc; Hiệp Kỷ quyển 35 ghi cùng tục): tuổi xung ngày theo
 *   đúng dòng "Tuổi xung" của màn Chi tiết ngày ([Traditions.ageConflict]), và tuổi lục xung với giờ vào cửa. Nói nhẹ, "nếu nhà để ý".
 * - **Giờ Nhật Phá** (chi giờ lục xung chi ngày): không bao giờ gợi ý (CN-d, [Picks.hours] đã bỏ, như mọi việc khác). Không còn
 *   giờ nào thì không có lịch giờ, ghi rõ giờ đã bỏ ([Plan.phaOnly]).
 * - **Nhà xa** (CN-b3): không có giờ đi liền trước giờ đón dâu thì gợi ý giờ hoàng đạo sớm hơn, từ giờ Dần (3h); cô dâu không vào
 *   cửa kịp trước 15h thì gợi ý giờ hoàng đạo buổi chiều đến hết giờ Dậu (19h). Vẫn ghi "tùy đường xa gần".
 * - **Chủ hôn** (CN-b3, tùy chọn): tuổi bố mẹ hai bên. Bố mẹ chú rể tuổi xung ngày (lục xung hoặc bảng tuổi xung) hoặc lục xung giờ
 *   vào cửa thì tạm ra ngoài lúc cô dâu vào cửa (Phan Kế Bính: mẹ chồng tránh đi một lúc). Bố mẹ cô dâu chỉ ghi chú. Không loại ngày.
 */
object WeddingHours {
    /** Bố hoặc mẹ của chú rể, cô dâu (chủ hôn). [role]: "Bố chú rể", "Mẹ cô dâu"… */
    data class Parent(val role: String, val year: Int) {
        val groomSide: Boolean get() = role.endsWith("chú rể")
        val label: String get() = "${role} ${CanChiCalculator.year(year).label} $year"
    }

    val PARENT_ROLES = listOf("Bố chú rể", "Mẹ chú rể", "Bố cô dâu", "Mẹ cô dâu")
    private val FETCH_WINDOW = listOf(Chi.THIN, Chi.TI, Chi.NGO)
    /** Giờ ban ngày có thể làm lễ: Mão (5h) đến hết Mùi (15h). */
    private val DAY_RANGE = Chi.MAO.ordinal..Chi.MUI.ordinal

    /** Một tuổi hợp với giờ: ("tam hợp" / "lục hợp", vai). */
    data class Hop(val relation: String, val role: String, val chi: Chi)

    data class Plan(
        val jd: Int,
        val dayChi: Chi,
        val depart: Chi?,
        /** Tên giờ Lý Thuần Phong tốt của giờ xuất phát ("Đại An"…); null nếu không tốt. */
        val departLtp: String?,
        val fetch: Chi?,
        /** Giờ đón dâu ngoài khung 7h–13h. */
        val fetchOutside: Boolean,
        /** Ngày trùng tuổi: giờ đón dâu là giờ tam hợp với tuổi này. */
        val tamHopFor: Chi?,
        /** Giờ cô dâu vào nhà trai; bằng [fetch] khi sau giờ đón dâu không còn giờ tốt đến 15h. */
        val enter: Chi?,
        val hy: String,
        val tai: String,
        val hac: String?,
        /** Tuổi xung ngày (dòng "Tuổi xung" của ngày), trừ cô dâu, chú rể: "Mậu Ngọ (1978)". */
        val avoidDay: List<String>,
        /** Chi lục xung với giờ vào cửa. */
        val avoidHour: Chi?,
        /** Ngày xung tuổi nặng (lục xung nặng hoặc có trong bảng tuổi xung): "cô dâu (Mậu Ngọ)". */
        val heavy: List<String>,
        /** Vai bị ngày xung nhẹ ("chú rể"). */
        val light: List<String>,
        val nguyetKy: Boolean,
        val fetchHops: List<Hop>,
        val enterHops: List<Hop>,
        val departHops: List<Hop>,
        /** Xuất phát cùng giờ đón dâu: vì sao không đi giờ liền trước ("Giờ Mão trước đó là giờ hắc đạo"); null nếu trước 5h. */
        val prevNote: String? = null,
        /** Nhà xa: giờ hoàng đạo sớm hơn để xuất phát (từ giờ Dần), khi không có giờ đi liền trước. */
        val farDepart: Chi? = null,
        /** Nhà xa: giờ vào cửa buổi chiều (đến hết giờ Dậu), khi sau giờ đón dâu không còn giờ tốt đến 15h. */
        val farEnter: Chi? = null,
        val farEnterHops: List<Hop> = emptyList(),
        /** Không có giờ đón dâu: giờ hợp tuổi duy nhất từ 3h đến 19h là giờ Nhật Phá này, đã bỏ (CN-d, CN-h). */
        val phaOnly: Chi? = null,
        /** Tuổi bố mẹ hai bên đã nhập. */
        val parents: List<Parent> = emptyList(),
        /** Giờ trong khung 7h–13h chỉ còn giờ Nhật Phá này nên đón dâu ở giờ ngoài khung (CN-c). */
        val phaSkipped: Chi? = null,
        /** Cô dâu vào cửa cùng giờ đón dâu: giờ hoàng đạo hợp tuổi kế tiếp sau giờ đón dâu (đến hết giờ Dậu); null nếu không có. */
        val laterFirst: Chi? = null,
        /** Có người tuổi xung ngày quá già (trên 80) hoặc quá nhỏ (dưới 6) đã bỏ khỏi danh sách tạm tránh. */
        val avoidOld: Boolean = false,
    ) {
        val sameHour: Boolean get() = enter != null && enter == fetch
        val departSame: Boolean get() = depart != null && depart == fetch
    }

    private fun lucXung(a: Chi, b: Chi) = (a.ordinal - b.ordinal).mod(12) == 6

    /** Quan hệ hợp của giờ [h] với chi tuổi [c]: "tam hợp", "lục hợp" hoặc null. */
    fun hop(h: Chi, c: Chi): String? = when {
        (h.ordinal - c.ordinal).mod(12) in setOf(4, 8) -> "tam hợp"
        (h.ordinal + c.ordinal).mod(12) == 1 -> "lục hợp"
        else -> null
    }

    private fun hops(h: Chi, persons: List<Person>): List<Hop> = persons.mapNotNull { p ->
        val c = CanChiCalculator.year(p.year).chi
        hop(h, c)?.let { Hop(it, p.role.lowercase(), c) }
    }

    private fun range(from: Int, to: Int): List<Chi> = Chi.entries.filter { it.ordinal in from..to }

    fun plan(jd: Int, persons: List<Person>, parents: List<Parent> = emptyList()): Plan {
        val info = DayCalculator.of(jd)
        val prof = Picks.profile(Purpose.CUOI_HOI)
        val years = persons.map { it.year }
        val day = Picks.day(info, Purpose.CUOI_HOI, prof, persons, 0, null)
        val dayChi = info.canChiDay.chi
        val heavyP = persons.filter { PurposeRules.heavyClash(info, it.year) || PurposeRules.tableClash(info, it.year) }
        val lightP = persons.filter { p -> p !in heavyP && lucXung(dayChi, CanChiCalculator.year(p.year).chi) }
        val bride = persons.firstOrNull { it.role == "Cô dâu" }
        // Trọng số hợp tuổi: người bị ngày xung nhẹ được ưu tiên (giờ phải hợp tuổi người đó).
        fun weight(p: Person, enter: Boolean) = (if (p in lightP) 3 else 1) + (if (enter && p == bride) 1 else 0)
        fun score(h: Chi, enter: Boolean) = persons.sumOf { p -> if (hop(h, CanChiCalculator.year(p.year).chi) != null) weight(p, enter) else 0 }

        val inWindow = Picks.hours(info, prof, years)
        val outside = Picks.outsideHours(info, prof, years)
        // Ngày trùng tuổi: giờ tam hợp đã gợi ý ở danh sách ngày, chỉ lấy giờ ban ngày.
        val tamHop = day.hours.filter { day.tamHopFor != null && it.ordinal in DAY_RANGE }
        // [Picks.hours] đã bỏ giờ Nhật Phá (CN-d); lọc lại cho chắc ở mọi mốc.
        fun nonPha(hs: List<Chi>) = Picks.dropNhatPha(hs, dayChi)
        // Trong khung 7h–13h không còn giờ thì đón dâu ở giờ hoàng đạo gần nhất ngoài khung, như danh sách ngày ([Picks.day]).
        val fetchCands = nonPha(if (tamHop.isNotEmpty()) tamHop else inWindow.ifEmpty { outside })
        val phaIn = Picks.phaHours(info, prof, years)
        val phaSkipped = phaIn.firstOrNull()?.takeIf { tamHop.isEmpty() && inWindow.isEmpty() && outside.isNotEmpty() }
        val phaOnly = (phaIn + Picks.phaHours(info, prof.copy(window = Picks.outsideWindow(prof)), years)).firstOrNull()
            ?.takeIf { fetchCands.isEmpty() }

        data class Pick(val fetch: Chi, val enter: Chi?, val depart: Chi?, val total: Int)
        val picks = fetchCands.map { f ->
            val enter = nonPha(Picks.hours(info, prof.copy(window = range(f.ordinal + 1, Chi.MUI.ordinal)), years))
                // Ưu tiên giờ hợp tuổi nhưng không để cô dâu chờ quá trưa: giờ đến Ngọ được cộng thêm, cùng điểm lấy giờ sớm.
                .maxWithOrNull(compareBy<Chi> { score(it, true) + if (it.ordinal <= Chi.NGO.ordinal) 2 else 0 }.thenBy { -it.ordinal })
            // Xuất phát sớm nhất 2 giờ (4 tiếng) trước giờ đón dâu và không trước 5h; xa hơn thì đi cùng giờ đón dâu.
            val departs = nonPha(Picks.hours(info, prof.copy(window = range(maxOf(Chi.MAO.ordinal, f.ordinal - 2), f.ordinal - 1)), years))
            val ltp = Traditions.lyThuanPhong(info.lunar)
            // Xuất phát: giờ ngay trước giờ đón dâu, ưu tiên giờ cũng tốt theo Lý Thuần Phong.
            val depart = departs.maxWithOrNull(compareBy<Chi> { ltp[it.ordinal].good }.thenBy { it.ordinal })
            val total = (if (enter != null) 10 else 0) + (if (depart != null) 2 else 0) + (if (f in FETCH_WINDOW) 3 else 0) +
                score(f, false) + (enter?.let { score(it, true) } ?: 0)
            Pick(f, enter, depart, total)
        }
        // Cùng tổng điểm: giờ đón dâu sớm hơn (còn chỗ cho giờ vào cửa, khách kịp tiệc trưa).
        val best = picks.maxWithOrNull(compareBy<Pick> { it.total }.thenBy { -it.fetch.ordinal })
        val fetch = best?.fetch
        val enter = best?.let { it.enter ?: it.fetch }
        val depart = best?.let { it.depart ?: it.fetch }
        val ltpName = depart?.let { d -> Traditions.lyThuanPhong(info.lunar)[d.ordinal].takeIf { it.good }?.lore?.name }
        // Không có giờ đi riêng: nói vì sao giờ liền trước không dùng được (riêng theo ngày và tuổi).
        val prevNote = fetch?.takeIf { best?.depart == null && it.ordinal - 1 >= Chi.MAO.ordinal }?.let { f ->
            val prev = Chi.of(f.ordinal - 1)
            val clashP = persons.firstOrNull { lucXung(prev, CanChiCalculator.year(it.year).chi) }
            val selfP = persons.firstOrNull { CanChiCalculator.year(it.year).chi == prev && prev in setOf(Chi.THIN, Chi.NGO, Chi.DAU, Chi.HOI) }
            when {
                prev !in info.gioHoangDao -> "Giờ ${prev.label} trước đó là giờ hắc đạo"
                clashP != null -> "Giờ ${prev.label} trước đó xung tuổi ${clashP.role.lowercase()} (${CanChiCalculator.year(clashP.year).chi.label})"
                selfP != null -> "Giờ ${prev.label} trước đó trùng tuổi ${selfP.role.lowercase()}"
                else -> null
            }
        }

        val coupleLabels = persons.map { CanChiCalculator.year(it.year).label }.toSet()
        val solarYear = LunarCalendar.jdToDate(jd).year
        // Tuổi tạm tránh (CN-c): chỉ nêu năm sinh người từ 6 đến 80 tuổi; cụ cao tuổi, trẻ nhỏ cùng tuổi không phải ra ngoài.
        var avoidOld = false
        val avoidDay = Traditions.ageConflict(info.canChiDay).split(',').map { it.trim() }.filter { it.isNotEmpty() && it !in coupleLabels }
            .mapNotNull { label ->
                val all = (solarYear - 95..solarYear).filter { CanChiCalculator.year(it).label == label }
                val ys = all.filter { solarYear - it in AVOID_AGES }
                if (ys.size < all.size) avoidOld = true
                when {
                    all.isEmpty() -> label
                    ys.isEmpty() -> null
                    else -> "$label (${ys.joinToString(", ")})"
                }
            }
        val avoidHour = enter?.let { Chi.of(it.ordinal + 6) }
        // Nhà xa: giờ đi sớm hơn (giờ hoàng đạo gần giờ đón dâu nhất, từ giờ Dần) và giờ vào cửa buổi chiều (hợp tuổi cô dâu trước).
        val farDepart = fetch?.takeIf { best?.depart == null && it.ordinal - 1 > Chi.DAN.ordinal }?.let { f ->
            nonPha(Picks.hours(info, prof.copy(window = range(Chi.DAN.ordinal, f.ordinal - 1)), years)).lastOrNull()
        }
        val farEnter = fetch?.takeIf { best?.enter == null }?.let {
            nonPha(Picks.hours(info, prof.copy(window = range(Chi.THAN.ordinal, Chi.DAU.ordinal)), years))
                .maxWithOrNull(compareBy<Chi> { score(it, true) }.thenBy { -it.ordinal })
        }
        // Giờ hợp tuổi sớm nhất sau giờ đón dâu, để câu "đến …h không còn giờ" nói đúng giờ (CN-c: giờ Thân xung tuổi Dần thì là 17h).
        val laterFirst = fetch?.takeIf { best?.enter == null }?.let { f ->
            nonPha(Picks.hours(info, prof.copy(window = range(f.ordinal + 1, Chi.DAU.ordinal)), years)).firstOrNull()
        }

        return Plan(
            jd = jd, dayChi = dayChi, depart = depart, departLtp = ltpName,
            fetch = fetch, fetchOutside = fetch != null && fetch !in FETCH_WINDOW, tamHopFor = day.tamHopFor.takeIf { tamHop.isNotEmpty() && fetch in tamHop },
            enter = enter,
            hy = XuatHanhDirections.hyThan(info.canChiDay.can), tai = XuatHanhDirections.taiThan(info.canChiDay.can).direction,
            hac = XuatHanhDirections.hacThan(info.canChiDay),
            avoidDay = avoidDay, avoidHour = avoidHour,
            heavy = heavyP.map { "${it.role.lowercase()} (${CanChiCalculator.year(it.year).label})" },
            light = lightP.map { it.role.lowercase() },
            nguyetKy = TabooDay.NGUYET_KY in info.taboos,
            fetchHops = fetch?.let { hops(it, persons) }.orEmpty(),
            enterHops = enter?.let { hops(it, persons) }.orEmpty(),
            departHops = depart?.let { hops(it, persons) }.orEmpty(),
            prevNote = prevNote,
            farDepart = farDepart, farEnter = farEnter, farEnterHops = farEnter?.let { hops(it, persons) }.orEmpty(),
            phaOnly = phaOnly,
            parents = parents,
            phaSkipped = phaSkipped.takeIf { fetch != null && fetch !in FETCH_WINDOW }, laterFirst = laterFirst, avoidOld = avoidOld,
        )
    }

    /** Tuổi (năm dương) được nêu trong danh sách tạm tránh lúc cô dâu vào cửa. */
    private val AVOID_AGES = 6..80

    /** Một người (bố mẹ hai bên) có vướng ngày, giờ vào cửa không: lý do ngắn, null nếu không. */
    private fun parentIssue(p: Plan, par: Parent): String? {
        val info = DayCalculator.of(p.jd)
        val a = CanChiCalculator.year(par.year)
        return when {
            lucXung(p.dayChi, a.chi) -> "ngày ${p.dayChi.label} xung tuổi ${a.chi.label}"
            PurposeRules.tableClash(info, par.year) -> tableClashText(info.canChiDay, par.year, "").let { t ->
                if (t.startsWith("Khắc")) "ngày ${info.canChiDay.label} khắc tuổi ${a.label}" else "tuổi ${a.label} khắc ngày ${info.canChiDay.label}"
            }
            par.groomSide && p.enter != null && lucXung(p.enter, a.chi) -> "giờ ${p.enter.label} lúc vào cửa xung tuổi ${a.chi.label}"
            else -> null
        }
    }

    /**
     * Dòng cho từng người bố mẹ đã nhập: nói thẳng có cần tạm tránh không. Bố và mẹ cùng một bên đều vướng thì gộp một dòng (CN-c),
     * kèm cách nhiều nhà làm (Hiệp Kỷ quyển 35: bố mẹ chồng tạm ra ngoài, đợi cô dâu vào rồi mới về).
     */
    fun parentLines(p: Plan): List<String> {
        val issues = p.parents.map { it to parentIssue(p, it) }
        val done = mutableSetOf<Parent>()
        return issues.mapNotNull { (par, why) ->
            if (par in done) return@mapNotNull null
            val mate = issues.firstOrNull { (o, w) -> o != par && o.groomSide == par.groomSide && w != null }?.takeIf { why != null }
            if (mate != null) {
                done += mate.first
                val both = "${par.label} và ${mate.first.label.replaceFirstChar { it.lowercase() }}"
                val whys = "${par.role.substringBefore(' ').lowercase()}: $why; ${mate.first.role.substringBefore(' ').lowercase()}: ${mate.second}"
                return@mapNotNull if (par.groomSide) "$both đều nên tạm ra ngoài lúc cô dâu vào cửa ($whys). Nhiều nhà để bố mẹ ngồi phòng bên, cô dâu vào rồi mới ra nhận lễ."
                else "$both: $whys. Không phải đổi ngày; nhà để ý thì hỏi thêm người lớn."
            }
            when {
                why == null && par.groomSide -> "${par.label}: không cần tránh."
                why == null -> "${par.label}: không vướng ngày giờ này."
                par.groomSide -> "${par.label}: nên tạm ra ngoài lúc cô dâu vào cửa ($why), rồi vào chào sau."
                else -> "${par.label}: $why. Không phải đổi ngày; nhà để ý thì hỏi thêm người lớn."
            }
        }
    }

    /** Ngày cưới xung tuổi chủ hôn: ghi chú nhẹ (không loại ngày). */
    fun parentDayNote(p: Plan): String? {
        val info = DayCalculator.of(p.jd)
        val hit = p.parents.filter { par -> lucXung(p.dayChi, CanChiCalculator.year(par.year).chi) || PurposeRules.tableClash(info, par.year) }
        if (hit.isEmpty()) return null
        return "Ngày này xung tuổi ${hit.joinToString(", ") { "${it.role.lowercase()} (${CanChiCalculator.year(it.year).label})" }}. " +
            "App không loại ngày vì lệ phổ biến chỉ xét tuổi cô dâu, chú rể; cách làm ở dòng bố mẹ hai bên."
    }

    // ───────── Chữ (dùng chung giao diện và mẫu đầu ra) ─────────

    /** Một mốc: tên việc, giờ đồng hồ, căn cứ, việc làm. */
    data class Step(val title: String, val clock: String?, val why: String, val todo: String?)

    private fun deity(dayChi: Chi, h: Chi): String? = HoangDao.ofHour(dayChi, h).takeIf { it.classicalGood }?.name

    /** "Giờ hoàng đạo Kim Quỹ · tam hợp tuổi cô dâu (Dậu)". */
    private fun why(p: Plan, h: Chi, hs: List<Hop>, prefer: List<String>): String = buildList {
        add(deity(p.dayChi, h)?.let { "Giờ hoàng đạo $it" } ?: "Giờ ${h.label}")
        // Nêu người hợp theo thứ tự ưu tiên của mốc (cô dâu trước ở giờ vào cửa).
        hs.sortedBy { hop -> prefer.indexOf(hop.role).let { if (it < 0) 9 else it } }.forEach { add("${it.relation} tuổi ${it.role} (${it.chi.label})") }
    }.joinToString(" · ")

    fun steps(p: Plan): List<Step> {
        val fetch = p.fetch ?: return emptyList()
        val enter = p.enter ?: fetch
        val depart = p.depart ?: fetch
        val out = mutableListOf<Step>()

        // 1. Nhà trai xuất phát.
        val ltp = p.departLtp?.let { ", cũng là giờ $it theo Lý Thuần Phong" } ?: ""
        val departWhy = if (p.departSame) "Cùng giờ đón dâu$ltp" else why(p, depart, p.departHops, listOf("chú rể", "cô dâu")) + ltp
        val departTodo = buildList {
            when {
                p.departSame -> {
                    add("Nhà gần thì đi ngay đầu giờ, khoảng ${(fetch.ordinal * 2 + 23) % 24}h.")
                    p.prevNote?.let { add("$it.") }
                    val far = p.farDepart
                    add(
                        if (far != null) "Nhà gái ở xa thì xuất phát ${clockHours(listOf(far))}, " +
                            (deity(p.dayChi, far)?.let { "giờ hoàng đạo $it, " } ?: "") + "không xung tuổi hai người; tùy đường xa gần, đến sớm thì nghỉ chân chờ giờ."
                        else "Trước giờ đón dâu không còn giờ tốt nào khác hợp tuổi cô dâu, chú rể. Nhà gái ở xa thì cứ đi sớm, đến nơi nghỉ chân chờ giờ, tùy đường xa gần.",
                    )
                }
                fetch.ordinal - depart.ordinal == 1 -> add("Khởi hành trong giờ này để đến nhà gái đúng giờ đón dâu.")
                else -> add("Nhà gái ở xa thì khởi hành giờ này; nhà gần có thể đi ngay đầu giờ đón dâu (${hr(fetch)}).")
            }
            if (p.nguyetKy) add("Ngày Nguyệt Kỵ nên đi sớm cho thong thả.")
        }.joinToString(" ")
        out += Step("Nhà trai xuất phát", clockHours(listOf(depart)), departWhy, departTodo)

        // 2. Hướng xuất hành.
        val hyBad = p.hac != null && XuatHanhDirections.sameDirection(p.hy, p.hac)
        val taiBad = p.hac != null && XuatHanhDirections.sameDirection(p.tai, p.hac)
        if (hyBad && taiBad) {
            // Hiếm (ngày Tân Mùi): Hỷ Thần, Tài Thần cùng ở hướng Hạc Thần. Không gợi ý hướng nào, chỉ nói hướng nên tránh.
            out += Step(
                "Hướng xuất hành: tránh ${p.hac}", null,
                "Ngày này Hỷ Thần, Tài Thần đều ở ${p.hac}, trùng hướng Hạc Thần.",
                "Không cần theo hướng nào; chỉ nên tránh ra cửa đi thẳng hướng ${p.hac}.",
            )
        } else {
            val dir = if (hyBad) p.tai else p.hy
            val dirWhy = (if (hyBad) "Hỷ Thần ngày này trùng hướng Hạc Thần, nên theo hướng Tài Thần" else "Hướng Hỷ Thần, thần vui mừng của ngày") +
                (if (p.hac != null) ". Tránh ra cửa đi thẳng hướng ${p.hac} (Hạc Thần, hướng thần dữ của ngày)" else "")
            out += Step(
                "Hướng xuất hành: $dir", null, "$dirWhy.",
                "Đường đi khác hướng thì tùy nhà, có nơi ra cửa đi về hướng $dir một đoạn ngắn rồi mới rẽ.",
            )
        }

        // 3. Đón dâu, lễ gia tiên nhà gái.
        val fetchWhy = buildList {
            add(why(p, fetch, p.fetchHops, p.light + listOf("cô dâu", "chú rể")))
            if (p.tamHopFor != null) add("ngày trùng tuổi ${p.tamHopFor.label} nên chọn giờ tam hợp")
            p.light.forEach { r ->
                add(if (p.fetchHops.any { it.role == r }) "ngày xung nhẹ tuổi $r nên chọn giờ hợp tuổi $r" else "ngày xung nhẹ tuổi $r, chưa có giờ hợp tuổi $r nên chọn giờ không xung")
            }
            if (p.fetchHops.isEmpty() && p.tamHopFor == null && p.light.isEmpty()) add("không xung tuổi hai người")
            if (p.fetchOutside) add(
                (if (fetch.ordinal < Chi.THIN.ordinal) "sớm hơn thường lệ" else "muộn hơn thường lệ") + when {
                    p.tamHopFor != null -> ""
                    p.phaSkipped != null -> ", vì giờ ${p.phaSkipped.label} trong khung 7h–13h xung với ngày (Nhật Phá), có nơi kiêng"
                    else -> ", vì 7h–13h không có giờ hợp"
                },
            )
        }.joinToString(" · ")
        out += Step(
            "Đón dâu, lễ gia tiên nhà gái", clockHours(listOf(fetch)), fetchWhy,
            "Nhà trai đến đón dâu; cô dâu, chú rể thắp hương gia tiên nhà gái trong giờ này.",
        )

        // 4. Cô dâu vào nhà trai, lễ gia tiên nhà trai.
        val enterWhy = buildList {
            add(why(p, enter, p.enterHops, listOf("cô dâu") + p.light + listOf("chú rể")))
            if (p.sameHour) add("cùng giờ đón dâu")
            else if (p.enterHops.isEmpty()) add("giờ tốt kế tiếp, không xung tuổi hai người")
        }.joinToString(" · ")
        val enterTodo = if (p.sameHour) {
            // Giờ kế tiếp hợp tuổi (vd giờ Dậu 17h khi giờ Thân xung tuổi Dần): nói đúng mốc, không nói chung "đến 15h".
            val until = p.laterFirst?.let { (it.ordinal * 2 + 23) % 24 } ?: 19
            "Từ sau giờ đón dâu đến ${until}h không còn giờ hoàng đạo hợp tuổi: nhà gần thì đưa dâu về ngay trong giờ này; " + (
                p.farEnter?.let { fe ->
                    val hop = p.farEnterHops.sortedBy { if (it.role == "cô dâu") 0 else 1 }.firstOrNull()
                    "nhà xa thì cô dâu vào cửa ${clockHours(listOf(fe))}" + (deity(p.dayChi, fe)?.let { ", giờ hoàng đạo $it" } ?: "") +
                        (hop?.let { ", ${it.relation} tuổi ${it.role}" } ?: "") + ", tùy đường xa gần."
                } ?: "nhà xa thì đưa dâu về sớm nhất có thể, tùy đường xa gần."
                )
        } else "Cô dâu bước qua cửa trong giờ này, rồi cùng chú rể thắp hương gia tiên nhà trai."
        out += Step("Cô dâu vào nhà trai, lễ gia tiên nhà trai", clockHours(listOf(enter)), enterWhy, enterTodo)
        return out
    }

    /** Tuổi nên tạm tránh lúc cô dâu vào cửa; null khi không có tuổi nào. */
    fun avoidText(p: Plan): String? {
        val parts = buildList {
            if (p.avoidDay.isNotEmpty()) add("người tuổi ${p.avoidDay.joinToString(", ")} (${avoidDayWord(p.dayChi, p.avoidDay)})")
            p.avoidHour?.let { add("người tuổi ${it.label} (xung giờ ${p.enter?.label})") }
        }
        if (parts.isEmpty()) return null
        return "Nếu nhà để ý: lúc cô dâu bước vào, ${parts.joinToString(" và ")} tạm ra ngoài một lát, rồi vào chào sau. Không phải kiêng cả ngày." +
            if (p.avoidOld) " Cụ cao tuổi, trẻ nhỏ cùng tuổi thì không phải ra ngoài." else ""
    }

    /** "xung ngày" khi mọi tuổi trong bảng lục xung chi ngày; "xung, khắc ngày" khi bảng có tuổi bị can khắc mà không lục xung. */
    fun avoidDayWord(dayChi: Chi, labels: List<String>): String =
        if (labels.all { l -> Chi.entries.any { c -> l.substringBefore(" (").endsWith(" ${c.label}") && lucXung(c, dayChi) } }) "xung ngày" else "xung, khắc ngày"

    /** Câu khi ngày cưới đã chọn xung tuổi một người (ngày vẫn hiện lịch giờ, giờ không xung). */
    fun dayNote(p: Plan): String? = p.heavy.takeIf { it.isNotEmpty() }?.let { h ->
        "Ngày này xung tuổi ${h.joinToString(", ")}. Lịch giờ chỉ chọn giờ không xung; nên hỏi thêm người lớn hoặc thầy xem ngày."
    }

    const val CUSTOM = "Giờ theo lệ phổ biến, tùy nhà và đường xa gần. Mỗi giờ dài 2 tiếng, làm lễ trong giờ là được."
    const val NO_HOURS = "Ngày này không có giờ hoàng đạo hợp tuổi hai người từ 3h đến 19h. Nên chọn ngày khác hoặc hỏi thêm người xem ngày."

    /** Ngày không có lịch giờ (CN-d): giờ hợp tuổi duy nhất là giờ Nhật Phá thì nói rõ app đã bỏ giờ đó. */
    fun noHours(p: Plan): String = p.phaOnly?.let { h ->
        "Ngày này chỉ còn giờ ${hr(h)} (${h.label}) hợp tuổi hai người, nhưng giờ đó xung với ngày (Nhật Phá) nên app không gợi ý. " +
            "Nên chọn ngày khác hoặc hỏi thêm người xem ngày."
    } ?: NO_HOURS

    /** Bản chữ của phần (mẫu đầu ra, kiểm thử). */
    fun text(p: Plan): String = buildString {
        appendLine("Lịch giờ ngày cưới")
        dayNote(p)?.let { appendLine("  $it") }
        val st = steps(p)
        if (st.isEmpty()) appendLine("  ${noHours(p)}")
        st.forEach { s ->
            appendLine("  ${s.title}" + (s.clock?.let { ": $it" } ?: ""))
            appendLine("    ${s.why}")
            s.todo?.let { appendLine("    $it") }
        }
        if (st.isNotEmpty()) avoidText(p)?.let { appendLine("  Tuổi nên tạm tránh lúc cô dâu vào cửa"); appendLine("    $it") }
        parentDayNote(p)?.let { appendLine("  $it") }
        parentLines(p).takeIf { it.isNotEmpty() }?.let { l -> appendLine("  Bố mẹ hai bên"); l.forEach { appendLine("    $it") } }
        appendLine("  $CUSTOM")
    }.replace("⁠", "")
}
