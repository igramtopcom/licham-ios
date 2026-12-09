package com.rvn.licham.core.pick

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.LunarDate
import com.rvn.licham.core.calendar.SolarDate
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.DayInfo
import com.rvn.licham.core.day.Traditions
import com.rvn.licham.core.day.Truc
import com.rvn.licham.core.day.XuatHanhDirections
import com.rvn.licham.core.score.AgeCompatibility
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.YearAgeChecks
import com.rvn.licham.core.home.Grade
import com.rvn.licham.core.home.weekdayIndex

/**
 * Xem ngày tốt v3 (docs/design/good-days-v3): một bộ tính cho cả 18 việc, 12 tháng dương, chia theo năm âm.
 * Khác nhau theo việc ở [Picks.Profile]: số người xét tuổi, kiểm tra năm (Kim Lâu cô dâu khi cưới; Kim Lâu, Hoang Ốc,
 * Tam Tai của gia chủ khi làm nhà), khung giờ tốt, có lọc cuối tuần / tháng 7 âm không.
 * Ngày nên tránh / bị hạ mức theo việc nằm ở PurposeRules (dùng chung mọi màn).
 */
data class PickDay(
    val jd: Int,
    val solar: SolarDate,
    val lunar: LunarDate,
    /** 0 = Thứ Hai … 6 = Chủ nhật. */
    val weekday: Int,
    val grade: Grade,
    val hoangDao: Boolean,
    val deity: String,
    val truc: Truc,
    /** "Hoàng đạo Minh Đường · trực Thành · tam hợp tuổi cô dâu". */
    val reason: String,
    val hours: List<Chi>,
    val lunarYear: Int,
    /** Nhãn khi năm âm của ngày bị phạm tuổi: "Năm Kim Lâu", "Năm Tam Tai"…; null nếu không. */
    val yearTag: String?,
    val month7: Boolean,
    /** Cưới hỏi: 23 tháng Chạp – hết năm âm (nhà hàng, thợ ảnh kín lịch). */
    val nearTet: Boolean,
    val avoidReason: String?,
    val warns: List<String>,
    val demoted: Boolean,
    /** Mức theo từng người (cưới hỏi: chú rể, cô dâu). */
    val personGrades: List<PersonGrade> = emptyList(),
    /** [hours] lấy ngoài khung thường dùng (cưới hỏi: không còn giờ nào trong 7h–13h). */
    val hoursOutside: Boolean = false,
    /** Lý do bị hạ còn Bình thường ("Tam Nương", "trực Phá"…), để nói khi xem 7 ngày. */
    val capNote: String? = null,
    /** Cưới: ngày dùng được nếu làm theo các điều này (giờ hợp tuổi, đi sớm, để lễ lại mặt…). */
    val conditions: List<String> = emptyList(),
    /** Cưới, ngày trùng tuổi (tự hình): chi của tuổi đó; [hours] khi ấy là giờ tam hợp với tuổi này (khớp lời khuyên). */
    val tamHopFor: Chi? = null,
    /**
     * Cưới: từ Đông Chí đến trước Tết, Kim Lâu theo hai cách tính tuổi khác nhau ([DongChi]). Dữ kiện thô: màn không còn nói câu này
     * ở từng ngày (CN-c); nhà chọn một lần cách tính tuổi ([AgeReckon]) và [ageYear], [yearTag] đã theo cách đó.
     */
    val dongChi: DongChi? = null,
    /**
     * CN-d: giờ hợp tuổi duy nhất trong khung là giờ Nhật Phá (giờ xung chi ngày) nên ngày không có giờ gợi ý ([hours] rỗng); đây là
     * giờ đã bỏ, để nói vì sao. Xếp "ngày đẹp nhất" hạ một bậc ([Picks.rankGrade]).
     */
    val phaOnly: Chi? = null,
    /** Cưới hỏi: giờ trong khung 7h–13h duy nhất là giờ Nhật Phá nên [hours] là giờ hoàng đạo gần nhất ngoài khung; đây là giờ bị bỏ. */
    val phaSkipped: Chi? = null,
    /** Năm tuổi của ngày: năm âm, hoặc năm âm sau khi nhà tính tuổi từ Đông Chí và ngày đã qua Đông Chí ([Picks.ageYear]). */
    val ageYear: Int = lunarYear,
    /** Làm nhà, gia chủ phạm năm: năm sinh người đứng lễ (mượn tuổi) đã dùng để chấm ngày này; null là gia chủ tự đứng. */
    val leader: Int? = null,
    /**
     * F-CN-g: động thổ, nhập trạch ([HouseYears.PURPOSES]), tháng âm của ngày xung tuổi gia chủ (Tý với Ngọ...), tháng Tử vi năm và
     * Cá nhân dặn tránh. Không đổi mức của ngày; chỉ xếp sau khi chọn ngày nổi bật ([Picks.picks]) và luôn kèm nhãn [MONTH_CLASH].
     */
    val monthClash: Boolean = false,
) {
    val weekend: Boolean get() = weekday >= 5
    /** Chỉ còn giờ Nhật Phá (đã bỏ, không gợi ý): xem [phaOnly]. */
    val hoursPha: Boolean get() = phaOnly != null
    val avoid: Boolean get() = avoidReason != null
    val good: Boolean get() = !avoid && grade.ordinal >= Grade.TOT.ordinal
    val yearBad: Boolean get() = yearTag != null

    /** Bình thường, không xung tuổi, không ngày kỵ, không lưu ý: dùng được khi ngày Tốt quá ít. */
    val usable: Boolean get() = !avoid && ((grade == Grade.BINH_THUONG && warns.isEmpty() && !demoted) || conditions.isNotEmpty())
    val usableWeekend: Boolean get() = weekend && usable
}

/**
 * Ngày từ Đông Chí đến trước Tết (CN-b1): nhà tính tuổi đổi từ Đông Chí thì ngày này đã thuộc năm tuổi sau.
 * [IN]: năm âm của ngày cô dâu chưa Kim Lâu, năm sau Kim Lâu (vd 31/1/2027 với cô dâu Mậu Dần): theo cách tính đó đã vào Kim Lâu.
 * [OUT]: năm âm của ngày là năm Kim Lâu, năm sau không (khung hóa giải "sau Đông Chí"): theo cách tính đó đã qua Kim Lâu.
 * Mọi chỗ (danh sách, ô gợi ý, Lịch cả đám, phiếu, bảng so, bảng một ngày) dùng chung [text].
 */
enum class DongChi(val text: String) {
    IN("Nhà tính tuổi từ Đông Chí: ngày này đã vào Kim Lâu"),
    OUT("Nhà tính tuổi từ Đông Chí: ngày này đã qua Kim Lâu"),
}

/** Năm âm trong khoảng xem: tuổi mụ người được xét năm, các hạn phạm ([bad]) và không phạm ([ok]). */
data class PickYear(
    val lunarYear: Int, val startJd: Int, val endJd: Int, val age: Int?, val bad: List<String>, val ok: List<String>,
    /** Làm nhà: năm sinh người đứng lễ được xét năm này (gia chủ phạm năm, mượn tuổi); null là xét gia chủ. */
    val leader: Int? = null,
    /**
     * Làm nhà (F-CN-e, [com.rvn.licham.core.tuvi.HouseRule]): điều lưu ý không chặn gia chủ tự đứng tên ("Tam Tai",
     * "hại Thái Tuế"...). Rỗng nếu không có, hoặc khi xét người đứng lễ (người đó lọc chặt, Tam Tai vào [bad]).
     */
    val notes: List<String> = emptyList(),
) {
    val name: String get() = CanChiCalculator.year(lunarYear).label
    val isBad: Boolean get() = bad.isNotEmpty()
    /** "năm hại Thái Tuế, chọn tháng hợp tuổi"; "năm Tam Tai, làm từ từ, chọn ngày kỹ". Null nếu không có lưu ý. */
    val noteLine: String? get() = Picks.houseNoteLine(notes)
    /** "người đứng lễ" khi năm này mượn tuổi, không thì "gia chủ". */
    val subjectWord: String get() = if (leader != null) "người đứng lễ" else "gia chủ"
}

data class PickMonth(val year: Int, val month: Int, val firstJd: Int, val lastJd: Int) {
    val label: String get() = "Tháng $month"
}

data class PickPlan(
    val purpose: Purpose, val profile: Picks.Profile, val days: List<PickDay>, val years: List<PickYear>, val months: List<PickMonth>,
    /** Nhắc nhẹ về tuổi (cưới hỏi: chưa đủ tuổi kết hôn theo luật). */
    val ageNote: String? = null,
    /** Làm nhà có mượn tuổi (CN-b2): có năm gia chủ phạm được chấm theo người đứng lễ (người đầu danh sách tuổi). */
    val leader: Boolean = false,
    /** Cưới (CN-c): nhà tính tuổi từ Đông Chí; năm nhóm ngày đổi ở Đông Chí, không ở Tết ([Picks.ageYear]). */
    val dongChiAge: Boolean = false,
    /** Làm nhà (CN-h): năm sinh gia chủ (để gợi ý tuổi mượn khác khi người đứng lễ đang chọn còn phạm năm); null nếu không có. */
    val ownerYear: Int? = null,
) {
    /** Người được xét năm: "gia chủ", hoặc "người đứng lễ" khi mượn tuổi. */
    val subjectWord: String get() = if (leader) "người đứng lễ" else "gia chủ"

    fun inMonth(m: PickMonth) = days.filter { it.jd in m.firstJd..m.lastJd }

    /** Tháng có quá nửa số ngày thuộc tháng 7 âm. */
    fun mostlyMonth7(m: PickMonth): Boolean = inMonth(m).let { ds -> ds.isNotEmpty() && ds.count { it.month7 } * 2 > ds.size }
    val hasYearChecks: Boolean get() = years.any { it.age != null && (it.bad.isNotEmpty() || it.ok.isNotEmpty()) }
}

