package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.LunarDate
import com.rvn.licham.core.calendar.SolarTerm
import com.rvn.licham.core.calendar.SolarTerms
import com.rvn.licham.core.day.DayInfo
import com.rvn.licham.core.day.Traditions
import com.rvn.licham.core.day.XuatHanhDirections

/*
 * Chủ đề tờ lịch theo dịp (đề xuất "Văn hóa Việt trong Lịch Âm"). Nguyên tắc: mỗi dịp một dấu ở một chỗ, không đè chữ số, tĩnh.
 * - TET (23 tháng Chạp đến mùng 7, chốt 25/11/2026): gáy son sơn mài, chỉ vàng thếp đôi, giấy ấm, cành đào. Mùng 1–3 thêm góc khung chỉ son.
 * - RAM (ngày 15 âm): gáy nâu đồng ánh vàng, chỉ vàng đôi, vành trăng tròn trên nhành tre.
 * - MUNG1 (ngày 1 âm, trừ mùng 1 Tết): gáy nâu trầm, chỉ vàng đôi, trăng non lưỡi liềm trên nhành tre.
 * - Chín dịp lễ tết cổ truyền (họa tiết vẽ ở giao diện từng nền tảng). Chỉ tính tháng thường; Ông Táo nằm trong dịp Tết nhưng có dấu riêng.
 * Luật chọn dịp nằm ở đây để Android và iOS ra cùng một kết quả; màu gáy và cách vẽ họa tiết thuộc phần giao diện của từng nền tảng.
 */
enum class SheetDecor {
    TET, RAM, MUNG1,
    ONG_TAO, RAM_GIENG, HAN_THUC, GIO_TO, PHAT_DAN, DOAN_NGO, VU_LAN, TRUNG_THU, COM_MOI,
    /** Đợt 2 (25/11/2026): ngày vào tiết Thanh Minh, Thất Tịch 7/7 âm, giỗ trong Sự kiện. */
    THANH_MINH, THAT_TICH, GIO_NHA,
    /** Lễ quốc gia: 2/9 lá cờ; 30/4 không họa tiết góc, chỉ có chỉ son dưới gáy. */
    QUOC_KHANH, THONG_NHAT,
    /** Sinh nhật theo dương lịch (họa tiết ở cột Dương lịch) và theo âm lịch (cột Âm lịch). */
    SINH_NHAT, SINH_NHAT_AM;

    /** Dịp theo dương lịch: họa tiết nằm ở cột Dương lịch (góc trên bên trái, vẽ đối xứng gương), còn lại ở cột Âm lịch. */
    val solarSide: Boolean get() = this == THANH_MINH || this == QUOC_KHANH || this == THONG_NHAT || this == SINH_NHAT

    /** Lễ quốc gia: gáy thường, chỉ son dưới gáy. */
    val national: Boolean get() = this == QUOC_KHANH || this == THONG_NHAT

    /** 30/4 không có họa tiết góc. */
    val hasMotif: Boolean get() = this != THONG_NHAT
}

/** Một họa tiết và cột nó nằm ([solar] = cột Dương lịch). */
data class PlacedMotif(val decor: SheetDecor, val solar: Boolean)

/** Chủ đề của một tờ lịch: [bind] quyết màu gáy, chỉ dưới gáy, sắc giấy; [motifs] là họa tiết ở góc (tối đa hai, ở hai cột khác nhau). */
data class SheetTheme(val bind: SheetDecor, val motifs: List<PlacedMotif>)

object SheetDecors {
    /** Dịp lễ tết cổ truyền theo ngày âm (tháng thường). */
    fun festivalOf(l: LunarDate): SheetDecor? = if (l.isLeap) null else when (l.month to l.day) {
        12 to 23 -> SheetDecor.ONG_TAO
        1 to 15 -> SheetDecor.RAM_GIENG
        3 to 3 -> SheetDecor.HAN_THUC
        3 to 10 -> SheetDecor.GIO_TO
        4 to 15 -> SheetDecor.PHAT_DAN
        5 to 5 -> SheetDecor.DOAN_NGO
        7 to 7 -> SheetDecor.THAT_TICH
        7 to 15 -> SheetDecor.VU_LAN
        8 to 15 -> SheetDecor.TRUNG_THU
        10 to 10, 10 to 15 -> SheetDecor.COM_MOI
        else -> null
    }

