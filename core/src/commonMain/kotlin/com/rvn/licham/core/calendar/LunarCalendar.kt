package com.rvn.licham.core.calendar

import kotlin.math.PI
import kotlin.math.floor
import kotlin.math.sin

/** Ngày dương lịch (Gregorian; trước 15/10/1582 theo Julian như thuật toán gốc). */
data class SolarDate(val year: Int, val month: Int, val day: Int) {
    override fun toString(): String =
        "${year.toString().padStart(4, '0')}-${month.toString().padStart(2, '0')}-${day.toString().padStart(2, '0')}"
}

/** Ngày âm lịch. [isLeap] = tháng nhuận. Không dùng DateTime để chứa ngày âm (tránh tràn 30/2). */
data class LunarDate(val year: Int, val month: Int, val day: Int, val isLeap: Boolean = false)

/**
 * Chuyển đổi âm–dương lịch Việt Nam theo thuật toán Hồ Ngọc Đức.
 *
 * Múi giờ cố định UTC+7 (giờ Hà Nội) — KHÔNG phụ thuộc múi giờ thiết bị.
 * Mọi phép đếm ngày dùng số ngày Julian (JDN), không dùng Duration/DST.
 */
object LunarCalendar {
    const val VIETNAM_TIME_ZONE = 7.0

    private const val JD_1900_NEW_MOON = 2415021.076998695
    private const val SYNODIC_MONTH = 29.530588853

    private fun int(x: Double): Int = floor(x).toInt()

    // ---- Julian Day Number ----

    fun jdFromDate(day: Int, month: Int, year: Int): Int {
        val a = int((14 - month) / 12.0)
        val y = year + 4800 - a
        val m = month + 12 * a - 3
        var jd = day + int((153 * m + 2) / 5.0) + 365 * y + int(y / 4.0) - int(y / 100.0) + int(y / 400.0) - 32045
        if (jd < 2299161) {
            jd = day + int((153 * m + 2) / 5.0) + 365 * y + int(y / 4.0) - 32083
        }
        return jd
    }

    fun jdFromDate(date: SolarDate): Int = jdFromDate(date.day, date.month, date.year)

    fun jdToDate(jd: Int): SolarDate {
        val b: Int
        val c: Int
        if (jd > 2299160) {
            val a = jd + 32044
            b = int((4 * a + 3) / 146097.0)
            c = a - int((b * 146097) / 4.0)
        } else {
            b = 0
            c = jd + 32082
        }
        val d = int((4 * c + 3) / 1461.0)
        val e = c - int((1461 * d) / 4.0)
        val m = int((5 * e + 2) / 153.0)
        val day = e - int((153 * m + 2) / 5.0) + 1
        val month = m + 3 - 12 * int(m / 10.0)
        val year = b * 100 + d - 4800 + int(m / 10.0)
        return SolarDate(year, month, day)
    }

    // ---- Thiên văn ----

    /** Thời điểm sóc (trăng mới) thứ k tính từ 1/1/1900, dạng JD (UT). */
    internal fun newMoon(k: Int): Double {
        val t = k / 1236.85
        val t2 = t * t
        val t3 = t2 * t
        val dr = PI / 180
        var jd1 = 2415020.75933 + 29.53058868 * k + 0.0001178 * t2 - 0.000000155 * t3
        jd1 += 0.00033 * sin((166.56 + 132.87 * t - 0.009173 * t2) * dr)
        val m = 359.2242 + 29.10535608 * k - 0.0000333 * t2 - 0.00000347 * t3
        val mpr = 306.0253 + 385.81691806 * k + 0.0107306 * t2 + 0.00001236 * t3
        val f = 21.2964 + 390.67050646 * k - 0.0016528 * t2 - 0.00000239 * t3
        var c1 = (0.1734 - 0.000393 * t) * sin(m * dr) + 0.0021 * sin(2 * dr * m)
        c1 = c1 - 0.4068 * sin(mpr * dr) + 0.0161 * sin(dr * 2 * mpr)
        c1 -= 0.0004 * sin(dr * 3 * mpr)
        c1 = c1 + 0.0104 * sin(dr * 2 * f) - 0.0051 * sin(dr * (m + mpr))
        c1 = c1 - 0.0074 * sin(dr * (m - mpr)) + 0.0004 * sin(dr * (2 * f + m))
        c1 = c1 - 0.0004 * sin(dr * (2 * f - m)) - 0.0006 * sin(dr * (2 * f + mpr))
        c1 = c1 + 0.0010 * sin(dr * (2 * f - mpr)) + 0.0005 * sin(dr * (2 * mpr + m))
        val deltaT = if (t < -11) {
            0.001 + 0.000839 * t + 0.0002261 * t2 - 0.00000845 * t3 - 0.000000081 * t * t3
        } else {
            -0.000278 + 0.000265 * t + 0.000262 * t2
        }
        return jd1 + c1 - deltaT
    }