/**
 * Cách nhà tính tuổi sang năm mới khi xét Kim Lâu cưới (CN-c): từ Tết (mặc định, cách app vẫn dùng) hay từ Đông Chí. Hỏi một lần ở
 * thẻ "Chọn năm cưới", lưu ở prefs "tools" khóa [KEY]; danh sách ngày, ô gợi ý, Lịch cả đám, phiếu, bảng so cùng lọc theo cách này.
 */
object AgeReckon {
    const val KEY = "ageFromDongChi"
    @kotlin.concurrent.Volatile var dongChi: Boolean = false
}

object Picks {
    /** Việc có thẻ năm và lịch giờ ngày làm (HouseYears.PURPOSES). */
    val HOUSE_YEAR_PURPOSES = setOf(Purpose.DONG_THO, Purpose.NHAP_TRACH)
    val WEDDING = setOf(Purpose.CUOI_HOI, Purpose.DINH_HON)
    val HOUSE = setOf(Purpose.DONG_THO, Purpose.NHAP_TRACH, Purpose.MUA_NHA_DAT, Purpose.YEM_TRAN)
    /**
     * Việc tang (an táng, động quan, nhập quan, sang cát, xây mộ): miễn phí trọn vẹn, không lời mời (SPEC-033 §1.4).
     * Trong 18 việc chỉ có Sang cát (cải táng, động mộ) thuộc nhóm này.
     */
    val FUNERAL = setOf(Purpose.SANG_CAT)
    /** Việc thờ cúng (lập, dời bàn thờ, cúng sao, cầu an): miễn phí trọn vẹn, không lời mời (SPEC-033 §5). */
    val WORSHIP = setOf(Purpose.LAP_BAN_THO, Purpose.DOI_BAN_THO, Purpose.CUNG_SAO_GIAI_HAN, Purpose.CUU_MANG)
    /**
     * Việc nhà nhỏ (XH5): sửa, đặt bếp và kê giường mới. Chỉ có mốc 7 ngày và 1 tháng (đều miễn phí), không có mốc khóa, không có thẻ mời:
     * việc nhỏ thường làm trong vài tuần, không cần xem trước cả năm (lý do bán "Chọn ngày đại sự", SPEC-033 §2). Công cụ chung của mọi
     * việc (so 2–5 ngày, phiếu ngày) vẫn theo quyền như mọi việc khác. Không xét Kim Lâu, Hoang Ốc, không mượn tuổi (không thuộc [HOUSE]).
     */
    val CHORES: Set<Purpose> get() = com.rvn.licham.core.score.HomeChores.PURPOSES
    /** Mốc miễn phí xa nhất (ngày): 7 ngày và 1 tháng xem được mãi; mốc xa hơn và chọn tháng cần phần đầy đủ. */
    const val FREE_DAYS = 30

    /** Bốn chi tự hình (gặp giờ cùng chi với tuổi thì tránh). */
    private val SELF_PUNISH = setOf(Chi.THIN, Chi.NGO, Chi.DAU, Chi.HOI)
    private val GOOD_TRUC = setOf(Truc.TRU, Truc.MAN, Truc.DINH, Truc.THANH, Truc.KHAI)

    private val MORNING = listOf(Chi.MAO, Chi.THIN, Chi.TI, Chi.NGO)
    private val DAYTIME = listOf(Chi.MAO, Chi.THIN, Chi.TI, Chi.NGO, Chi.MUI, Chi.THAN)
    private val OFFICE = listOf(Chi.THIN, Chi.TI, Chi.NGO, Chi.MUI, Chi.THAN)

    /** Thông số theo việc. */
    data class Profile(
        /** Khung giờ xét (giờ hoàng đạo trong khung, bỏ giờ xung / tự hình với tuổi). */
        val window: List<Chi>,
        /** "Đón dâu", "Giờ tốt"… */
        val hoursLabel: String,
        /** "7h–13h", "ban ngày"… để nói trong bảng Cách tính. */
        val windowText: String,
        val weekendFilter: Boolean,
        val month7Filter: Boolean,
        /** Kèm "Bình thường dùng được" khi cuối tuần Tốt ít (cưới, nhập trạch). */
        val weekendNote: Boolean,
        /** Xuất hành: giờ theo Lý Thuần Phong (Đại An, Tốc Hỷ, Tiểu Cát) thay cho giờ hoàng đạo. */
        val lyThuanPhong: Boolean = false,
        /** Lý do kèm hướng Hỷ Thần / Tài Thần. */
        val directions: Boolean = false,
        val taiThan: Boolean = false,
        /** Người làm lễ / đứng ra làm: "gia chủ", "cô dâu"… dùng trong câu Kim Lâu. */
        val subject: String = "",
        /** Mức quan trọng của việc (quyết định có gợi ý ngày Bình thường "dùng được" không). */
        val tier: Tier = Tier.MINOR,
        /** Các mốc xem của việc (nút trong bảng khoảng xem) và mốc mặc định. */
        val spans: List<Span> = listOf(D7, M1, M3),
        val defaultSpan: Span = D7,
        /** Việc làm ở cơ quan (giấy tờ, nhận việc, ký hợp đồng): Thứ Bảy, Chủ nhật ghi "Cơ quan nghỉ", không đưa lên gợi ý. */
        val officeDays: Boolean = false,
    ) {
        /** Số tháng dương cần tính để phủ mốc xa nhất. */
        val planMonths: Int get() = when (spans.last()) { Y2 -> 25; Y1 -> 13; else -> 4 }

        /** Có kèm ngày Bình thường dùng được vào danh sách không (việc thường: luôn; việc vừa: khi ít ngày Tốt). */
        fun usableListed(goodCount: Int): Boolean = tier == Tier.MINOR || (tier == Tier.MEDIUM && goodCount < 3)
    }

    /**
     * Mức quan trọng (rà soát 16/11/2026, docs/design/good-days-v5):
     * - [MAJOR] việc trọng đại, ảnh hưởng lâu dài (cưới, nhà cửa, mồ mả, khai trương, bàn thờ): chỉ gợi ý ngày Tốt;
     * - [MEDIUM] việc quan trọng vừa (dạm ngõ, ký hợp đồng, mua xe, cúng sao): ưu tiên Tốt, ít ngày Tốt thì kèm ngày dùng được;
     * - [MINOR] việc thường (giấy tờ, nhận việc, xuất hành, thi cử, cầu an): ngày Bình thường sạch vẫn dùng được.
     */
    enum class Tier { MAJOR, MEDIUM, MINOR }

    /** Một mốc xem: [days] ngày tới (null = cả khoảng đã tính, 2 năm). */
    data class Span(val code: String, val label: String, val days: Int?)

    val D7 = Span("7", "7 ngày tới", 7)
    val M1 = Span("30", "1 tháng tới", 30)
    val M3 = Span("90", "3 tháng tới", 90)
    val Y1 = Span("365", "12 tháng tới", 365)
    val Y2 = Span("730", "2 năm tới", null)
    fun span(code: String): Span? = listOf(D7, M1, M3, Y1, Y2).firstOrNull { it.code == code }

    /** Khoảng [code] thuộc phần đầy đủ: mốc xa hơn 1 tháng, hoặc một tháng chọn trong bảng ("m:<chỉ số>"). */
    fun paidRange(code: String): Boolean = code.startsWith("m:") || span(code)?.let { it.days == null || it.days > FREE_DAYS } == true

    private val FAR = listOf(M3, Y1, Y2)
    private val MID = listOf(M1, M3, Y1)
    private val NEAR = listOf(D7, M1, M3)

    fun profile(p: Purpose): Profile = baseProfile(p).let { b ->
        when (p) {
            // Cưới, mồ mả, động thổ: quyết định theo năm (Kim Lâu, Hoang Ốc, Tam Tai), xem tới 2 năm.
            Purpose.CUOI_HOI, Purpose.SANG_CAT, Purpose.DONG_THO -> b.copy(tier = Tier.MAJOR, spans = FAR, defaultSpan = Y1)
            // Ăn hỏi được chọn kỹ như ngày cưới; nhập trạch theo ngày xong nhà, mua nhà theo ngày chốt: xem gần.
            Purpose.DINH_HON, Purpose.LAP_BAN_THO -> b.copy(tier = Tier.MAJOR, spans = MID, defaultSpan = M3)
            Purpose.NHAP_TRACH, Purpose.MUA_NHA_DAT, Purpose.KHAI_TRUONG -> b.copy(tier = Tier.MAJOR, spans = MID, defaultSpan = M1)
            // Dời bàn thờ, trấn trạch: thường làm khi có việc (sửa nhà, chuyển nhà), xem ngắn nhưng vẫn chỉ ngày Tốt.
            Purpose.DOI_BAN_THO, Purpose.YEM_TRAN -> b.copy(tier = Tier.MAJOR, spans = NEAR, defaultSpan = M1)
            Purpose.CUNG_SAO_GIAI_HAN -> b.copy(tier = Tier.MEDIUM, spans = MID, defaultSpan = M3)
            Purpose.KY_HOP_DONG -> b.copy(tier = Tier.MEDIUM, spans = NEAR, defaultSpan = M1, officeDays = true)
            Purpose.MUA_XE -> b.copy(tier = Tier.MEDIUM, spans = NEAR, defaultSpan = M1)
            // Việc nhà nhỏ: ưu tiên ngày Tốt, ít thì kèm ngày dùng được; sửa bếp cần hẹn thợ nên mặc định 1 tháng, kê giường 7 ngày.
            Purpose.DAT_BEP -> b.copy(tier = Tier.MEDIUM, spans = listOf(D7, M1), defaultSpan = M1)
            Purpose.KE_GIUONG -> b.copy(tier = Tier.MEDIUM, spans = listOf(D7, M1), defaultSpan = D7)
            Purpose.DANG_KY_GIAY_TO, Purpose.NHAN_CONG -> b.copy(tier = Tier.MINOR, spans = NEAR, defaultSpan = D7, officeDays = true)
            else -> b.copy(tier = Tier.MINOR, spans = NEAR, defaultSpan = D7)
        }
    }