    /** Ngày đầu tiết Thanh Minh (tiết khí lúc 0:00 vừa chuyển sang Thanh Minh), khoảng 4–5/4 dương. */
    fun isThanhMinhStart(jd: Int): Boolean =
        SolarTerms.termAtStartOfDay(jd) == SolarTerm.THANH_MINH && SolarTerms.termAtStartOfDay(jd - 1) != SolarTerm.THANH_MINH

    /** Dịp chung của ngày: Tết (Ông Táo có dấu riêng) > lễ tết cổ truyền (kể cả Thất Tịch) > lễ quốc gia > Thanh Minh > rằm, mùng 1. */
    fun publicDecor(info: DayInfo, tetMode: Boolean = isTetPeriod(info)): SheetDecor? {
        val fest = festivalOf(info.lunar)
        if (tetMode) return fest ?: SheetDecor.TET
        fest?.let { return it }
        val s = info.solar
        if (s.month == 9 && s.day == 2) return SheetDecor.QUOC_KHANH
        if (s.month == 4 && s.day == 30) return SheetDecor.THONG_NHAT
        if (isThanhMinhStart(info.jd)) return SheetDecor.THANH_MINH
        return when (info.lunar.day) { 15 -> SheetDecor.RAM; 1 -> SheetDecor.MUNG1; else -> null }
    }

    /**
     * Cân đối dịp chung với ngày riêng của gia đình (giỗ, sinh nhật trong Sự kiện), chủ sản phẩm chốt 25/11/2026:
     * - Dịp Tết (kể cả Ông Táo): chỉ dấu Tết.
     * - Giỗ: đứng một mình (bát hương, gáy nâu trầm), lễ chung nằm ở chip.
     * - Sinh nhật: luôn hiện, dịp chung giữ màu gáy. Cùng cột với họa tiết dịp chung thì hộp quà dời sang cột còn trống.
     */
    fun combine(pub: SheetDecor?, per: SheetDecor?): SheetTheme? {
        fun own(d: SheetDecor) = PlacedMotif(d, d.solarSide)
        if (per == null) return pub?.let { SheetTheme(it, if (it.hasMotif) listOf(own(it)) else emptyList()) }
        if (pub == null) return SheetTheme(per, listOf(own(per)))
        if (pub == SheetDecor.TET || pub == SheetDecor.ONG_TAO) return SheetTheme(pub, listOf(own(pub)))
        if (per == SheetDecor.GIO_NHA) return SheetTheme(SheetDecor.GIO_NHA, listOf(own(SheetDecor.GIO_NHA)))
        val pubMotif = if (pub.hasMotif) own(pub) else null
        val perSide = if (pubMotif != null && pubMotif.solar == per.solarSide) !per.solarSide else per.solarSide
        return SheetTheme(pub, listOfNotNull(pubMotif, PlacedMotif(per, perSide)))
    }

    /** Chủ đề tờ lịch của ngày [info]; [personal]: dấu ngày riêng (giỗ, sinh nhật) nếu có. */
    fun themeFor(info: DayInfo, personal: SheetDecor? = null): SheetTheme? = combine(publicDecor(info, isTetPeriod(info)), personal)
}

/** Ngày Tết thay ô "Đánh giá ngày" trên tờ lịch: ngày cuối năm (tất niên, giao thừa) và mùng 1, 2, 3. */
enum class TetDay { TAT_NIEN, MUNG_1, MUNG_2, MUNG_3 }

object TetDays {
    /** Ngày cuối năm âm (29 hoặc 30 tháng Chạp) hoặc mùng 1–3 Tết; null nếu không phải. */
    fun of(info: DayInfo): TetDay? {
        val l = info.lunar
        if (l.isLeap) return null
        if (l.month == 1) return when (l.day) { 1 -> TetDay.MUNG_1; 2 -> TetDay.MUNG_2; 3 -> TetDay.MUNG_3; else -> null }
        if (l.month == 12 && LunarCalendar.jdToLunar(info.jd + 1).let { it.month == 1 && it.day == 1 && !it.isLeap }) return TetDay.TAT_NIEN
        return null
    }

