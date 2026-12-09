package com.rvn.licham.core.calendar

import com.rvn.licham.core.data.GeneratedData
import kotlin.math.PI
import kotlin.math.floor

/** 24 tiết khí, theo kinh độ mặt trời 0°, 15°, …, 345°. */
enum class SolarTerm(val label: String, val longitude: Int) {
    XUAN_PHAN("Xuân Phân", 0), THANH_MINH("Thanh Minh", 15), COC_VU("Cốc Vũ", 30),
    LAP_HA("Lập Hạ", 45), TIEU_MAN("Tiểu Mãn", 60), MANG_CHUNG("Mang Chủng", 75),
    HA_CHI("Hạ Chí", 90), TIEU_THU("Tiểu Thử", 105), DAI_THU("Đại Thử", 120),
    LAP_THU("Lập Thu", 135), XU_THU("Xử Thử", 150), BACH_LO("Bạch Lộ", 165),
    THU_PHAN("Thu Phân", 180), HAN_LO("Hàn Lộ", 195), SUONG_GIANG("Sương Giáng", 210),
    LAP_DONG("Lập Đông", 225), TIEU_TUYET("Tiểu Tuyết", 240), DAI_TUYET("Đại Tuyết", 255),
    DONG_CHI("Đông Chí", 270), TIEU_HAN("Tiểu Hàn", 285), DAI_HAN("Đại Hàn", 300),
    LAP_XUAN("Lập Xuân", 315), VU_THUY("Vũ Thủy", 330), KINH_TRAP("Kinh Trập", 345);

    companion object {
        fun ofLongitude(degrees: Int): SolarTerm = entries[(degrees.mod(360)) / 15]
        fun ofLabel(label: String): SolarTerm =
            entries.firstOrNull { it.label == label } ?: error("Tiết khí lạ: '$label'")
    }
}

/**
 * Tiết khí đang có hiệu lực tại một thời điểm.
 *
 * 1900–2100: tra bảng thời điểm chính xác (đến giây) trích từ app 2.1.6 — khớp tuyệt đối.
 * Ngoài khoảng đó: tính gần đúng theo kinh độ mặt trời (sai số cỡ chục phút).
 */
object SolarTerms {
    private const val SECONDS_PER_DAY = 86_400L
    private const val VN_OFFSET_SECONDS = 7 * 3_600L
    private const val JD_UNIX_EPOCH = 2_440_588 // jdFromDate(1, 1, 1970)

    /** epoch giây (UTC) bắt đầu của từng tiết khí trong bảng. */
    private val starts: LongArray by lazy {
        val deltas = GeneratedData.SOLAR_TERM_DELTAS.split(',')
        val arr = LongArray(GeneratedData.SOLAR_TERM_COUNT)
        arr[0] = GeneratedData.SOLAR_TERM_FIRST_EPOCH
        for (i in 1 until arr.size) arr[i] = arr[i - 1] + deltas[i - 1].toLong()
        arr
    }

    /** Thời điểm 00:00 giờ Việt Nam của ngày có số Julian [jd], dạng epoch giây UTC. */
    fun startOfDayEpoch(jd: Int): Long = (jd - JD_UNIX_EPOCH) * SECONDS_PER_DAY - VN_OFFSET_SECONDS

    fun termAt(epochSecond: Long): SolarTerm {
        val s = starts
        if (epochSecond >= s.first() && epochSecond < s.last() + 15 * SECONDS_PER_DAY) {
            // Tìm nhị phân mục cuối cùng có start <= epochSecond.
            var lo = 0
            var hi = s.size - 1
            while (lo < hi) {
                val mid = (lo + hi + 1) ushr 1
                if (s[mid] <= epochSecond) lo = mid else hi = mid - 1
            }
            return SolarTerm.ofLongitude(GeneratedData.SOLAR_TERM_FIRST_LONGITUDE + 15 * lo)
        }
        val jdUt = epochSecond / SECONDS_PER_DAY.toDouble() + JD_UNIX_EPOCH - 0.5
        val degrees = LunarCalendar.sunLongitude(jdUt) * 180 / PI
        return SolarTerm.ofLongitude(floor(degrees / 15).toInt() * 15)
    }

    /** Tiết khí lúc 00:00 giờ Việt Nam của ngày [jd] (quy ước của app 2.1.6, dùng cho Trực). */
    fun termAtStartOfDay(jd: Int): SolarTerm = termAt(startOfDayEpoch(jd))

    /** (bắt đầu tiết đang hiệu lực, bắt đầu tiết kế tiếp) tại [epochSecond], epoch giây UTC; null ngoài bảng. */
    fun termWindow(epochSecond: Long): Pair<Long, Long>? {
        val s = starts
        if (epochSecond < s.first()) return null
        var lo = 0
        var hi = s.size - 1
        while (lo < hi) {
            val mid = (lo + hi + 1) ushr 1
            if (s[mid] <= epochSecond) lo = mid else hi = mid - 1
        }
        return if (lo + 1 < s.size) s[lo] to s[lo + 1] else null
    }

    /** Thời điểm bắt đầu (epoch giây UTC) của tiết khí đang hiệu lực tại [epochSecond], nếu trong bảng. */
    fun termStartEpoch(epochSecond: Long): Long? {
        val s = starts
        if (epochSecond < s.first()) return null
        var lo = 0
        var hi = s.size - 1
        while (lo < hi) {
            val mid = (lo + hi + 1) ushr 1
            if (s[mid] <= epochSecond) lo = mid else hi = mid - 1
        }
        return s[lo]
    }
}