    private fun baseProfile(p: Purpose): Profile = when (p) {
        Purpose.CUOI_HOI -> Profile(listOf(Chi.THIN, Chi.TI, Chi.NGO), "Đón dâu", "7h–13h", true, true, true, subject = "cô dâu")
        Purpose.DINH_HON -> Profile(listOf(Chi.THIN, Chi.TI, Chi.NGO), "Giờ đẹp", "7h–13h", true, true, true)
        Purpose.KHAI_TRUONG -> Profile(listOf(Chi.THIN, Chi.TI, Chi.NGO), "Giờ khai trương", "7h–13h", true, true, false, taiThan = true)
        Purpose.DONG_THO -> Profile(DAYTIME, "Giờ động thổ", "ban ngày, 5h–17h", true, true, false, subject = "gia chủ")
        Purpose.NHAP_TRACH -> Profile(MORNING, "Giờ nhập trạch", "buổi sáng, 5h–13h", true, true, true, subject = "gia chủ")
        Purpose.MUA_NHA_DAT -> Profile(OFFICE, "Giờ tốt", "giờ hành chính, 7h–17h", true, true, false, subject = "gia chủ")
        Purpose.YEM_TRAN -> Profile(MORNING, "Giờ tốt", "buổi sáng, 5h–13h", true, false, false, subject = "gia chủ")
        Purpose.MUA_XE -> Profile(OFFICE, "Giờ tốt", "giờ hành chính, 7h–17h", true, true, false)
        Purpose.KY_HOP_DONG, Purpose.NHAN_CONG, Purpose.DANG_KY_GIAY_TO, Purpose.THI_CU ->
            Profile(OFFICE, "Giờ tốt", "giờ hành chính, 7h–17h", false, false, false)
        Purpose.XUAT_HANH -> Profile(DAYTIME, "Giờ xuất hành", "ban ngày, theo Lý Thuần Phong", false, false, false, lyThuanPhong = true, directions = true)
        Purpose.SANG_CAT -> Profile(listOf(Chi.TY, Chi.SUU, Chi.DAN, Chi.MAO), "Giờ làm lễ", "đêm đến rạng sáng, 23h–7h", true, false, false)
        Purpose.LAP_BAN_THO, Purpose.DOI_BAN_THO -> Profile(MORNING, "Giờ làm lễ", "buổi sáng, 5h–13h", true, false, false)
        Purpose.CUNG_SAO_GIAI_HAN -> Profile(listOf(Chi.DAU, Chi.TUAT, Chi.HOI), "Giờ cúng", "buổi tối, 17h–23h", true, false, false)
        // Việc nhà: giờ hoàng đạo ban ngày, bỏ giờ xung tuổi người nấu / hai vợ chồng. Không lọc tháng 7 âm (việc nhỏ, tùy nhà).
        Purpose.DAT_BEP -> Profile(DAYTIME, "Giờ đặt bếp", "ban ngày, 5h–17h", false, false, false, subject = "người nấu")
        Purpose.KE_GIUONG -> Profile(DAYTIME, "Giờ kê giường", "ban ngày, 5h–17h", false, false, false)
        else -> Profile(DAYTIME, "Giờ tốt", "ban ngày, 5h–17h", true, false, false)
    }

    /**
     * Kế hoạch [months] tháng dương, từ ngày mai đến hết tháng thứ [months] (tính cả tháng này).
     * [persons]: cưới hỏi là chú rể + cô dâu; việc khác một người (vai "Gia chủ" khi làm nhà) hoặc rỗng (không theo tuổi).
     * [female]: giới tính gia chủ khi làm nhà (nữ không xét Kim Lâu làm nhà); null = chưa rõ.
     */
    fun plan(
        purpose: Purpose, persons: List<Person>, today: Int, months: Int = profile(purpose).planMonths, female: Boolean? = null,
        dongChiAge: Boolean = AgeReckon.dongChi,
    ): PickPlan {
        val prof = profile(purpose)
        val dc = dcOn(purpose, persons, dongChiAge)
        val borrow = Borrow(purpose, persons, female)
        val s0 = LunarCalendar.jdToDate(today)
        val monthList = (0 until months).map { k ->
            val m0 = s0.month - 1 + k
            val y = s0.year + m0 / 12
            val m = m0 % 12 + 1
            val first = LunarCalendar.jdFromDate(1, m, y)
            val next = if (m == 12) LunarCalendar.jdFromDate(1, 1, y + 1) else LunarCalendar.jdFromDate(1, m + 1, y)
            PickMonth(y, m, if (k == 0) today + 1 else first, next - 1)
        }
        val end = monthList.last().lastJd
        val infos = (today + 1..end).map { DayCalculator.of(it) }
        val ageYears = infos.map { ageYear(it.jd, it.lunar, dc) }
        val years = ageYears.distinct().map { y ->
            val start = yearStart(y, dc) ?: infos.first().jd
            val last = (yearStart(y + 1, dc) ?: (infos.last().jd + 1)) - 1
            yearChecks(purpose, borrow.personsFor(y), y, start, last, female).copy(leader = borrow.leaderFor(y))
        }
        val tags = years.associate { it.lunarYear to yearTag(purpose, it) }
        val days = infos.mapIndexed { i, info ->
            val y = ageYears[i]
            day(info, purpose, prof, borrow.personsFor(y), info.jd - today, tags[y])
                .copy(ageYear = y, leader = borrow.leaderFor(y), monthClash = monthClash(purpose, borrow.owner?.year, info.lunar))
        }
        return PickPlan(
            purpose, prof, days, years, monthList, ageNote(purpose, persons, s0.year),
            leader = years.any { it.leader != null }, dongChiAge = dc,
            ownerYear = borrow.owner?.year?.takeIf { purpose in HOUSE },
        )
    }

    /** Cách tính tuổi từ Đông Chí chỉ có nghĩa khi xem ngày cưới có tuổi cô dâu (Kim Lâu chỉ xét khi cưới). */
    fun dcOn(purpose: Purpose, persons: List<Person>, dongChiAge: Boolean): Boolean =
        dongChiAge && purpose == Purpose.CUOI_HOI && persons.any { it.role == "Cô dâu" }

    /** Năm tuổi của ngày [jd]: năm âm; nhà tính tuổi từ Đông Chí ([dc]) thì từ Đông Chí đến trước Tết đã là năm sau. */
    fun ageYear(jd: Int, lunar: LunarDate, dc: Boolean): Int =
        if (dc && lunar.month >= 11 && jd >= WeddingYears.dongChi(lunar.year)) lunar.year + 1 else lunar.year

    /** Ngày đầu năm tuổi [y]: Tết, hoặc Đông Chí trước Tết đó khi tính tuổi từ Đông Chí. */
    private fun yearStart(y: Int, dc: Boolean): Int? = if (dc) WeddingYears.dongChi(y - 1) else lunarNewYear(y)

    /**
     * Mượn tuổi làm nhà (CN-c): người đứng lễ ([DUNG_LE] trong danh sách tuổi) chỉ thay gia chủ ở những năm gia chủ phạm Kim Lâu,
     * Hoang Ốc, Tam Tai; năm gia chủ không phạm thì gia chủ tự đứng, chấm theo tuổi gia chủ.
     */
    private class Borrow(val purpose: Purpose, val persons: List<Person>, val female: Boolean?) {
        val owner = persons.firstOrNull { it.role != DUNG_LE }
        val leader = persons.firstOrNull { it.role == DUNG_LE }
        private val on = purpose in HOUSE && owner != null && leader != null
        private val bad = HashMap<Int, Boolean>()
        fun ownerBad(y: Int): Boolean = bad.getOrPut(y) { owner != null && yearChecks(purpose, listOf(owner), y, 0, 0, female).isBad }
        fun leaderFor(y: Int): Int? = leader?.year?.takeIf { on && ownerBad(y) }
        fun personsFor(y: Int): List<Person> = if (!on || ownerBad(y)) persons else listOf(owner!!)
    }

