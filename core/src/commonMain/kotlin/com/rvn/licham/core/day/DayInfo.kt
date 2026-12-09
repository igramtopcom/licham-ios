package com.rvn.licham.core.day

import com.rvn.licham.core.calendar.Can
import com.rvn.licham.core.calendar.CanChi
import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.LunarDate
import com.rvn.licham.core.calendar.SolarDate
import com.rvn.licham.core.calendar.SolarTerm
import com.rvn.licham.core.calendar.SolarTerms
import com.rvn.licham.core.data.NapAm
import com.rvn.licham.core.data.NgocHapMonth
import com.rvn.licham.core.data.NgocHapStar
import com.rvn.licham.core.data.Star28
import com.rvn.licham.core.data.Tables

/** Thập nhị trực. */
enum class Truc(val label: String) {
    KIEN("Kiến"), TRU("Trừ"), MAN("Mãn"), BINH("Bình"), DINH("Định"), CHAP("Chấp"),
    PHA("Phá"), NGUY("Nguy"), THANH("Thành"), THU("Thu"), KHAI("Khai"), BE("Bế"),
}

enum class DayType { HOANG_DAO, HAC_DAO, BINH_THUONG }

/** Ngày kỵ (theo thứ tự hiển thị của app cũ). */
enum class TabooDay(val label: String) {
    TAM_NUONG("Tam Nương"), NGUYET_KY("Nguyệt Kỵ"), NGUYET_TAN("Nguyệt Tận"),
    DUONG_CONG_KY_NHAT("Dương Công Kỵ Nhật"), SAT_CHU_AM("Sát Chủ Âm"), SAT_CHU_DUONG("Sát Chủ Dương"),
    KIM_THAN_THAT_SAT("Kim Thần Thất Sát"), TRUNG_PHUC("Trùng Phục"), THU_TU("Thụ Tử"),
    // Chấm điểm v2 (thẩm định 28/11/2026): thần sát Hiệp Kỷ ghi "gặp Đức vẫn kỵ" mà bảng 2.1.6 không có. Không có ở chế độ 2.1.6.
    TU_PHE("Tứ Phế"), TU_LY("Tứ Ly"), TU_TUYET("Tứ Tuyệt"), BAT_CHUYEN("Bát Chuyên"), QUY_KY("Quy Kỵ"), THO_PHU("Thổ Phù");

    val description: String get() = Tables.tabooDescriptions[label] ?: EXTRA[label].orEmpty()

    private companion object {
        /** Lời giải viết lại theo Hiệp Kỷ Biện Phương Thư (quyển 5, 6, 10, 11), không chép nguyên văn. */
        val EXTRA = mapOf(
            "Tứ Phế" to "Ngày can chi đều ở thế tử khí của mùa (xuân Canh Thân, Tân Dậu; hạ Nhâm Tý, Quý Hợi; thu Giáp Dần, Ất Mão; đông Bính Ngọ, Đinh Tỵ). Sách xếp vào loại có sao tốt đi kèm vẫn nên tránh việc lớn.",
            "Tứ Ly" to "Ngày ngay trước Xuân Phân, Hạ Chí, Thu Phân, Đông Chí, lúc khí cũ sắp lìa. Sách khuyên tránh việc lớn.",
            "Tứ Tuyệt" to "Ngày ngay trước Lập Xuân, Lập Hạ, Lập Thu, Lập Đông, lúc khí mùa cũ tận. Sách khuyên tránh việc lớn.",
            "Bát Chuyên" to "Ngày Giáp Dần, Đinh Mùi, Kỷ Mùi, Canh Thân, Quý Sửu (can chi cùng một cung). Sách ghi kỵ cưới gả, dạm hỏi.",
            "Quy Kỵ" to "Ngày kỵ đi xa, về nhà, dời chỗ ở, cưới vợ (tháng đầu mùa ngày Sửu, tháng giữa mùa ngày Dần, tháng cuối mùa ngày Tý).",
            "Thổ Phù" to "Thần đất trong tháng (khác Thổ Phủ). Sách ghi kỵ động thổ, đào giếng, xây tường, an táng; có sao tốt đi kèm vẫn kỵ.",
        )
    }
}

