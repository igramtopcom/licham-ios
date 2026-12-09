package com.rvn.licham.core.day

import com.rvn.licham.core.calendar.Can
import com.rvn.licham.core.calendar.CanChi
import com.rvn.licham.core.calendar.Chi

/**
 * Chu kỳ 12 thần trực ngày và nhãn Hoàng đạo / Hắc đạo của ngày.
 *
 * Nhãn ngày theo lịch Việt phổ thông (xemlicham, bảng tra của đội, app 2.1.6; chủ sản phẩm chốt 23/11/2026):
 * chỉ 8 thần gắn nhãn — Hoàng đạo: Thanh Long, Minh Đường, Kim Đường, Ngọc Đường; Hắc đạo: Chu Tước, Bạch Hổ,
 * Huyền Vũ, Câu Trận. Ngày Kim Quỹ, Tư Mệnh, Thiên Hình, Thiên Lao là ngày thường (không chấm), dù sách gốc xếp
 * chúng vào 6 hoàng / 6 hắc; tính chất tốt xấu của 4 thần này vẫn hiện qua sao "… Hoàng/Hắc Đạo" của Ngọc Hạp.
 * Tra theo tháng âm; tháng nhuận dùng tháng chính. Giờ hoàng đạo vẫn đủ 6 giờ theo sách ([ofHour]).
 *
 * Nhãn thống nhất cả app (F-CTXH-a, 4/12/2026): "Hoàng đạo · X", "Hắc đạo · X", bốn thần không gắn nhãn "Ngày thường · X" kèm [note].
 * Không ghi "thần X trực" để khỏi lẫn với Thập nhị trực. Hiển thị "Câu Trận" (chủ sản phẩm chốt 16/11/2026).
 */
object HoangDao {
    enum class Kind { HOANG_DAO, HAC_DAO, THUONG }

    /** [classicalGood]: thuộc 6 thần Hoàng đạo của sách gốc (dùng cho giờ, và sao Ngọc Hạp). */
    data class Deity(val name: String, val kind: Kind, val classicalGood: Boolean) {
        val isHoangDao: Boolean get() = kind == Kind.HOANG_DAO
        val isHacDao: Boolean get() = kind == Kind.HAC_DAO

        /** "Hoàng đạo" / "Hắc đạo"; null với ngày thường. */
        val label: String? get() = when (kind) {
            Kind.HOANG_DAO -> "Hoàng đạo"
            Kind.HAC_DAO -> "Hắc đạo"
            Kind.THUONG -> null
        }

        /** Chữ trên chip: "Hoàng đạo · Thanh Long", "Hắc đạo · Bạch Hổ", ngày thường "Ngày thường · Kim Quỹ". */
        val chip: String get() = "${label ?: "Ngày thường"} · $name"

        /** Câu ngắn cho bốn thần không gắn nhãn: sách cổ xếp vào hoàng / hắc đạo, lịch phổ thông không tính; null với 8 thần có nhãn. */
        val note: String? get() = if (kind != Kind.THUONG) null
        else "Sách cổ xếp $name vào ${if (classicalGood) "hoàng đạo" else "hắc đạo"}, lịch phổ thông không tính; tùy nhà."
    }

    private val NAMES = listOf(
        "Thanh Long" to true, "Minh Đường" to true, "Thiên Hình" to false, "Chu Tước" to false,
        "Kim Quỹ" to true, "Kim Đường" to true, "Bạch Hổ" to false, "Ngọc Đường" to true,
        "Thiên Lao" to false, "Huyền Vũ" to false, "Tư Mệnh" to true, "Câu Trận" to false,
    )

    /** 4 thần lịch Việt phổ thông không gắn nhãn ngày. */
    val UNLABELED = setOf("Kim Quỹ", "Tư Mệnh", "Thiên Hình", "Thiên Lao")

    /** Vòng 12 thần trực ngày (nhãn theo lịch Việt phổ thông). */
    val CYCLE = NAMES.map { (n, good) ->
        Deity(n, if (n in UNLABELED) Kind.THUONG else if (good) Kind.HOANG_DAO else Kind.HAC_DAO, good)
    }