    /** Tuổi dùng để chấm ngày [jd] (bỏ người đứng lễ ở năm gia chủ không phạm), như [plan]. */
    fun personsAt(purpose: Purpose, persons: List<Person>, jd: Int, female: Boolean?, dongChiAge: Boolean = AgeReckon.dongChi): List<Person> {
        val l = LunarCalendar.jdToLunar(jd)
        return Borrow(purpose, persons, female).personsFor(ageYear(jd, l, dcOn(purpose, persons, dongChiAge)))
    }

    /** Chấm một ngày ngoài kế hoạch (bảng một ngày, bảng so): cùng cách tính tuổi, cùng luật mượn tuổi với [plan]. */
    fun dayAt(purpose: Purpose, persons: List<Person>, jd: Int, today: Int, female: Boolean?, dongChiAge: Boolean = AgeReckon.dongChi): PickDay {
        val info = DayCalculator.of(jd)
        val y = ageYear(jd, info.lunar, dcOn(purpose, persons, dongChiAge))
        val b = Borrow(purpose, persons, female)
        val ps = b.personsFor(y)
        return day(info, purpose, profile(purpose), ps, jd - today, yearTagAt(purpose, ps, y, female))
            .copy(ageYear = y, leader = b.leaderFor(y), monthClash = monthClash(purpose, b.owner?.year, info.lunar))
    }

    /** Kim Lâu cô dâu theo tuổi mụ năm âm [lunarYear] (quá 75 tuổi mụ không nói, như [yearChecks]). */
    private fun brideKimLau(birthYear: Int, lunarYear: Int): Boolean =
        YearAgeChecks.lunarAge(birthYear, lunarYear).let { it in 1..75 && YearAgeChecks.kimLau(it) != null }

    /**
     * Ngày [jd] (năm âm [lunar]) nằm từ Đông Chí đến trước Tết và Kim Lâu cô dâu đổi khi sang năm âm sau: nhà tính tuổi từ Đông Chí
     * thấy khác ([DongChi]). Chỉ việc cưới (Kim Lâu xét khi cưới, lễ ăn hỏi không xét). Đông Chí luôn rơi vào tháng 11 âm.
     */
    fun dongChi(purpose: Purpose, persons: List<Person>, jd: Int, lunar: LunarDate): DongChi? {
        if (purpose != Purpose.CUOI_HOI || lunar.month < 11) return null
        val bride = persons.firstOrNull { it.role == "Cô dâu" } ?: return null
        if (jd < WeddingYears.dongChi(lunar.year)) return null
        val now = brideKimLau(bride.year, lunar.year)
        val next = brideKimLau(bride.year, lunar.year + 1)
        return when {
            !now && next -> DongChi.IN
            now && !next -> DongChi.OUT
            else -> null
        }
    }

    /** Luật Hôn nhân và Gia đình: nữ từ đủ 18, nam từ đủ 20 tuổi. Tuổi thật xấp xỉ theo năm dương hiện tại. */
    private fun ageNote(purpose: Purpose, persons: List<Person>, solarYear: Int): String? {
        if (purpose !in WEDDING) return null
        val young = persons.any { p -> (p.role == "Cô dâu" && solarYear - p.year < 18) || (p.role == "Chú rể" && solarYear - p.year < 20) }
        return if (young) "Theo luật, nữ từ đủ 18 tuổi, nam từ đủ 20 tuổi mới được đăng ký kết hôn." else null
    }

    private fun yearChecks(purpose: Purpose, persons: List<Person>, y: Int, start: Int, end: Int, female: Boolean?): PickYear {
        if (purpose == Purpose.CUOI_HOI) {
            val bride = persons.firstOrNull { it.role == "Cô dâu" } ?: return PickYear(y, start, end, null, emptyList(), emptyList())
            val age = YearAgeChecks.lunarAge(bride.year, y)
            // Quá 75 tuổi mụ thì không nói Kim Lâu (thường là chọn nhầm năm sinh, hoặc không còn ý nghĩa).
            val kl = if (age > 75) null else YearAgeChecks.kimLau(age)
            return PickYear(y, start, end, age, listOfNotNull(kl?.label), if (kl == null) listOf("Kim Lâu") else emptyList())
        }
        val p = persons.firstOrNull()
        if (purpose !in HOUSE || p == null) return PickYear(y, start, end, null, emptyList(), emptyList())
        val age = YearAgeChecks.lunarAge(p.year, y)
        if (age < 16) return PickYear(y, start, end, null, emptyList(), emptyList())
        // Người đứng lễ khi mượn tuổi là nam: luôn xét Kim Lâu (giới tính [female] là của gia chủ).
        val lead = p.role == DUNG_LE
        val female = female.takeIf { !lead }
        val kl = if (female == true) null else YearAgeChecks.kimLau(age)
        val ho = YearAgeChecks.hoangOc(age)
        val tt = YearAgeChecks.tamTai(p.year, y)
        // F-CN-e: cùng luật đứng tên với Tử vi năm, Cá nhân ([HouseRule]). Gia chủ: chặn khi Kim Lâu (nam), Hoang Ốc xấu, thiên khắc
        // địa xung với năm; Tam Tai, thế Thái Tuế khác chỉ là lưu ý ([PickYear.notes]), gia chủ vẫn tự đứng tên.
        // Người đứng lễ (tuổi mượn) giữ lọc chặt như trước: Tam Tai cũng vào [PickYear.bad].
        val heavy = PickTuvi.heavyClash(p.year, y)
        val bad = buildList {
            kl?.let { add(it.label) }; if (ho != null && !ho.isGood) add("Hoang Ốc (${ho.name})")
            if (heavy) add(PickTuvi.THIEN_KHAC)
            if (lead) tt?.let { add("Tam Tai") }
        }
        val ok = buildList { if (kl == null && female != true) add("Kim Lâu"); if (ho?.isGood == true) add("Hoang Ốc"); if (tt == null) add("Tam Tai") }
        val notes = if (lead) emptyList() else PickTuvi.notes(p.year, y, female == true)
        return PickYear(y, start, end, age, bad, ok, notes = notes)
    }

    /**
     * Lời lưu ý của năm làm nhà khi gia chủ vẫn tự đứng tên được (F-CN-e), cùng ý lời Tử vi năm ([com.rvn.licham.core.tuvi.YearlyText.houseNote]):
     * phạm Thái Tuế thì chọn tháng hợp tuổi, Tam Tai thì làm từ từ. Null nếu [notes] rỗng.
     */
    fun houseNoteLine(notes: List<String>): String? {
        if (notes.isEmpty()) return null
        val tue = notes.any { "Thái Tuế" in it }
        return PickTuvi.houseLight(notes) + if (tue) ", chọn tháng hợp tuổi" else ", làm từ từ, chọn ngày kỹ"
    }

    /** Nhãn năm phạm tuổi cho một năm âm (dùng khi giải thích một ngày ngoài khoảng đã tính). */
    fun yearTagAt(purpose: Purpose, persons: List<Person>, lunarYear: Int, female: Boolean?): String? =
        yearAt(purpose, persons, lunarYear, female)?.let { yearTag(purpose, it) }

    /** Kết quả xét năm âm [lunarYear] cho [persons] (cùng [plan]); null nếu không tìm được Tết năm đó. */
    fun yearAt(purpose: Purpose, persons: List<Person>, lunarYear: Int, female: Boolean?): PickYear? {
        val start = lunarNewYear(lunarYear) ?: return null
        val end = (lunarNewYear(lunarYear + 1) ?: (start + 354)) - 1
        return yearChecks(purpose, persons, lunarYear, start, end, female)
    }

    private fun yearTag(purpose: Purpose, y: PickYear): String? = y.bad.firstOrNull()?.let { b ->
        when {
            b.startsWith("Kim Lâu") -> "Năm Kim Lâu"
            b.startsWith("Hoang Ốc") -> "Năm Hoang Ốc"
            // F-CN-e: năm thiên khắc địa xung với tuổi (chặn tự đứng tên như Kim Lâu, Hoang Ốc).
            b == PickTuvi.THIEN_KHAC -> "Năm thiên khắc địa xung"
            else -> "Năm $b"
        }
    }

