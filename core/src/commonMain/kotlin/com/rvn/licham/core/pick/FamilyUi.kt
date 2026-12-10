package com.rvn.licham.core.pick

/**
 * Lịch cả đám cho iOS (FamilyCard Android): tuổi bố mẹ hai bên lưu dạng "bố chú rể,mẹ chú rể,bố cô dâu,mẹ cô dâu" (0 là chưa nhập).
 */
object FamilyUi {
    fun parents(csv: String): List<WeddingHours.Parent> = csv.split(',').take(4).mapIndexedNotNull { i, v ->
        v.trim().toIntOrNull()?.takeIf { it > 0 }?.let { WeddingHours.Parent(WeddingHours.PARENT_ROLES[i], it) }
    }

    /** Năm sinh người ở ô [i] (0..3), 0 là chưa nhập. */
    fun parentAt(csv: String, i: Int): Int = csv.split(',').getOrNull(i)?.trim()?.toIntOrNull() ?: 0

    fun setParent(csv: String, i: Int, year: Int): String {
        val v = (0 until 4).map { parentAt(csv, it) }.toMutableList()
        v[i] = year
        return if (v.all { it == 0 }) "" else v.joinToString(",")
    }

    fun schedule(weddingJd: Int, persons: List<Person>, today: Int, avoid7: Boolean, parentsCsv: String, dongChi: Boolean): WeddingSchedule.Schedule =
        WeddingSchedule.schedule(weddingJd, persons, today, avoid7, 3, parents(parentsCsv), dongChi)

    fun roles(): List<String> = WeddingHours.PARENT_ROLES
}

/** Lịch ngày động thổ / nhập trạch cho iOS (HouseDayCard Android). */
object HouseDayUi {
    fun on(purpose: com.rvn.licham.core.score.Purpose): Boolean = purpose in com.rvn.licham.core.tuvi.HouseYears.PURPOSES

    fun plan(purpose: com.rvn.licham.core.score.Purpose, jd: Int, persons: List<Person>, female: Boolean?): HouseHours.Plan =
        HouseHours.plan(purpose, jd, persons, female)

    fun dayLabel(purpose: com.rvn.licham.core.score.Purpose): String =
        if (purpose == com.rvn.licham.core.score.Purpose.NHAP_TRACH) "Ngày nhập trạch" else "Ngày động thổ"

    private fun what(purpose: com.rvn.licham.core.score.Purpose) =
        if (purpose == com.rvn.licham.core.score.Purpose.NHAP_TRACH) "nhập trạch" else "động thổ"

    fun planLabel(purpose: com.rvn.licham.core.score.Purpose): String = "Chọn làm ngày ${what(purpose)}, xem giờ"
    fun plannedText(purpose: com.rvn.licham.core.score.Purpose): String = "Đây là ngày ${what(purpose)} đã chọn. Lịch giờ ở đầu màn."
    fun slipExtra(purpose: com.rvn.licham.core.score.Purpose): String = HouseHours.title(purpose).lowercase()
    fun pinned(p: PickPlan, jd: Int, avoid7: Boolean): String? = HouseHours.pinnedLine(p, jd, avoid7, true)
}