    /** Vòng 12 thần trực giờ: đủ 6 hoàng / 6 hắc như bảng giờ hoàng đạo. */
    private val HOUR_CYCLE = NAMES.map { (n, good) -> Deity(n, if (good) Kind.HOANG_DAO else Kind.HAC_DAO, good) }

    /** Chi khởi Thanh Long theo cặp tháng: 1&7 Tý, 2&8 Dần, 3&9 Thìn, 4&10 Ngọ, 5&11 Thân, 6&12 Tuất. */
    private fun startChi(lunarMonth: Int): Int = ((lunarMonth - 1) % 6) * 2

    fun of(lunarMonth: Int, dayChi: Chi): Deity = CYCLE[(dayChi.ordinal - startChi(lunarMonth)).mod(12)]

    /** Thần trực của ngày, tra theo tháng âm (chủ sản phẩm chốt 23/11/2026: theo lịch Việt phổ thông, thay C6 cho mục này). */
    fun of(day: DayInfo): Deity = of(day.lunar.month, day.canChiDay.chi)

    /**
     * Thần trực của một giờ: cùng vòng 12 thần, Thanh Long khởi theo chi ngày (Dần, Thân → Tý; Mão, Dậu → Dần; Thìn, Tuất → Thìn;
     * Tỵ, Hợi → Ngọ; Tý, Ngọ → Thân; Sửu, Mùi → Tuất). Khớp bảng giờ hoàng đạo theo chi ngày.
     */
    fun ofHour(dayChi: Chi, hourChi: Chi): Deity = HOUR_CYCLE[(hourChi.ordinal - (dayChi.ordinal - 2).mod(6) * 2).mod(12)]
}

/** Hướng xuất hành: Hỷ Thần, Tài Thần, Hạc Thần (hướng nên tránh). */
object XuatHanhDirections {
    /** Hỷ Thần theo can ngày (bảng của app 2.1.6, khớp quy tắc ngũ hợp). */
    fun hyThan(can: Can): String = when (can) {
        Can.GIAP, Can.KY -> "Đông Bắc"
        Can.AT, Can.CANH -> "Tây Bắc"
        Can.BINH, Can.TAN -> "Tây Nam"
        Can.DINH, Can.NHAM -> "Chính Nam"
        Can.MAU, Can.QUY -> "Đông Nam"
    }

    data class TaiThan(val direction: String)

    /**
     * Tài Thần theo can ngày — bảng của lịch vạn niên Việt phổ biến (quantrimang, xemlicham; trùng bảng app 2.1.6).
     * Chủ sản phẩm chốt 16/11/2026, thay quyết định O3 (tính theo ngũ hành). Có ngày Tài Thần trùng hướng Hạc Thần
     * (vd. Bính Thìn): giao diện khuyên đi hướng Hỷ Thần.
     */
    fun taiThan(can: Can): TaiThan = TaiThan(
        when (can) {
            Can.GIAP, Can.AT -> "Đông Nam"
            Can.BINH, Can.DINH -> "Chính Đông"
            Can.MAU -> "Chính Bắc"
            Can.KY -> "Chính Nam"
            Can.CANH, Can.TAN -> "Tây Nam"
            Can.NHAM -> "Chính Tây"
            Can.QUY -> "Tây Bắc"
        },
    )

    /** Hai cách ghi một hướng ("Chính Đông" / "Đông") là một. */
    fun sameDirection(a: String, b: String): Boolean = a.removePrefix("Chính ").trim() == b.removePrefix("Chính ").trim()