    fun day(info: DayInfo, purpose: Purpose, prof: Profile, persons: List<Person>, left: Int, yearTag: String?): PickDay {
        val p = GoodDays.day(info, purpose, persons, left)
        val l = info.lunar
        val years = persons.map { it.year }
        // CN-d: giờ Nhật Phá (giờ xung chi ngày) không bao giờ được gợi ý, ở mọi việc ([hours] đã bỏ). Cưới hỏi: trong khung 7h–13h
        // không còn giờ thì đưa giờ hoàng đạo hợp tuổi gần khung nhất trong 3h–19h ([outsideHours], CN-h), kèm "sớm hơn thường lệ".
        // Không còn giờ nào thì ngày không có giờ gợi ý; [PickDay.hoursPha] ghi là chỉ còn giờ Nhật Phá (để giải thích, không gợi ý giờ đó).
        val wed = purpose in WEDDING
        val inWindow = hours(info, prof, years)
        val phaIn = phaHours(info, prof, years)
        val outside = if (inWindow.isEmpty() && wed) outsideHours(info, prof, years) else emptyList()
        val mainHours = inWindow.ifEmpty { outside }
        // Cưới, ngày trùng tuổi (tự hình) dùng được nếu "chọn giờ tam hợp với tuổi này": giờ gợi ý là giờ tam hợp đó
        // (ưu tiên giờ hoàng đạo), không phải giờ trong khung 7h–13h. Tuổi Hợi: Mão, Mùi.
        val selfChi = info.canChiDay.chi.takeIf { ch ->
            purpose in WEDDING && p.conditions.isNotEmpty() && ch in SELF_PUNISH && persons.any { CanChiCalculator.year(it.year).chi == ch }
        }
        val chis = years.map { CanChiCalculator.year(it).chi }
        val tamHop = selfChi?.let { sc ->
            Chi.entries.filter { h -> (h.ordinal - sc.ordinal).mod(12) in setOf(4, 8) && chis.none { c -> (h.ordinal - c.ordinal).mod(12) == 6 } }
                .let { all -> all.filter { it in info.gioHoangDao }.ifEmpty { all } }
        }.orEmpty()
        val useTamHop = tamHop.isNotEmpty()
        // CN-h: cưới hỏi mà từ 3h đến 19h không còn giờ hoàng đạo hợp tuổi (bỏ giờ Nhật Phá) thì ngày không xếp Tốt: hạ còn mức dùng được,
        // ghi lý do ở [PickDay.capNote]. Ngày trùng tuổi có giờ tam hợp không tính (đã có giờ gợi ý).
        val noHourCap = wed && !useTamHop && mainHours.isEmpty() && p.grade.ordinal >= Grade.TOT.ordinal && p.avoidReason == null
        val grade = if (noHourCap) Grade.BINH_THUONG else p.grade
        return PickDay(
            jd = info.jd, solar = info.solar, lunar = l, weekday = weekdayIndex(info.jd),
            grade = grade, hoangDao = p.hoangDao, deity = p.deity, truc = info.truc,
            reason = reason(info, prof, p.hoangDao, p.deity, persons, purpose, p.grade),
            hours = if (useTamHop) tamHop else mainHours,
            hoursOutside = !useTamHop && inWindow.isEmpty() && outside.isNotEmpty(),
            phaOnly = (phaIn + (if (wed) phaHours(info, prof.copy(window = outsideWindow(prof)), years) else emptyList())).firstOrNull()
                ?.takeIf { !useTamHop && mainHours.isEmpty() },
            phaSkipped = phaIn.firstOrNull()?.takeIf { !useTamHop && inWindow.isEmpty() && outside.isNotEmpty() },
            tamHopFor = selfChi.takeIf { useTamHop },
            personGrades = p.persons,
            capNote = if (noHourCap) NO_HOUR_CAP else p.warn?.takeIf { p.demoted }?.substringBefore(" · nên chỉ"),
            lunarYear = l.year, yearTag = yearTag, month7 = l.month == 7,
            nearTet = purpose == Purpose.CUOI_HOI && l.month == 12 && !l.isLeap && l.day >= 23,
            avoidReason = p.avoidReason, warns = if (p.demoted) emptyList() else p.warns, demoted = p.demoted,
            conditions = p.conditions,
            dongChi = dongChi(purpose, persons, info.jd, l),
        )
    }

    /** CN-h: lý do hạ mức ngày cưới không còn giờ hợp tuổi nào từ 3h đến 19h ([PickDay.capNote]). */
    const val NO_HOUR_CAP = "Chưa có giờ hoàng đạo hợp tuổi từ 3h đến 19h"

    /** CN-h: giờ có thể làm lễ cưới ngoài khung thường dùng: 3h–19h (Dần đến Dậu). */
    private val WED_DAY = Chi.entries.filter { it.ordinal in Chi.DAN.ordinal..Chi.DAU.ordinal }

    /** Các giờ trong 3h–19h nằm ngoài khung của việc (cưới: Dần, Mão, Mùi, Thân, Dậu). */
    fun outsideWindow(prof: Profile): List<Chi> = WED_DAY.filter { it !in prof.window }

    /**
     * CN-h: khung 7h–13h không còn giờ thì tìm mọi giờ hoàng đạo hợp tuổi trong 3h–19h (bỏ giờ Nhật Phá, giờ xung tuổi), lấy giờ gần khung
     * nhất (Mão, Mùi trước; rồi Dần, Thân; rồi Dậu). Ngày Tuất cặp Ất Hợi / Mậu Dần: Thìn là Nhật Phá, không có Mão, Mùi, nên đón dâu
     * 3h–5h (Dần, Tư Mệnh), không phải "chưa có giờ". Dùng chung danh sách ngày và lịch giờ ngày cưới ([WeddingHours.plan]).
     */
    fun outsideHours(info: DayInfo, prof: Profile, years: List<Int>): List<Chi> {
        val all = hours(info, prof.copy(window = outsideWindow(prof)), years)
        if (all.isEmpty()) return all
        val lo = prof.window.minOf { it.ordinal }
        val hi = prof.window.maxOf { it.ordinal }
        fun dist(h: Chi) = if (h.ordinal < lo) lo - h.ordinal else h.ordinal - hi
        val near = all.minOf(::dist)
        return all.filter { dist(it) == near }
    }

    /** Giờ Nhật Phá: chi giờ lục xung chi ngày. Nhiều nơi kiêng làm lễ cưới giờ này. */
    fun nhatPha(h: Chi, dayChi: Chi): Boolean = (h.ordinal - dayChi.ordinal).mod(12) == 6

    /** Bỏ giờ Nhật Phá (CN-d: không giữ lại kể cả khi không còn giờ nào). */
    fun dropNhatPha(hours: List<Chi>, dayChi: Chi): List<Chi> = hours.filter { !nhatPha(it, dayChi) }

    /**
     * Giờ hoàng đạo (xuất hành: giờ Lý Thuần Phong tốt) trong khung của việc, bỏ giờ lục xung hoặc tự hình với tuổi [years], và bỏ giờ
     * Nhật Phá (giờ xung chi ngày). Hàm lọc giờ dùng chung cho mọi việc (cưới, dạm ngõ, ăn hỏi, nhà cửa, sửa bếp, kê giường...): giờ
     * Nhật Phá không bao giờ được gợi ý (CN-d).
     */
    fun hours(info: DayInfo, prof: Profile, years: List<Int>): List<Chi> =
        hoursAll(info, prof, years).filter { !nhatPha(it, info.canChiDay.chi) }

    /** Giờ hợp tuổi trong khung nhưng là giờ Nhật Phá, đã bị [hours] bỏ: chỉ để giải thích vì sao vắng giờ đó. */
    fun phaHours(info: DayInfo, prof: Profile, years: List<Int>): List<Chi> =
        hoursAll(info, prof, years).filter { nhatPha(it, info.canChiDay.chi) }

    private fun hoursAll(info: DayInfo, prof: Profile, years: List<Int>): List<Chi> {
        val chis = years.map { CanChiCalculator.year(it).chi }
        val base = if (prof.lyThuanPhong) Traditions.lyThuanPhong(info.lunar).filter { it.good }.map { it.chi } else info.gioHoangDao
        return base.filter { h -> h in prof.window && chis.none { c -> (h.ordinal - c.ordinal).mod(12) == 6 || (h == c && h in SELF_PUNISH) } }
            .sortedBy { it.ordinal }
    }

    private fun reason(info: DayInfo, prof: Profile, hoangDao: Boolean, deity: String, persons: List<Person>, purpose: Purpose, grade: Grade): String = buildList {
        // Ngày Hắc đạo vẫn Tốt nhờ nhiều sao tốt: nói lý do tốt, không nêu tên thần hắc đạo.
        // Cưới: ngày hắc đạo có sao Đức, Thiên Xá, Thiên Nguyện không bị giữ trần "Tốt" (Hiệp Kỷ quyển 10). Lên "Rất tốt" thì nói thật
        // là ngày hắc đạo, được sao nào đỡ, để người xem không tưởng là ngày hoàng đạo.
        val virtues = info.catTinh.map { it.name }.filter { it in com.rvn.licham.core.score.EngineMode.VIRTUE }.distinct()
        val virtueLead = purpose in WEDDING && grade == Grade.RAT_TOT && virtues.isNotEmpty() && !hoangDao && com.rvn.licham.core.day.HoangDao.of(info).isHacDao
        // CN-h: nêu tên 2–3 sao tốt chính của ngày cho đúng việc (sao Ngọc Hạp có điểm cao nhất theo việc), không nói chung "nhiều sao tốt".
        val stars = goodStars(info, purpose, if (hoangDao || virtueLead) 2 else 3).filter { !virtueLead || it !in virtues }
        add(
            when {
                hoangDao -> "Hoàng đạo $deity"
                virtueLead -> "Ngày hắc đạo $deity, được sao ${virtues.joinToString(", ")} đỡ"
                stars.isNotEmpty() -> "Sao tốt ${stars.joinToString(", ")}"
                else -> "Ít sao xấu"
            },
        )
        if ((hoangDao || virtueLead) && stars.isNotEmpty()) add("sao ${stars.joinToString(", ")}")
        if (prof.directions) {
            add("hướng Hỷ Thần ${XuatHanhDirections.hyThan(info.canChiDay.can)}")
        } else if (prof.taiThan) {
            add("hướng Tài Thần ${XuatHanhDirections.taiThan(info.canChiDay.can).direction}")
        } else if (trucGood(info.truc, purpose)) add("trực ${info.truc.label}")
        val rel = persons.mapNotNull { p ->
            AgeCompatibility.of(info, p.year).chiRelation.takeIf { it == "Tam hợp" || it == "Lục hợp" }?.let { it to p.role }
        }
        rel.firstOrNull()?.let { (r, role) -> add("${r.lowercase()} tuổi" + if (role.isEmpty()) "" else " ${role.lowercase()}") }
    }.joinToString(" · ")

