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

/**
 * Mượn tuổi đứng lễ khi làm nhà (Android PickDaysScreen leader, HouseCards LeaderPicker, LeaderChip). [leader]: 0 chưa chọn (app gợi ý),
 * -1 không mượn, lớn hơn 0 là năm sinh người nhà đã chọn. [owner]: tuổi gia chủ (không kể người đứng lễ).
 */
object HouseLeaderUi {
    class Chip(val label: String, val year: Int)

    fun borrowOn(purpose: com.rvn.licham.core.score.Purpose, full: Boolean, owner: List<Person>): Boolean =
        full && purpose in com.rvn.licham.core.tuvi.HouseYears.PURPOSES && owner.isNotEmpty()

    /** Tuổi người đứng lễ đang dùng để chấm; 0 là không có (gia chủ tự đứng). */
    fun effective(purpose: com.rvn.licham.core.score.Purpose, full: Boolean, owner: List<Person>, leader: Int, today: Int, female: Boolean?): Int = when {
        !borrowOn(purpose, full, owner) -> 0
        leader > 0 -> leader
        leader == 0 -> com.rvn.licham.core.tuvi.HouseYears.autoLeader(owner, today, female) ?: 0
        else -> 0
    }

    /** Người chấm cho kế hoạch ngày: người đứng lễ (nếu có) rồi gia chủ. */
    fun planPersons(owner: List<Person>, effective: Int): List<Person> = if (effective > 0) listOf(Person(DUNG_LE, effective)) + owner else owner

    fun canAuto(owner: List<Person>, today: Int, female: Boolean?): Boolean = com.rvn.licham.core.tuvi.HouseYears.autoLeader(owner, today, female) != null

    /** Gia chủ phạm năm mà không tuổi nào qua bộ lọc tuổi mượn: app không tự chọn ai. */
    fun autoNone(purpose: com.rvn.licham.core.score.Purpose, full: Boolean, owner: List<Person>, leader: Int, today: Int, female: Boolean?): Boolean =
        borrowOn(purpose, full, owner) && leader == 0 && com.rvn.licham.core.tuvi.HouseYears.autoLeaderNone(owner, today, female)

    fun stripTitle(auto: Boolean): String = if (auto) "Người đứng lễ (app gợi ý)" else "Người đứng lễ (mượn tuổi)"

    fun autoNote(owner: List<Person>, today: Int, female: Boolean?, effective: Int): String =
        "Chấm theo tuổi mượn ${com.rvn.licham.core.calendar.CanChiCalculator.year(effective).label} $effective " +
            "(${com.rvn.licham.core.tuvi.HouseYears.leaderWhy(owner, today, female, effective)}); chọn người khác để xem lại. " +
            "Chỉ áp cho năm gia chủ phạm, vẫn bỏ ngày xung tuổi gia chủ."

    const val NONE_NOTE = "Chưa có tuổi mượn vừa hợp tuổi gia chủ vừa không vướng gì năm gia chủ phạm, nên app chưa chọn người đứng lễ. " +
        "Ngày giờ đang chấm theo tuổi gia chủ."

    /** Dòng ở thẻ năm khi nhà đã tự chọn người đứng lễ. */
    fun chosenNote(leader: Int): String =
        "Đang lọc ngày giờ theo tuổi ${com.rvn.licham.core.calendar.CanChiCalculator.year(leader).label} $leader (người đứng lễ)." +
            " Chỉ áp cho năm gia chủ phạm, vẫn bỏ ngày xung tuổi gia chủ."

    /** Chữ trên ô tuổi mượn: đang chọn thì thêm "(gợi ý)" hay "đứng lễ". */
    fun chipText(label: String, on: Boolean, auto: Boolean): String = if (on) (if (auto) "$label (gợi ý)" else "$label đứng lễ") else label

    /** Các tuổi mượn của từng năm ở thẻ năm (bản đầy đủ, năm phạm), song song với [PickPages.houseYears]. */
    fun yearChips(purpose: com.rvn.licham.core.score.Purpose, owner: List<Person>, today: Int, female: Boolean?, avoid7: Boolean): List<List<Chip>> =
        com.rvn.licham.core.tuvi.HouseYears.years(purpose, owner, today, female, avoid7 = avoid7).map { y ->
            if (y.verdict == WeddingYears.Verdict.NEN) emptyList() else y.borrowers.take(6).map { Chip(it.label, it.year) }
        }

    /** Các bước mượn tuổi theo người đứng lễ đang dùng ([effective] 0 là chưa có). */
    fun steps(purpose: com.rvn.licham.core.score.Purpose, owner: List<Person>, today: Int, female: Boolean?, avoid7: Boolean, effective: Int): List<String> {
        val hy = com.rvn.licham.core.tuvi.HouseYears
        val f = hy.focus(hy.years(purpose, owner, today, female, avoid7 = avoid7)) ?: return emptyList()
        return hy.borrowSteps(f, purpose, owner, effective.takeIf { it > 0 })
    }

    fun otherLabel(effective: Int): String = if (effective <= 0) "Nhập năm sinh người nhờ được" else "Đổi người đứng lễ"

    // ───────── Thẻ lịch ngày đã ghim ─────────

    fun canPick(p: HouseHours.Plan): Boolean = p.borrow || p.leader != null
    fun pickLabel(p: HouseHours.Plan): String = if (p.leader != null) "Đổi người đứng lễ" else "Chọn người đứng lễ"
    fun dayLine(p: HouseHours.Plan): String = HouseHours.borrowerLine(p)
    fun dayChips(p: HouseHours.Plan): List<Chip> = p.borrowers.take(6).map { Chip(it.label, it.year) }
}
