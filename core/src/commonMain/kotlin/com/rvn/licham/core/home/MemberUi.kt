package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.events.nextJd
import com.rvn.licham.core.score.PersonalFacts

/** Lời màn Người thân (PersonDetailScreen Android): nhóm "Xem cho …", nhắc sinh nhật, hộp hợp tuổi với chủ máy. Giới tính: 0 nam, 1 nữ, khác là chưa rõ. */
object MemberUi {
    fun canChi(year: Int): String = CanChiCalculator.year(year).label

    fun compassSub(year: Int, gender: Int): String =
        if (gender != 0 && gender != 1) "Chọn Nam / Nữ để xem hướng tốt"
        else PersonalFacts.cungPhi(year, gender == 0).let { "Cung ${it.name} · hướng tốt nhất ${it.goodDirection}" }

    fun huongSub(gender: Int): String =
        if (gender != 0 && gender != 1) "Chọn Nam / Nữ để xem hướng tốt" else "Cửa chính, bàn thờ, bếp, giường, bàn làm việc"

    /** Lệnh mở la bàn tab Hợp tuổi cho một người ("match:<năm>:<m|f>:<tên>"). */
    fun compassStart(year: Int, gender: Int, name: String): String =
        "match:$year:${when (gender) { 0 -> "m"; 1 -> "f"; else -> "" }}:$name"

    /** "Lần tới: Thứ Ba, 5/3/2027 · 28/1 âm" của sinh nhật (tính như đã bật nhắc); null khi chưa có ngày sinh. */
    fun nextBirthday(m: FamilyMember, today: Int): String? {
        val e = Family.birthdayEvent(m.copy(remind = m.hasDate)) ?: return null
        val jd = e.nextJd(today) ?: return null
        val s = LunarCalendar.jdToDate(jd); val l = LunarCalendar.jdToLunar(jd)
        return "Lần tới: ${WEEKDAY_NAMES[weekdayIndex(jd)]}, ${s.day}/${s.month}/${s.year} · ${l.day}/${l.month} âm"
    }

    /** Hộp "Tuổi … hợp với bạn không?": [tiêu đề, dòng địa chi, dòng mệnh]. */
    fun compat(myYear: Int, year: Int): List<String> {
        val r = PersonalFacts.pairCompat(myYear, year)
        return listOf(
            r.summary,
            "Địa chi: ${CanChiCalculator.year(myYear).chi.label} và ${CanChiCalculator.year(year).chi.label} · ${r.chiRelation}",
            "Mệnh: ${r.elementText}",
        )
    }

    /** Dòng phụ Tử vi năm ở Cá nhân: sao, mức cả năm; chưa có năm sinh thì nhắc. Giới tính 1 là nữ. */
    fun tuViNamSub(year: Int?, gender: Int, lunarYear: Int): String {
        if (year == null) return "Nhập năm sinh để xem sao, hạn, tháng tốt"
        val r = com.rvn.licham.core.tuvi.YearlyTuVi.of(year, lunarYear, gender == 1)
        return "Sao ${r.sao.label} · cả năm: ${r.overall.label.lowercase()} · tháng tốt, việc nên làm"
    }

    fun tuViNamTitle(lunarYear: Int): String = "Tử vi năm ${CanChiCalculator.year(lunarYear).label} $lunarYear"

    const val COMPAT_NOTE = "Đây chỉ là xem tuổi tổng quát. Việc lớn làm chung (làm nhà, khai trương…) nên chọn thêm ngày hợp cả hai tuổi."
}