    /**
     * CN-h: sao tốt chính của ngày cho việc [purpose]: sao Ngọc Hạp (cát tinh) có điểm dương theo bảng điểm của việc ([EngineMode.ngocHapScore],
     * cùng bảng chấm mức ngày), điểm cao trước, tối đa [n] sao; tên bỏ phần trong ngoặc ("Thiên Mã (Lộc Mã)" thành "Thiên Mã").
     */
    fun goodStars(info: DayInfo, purpose: Purpose, n: Int = 3): List<String> =
        info.catTinh.map { it.name }.distinct()
            .map { it to com.rvn.licham.core.score.EngineMode.ngocHapScore(purpose, it, 0.0) }
            // Bỏ sao mang tên thần hoàng đạo (đã nói ở vế "Hoàng đạo …", ngày hắc đạo thì không nêu) và sao Tam Hợp, Lục Hợp (dễ lẫn với hợp tuổi).
            .filter { it.second > 0.0 && "Hoàng Đạo" !in it.first && it.first !in setOf("Tam Hợp", "Lục Hợp") }
            .sortedByDescending { it.second }
            .map { it.first.substringBefore(" (").trim() }
            .distinct().take(n)

    /** Trực hợp việc: điểm trực theo bảng của việc dương (bảng không có thì theo năm trực tốt chung Trừ, Mãn, Định, Thành, Khai). */
    private fun trucGood(truc: Truc, purpose: Purpose): Boolean =
        com.rvn.licham.core.score.EngineMode.trucScore(purpose, truc.label, if (truc in GOOD_TRUC) 1.0 else 0.0) > 0.0

    fun visible(d: PickDay, avoid7: Boolean): Boolean = !(avoid7 && d.month7)

    /** F-CN-g: nhãn ngày rơi vào tháng âm xung tuổi gia chủ ([PickDay.monthClash]). */
    const val MONTH_CLASH = "Tháng xung tuổi, nên tránh"

    /**
     * F-CN-g: tháng âm của [lunar] xung tuổi gia chủ [ownerYear] (tháng Giêng là Dần, tháng Mười Một là Tý; tháng nhuận theo tháng
     * chính), chỉ xét cho động thổ, nhập trạch (việc Tử vi năm, Cá nhân có lời dặn tháng). Tháng xung tuổi chấm "Cần giữ" ở lưới
     * tháng của Tử vi năm mọi năm ([com.rvn.licham.core.tuvi.YearlyTuVi.monthGrade]).
     */
    fun monthClash(purpose: Purpose, ownerYear: Int?, lunar: LunarDate): Boolean =
        ownerYear != null && purpose in HOUSE_YEAR_PURPOSES &&
            (Chi.of(lunar.month + 1).ordinal - CanChiCalculator.year(ownerYear).chi.ordinal).mod(12) == 6

    /** Giờ làm lễ dùng được không cần nhãn: có giờ, trong khung thường dùng, không phải giờ Nhật Phá. */
    fun hoursFine(d: PickDay): Boolean = d.hours.isNotEmpty() && !d.hoursOutside && !d.hoursPha

    /**
     * Ngày có lưu ý của ngày (Nguyệt Tận, ngày trùng tuổi…), CN-e: nhiều nhà tránh khởi việc lớn những ngày này. Quy tắc chung cho
     * mọi chỗ chọn ngày nổi bật (ngày đẹp nhất, cuối tuần đẹp nhất, gần nhất hợp, bản miễn phí lẫn đầy đủ, thẻ ở Xem ngày): không
     * chọn ngày này khi còn ngày tốt cùng mức không vướng; nếu vẫn chọn (không còn ngày nào khác) thì luôn kèm nhãn lưu ý.
     */
    fun flagged(d: PickDay): Boolean = d.warns.isNotEmpty()

    /**
     * Mức để xếp "ngày đẹp nhất" (CN-c): ngày chỉ dùng được giờ Nhật Phá hạ một bậc. CN-e: ngày có lưu ý ([flagged]) cũng hạ
     * một bậc, nên "Rất tốt, ngày Nguyệt Tận" đứng ngang "Tốt" không vướng và xếp sau nó (ít lời dè chừng hơn).
     */
    fun rankGrade(d: PickDay): Int = d.grade.ordinal - (if (d.hoursPha) 1 else 0) - (if (flagged(d)) 1 else 0)

    /**
     * CN-e: ngày có lưu ý mà trong [pool] còn ngày tốt không vướng, cùng nhóm năm, mức xếp không thấp hơn: không đưa lên đầu,
     * kể cả khi nó là cuối tuần (cưới) hay sớm hơn.
     */
    fun shadowed(d: PickDay, pool: List<PickDay>): Boolean =
        flagged(d) && pool.any { o -> o.jd != d.jd && o.good && !flagged(o) && o.yearBad == d.yearBad && rankGrade(o) >= rankGrade(d) }

    /** CN-e: vì sao ngày có lưu ý không nên khởi việc lớn, một vế ngắn: "ngày Nguyệt Tận (cuối tháng âm), nhiều nhà tránh khởi việc lớn". */
    fun flagWhy(d: PickDay): String = d.warns.firstOrNull().orEmpty().let { w ->
        when {
            w.contains("Nguyệt Tận") -> "ngày Nguyệt Tận (cuối tháng âm), nhiều nhà tránh khởi việc lớn"
            w.startsWith("ngày ") -> "$w, nhiều nhà dè chừng khi làm việc lớn"
            else -> "có lưu ý $w"
        }
    }

    /** CN-e: ngày tốt gần nhất không vướng lưu ý; không có thì ngày tốt gần nhất (khi ấy nơi hiện phải kèm nhãn lưu ý). */
    fun <T> nearestClean(days: Sequence<T>, good: (T) -> Boolean, flagged: (T) -> Boolean): T? {
        var firstFlagged: T? = null
        for (d in days) {
            if (!good(d)) continue
            if (!flagged(d)) return d
            if (firstFlagged == null) firstFlagged = d
        }
        return firstFlagged
    }

    /**
     * Ô ngày nổi bật đã chốt (CN-f). [hero]: ngày lên thẻ lớn; [alt]: lựa chọn thứ hai (không bao giờ là ngày có lưu ý khi
     * [hero] không vướng); [closer]: ngày có lưu ý sớm hơn [hero], chỉ hiện thành dòng phụ "Gần hơn: …" ([closerText]);
     * [outside]: [hero] nằm ngoài khoảng đang xem (khoảng đó chỉ có ngày vướng lưu ý); [onlyFlagged]: 12 tháng tới không có
     * ngày tốt nào không vướng nên [hero] vẫn là ngày có lưu ý (thẻ ghi "NGÀY TỐT, CÓ LƯU Ý").
     */
    data class HeroPick(
        val hero: PickDay, val alt: PickDay?, val closer: PickDay? = null, val outside: Boolean = false, val onlyFlagged: Boolean = false,
        /** Ngày sớm hơn cùng mức bị bỏ qua vì giờ chưa ổn ([earlierSkipped], [skipReason]); không phải ngày có lưu ý. */
        val skipped: PickDay? = null,
    )

    /** Khoảng tìm ngày không vướng khi khoảng đang xem chỉ có ngày có lưu ý (như ô "Ngày tốt gần nhất"). */
    const val CLEAN_REACH = 366

    /**
     * CN-f: một hàm chung chọn ngày nổi bật cho mọi việc, mọi chỗ có thẻ nổi bật (bản miễn phí lẫn đầy đủ, lời cho Thầy).
     * Việc trọng đại: [picks] (ngày đẹp nhất) và [earlierPick]; việc khác: [nearestPicks] (ngày gần nhất nên làm). Rồi [settle]:
     * ngày có lưu ý (Nguyệt Tận…) không bao giờ lên thẻ khi còn ngày tốt không vướng trong khoảng xét. [limit]: jd cuối khoảng
     * đang xem. [weekendOnly]: bộ lọc "Chỉ cuối tuần" đang bật.
     */
    fun heroPick(
        plan: PickPlan, limit: Int, today: Int, avoid7: Boolean, weekendOnly: Boolean = false, parents: List<WeddingHours.Parent> = emptyList(),
    ): HeroPick? {
        val major = plan.profile.tier == Tier.MAJOR
        val inRange = plan.copy(days = plan.days.filter { it.jd <= limit })
        val ps = if (major) picks(inRange, avoid7, count = 3, parents = parents) else nearestPicks(inRange.days, avoid7, plan.profile.officeDays)
        val h0 = ps.firstOrNull() ?: return null
        val alt0 = (if (major) earlierPick(inRange, h0, avoid7) else null) ?: ps.drop(1).firstOrNull { !flagged(it) } ?: ps.getOrNull(1)
        val h = settle(plan, h0, alt0, limit, today, avoid7, weekendOnly)
        if (!major || h.onlyFlagged || h.outside) return h
        // CN-d: ngày sớm hơn cùng mức mà ô này bỏ qua. Bỏ qua vì lưu ý (Nguyệt Tận…) thì nói bằng dòng "Gần hơn"; vì giờ chưa ổn
        // thì nói bằng câu "Bỏ qua …" ([skipReason]).
        val sk = earlierSkipped(inRange, h.hero, h.alt, avoid7)?.takeIf { it.jd != h.closer?.jd } ?: return h
        return if (flagged(sk)) (if (h.closer == null) h.copy(closer = sk) else h) else h.copy(skipped = sk)
    }