    /** Kinh độ mặt trời (radian, 0..2π) tại thời điểm JD [jdn]. */
    internal fun sunLongitude(jdn: Double): Double {
        val t = (jdn - 2451545.0) / 36525
        val t2 = t * t
        val dr = PI / 180
        val m = 357.52910 + 35999.05030 * t - 0.0001559 * t2 - 0.00000048 * t * t2
        val l0 = 280.46645 + 36000.76983 * t + 0.0003032 * t2
        var dl = (1.914600 - 0.004817 * t - 0.000014 * t2) * sin(dr * m)
        dl += (0.019993 - 0.000101 * t) * sin(dr * 2 * m) + 0.000290 * sin(dr * 3 * m)
        var l = (l0 + dl) * dr
        l -= PI * 2 * int(l / (PI * 2))
        return l
    }

    /** Cung kinh độ mặt trời (0..11, mỗi cung 30°) vào đầu ngày [dayNumber] giờ địa phương. */
    internal fun sunLongitudeSector(dayNumber: Int, timeZone: Double): Int =
        int(sunLongitude(dayNumber - 0.5 - timeZone / 24) / PI * 6)

    internal fun newMoonDay(k: Int, timeZone: Double): Int = int(newMoon(k) + 0.5 + timeZone / 24)

    /** JDN ngày đầu tháng 11 âm lịch (tháng chứa Đông chí) của năm [year]. */
    internal fun lunarMonth11(year: Int, timeZone: Double): Int {
        val off = jdFromDate(31, 12, year) - 2415021
        val k = int(off / SYNODIC_MONTH)
        var nm = newMoonDay(k, timeZone)
        if (sunLongitudeSector(nm, timeZone) >= 9) nm = newMoonDay(k - 1, timeZone)
        return nm
    }

    /** Vị trí tháng nhuận tính từ tháng 11 [a11]. */
    internal fun leapMonthOffset(a11: Int, timeZone: Double): Int {
        val k = int((a11 - JD_1900_NEW_MOON) / SYNODIC_MONTH + 0.5)
        var i = 1
        var arc = sunLongitudeSector(newMoonDay(k + i, timeZone), timeZone)
        var last: Int
        do {
            last = arc
            i++
            arc = sunLongitudeSector(newMoonDay(k + i, timeZone), timeZone)
        } while (arc != last && i < 14)
        return i - 1
    }

    // ---- Chuyển đổi ----

    fun solarToLunar(date: SolarDate, timeZone: Double = VIETNAM_TIME_ZONE): LunarDate =
        jdToLunar(jdFromDate(date), timeZone)