    private val HAC_GROUPS: List<Pair<String, List<String>>> = listOf(
        "Đông Bắc" to listOf("Kỷ Dậu", "Canh Tuất", "Tân Hợi", "Nhâm Tý", "Quý Sửu", "Giáp Dần"),
        "Chính Đông" to listOf("Ất Mão", "Bính Thìn", "Đinh Tỵ", "Mậu Ngọ", "Kỷ Mùi"),
        "Đông Nam" to listOf("Canh Thân", "Tân Dậu", "Nhâm Tuất", "Quý Hợi", "Giáp Tý", "Ất Sửu"),
        "Chính Nam" to listOf("Bính Dần", "Đinh Mão", "Mậu Thìn", "Kỷ Tỵ", "Canh Ngọ"),
        "Tây Nam" to listOf("Tân Mùi", "Nhâm Thân", "Quý Dậu", "Giáp Tuất", "Ất Hợi", "Bính Tý"),
        "Chính Tây" to listOf("Đinh Sửu", "Mậu Dần", "Kỷ Mão", "Canh Thìn", "Tân Tỵ"),
        "Tây Bắc" to listOf("Nhâm Ngọ", "Quý Mùi", "Giáp Thân", "Ất Dậu", "Bính Tuất", "Đinh Hợi"),
        "Chính Bắc" to listOf("Mậu Tý", "Kỷ Sửu", "Canh Dần", "Tân Mão", "Nhâm Thìn"),
    )
    private val HAC: Map<String, String> = HAC_GROUPS.flatMap { (dir, days) -> days.map { it to dir } }.toMap()

    /** Hạc Thần theo can chi ngày; null = 16 ngày Hạc Thần "lên trời", không phải tránh hướng nào. */
    fun hacThan(day: CanChi): String? = HAC[day.label]

    /**
     * Hướng của một ngày đã gộp: [good] là hướng thần tốt không trùng Hạc Thần, gộp các thần cùng hướng ("Tây Nam" to [Hỷ Thần, Tài Thần]),
     * Hỷ Thần trước; [note] nói rõ khi thần tốt trùng hướng Hạc Thần (không còn câu vừa bảo tránh vừa bảo đi một hướng).
     */
    data class Dirs(val hy: String, val tai: String, val hac: String?, val good: List<Pair<String, List<String>>>, val note: String?) {
        /** Hướng nên đi (null khi mọi thần tốt cùng hướng Hạc Thần). */
        val go: String? get() = good.firstOrNull()?.first
        val goGods: List<String> get() = good.firstOrNull()?.second.orEmpty()
    }

    fun dirs(day: CanChi): Dirs {
        val hy = hyThan(day.can)
        val tai = taiThan(day.can).direction
        val hac = hacThan(day)
        fun clash(d: String) = hac != null && sameDirection(d, hac)
        val good = mutableListOf<Pair<String, MutableList<String>>>()
        listOf("Hỷ Thần" to hy, "Tài Thần" to tai).filter { !clash(it.second) }.forEach { (god, d) ->
            good.firstOrNull { sameDirection(it.first, d) }?.second?.add(god) ?: good.add(d to mutableListOf(god))
        }
        val note = when {
            clash(hy) && clash(tai) -> "Hỷ Thần, Tài Thần, Hạc Thần cùng ở $hac; tùy nhà, muốn cẩn thận thì chọn giờ hoàng đạo."
            clash(hy) -> "Hỷ Thần trùng hướng Hạc Thần (nên tránh): nên đi hướng $tai đón Tài Thần."
            clash(tai) -> "Tài Thần trùng hướng Hạc Thần (nên tránh): nên đi hướng $hy đón Hỷ Thần."
            else -> null
        }
        return Dirs(hy, tai, hac, good.map { it.first to it.second.toList() }, note)
    }
}

/**
 * Dòng "Nên đi" ở phần Xuất hành (F-CTXH-a): giờ vừa tốt theo bảng Lý Thuần Phong vừa là giờ hoàng đạo, trong khung ban ngày 5h–19h,
 * ghép với hướng thần tốt ([XuatHanhDirections.dirs]) và hướng Hạc Thần cần tránh. Xếp theo đúng mức hiển thị ở ô giờ
 * (TraditionTables: Đại An "Rất tốt", Tốc Hỷ "Tốt", Tiểu Cát "Khá"; soát F-XH-2). Tốc Hỷ của bảng Lý Thuần Phong lịch Việt là Lưu Liên
 * ở thứ tự Lục diệu (Đại An, Lưu Liên, Tốc Hỷ…), nên khi khuyên giờ Tốc Hỷ thì ghi kèm [note] "tùy nhà".
 */