/** Toàn bộ thông tin "chi tiết ngày" tính offline cho một ngày dương lịch. */
data class DayInfo(
    val solar: SolarDate,
    val jd: Int,
    val lunar: LunarDate,
    val lunarMonthLength: Int,
    val canChiYear: CanChi,
    val canChiMonth: CanChi,
    val canChiDay: CanChi,
    /** Tiết khí lúc 00:00 giờ Việt Nam. */
    val solarTerm: SolarTerm,
    val truc: Truc,
    val star28: Star28,
    val dayType: DayType,
    /** Thần trực (Thanh Long, Minh Đường, …) hoặc null nếu ngày bình thường. */
    val deity: String?,
    /** Ngày xuất hành theo Khổng Minh (Đường Phong, Kim Thổ, …). */
    val xuatHanh: String,
    val napAm: NapAm,
    val gioHoangDao: List<Chi>,
    val gioHacDao: List<Chi>,
    val catTinh: List<NgocHapStar>,
    val hungSat: List<NgocHapStar>,
    val taboos: List<TabooDay>,
    /** Tuổi xung với ngày (chuỗi hiển thị). */
    val ageConflict: String,
    /**
     * Tháng tiết khí (nguyệt kiến): 1 = tháng Dần (từ Lập Xuân) … 12 = tháng Sửu, tính theo tiết lúc cuối ngày (C6).
     * Thần trực Hoàng/Hắc đạo, sao Ngọc Hạp theo tháng, Thụ Tử, Trùng Phục, Sát Chủ tra theo tháng này.
     * Chế độ 2.1.6 ([com.rvn.licham.core.score.EngineMode.legacy2x]) dùng tháng âm.
     */
    val tietMonth: Int = lunar.month,
)

/**
 * Tính "chi tiết ngày". Mọi quy tắc tái hiện đúng app 2.1.6 (xem docs/CONVENTIONS.md),
 * được kiểm bằng đáp án vàng 1900–2100.
 */
object DayCalculator {
    private val JD_28_TU_BASE = LunarCalendar.jdFromDate(9, 2, 2005) // ngày sao Cơ

    fun of(solar: SolarDate): DayInfo = of(LunarCalendar.jdFromDate(solar))

    fun of(jd: Int): DayInfo {
        val solar = LunarCalendar.jdToDate(jd)
        val lunar = LunarCalendar.jdToLunar(jd)
        val monthLength = LunarCalendar.lunarMonthLength(lunar.year, lunar.month, lunar.isLeap) ?: 30
        val ccDay = CanChiCalculator.day(jd)
        val ccYear = CanChiCalculator.year(lunar.year)
        val term = SolarTerms.termAtStartOfDay(jd)
        val legacy = com.rvn.licham.core.score.EngineMode.legacy2x
        val termEnd = if (legacy) term else SolarTerms.termAt(SolarTerms.startOfDayEpoch(jd) + 86_399)
        // C6: tháng để tra sao tháng, ngày kỵ theo tháng là tháng tiết khí (Hiệp Kỷ Biện Phương Thư), chế độ cũ là tháng âm.
        val month = if (legacy) lunar.month else (Tables.kienChiBySolarTerm.getValue(termEnd).ordinal - 2).mod(12) + 1
        // Thần trực Hoàng/Hắc đạo tra theo tháng âm như lịch Việt phổ thông (chủ sản phẩm chốt 23/11/2026, thay C6 cho riêng mục này).
        val deityMonth = lunar.month
        val deity = deityOf(deityMonth, ccDay.chi)
        return DayInfo(
            solar = solar,
            jd = jd,
            lunar = lunar,
            lunarMonthLength = monthLength,
            canChiYear = ccYear,
            canChiMonth = CanChiCalculator.month(lunar.year, lunar.month),
            canChiDay = ccDay,
            solarTerm = term,
            truc = trucOf(termEnd, ccDay.chi),
            star28 = star28Of(jd),
            dayType = when (deity?.second) {
                true -> DayType.HOANG_DAO
                false -> DayType.HAC_DAO
                null -> DayType.BINH_THUONG
            },
            deity = deity?.first,
            xuatHanh = xuatHanhOf(lunar.month, lunar.day),
            napAm = Tables.napAm.getValue(ccDay),
            gioHoangDao = Tables.gioHoangDao[ccDay.chi].orEmpty(),
            gioHacDao = Tables.gioHacDao[ccDay.chi].orEmpty(),
            catTinh = ngocHapMixed(Tables.catTinh, month, deityMonth, ccDay, Tables.catTinhDescriptions),
            hungSat = ngocHapMixed(Tables.hungSat, month, deityMonth, ccDay, Tables.hungSatDescriptions),
            taboos = taboosOf(lunar, monthLength, ccDay, ccYear, month) + (if (legacy) emptyList() else extraTaboos(jd, ccDay, month, termEnd)),
            ageConflict = Tables.ageConflict[ccDay].orEmpty(),
            tietMonth = month,
        )
    }

    /** Trực = khoảng cách từ chi Nguyệt kiến (theo tiết khí) tới chi ngày. Tiết tính lúc cuối ngày (C1), chế độ cũ lúc 00:00. */
    fun trucOf(term: SolarTerm, dayChi: Chi): Truc {
        val kien = Tables.kienChiBySolarTerm.getValue(term)
        return Truc.entries[(dayChi.ordinal - kien.ordinal).mod(12)]
    }