    fun jdToLunar(dayNumber: Int, timeZone: Double = VIETNAM_TIME_ZONE): LunarDate {
        val yy = jdToDate(dayNumber).year
        var k = int((dayNumber - JD_1900_NEW_MOON) / SYNODIC_MONTH) + 1
        var monthStart = newMoonDay(k, timeZone)
        // Thuật toán gốc chỉ lùi 1 kỳ sóc nên có ca ra "mùng 0" (vd 7/5/2054). Lùi tới khi đúng.
        while (monthStart > dayNumber) monthStart = newMoonDay(--k, timeZone)
        var a11 = lunarMonth11(yy, timeZone)
        var b11 = a11
        var lunarYear: Int
        if (a11 >= monthStart) {
            lunarYear = yy
            a11 = lunarMonth11(yy - 1, timeZone)
        } else {
            lunarYear = yy + 1
            b11 = lunarMonth11(yy + 1, timeZone)
        }
        val lunarDay = dayNumber - monthStart + 1
        val diff = int((monthStart - a11) / 29.0)
        var leap = false
        var lunarMonth = diff + 11
        if (b11 - a11 > 365) {
            val leapDiff = leapMonthOffset(a11, timeZone)
            if (diff >= leapDiff) {
                lunarMonth = diff + 10
                if (diff == leapDiff) leap = true
            }
        }
        if (lunarMonth > 12) lunarMonth -= 12
        if (lunarMonth >= 11 && diff < 4) lunarYear -= 1
        return LunarDate(lunarYear, lunarMonth, lunarDay, leap)
    }

    /**
     * Âm → dương. Trả về null nếu ngày âm không tồn tại
     * (tháng nhuận không có trong năm, hoặc ngày 30 của tháng thiếu).
     */
    fun lunarToSolar(date: LunarDate, timeZone: Double = VIETNAM_TIME_ZONE): SolarDate? {
        val start = lunarMonthStartJd(date.year, date.month, date.isLeap, timeZone) ?: return null
        if (date.day < 1 || date.day > lunarMonthLengthFromStart(start, timeZone)) return null
        return jdToDate(start + date.day - 1)
    }

    /** JDN ngày mùng 1 của tháng âm, hoặc null nếu tháng nhuận không tồn tại. */
    fun lunarMonthStartJd(lunarYear: Int, lunarMonth: Int, isLeap: Boolean, timeZone: Double = VIETNAM_TIME_ZONE): Int? {
        require(lunarMonth in 1..12) { "lunarMonth phải trong 1..12" }
        val a11: Int
        val b11: Int
        if (lunarMonth < 11) {
            a11 = lunarMonth11(lunarYear - 1, timeZone)
            b11 = lunarMonth11(lunarYear, timeZone)
        } else {
            a11 = lunarMonth11(lunarYear, timeZone)
            b11 = lunarMonth11(lunarYear + 1, timeZone)
        }
        val k = int(0.5 + (a11 - JD_1900_NEW_MOON) / SYNODIC_MONTH)
        var off = lunarMonth - 11
        if (off < 0) off += 12
        if (b11 - a11 > 365) {
            val leapOff = leapMonthOffset(a11, timeZone)
            var leapMonth = leapOff - 2
            if (leapMonth < 0) leapMonth += 12
            if (isLeap && lunarMonth != leapMonth) return null
            if (isLeap || off >= leapOff) off += 1
        } else if (isLeap) {
            return null
        }
        return newMoonDay(k + off, timeZone)
    }

    /** Số ngày (29 hoặc 30) của tháng âm. Null nếu tháng không tồn tại. */
    fun lunarMonthLength(lunarYear: Int, lunarMonth: Int, isLeap: Boolean, timeZone: Double = VIETNAM_TIME_ZONE): Int? {
        val start = lunarMonthStartJd(lunarYear, lunarMonth, isLeap, timeZone) ?: return null
        return lunarMonthLengthFromStart(start, timeZone)
    }

    private fun lunarMonthLengthFromStart(startJd: Int, timeZone: Double): Int {
        val k = int((startJd - JD_1900_NEW_MOON) / SYNODIC_MONTH + 0.5)
        // Tìm sóc kế tiếp sau startJd.
        var next = newMoonDay(k + 1, timeZone)
        if (next <= startJd) next = newMoonDay(k + 2, timeZone)
        return next - startJd
    }

    /** Tháng nhuận của năm âm [lunarYear] (1..12), hoặc null nếu năm không nhuận. */
    fun leapMonthOf(lunarYear: Int, timeZone: Double = VIETNAM_TIME_ZONE): Int? =
        (1..12).firstOrNull { lunarMonthStartJd(lunarYear, it, true, timeZone) != null }
}