object TravelAdvice {
    data class Hour(val chi: Chi, val ltp: String, val deity: String, val hoangDao: Boolean)

    /**
     * [hours]: tối đa 2 giờ, giờ nên chọn trước. [both]: các giờ này vừa tốt Lý Thuần Phong vừa hoàng đạo (false: không có giờ như vậy,
     * [hours] chỉ tốt theo Lý Thuần Phong). [allPast]: hôm nay các giờ tốt ban ngày đã qua. [endsIn]: số phút còn lại của giờ đang diễn ra
     * khi giờ đó có trong [hours] và còn dưới 30 phút (giờ ấy xếp sau giờ kế).
     */
    data class Advice(
        val hours: List<Hour>, val both: Boolean, val allPast: Boolean, val dirs: XuatHanhDirections.Dirs, val endsIn: Int? = null,
    ) {
        /** Không còn giờ nào để đi trong ngày (hết giờ đẹp, hoặc chỉ còn giờ đang diễn ra sắp hết). */
        val noTimeLeft: Boolean get() = allPast || hours.isEmpty() || (endsIn != null && hours.size == 1)
    }

    private val RANK = mapOf("Đại An" to 0, "Tốc Hỷ" to 1, "Tiểu Cát" to 2)
    private val DAYTIME = Chi.MAO.ordinal..Chi.DAU.ordinal

    /**
     * [from]: giờ hiện tại khi xem hôm nay (bỏ giờ đã qua); null khi xem ngày khác. [nowMinute]: phút trong ngày (0..1439) để biết giờ
     * đang diễn ra còn bao lâu.
     */
    fun of(day: DayInfo, from: Chi? = null, nowMinute: Int? = null): Advice {
        val good = Traditions.lyThuanPhong(day.lunar).filter { it.good && it.chi.ordinal in DAYTIME }
        val open = good.filter { from == null || it.chi.ordinal >= from.ordinal }
        val hd = day.gioHoangDao.toSet()
        val both = open.filter { it.chi in hd }
        val pool = both.ifEmpty { open }.sortedWith(compareBy({ RANK[it.lore.name] ?: 9 }, { it.chi.ordinal }))
        // Giờ đang diễn ra còn dưới 30 phút: ghi "còn N phút" và đưa giờ kế lên trước.
        val left = if (from != null && nowMinute != null && pool.any { it.chi == from }) minutesLeft(from, nowMinute).takeIf { it < 30 } else null
        val ordered = if (left != null) pool.filter { it.chi != from } + pool.filter { it.chi == from } else pool
        val pick = ordered.take(2)
        return Advice(
            pick.map { Hour(it.chi, it.lore.name, HoangDao.ofHour(day.canChiDay.chi, it.chi).name, it.chi in hd) },
            both = both.isNotEmpty(), allPast = good.isNotEmpty() && open.isEmpty(), dirs = XuatHanhDirections.dirs(day.canChiDay),
            endsIn = left?.takeIf { pick.any { h -> h.chi == from } },
        )
    }

    /** Số phút còn lại của giờ [chi] tính từ phút [nowMinute] trong ngày (giờ Tý 23h–1h). */
    fun minutesLeft(chi: Chi, nowMinute: Int): Int {
        val end = ((chi.ordinal * 2 + 1) % 24) * 60
        return (end - nowMinute).mod(24 * 60).let { if (it > 120) 0 else it }
    }

    /** "15h–17h": giờ Tý bắt đầu 23h đêm trước. */
    fun range(chi: Chi): String {
        val start = (chi.ordinal * 2 + 23) % 24
        return "${start}h–${(start + 2) % 24}h"
    }

