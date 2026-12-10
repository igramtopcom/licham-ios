// Chép từ androidApp ui/huong/YearDirections.kt (origin/main) cho app iOS dùng chung lời; sửa lời thì sửa cả hai nơi.
package com.rvn.licham.core.huong

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.tuvi.PhiTinhNam
import com.rvn.licham.core.tuvi.YearlyTuVi

/** Hướng nên tránh khi động thổ, sửa nhà trong một năm âm: Thái Tuế, Tuế Phá, Tam Sát (gộp hướng trùng) và hai sao phi tinh cần tránh. */
data class YearAvoid(
    val lunarYear: Int, val label: String, val shaLine: String, val starLine: String,
    /** Các phía kỵ của năm (Thái Tuế, Tuế Phá, Tam Sát, Ngũ Hoàng, Nhị Hắc), tên như BatTrach.DIRECTIONS. */
    val dirs: Set<String> = emptySet(),
)

fun yearAvoid(lunarYear: Int): YearAvoid {
    val cc = CanChiCalculator.year(lunarYear)
    val (tue, pha) = YearlyTuVi.thaiTueDirections(cc)
    val sat = YearlyTuVi.tamSat(cc)
    val sha = listOf(tue to "Thái Tuế", pha to "Tuế Phá", sat to "Tam Sát")
        .groupBy({ it.first }, { it.second }).entries.joinToString(" · ") { (d, n) -> "$d (${n.joinToString(", ")})" }
    val five = PhiTinhNam.palaceOf(5, lunarYear)
    val two = PhiTinhNam.palaceOf(2, lunarYear)
    return YearAvoid(
        lunarYear, "${cc.label} $lunarYear", sha, "Phi tinh: Ngũ Hoàng ở $five, Nhị Hắc ở $two.",
        setOf(tue, pha, sat, five, two),
    )
}

/**
 * Năm phong thủy cần nói (đổi năm ở Lập Xuân, không phải Tết): năm đang tính, thêm năm tới khi còn dưới 100 ngày đến Lập Xuân.
 * Dùng chung với lời bếp ([com.rvn.licham.core.score.HuongHopTuoi.adviceYears]) để mọi màn nói cùng năm.
 */
fun shownYears(today: Int): List<Int> = com.rvn.licham.core.score.HuongHopTuoi.adviceYears(today)

