package com.rvn.licham.core.events

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.XuatHanhDirections
import com.rvn.licham.core.home.LeDay
import com.rvn.licham.core.home.WEEKDAY_NAMES
import com.rvn.licham.core.home.weekdayIndex
import com.rvn.licham.core.pick.Person
import com.rvn.licham.core.pick.Picks
import com.rvn.licham.core.pick.TetTravel
import com.rvn.licham.core.pick.clockHours
import com.rvn.licham.core.pick.verdictOf
import com.rvn.licham.core.score.TuoiHop
import com.rvn.licham.core.score.TuoiUi

/**
 * Ảnh "Lịch Tết nhà mình" ở Sổ Tết (TetShare Android): giờ cúng ông Táo, tất niên, giao thừa, tuổi xông đất hợp gia chủ, giờ và hướng
 * xuất hành mùng 1–3, lễ tạ, Rằm tháng Giêng. Chỉ in tuổi gia chủ, không in tên hay địa chỉ.
 */
object TetShareUi {
    class Row(val title: String, val date: String, val lines: List<String>)

    private fun weekdayDm(jd: Int) = LunarCalendar.jdToDate(jd).let { "${WEEKDAY_NAMES[weekdayIndex(jd)]} ${it.day}/${it.month}" }

    fun title(year: Int): String = "Tết ${CanChiCalculator.year(year).label}"

    fun tetLine(year: Int): String? = Picks.lunarNewYear(year)?.let { t ->
        LunarCalendar.jdToDate(t).let { "Mùng 1 Tết: ${WEEKDAY_NAMES[weekdayIndex(t)]}, ${it.day}/${it.month}/${it.year}" }
    }

    fun rows(year: Int, host: Int?, today: Int): List<Row> {
        val tet = Picks.lunarNewYear(year) ?: return emptyList()
        val tao = TetBookUi.ongTao(year) ?: (tet - 7)
        val last = tet - 1
        val out = mutableListOf<Row>()
        val taoHours = LeDay.goodHours(DayCalculator.of(tao), morningOnly = true, optional = false)
        out += Row("Cúng ông Công ông Táo", "${TetBookUi.lunarName(tao)} · ${weekdayDm(tao)}", listOfNotNull("Nên cúng xong trước 12 giờ trưa", taoHours))
        out += Row("Tất niên, giao thừa", "${TetBookUi.lunarName(last)} · ${weekdayDm(last)}", listOf("Chiều cúng tất niên", "Đêm cúng giao thừa, khoảng 23h đến 1h"))
        if (host != null) {
            val best = TuoiHop.xongCandidates(host, year).filter { it.grade == TuoiHop.XongGrade.RAT_HOP || it.grade == TuoiHop.XongGrade.HOP }.take(4)
            if (best.isNotEmpty()) out += Row(
                "Tuổi xông đất", "Gia chủ ${CanChiCalculator.year(host).label} $host",
                listOfNotNull(
                    "Hợp: " + best.joinToString(", ") { "${it.canChi.label} ${it.year}" },
                    TuoiUi.xongTime(year)?.let { t ->
                        "Đến ngay sau giao thừa" + (if (t.morning.isNotEmpty()) ", hoặc sáng mùng 1 giờ ${t.morningText}" else ", hoặc sáng mùng 1")
                    },
                ),
            )
        }
        val days = TetTravel.days(year, host?.let { listOf(Person("Gia chủ", it)) } ?: emptyList(), today)
        if (days.isNotEmpty()) out += Row(
            "Xuất hành đầu năm", if (host != null) "Theo tuổi gia chủ" else "Giờ và hướng tốt",
            days.map { t ->
                val d = t.day
                val why = verdictOf(d).second
                val hours = (t.bestHours.ifEmpty { d.hours }).take(2)
                val dir = listOf(t.hyThan, t.taiThan).first { t.avoidDir == null || !XuatHanhDirections.sameDirection(it, t.avoidDir) }
                "${t.label.removeSuffix(" Tết")} (${LunarCalendar.jdToDate(d.jd).let { "${it.day}/${it.month}" }}): " + when {
                    why != null -> "nên hạn chế ra ngoài lần đầu"
                    hours.isEmpty() -> "đi hướng $dir"
                    else -> "${clockHours(hours)}, hướng $dir"
                }
            },
        )
        out += Row("Lễ tạ, hóa vàng", "Thường mùng 3, có nhà đến mùng 7", emptyList())
        out += Row("Rằm tháng Giêng", weekdayDm(tet + 14), emptyList())
        return out
    }

    const val FOOT = "Giờ tốt chỉ để tham khảo, mỗi nhà một phong tục."

    /** Chữ gửi kèm (ứng dụng không nhận ảnh vẫn có nội dung). */
    fun text(year: Int, host: Int?, today: Int): String = buildString {
        append("Lịch Tết ${CanChiCalculator.year(year).label}\n")
        rows(year, host, today).forEach { r -> append("\n• ${r.title}: ${r.date}"); r.lines.forEach { append("\n  $it") } }
        append("\n\nTừ app Lịch Âm")
    }
}