    /**
     * CN-f, quy tắc chung: ngày có lưu ý xếp sau ngày cùng mức không vướng; ngày nổi bật phải là ngày không vướng nếu có một ngày
     * như thế trong khoảng xét (trong khoảng đang xem trước, không có thì ngày tốt gần nhất trong [CLEAN_REACH] ngày, cùng nhóm năm
     * hoặc tốt hơn: không đổi ngày Nguyệt Tận lấy ngày rơi vào năm Kim Lâu). Ngày có lưu ý sớm hơn chỉ còn là dòng phụ [HeroPick.closer].
     */
    fun settle(plan: PickPlan, h0: PickDay, alt0: PickDay?, limit: Int, today: Int, avoid7: Boolean, weekendOnly: Boolean = false): HeroPick {
        val office = plan.profile.officeDays
        // Lựa chọn thứ hai là ngày có lưu ý: không đưa thành ô "Hoặc ngày…" (mức "Rất tốt" mà không kèm lưu ý dễ hiểu nhầm),
        // ngày đó sớm hơn thì thành dòng "Gần hơn".
        if (!flagged(h0)) {
            val altFlag = alt0?.takeIf { flagged(it) }
            return HeroPick(h0, alt0?.takeIf { !flagged(it) }, closer = altFlag?.takeIf { it.jd < h0.jd })
        }
        val cand = plan.days.filter {
            it.jd != h0.jd && it.good && !flagged(it) && visible(it, avoid7) && (!weekendOnly || it.weekend) && !(office && it.weekend) &&
                it.jd <= today + CLEAN_REACH && (h0.yearBad || !it.yearBad) && (h0.monthClash || !it.monthClash)
        }
        val inside = cand.filter { it.jd <= limit }
        val clean = if (plan.profile.tier == Tier.MAJOR) inside.maxWithOrNull(compareBy<PickDay> { rankGrade(it) }.thenByDescending { -it.jd }) ?: cand.firstOrNull()
        else inside.firstOrNull() ?: cand.firstOrNull()
        if (clean == null) return HeroPick(h0, alt0?.takeIf { !flagged(it) }, onlyFlagged = true)
        val closer = listOfNotNull(h0, alt0?.takeIf { flagged(it) }).filter { it.jd < clean.jd }.minByOrNull { it.jd }
        return HeroPick(clean, alt0?.takeIf { !flagged(it) && it.jd != clean.jd }, closer = closer, outside = clean.jd > limit)
    }

    /**
     * Mốc miễn phí không có ngày nên chọn: ngày tốt gần nhất ngoài mốc (không vướng lưu ý trước), kèm ngày có lưu ý sớm hơn
     * làm dòng "Gần hơn" (CN-f, cùng quy tắc với [settle]).
     */
    fun nearestOutside(plan: PickPlan, limit: Int, avoid7: Boolean, weekendOnly: Boolean = false): HeroPick? {
        val ds = plan.days.filter { it.jd > limit && it.good && visible(it, avoid7) }
        val d = nearestClean(ds.asSequence(), { !weekendOnly || it.weekend }, ::flagged) ?: nearestClean(ds.asSequence(), { true }, ::flagged) ?: return null
        val closer = if (flagged(d)) null else ds.firstOrNull { it.jd < d.jd && flagged(it) && (!weekendOnly || it.weekend) }
        return HeroPick(d, null, closer = closer, outside = true)
    }

    /** CN-f: dòng phụ cho ngày có lưu ý sớm hơn: "Gần hơn: 8/12 (Tốt nhưng là ngày Nguyệt Tận, có nơi kiêng)". */
    fun closerText(d: PickDay): String {
        val w = d.warns.firstOrNull().orEmpty()
        val why = if (w.startsWith("ngày ")) "là $w" else "có lưu ý $w"
        return "Gần hơn: ${d.solar.day}/${d.solar.month} (${d.grade.label} nhưng $why, có nơi kiêng)"
    }

    /**
     * CN-f: câu dưới thẻ, ghi rõ ngày được nói tới (không nói "ngày trên"). [spanLabel]: "1 tháng tới", "7 ngày tới"…
     * Thẻ là ngày không vướng ngoài khoảng: "1 tháng tới chỉ có ngày tốt vướng lưu ý; 1/2/2027 là ngày tốt gần nhất không vướng."
     * Thẻ vẫn là ngày có lưu ý: nói lý do và "12 tháng tới không còn ngày tốt nào không vướng lưu ý".
     */
    fun heroNote(h: HeroPick, spanLabel: String?): String? {
        val label = (spanLabel ?: "Khoảng này").replaceFirstChar { it.uppercase() }
        return when {
            h.onlyFlagged -> "Ngày ${h.hero.solar.day}/${h.hero.solar.month} là ${flagWhy(h.hero)}. 12 tháng tới không còn ngày tốt nào không vướng lưu ý."
            // F-HN-2 lỗi 8: có dòng "Gần hơn: 8/12 (Tốt nhưng là ngày Nguyệt Tận…)" và thẻ "NGÀY TỐT GẦN NHẤT" thì câu này thừa.
            h.outside && h.closer != null -> null
            h.outside -> "$label chỉ có ngày tốt vướng lưu ý; ${dmy(h.hero.jd)} là ngày tốt gần nhất không vướng, ngoài khoảng đang xem."
            else -> null
        }
    }

    /**
     * Số lời dè chừng của một ngày (CN-c): lưu ý của ngày, giờ ngoài khung, giờ Nhật Phá, cưới mà xung tuổi bố mẹ hai bên đã nhập.
     * (Kim Lâu theo cách tính tuổi nhà đã chọn nằm ở [PickDay.yearBad], xếp trước hết.)
     */
    fun cautions(d: PickDay, purpose: Purpose, parents: List<WeddingHours.Parent> = emptyList()): Int =
        d.warns.size + (if (d.hoursOutside) 1 else 0) + (if (d.hoursPha) 1 else 0) +
            (if (purpose == Purpose.CUOI_HOI && parents.isNotEmpty() && WeddingSchedule.parentClash(DayCalculator.of(d.jd), parents) != null) 1 else 0)

    /**
     * 2 ngày gợi ý: ngoài năm phạm tuổi trước; cưới thì cuối tuần có giờ đón dâu không cần nhãn; mức (ngày chỉ có giờ Nhật Phá hạ một
     * bậc); ít lời dè chừng; có giờ trong khung; (cuối tuần); sớm hơn. [parents]: tuổi bố mẹ hai bên (cưới), ngày xung tuổi bố mẹ xếp sau.
     */
    fun picks(plan: PickPlan, avoid7: Boolean, count: Int = 2, parents: List<WeddingHours.Parent> = emptyList()): List<PickDay> {
        val wed = plan.purpose == Purpose.CUOI_HOI
        val pool = plan.days.filter { it.good && visible(it, avoid7) }
            // Xem 2 năm: gợi ý vẫn ưu tiên trong 12 tháng đầu (ngày xa hơn vẫn có trong danh sách).
            .let { all -> all.filter { it.jd < plan.days.first().jd + 365 }.ifEmpty { all } }
        val warn = pool.associate { it.jd to cautions(it, plan.purpose, parents) }
        // CN-e: ngày có lưu ý (Nguyệt Tận…) mà còn ngày cùng mức không vướng thì xếp sau, trước cả ưu tiên cuối tuần.
        val shade = pool.filter { shadowed(it, pool) }.map { it.jd }.toSet()
        return pool.sortedWith(
            // Cưới: khách mời cần ngày nghỉ, nên cuối tuần có giờ đón dâu (không phải giờ Nhật Phá, giờ ngoài khung) đứng trước
            // khác biệt Rất tốt / Tốt.
            // F-CN-g: làm nhà, ngày trong tháng âm xung tuổi gia chủ xếp sau mọi ngày khác cùng nhóm năm.
            compareBy<PickDay> { it.yearBad }.thenBy { it.monthClash }.thenBy { it.jd in shade }.thenBy { wed && !(it.weekend && hoursFine(it)) }
                .thenByDescending { rankGrade(it) }.thenBy { warn[it.jd] ?: 0 }
                .thenBy { !hoursFine(it) }.thenBy { plan.profile.weekendFilter && !it.weekend }.thenBy { it.jd },
        ).take(count)
    }

    /**
     * CN-c: ngày đẹp nhất (thường là cuối tuần) còn xa mà có ngày sớm hơn hai tuần trở lên, cùng mức xếp, cùng nhóm năm, giờ dùng được:
     * đưa ngày sớm nhất đó làm lựa chọn thứ hai ("Hoặc ngày sớm hơn, cùng mức"), để nhà không phải chờ.
     */
    fun earlierPick(plan: PickPlan, hero: PickDay, avoid7: Boolean): PickDay? {
        val heroWarn = cautions(hero, plan.purpose)
        return plan.days.filter {
            it.good && visible(it, avoid7) && it.yearBad == hero.yearBad && it.jd < hero.jd - 14 && rankGrade(it) >= rankGrade(hero) && hoursFine(it) &&
                cautions(it, plan.purpose) <= heroWarn && (hero.monthClash || !it.monthClash)
        }.minByOrNull { it.jd }
    }

