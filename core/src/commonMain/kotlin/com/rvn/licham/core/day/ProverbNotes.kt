package com.rvn.licham.core.day

import com.rvn.licham.core.calendar.SolarTerm
import com.rvn.licham.core.calendar.SolarTerms

/**
 * Lời giải nghĩa ca dao, tục ngữ dưới tờ lịch, và nội dung 24 tiết khí nhà nông (chủ sản phẩm 27/11/2026: truyền tải văn hóa
 * qua chính câu chữ đã có; người trẻ thuộc câu mà chưa hiểu nghĩa). Nội dung sinh từ docs/design/ca-dao-v1/content (gen_cadao.py),
 * không sửa tay hai tệp *Data.kt.
 */
object ProverbNotes {
    /** Lời giải nghĩa của câu [text] (đúng từng ký tự như trong [Proverbs]) hoặc null. */
    fun of(text: String): String? = ProverbNotesData.ALL[text]
}

object SolarTermNotes {
    /** [meaning]: nghĩa tên tiết; [saying]: ca dao, tục ngữ đúng mùa (có thể rỗng) và [sayingMeaning] lời giải; [note]: thời tiết, việc đồng áng. */
    data class Note(val meaning: String, val saying: String, val sayingMeaning: String, val note: String)

    fun of(term: SolarTerm): Note? = SolarTermNotesData.ALL[term.label]

    /**
     * Tiết khí của ngày [jd] theo lệ lịch giấy: ngày có giờ giao tiết là ngày đầu của tiết mới (tiết lúc cuối ngày, giờ Việt Nam).
     * Cùng mốc với Trực và tháng tiết ([DayInfo.tietMonth]); trước đây tờ lịch lấy tiết lúc 0:00 nên chậm một ngày so với lịch giấy
     * (F-HN-1 lỗi 8: Tiểu Tuyết 2026 giao tiết chiều 22/11, tờ lịch ghi từ 23/11).
     */
    fun termOf(jd: Int): SolarTerm = SolarTerms.termAt(SolarTerms.startOfDayEpoch(jd) + 86_399)

    /** Ngày [jd] là ngày đầu tiết (ngày có giờ giao tiết). */
    fun isStart(jd: Int): Boolean = termOf(jd) != termOf(jd - 1)

    /** Giờ giao tiết (epoch giây UTC) nếu ngày [jd] là ngày đầu tiết, null nếu không (hoặc ngoài bảng). */
    fun startMoment(jd: Int): Long? {
        if (!isStart(jd)) return null
        return SolarTerms.termStartEpoch(SolarTerms.startOfDayEpoch(jd) + 86_399)?.takeIf { it >= SolarTerms.startOfDayEpoch(jd) }
    }

    /** Ngày đầu và ngày cuối (JD) của tiết đang có hiệu lực vào ngày [jd], theo [termOf]. Một tiết dài 14–16 ngày. */
    fun range(jd: Int): Pair<Int, Int> {
        val t = termOf(jd)
        var a = jd; while (a > jd - 20 && termOf(a - 1) == t) a--
        var b = jd; while (b < jd + 20 && termOf(b + 1) == t) b++
        return a to b
    }
}