    fun star28Of(jd: Int): Star28 =
        Tables.stars28[(Tables.stars28BaseIndex + jd - JD_28_TU_BASE).mod(28)]

    /** (tên thần, là hoàng đạo?) hoặc null. Tháng nhuận dùng tháng chính. */
    private fun deityOf(lunarMonth: Int, dayChi: Chi): Pair<String, Boolean>? {
        val group = (lunarMonth - 1) % 6 + 1 // 1&7→1, 2&8→2, …, 6&12→6
        return Tables.deityTable.firstOrNull { it.third[group] == dayChi }?.let { it.first to it.second }
    }

    private val XH_GROUP_1 = listOf("Hảo Thương", "Đường Phong", "Kim Thổ", "Kim Dương", "Thuần Dương", "Đạo Tặc")
    private val XH_GROUP_2 = listOf(
        "Thiên Thương", "Thiên Đạo", "Thiên Môn", "Thiên Đường",
        "Thiên Tài", "Thiên Tặc", "Thiên Dương", "Thiên Hầu",
    )
    private val XH_GROUP_3 = listOf(
        "Thanh Long Túc", "Chu Tước", "Bạch Hổ Đầu", "Bạch Hổ Kiếp",
        "Bạch Hổ Túc", "Huyền Vũ", "Thanh Long Đầu", "Thanh Long Kiếp",
    )

    /** Ngày xuất hành Khổng Minh. Nhóm tháng: 1,4,7,10 | 2,5,8,11 | 3,6,9,12. */
    fun xuatHanhOf(lunarMonth: Int, lunarDay: Int): String = when ((lunarMonth - 1) % 3 + 1) {
        1 -> XH_GROUP_1[lunarDay % 6]
        2 -> XH_GROUP_2[lunarDay % 8]
        else -> XH_GROUP_3[lunarDay % 8]
    }

    /**
     * Ngọc Hạp: sao theo can (không khử trùng), rồi theo chi và theo cặp can chi (khử trùng).
     * Chỉ lấy sao có mô tả. Đúng thứ tự của app cũ.
     */
    /** Sao "… Hoàng Đạo" / "… Hắc Đạo" của Ngọc Hạp là chính 12 thần trực. */
    fun isDeityStar(name: String): Boolean = name.endsWith(" Hoàng Đạo") || name.endsWith(" Hắc Đạo")

    /** Sao Ngọc Hạp: sao thần trực theo [deityMonth] (tháng âm, khớp chip Hoàng/Hắc đạo), các sao khác theo [month] (C6). */
    private fun ngocHapMixed(
        table: Map<Int, NgocHapMonth>, month: Int, deityMonth: Int, day: CanChi, descriptions: Map<String, String>,
    ): List<NgocHapStar> {
        var base = ngocHap(table[month], day, descriptions).filter { com.rvn.licham.core.score.EngineMode.keepNgocHap(it.name, day, month) }
        // C2: bảng cũ thiếu Thiên Xá ở tháng Ngọ, tháng Tý (Giáp Ngọ, Giáp Tý không có trong bảng), nên thêm theo luật mùa (thẩm định 28/11/2026).
        if (com.rvn.licham.core.score.EngineMode.isThienXa(day, month) && base.none { it.name == "Thiên Xá" } && "Thiên Xá" in descriptions) {
            base = base + NgocHapStar("Thiên Xá", descriptions.getValue("Thiên Xá"))
        }
        // Thiên Nguyện (Hiệp Kỷ quyển 5, bảng đã sửa Thông Thư): thần lành trong tháng, nên cưới gả, nạp tài, hòa thuận họ hàng.
        if (com.rvn.licham.core.score.EngineMode.isThienNguyen(day, month) && "Thiên Xá" in descriptions) {
            base = base + NgocHapStar("Thiên Nguyện", "Thần lành trong tháng: nên cưới gả, nạp tài, hòa thuận họ hàng (Hiệp Kỷ Biện Phương Thư).")
        }
        if (month == deityMonth) return base
        val deity = ngocHap(table[deityMonth], day, descriptions).filter { isDeityStar(it.name) }
        // Giữ thứ tự cũ: sao thần trực mới đứng đúng chỗ sao thần trực theo tháng tiết khí.
        val at = base.indexOfFirst { isDeityStar(it.name) }.let { if (it < 0) 0 else it }
        val rest = base.filterNot { isDeityStar(it.name) }.toMutableList()
        rest.addAll(at.coerceAtMost(rest.size), deity)
        return rest
    }