    /**
     * Câu "Nên đi": "Đi lúc 15h–17h (Đại An, Thanh Long) hoặc 17h–19h (Tốc Hỷ, Minh Đường), hướng Chính Nam (Hỷ Thần); tránh hướng Đông Bắc (Hạc Thần)."
     * [dayWord]: "hôm nay" / "ngày này".
     */
    fun text(a: Advice, dayWord: String = "ngày này"): String {
        val d = a.dirs
        val dir = when {
            d.go != null -> "hướng ${d.go} (${d.goGods.joinToString(", ")})"
            else -> null
        }
        val noHours = a.allPast || a.hours.isEmpty()
        val avoid = when {
            d.hac == null -> "Hạc Thần lên trời, không phải tránh hướng nào."
            d.go == null && noHours -> "Hỷ Thần, Tài Thần, Hạc Thần cùng ở ${d.hac}; tùy nhà, muốn cẩn thận thì giữ đồ kỹ."
            d.go == null -> "Hỷ Thần, Tài Thần, Hạc Thần cùng ở ${d.hac}; tùy nhà, muốn cẩn thận thì đi đúng giờ trên."
            else -> "tránh hướng ${d.hac} (Hạc Thần)."
        }
        if (noHours) {
            val head = if (a.allPast) "Giờ đẹp ban ngày $dayWord đã qua" else "Ban ngày $dayWord không có giờ tốt theo Lý Thuần Phong"
            return "$head; " + (dir?.let { "nếu cần đi, chọn $it; " } ?: "") + avoid
        }
        fun h(x: Hour) = range(x.chi) + (if (a.endsIn != null && a.hours.size > 1 && x == a.hours.last()) ", còn ${a.endsIn} phút" else "") +
            " (${x.ltp}" + (if (x.hoangDao) ", ${x.deity})" else ")")
        val hours = a.hours.joinToString(" hoặc ") { h(it) }
        val lead = when {
            a.endsIn != null && a.hours.size == 1 -> "Giờ ${hours.substringBefore(" (")} chỉ còn ${a.endsIn} phút (${hours.substringAfter(" (")}; nếu kịp thì đi ngay"
            a.both -> "Đi lúc $hours"
            else -> "Không có giờ vừa tốt vừa hoàng đạo; nếu cần đi, chọn $hours"
        }
        return lead + (dir?.let { ", $it" } ?: "") + if (d.go != null && d.hac != null) "; $avoid" else ". $avoid"
    }

    /** Câu chú khi khuyên giờ Tốc Hỷ: thứ tự Lục diệu gọi giờ này là Lưu Liên (soát F-CT-2, đề xuất 4); null khi không có giờ Tốc Hỷ. */
    fun note(a: Advice): String? =
        if (a.hours.any { it.ltp == "Tốc Hỷ" }) "Giờ Tốc Hỷ theo bảng Lý Thuần Phong của lịch Việt; bảng khác gọi là Lưu Liên, tùy nhà." else null

    /**
     * Ngày gần nhất (từ ngày sau [jd], tối đa [maxDays] ngày) đi được: ngày Khổng Minh không xấu, có giờ vừa tốt Lý Thuần Phong vừa hoàng đạo,
     * chi ngày khác [avoidChi] (chi xung tuổi người đi). Trả về (jd, lời khuyên của ngày đó).
     */
    fun nextGood(jd: Int, avoidChi: Chi? = null, maxDays: Int = 7): Pair<Int, Advice>? = (1..maxDays).asSequence().map { jd + it }.mapNotNull { j ->
        val info = DayCalculator.of(j)
        if (info.canChiDay.chi == avoidChi) return@mapNotNull null
        if (Traditions.xuatHanh(info.xuatHanh)?.rating == "Xấu") return@mapNotNull null
        of(info).takeIf { it.both && it.hours.isNotEmpty() }?.let { j to it }
    }.firstOrNull()

    /** Câu ngắn cho một ngày khác: "15h–17h (Đại An), hướng Đông Nam (Hỷ Thần)". */
    fun brief(a: Advice): String {
        val h = a.hours.firstOrNull() ?: return a.dirs.go?.let { "hướng $it" }.orEmpty()
        return "${range(h.chi)} (${h.ltp})" + (a.dirs.go?.let { ", hướng $it (${a.dirs.goGods.joinToString(", ")})" } ?: "")
    }
}