    /**
     * Tiêu đề và dòng chữ của ô ngày Tết (chủ sản phẩm 25/11/2026): lời trung tính và ấm, không nói tốt xấu.
     * Ngày cuối năm chỉ nói chuyện sum vầy, không nhắc xuất hành.
     */
    fun text(kind: TetDay): Pair<String, String> = when (kind) {
        TetDay.TAT_NIEN -> "Sum vầy cuối năm" to "Cả nhà quây quần bên mâm cơm tất niên, cùng tiễn năm cũ và háo hức chờ phút giao thừa."
        TetDay.MUNG_1 -> "Chào năm mới" to "Sáng mùng Một diện áo mới, chúc Tết ông bà, cha mẹ, mừng tuổi các cháu rồi cả nhà cùng đi lễ đầu năm."
        TetDay.MUNG_2 -> "Mùng 2 · Tết mẹ" to "Cả nhà về quê ngoại chúc Tết, rộn ràng tiếng cười bên ông bà ngoại và họ hàng."
        TetDay.MUNG_3 -> "Mùng 3 · Tết thầy" to "Đi chúc Tết thầy cô, gặp lại bạn bè cũ. Nhiều nhà làm lễ hóa vàng, tiễn ông bà sau mấy ngày Tết."
    }

    /**
     * Giờ xuất hành của ngày theo thứ tự ưu tiên: [Pair.first] giờ vừa Hoàng đạo vừa tốt theo Lý Thuần Phong; [Pair.second] giờ tốt
     * theo Lý Thuần Phong.
     */
    fun travelTiers(info: DayInfo): Pair<Set<Chi>, Set<Chi>> {
        val ltp = Traditions.lyThuanPhong(info.lunar).filter { it.good }.map { it.chi }.toSet()
        return ltp.filter { it in info.gioHoangDao }.toSet() to ltp
    }

    /** Giờ xuất hành buổi sáng (Dần → Mùi, tối đa 3 giờ) của ngày, theo thứ tự trong ngày. */
    fun morningTravel(info: DayInfo): List<Chi> {
        val (both, ltp) = travelTiers(info)
        val inMorning = Chi.entries.filter { it.ordinal in 2..7 }
        return (inMorning.filter { it in both } + inMorning.filter { it in ltp && it !in both }).take(3).sortedBy { it.ordinal }
    }

    /**
     * Dòng xuất hành dưới ô mùng 1–3 Tết: "Xuất hành (theo Lý Thuần Phong): giờ Thìn (7h–9h); hướng Nam đón Hỷ Thần".
     * Hôm nay thì bỏ giờ đã qua ([currentChi] là giờ hiện tại). Giờ không hoàng đạo ghi "giờ thường" (F-LT-1 lỗi 4).
     * Trả về (nhãn đậm, phần còn lại).
     */
    fun travelLine(info: DayInfo, currentChi: Chi?): Pair<String, String> {
        val hours = morningTravel(info).filter { currentChi == null || it.ordinal >= currentChi.ordinal }
        val hy = XuatHanhDirections.hyThan(info.canChiDay.can)
        val h = if (hours.isEmpty()) "" else hours.joinToString(", ") { "giờ ${it.label} (${chiHourRange(it)}${if (it in info.gioHoangDao) "" else ", giờ thường"})" } + "; "
        return "Xuất hành (theo Lý Thuần Phong): " to "${h}hướng $hy đón Hỷ Thần"
    }
}

/** "2 giờ 24 chiều" theo giờ, phút (giờ Việt Nam). */
fun clockText(h: Int, m: Int): String {
    val part = when { h == 0 -> "đêm"; h < 11 -> "sáng"; h < 13 -> "trưa"; h < 18 -> "chiều"; else -> "tối" }
    val h12 = if (h % 12 == 0) 12 else h % 12
    return "$h12 giờ" + (if (m != 0) " $m" else "") + " $part"
}

/** "Giao tiết lúc 2 giờ 24 chiều 22/11 (giờ Việt Nam)." từ epoch giây UTC. */
fun termMomentVn(epochSecond: Long): String {
    val local = epochSecond + 7 * 3600
    val days = local.floorDiv(86_400L)
    val sec = local - days * 86_400L
    val d = LunarCalendar.jdToDate((days + 2_440_588L).toInt())
    return "Giao tiết lúc ${clockText((sec / 3600).toInt(), ((sec % 3600) / 60).toInt())} ${d.day}/${d.month} (giờ Việt Nam)."
}