    private fun ngocHap(month: NgocHapMonth?, day: CanChi, descriptions: Map<String, String>): List<NgocHapStar> {
        if (month == null) return emptyList()
        val names = mutableListOf<String>()
        for ((cans, stars) in month.byCan) if (day.can in cans) names += stars.filter { it in descriptions }
        for ((chis, stars) in month.byChi) if (day.chi in chis) {
            for (s in stars) if (s !in names && s in descriptions) names += s
        }
        month.byCanChi[day]?.let { stars -> for (s in stars) if (s !in names && s in descriptions) names += s }
        return names.map { NgocHapStar(it, descriptions.getValue(it)) }
    }

    private val SAT_CHU_DUONG_SUU = setOf(2, 3, 7, 9)
    private val SAT_CHU_DUONG_THIN = setOf(5, 6, 8, 10, 12)

    /** [spiritMonth]: tháng tra Sát Chủ, Thụ Tử, Trùng Phục (tháng tiết khí, C6). Tam Nương, Nguyệt Kỵ, Dương Công theo ngày, tháng âm. */
    private val BAT_CHUYEN = setOf(CanChi(Can.GIAP, Chi.DAN), CanChi(Can.DINH, Chi.MUI), CanChi(Can.KY, Chi.MUI), CanChi(Can.CANH, Chi.THAN), CanChi(Can.QUY, Chi.SUU))
    private val TU_PHE = listOf(
        setOf(CanChi(Can.CANH, Chi.THAN), CanChi(Can.TAN, Chi.DAU)), setOf(CanChi(Can.NHAM, Chi.TY), CanChi(Can.QUY, Chi.HOI)),
        setOf(CanChi(Can.GIAP, Chi.DAN), CanChi(Can.AT, Chi.MAO)), setOf(CanChi(Can.BINH, Chi.NGO), CanChi(Can.DINH, Chi.TI)),
    )
    private val THO_PHU = listOf(Chi.SUU, Chi.TI, Chi.DAU, Chi.DAN, Chi.NGO, Chi.TUAT, Chi.MAO, Chi.MUI, Chi.HOI, Chi.THIN, Chi.THAN, Chi.TY)
    private val PHAN_CHI = setOf(SolarTerm.XUAN_PHAN, SolarTerm.HA_CHI, SolarTerm.THU_PHAN, SolarTerm.DONG_CHI)
    private val TU_LAP = setOf(SolarTerm.LAP_XUAN, SolarTerm.LAP_HA, SolarTerm.LAP_THU, SolarTerm.LAP_DONG)

    /** Thần sát v2 theo tháng tiết khí [m] (1 = Dần) và tiết khí cuối ngày (thẩm định 28/11/2026, Hiệp Kỷ quyển 5, 6, 10). */
    private fun extraTaboos(jd: Int, day: CanChi, m: Int, termEnd: SolarTerm): List<TabooDay> = buildList {
        if (day in TU_PHE[(m - 1) / 3]) add(TabooDay.TU_PHE)
        val next = SolarTerms.termAt(SolarTerms.startOfDayEpoch(jd + 1) + 86_399)
        if (next != termEnd && next in PHAN_CHI) add(TabooDay.TU_LY)
        if (next != termEnd && next in TU_LAP) add(TabooDay.TU_TUYET)
        if (day in BAT_CHUYEN) add(TabooDay.BAT_CHUYEN)
        if (day.chi == when ((m - 1) % 3) { 0 -> Chi.SUU; 1 -> Chi.DAN; else -> Chi.TY }) add(TabooDay.QUY_KY)
        if (day.chi == THO_PHU[m - 1]) add(TabooDay.THO_PHU)
    }

    private fun taboosOf(lunar: LunarDate, monthLength: Int, day: CanChi, year: CanChi, spiritMonth: Int): List<TabooDay> = buildList {
        val lm = lunar.month
        val m = spiritMonth
        if (lunar.day in Tables.tamNuongDays) add(TabooDay.TAM_NUONG)
        if (lunar.day in Tables.nguyetKyDays) add(TabooDay.NGUYET_KY)
        if (lunar.day == monthLength) add(TabooDay.NGUYET_TAN)
        if (Tables.duongCongKyNhat[lm]?.contains(lunar.day) == true) add(TabooDay.DUONG_CONG_KY_NHAT)
        if (Tables.satChuAm[m] == day.chi) add(TabooDay.SAT_CHU_AM)
        val satChuDuong = when (m) {
            in SAT_CHU_DUONG_SUU -> Chi.SUU
            in SAT_CHU_DUONG_THIN -> Chi.THIN
            else -> Tables.satChuDuong[m]
        }
        if (satChuDuong == day.chi) add(TabooDay.SAT_CHU_DUONG)
        if (Tables.kimThanThatSat[year.can]?.contains(day.chi) == true) add(TabooDay.KIM_THAN_THAT_SAT)
        if (Tables.trungPhuc[m] == day.can) add(TabooDay.TRUNG_PHUC)
        if (Tables.thuTu[m] == day.chi) add(TabooDay.THU_TU)
    }
}