    /**
     * CN-d: ngày sớm hơn, cùng mức xếp với ngày đẹp nhất mà ô "Hoặc ngày sớm hơn, cùng mức" ([earlierPick]) bỏ qua vì có lưu ý
     * (Nguyệt Tận…) hoặc giờ chưa ổn. Ô gợi ý nói rõ đã bỏ qua ngày nào và vì sao, để khớp với danh sách (ngày đó vẫn hiện mức
     * "Rất tốt" kèm lưu ý). [alt]: ngày đang đưa làm lựa chọn thứ hai.
     */
    fun earlierSkipped(plan: PickPlan, hero: PickDay, alt: PickDay?, avoid7: Boolean): PickDay? {
        val before = alt?.jd?.takeIf { it < hero.jd } ?: (hero.jd - 14)
        return plan.days.filter {
            it.good && visible(it, avoid7) && it.yearBad == hero.yearBad && it.jd < before && it.jd != alt?.jd && rankGrade(it) >= rankGrade(hero)
        }.minByOrNull { it.jd }
    }

    /** Lý do ngắn [earlierSkipped] bỏ qua một ngày: "ngày Nguyệt Tận", "giờ sớm hơn thường lệ"… */
    fun skipReason(d: PickDay): String = when {
        d.warns.isNotEmpty() -> d.warns.first().let { w -> if (w.startsWith("ngày ")) w else "có lưu ý $w" }
        d.monthClash -> "tháng xung tuổi gia chủ"
        d.hours.isEmpty() -> "chưa có giờ hợp tuổi"
        d.hoursOutside -> "chỉ có giờ ngoài giờ thường lệ"
        else -> "ít thuận hơn"
    }

    /**
     * Việc thường: ngày gần nhất nên làm (Tốt; không có thì ngày dùng được) và ngày tốt nhất trong khoảng (nếu khác).
     * Người làm giấy tờ, nhận việc cần ngày sớm, không chờ ngày đẹp nhất.
     */
    fun nearestPicks(days: List<PickDay>, avoid7: Boolean, office: Boolean = false): List<PickDay> {
        val ok = days.filter { visible(it, avoid7) && (it.good || it.usable) && !(office && it.weekend) }
        // CN-e: ngày tốt gần nhất không vướng lưu ý (Nguyệt Tận…) trước; không có mới lấy ngày có lưu ý (kèm nhãn).
        val first = nearestClean(ok.asSequence(), { it.good }, ::flagged) ?: ok.firstOrNull() ?: return emptyList()
        val best = ok.filter { it.good && !shadowed(it, ok) }.maxWithOrNull(compareBy<PickDay> { rankGrade(it) }.thenByDescending { it.hours.isNotEmpty() }.thenByDescending { -it.jd })
        return listOfNotNull(first, best?.takeIf { it.jd != first.jd && rankGrade(it) > rankGrade(first) })
            .ifEmpty { listOf(first) }
            .let { l -> if (l.size == 1) l + listOfNotNull(nearestClean(ok.asSequence().filter { it.jd > first.jd }, { it.good }, ::flagged)) else l }
    }

    /** Câu dưới gợi ý: năm phạm tuổi (trước / sau Tết) và nhắc đặt nhà hàng khi ngày cưới sát Tết. */
    fun picksNote(plan: PickPlan, picks: List<PickDay>, avoid7: Boolean): String? {
        if (picks.isEmpty()) return null
        val parts = mutableListOf<String>()
        val one = picks.size == 1
        val first = plan.years.first()
        val who = if (plan.leader) "người đứng lễ" else plan.profile.subject.ifEmpty { "người đứng ra làm" }
        val hasBad = plan.years.any { it.isBad }
        // Nhà tính tuổi từ Đông Chí: năm tuổi đổi ở Đông Chí.
        val turn = if (plan.dongChiAge) "Đông Chí" else "Tết"
        if (hasBad && picks.none { it.yearBad }) {
            val free = plan.years.firstOrNull { !it.isBad }
            if (!first.isBad && plan.years.size > 1 && picks.all { it.ageYear == first.lunarYear }) {
                val badYear = plan.years.first { it.isBad }
                parts += (if (one) "Ngày gợi ý ở trước $turn" else "Hai ngày gợi ý đều trước $turn") + "; sau $turn ${if (plan.dongChiAge) "" else "${badYear.name} "}" +
                    if (plan.purpose == Purpose.CUOI_HOI) "là năm Kim Lâu của cô dâu (${badYear.age} tuổi mụ)."
                    else "$who phạm ${badYear.bad.joinToString(", ") { it.substringBefore(" (") }}."
            } else if (first.isBad && free != null) {
                val badText = first.bad.joinToString(", ") { it.substringBefore(" (") }
                parts += "Từ ${if (plan.dongChiAge) "Đông Chí" else "Tết ${free.name}"} (${dmy(free.startJd)}) $who không còn phạm $badText."
                val n = plan.days.count { it.good && visible(it, avoid7) && it.ageYear == first.lunarYear }
                if (n > 0) parts += earlyNote(plan, first, n, turn, badText)
            }
        } else if (hasBad && picks.all { it.yearBad }) {
            // Nhà cửa: thẻ gợi ý có nhãn "Cần mượn tuổi", ô ghi chú của nhóm nói cách làm; không lặp ở đây.
            if (plan.purpose == Purpose.CUOI_HOI) parts += "Các tháng này cô dâu đều vào năm Kim Lâu; nhiều nhà vẫn cưới và làm lễ hóa giải, nên hỏi người lớn."
        }
        if (picks.any { it.nearTet }) parts += "Sát Tết nhà hàng kín lịch, nên đặt sớm."
        return parts.joinToString(" ").ifEmpty { null }
    }

    /**
     * CN-h: câu "trước Tết vẫn có N ngày tốt" không được tự mâu thuẫn: chính người được xét năm đang phạm thì nói rõ và chỉ cách làm sớm.
     * Làm nhà có người đứng lễ: "Trước Tết có 3 ngày tốt, nhưng tuổi Mậu Thìn còn phạm Kim Lâu Thê, Hoang Ốc; muốn làm sớm thì nhờ tuổi
     * Kỷ Dậu 1969." (tuổi mượn khác không vướng năm đó, [HouseYears.borrowers]). Gia chủ tự đứng: làm sớm thì mượn tuổi. Cưới: năm Kim Lâu,
     * nhiều nhà làm lễ hóa giải.
     */
    private fun earlyNote(plan: PickPlan, first: PickYear, n: Int, turn: String, badText: String): String {
        val head = "Trước $turn có $n ngày tốt"
        return when {
            plan.purpose == Purpose.CUOI_HOI -> "$head, nhưng còn trong năm Kim Lâu của cô dâu; muốn cưới sớm thì nhiều nhà làm lễ hóa giải, nên hỏi người lớn."
            first.leader != null -> {
                // Ưu tiên người năm sau vẫn nhờ được (một người đứng lễ cho cả hai năm), rồi theo thứ tự danh sách tuổi mượn.
                val other = plan.ownerYear?.let { o ->
                    PickTuvi.borrowers(o, first.lunarYear).filter { it.year != first.leader }.let { bs -> bs.firstOrNull { it.nextOk } ?: bs.firstOrNull() }
                }
                "$head, nhưng tuổi ${CanChiCalculator.year(first.leader).label} còn phạm $badText; muốn làm sớm thì " +
                    (other?.let { "nhờ tuổi ${it.label}" + (if (it.nextOk && it.nextYear > 0) " (năm ${it.nextYear} vẫn hợp)." else ".") }
                        ?: "chọn người đứng lễ khác không phạm năm này.")
            }
            plan.purpose in HOUSE -> "$head nếu mượn tuổi người khác đứng lễ."
            else -> "$head, nhưng ${plan.profile.subject.ifEmpty { "người đứng ra làm" }} còn phạm $badText."
        }
    }

    /** Ngày cưới cách hôm nay dưới số ngày này thì không đủ 2 tuần chuẩn bị lễ ăn hỏi (như [WeddingSchedule.ENGAGE_LEAD]). */
    const val SOON_DAYS = 14

    /**
     * CN-h: ngày đẹp nhất của việc cưới còn dưới 2 tuần: một dòng dưới thẻ, khớp với Lịch cả đám ("không đủ 2 tuần chuẩn bị lễ ăn hỏi").
     * [twoStep]: thẻ năm cưới đang có kế hoạch hai bước (lễ xin dâu rồi cưới chính) thì dẫn tới đó; không thì chỉ sang ngày xa hơn.
     */
    fun soonNote(purpose: Purpose, hero: PickDay, today: Int, twoStep: Boolean): String? {
        val left = hero.jd - today
        if (purpose != Purpose.CUOI_HOI || left !in 1 until SOON_DAYS) return null
        return "Còn $left ngày: hợp lễ xin dâu hoặc cưới gọn; " +
            if (twoStep) "muốn cưới lớn xem kế hoạch hai bước ở thẻ Chọn năm cưới." else "muốn cưới lớn thì chọn ngày xa hơn trong danh sách."
    }

    fun dmy(jd: Int): String = LunarCalendar.jdToDate(jd).let { "${it.day}/${it.month}/${it.year}" }

    fun lunarNewYear(lunarYear: Int): Int? = LunarCalendar.lunarToSolar(LunarDate(lunarYear, 1, 1))?.let { LunarCalendar.jdFromDate(it) }
}
