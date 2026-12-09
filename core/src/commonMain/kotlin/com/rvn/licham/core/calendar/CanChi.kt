package com.rvn.licham.core.calendar

/** Thiên can. Dùng enum thay vì chuỗi tiếng Việt để tra bảng (tránh lỗi Unicode/mojibake). */
enum class Can(val label: String) {
    GIAP("Giáp"), AT("Ất"), BINH("Bính"), DINH("Đinh"), MAU("Mậu"),
    KY("Kỷ"), CANH("Canh"), TAN("Tân"), NHAM("Nhâm"), QUY("Quý");

    companion object {
        fun of(index: Int): Can = entries[index.mod(10)]
    }
}

/** Địa chi. */
enum class Chi(val label: String) {
    TY("Tý"), SUU("Sửu"), DAN("Dần"), MAO("Mão"), THIN("Thìn"), TI("Tỵ"),
    NGO("Ngọ"), MUI("Mùi"), THAN("Thân"), DAU("Dậu"), TUAT("Tuất"), HOI("Hợi");

    companion object {
        fun of(index: Int): Chi = entries[index.mod(12)]
    }
}

/** Một cặp can chi trong chu kỳ Lục thập hoa giáp. */
data class CanChi(val can: Can, val chi: Chi) {
    val label: String get() = "${can.label} ${chi.label}"

    /** Vị trí 0..59 trong chu kỳ 60 (Giáp Tý = 0). */
    val sexagenaryIndex: Int
        get() = (0 until 60).first { it % 10 == can.ordinal && it % 12 == chi.ordinal }

    override fun toString(): String = label

    companion object {
        fun ofSexagenary(index: Int): CanChi = CanChi(Can.of(index), Chi.of(index))
    }
}

object CanChiCalculator {
    /** Can chi của năm âm lịch. */
    fun year(lunarYear: Int): CanChi = CanChi(Can.of(lunarYear + 6), Chi.of(lunarYear + 8))

    /** Can chi của tháng âm lịch (tháng nhuận dùng chung can chi với tháng chính). */
    fun month(lunarYear: Int, lunarMonth: Int): CanChi =
        CanChi(Can.of(lunarYear * 12 + lunarMonth + 3), Chi.of(lunarMonth + 1))

    /** Can chi của ngày theo số ngày Julian. */
    fun day(jd: Int): CanChi = CanChi(Can.of(jd + 9), Chi.of(jd + 1))

    fun day(date: SolarDate): CanChi = day(LunarCalendar.jdFromDate(date))

    /**
     * Can chi của giờ. [hour] 0..23 giờ Việt Nam.
     * Quy ước hiện tại của app (giữ nguyên để khớp đáp án vàng): giờ Tý 23h–0h59
     * dùng can của NGÀY ĐANG XÉT. Xem docs/CONVENTIONS.md mục "Giờ Tý".
     */
    fun hour(dayJd: Int, hour: Int): CanChi {
        require(hour in 0..23)
        val chiIndex = ((hour + 1) / 2) % 12
        val dayCan = day(dayJd).can.ordinal
        // Ngày Giáp/Kỷ khởi giờ Giáp Tý, Ất/Canh khởi Bính Tý, ...
        val canIndex = (dayCan % 5) * 2 + chiIndex
        return CanChi(Can.of(canIndex), Chi.of(chiIndex))
    }
}
