package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.SolarDate
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.DayInfo
import com.rvn.licham.core.day.HoangDao
import com.rvn.licham.core.day.Traditions
import com.rvn.licham.core.day.TravelAdvice
import com.rvn.licham.core.score.AgeCompatibility
import com.rvn.licham.core.score.DayScorer
import com.rvn.licham.core.score.Purpose
import com.rvn.licham.core.score.PurposeRules
import kotlin.math.roundToInt

/**
 * Chi tiết ngày phần theo tuổi cho iOS (DayDetailData.of Android khi có năm sinh: PersonalDetail, compatLines, withDayBads;
 * HomeData.adviceFor, personalReason). Cùng cách chấm: điểm việc chung theo tuổi đã áp PurposeRules và trần ngày xung tuổi.
 */
data class DayDetailPersonal(
    val birthLabel: String, val score: Int, val grade: Grade, val label: String, val gradeAdvice: String, val reason: String,
    val parts: List<ScorePart>, val purposes: List<PurposeScore>, val lines: List<CompatLine>,
    val goodColors: List<String>, val badColors: List<String>, val avoid: List<AvoidItem>,
    val travelNote: String?, val travelClash: Boolean,
    /** Ngày gần nhất đi được theo tuổi (tránh chi xung tuổi): jd và lời. */
    val nextTravelJd: Int?, val nextTravel: TravelAdvice.Advice?,
)

object DayDetailPersonals {
    fun of(jd: Int, todayJd: Int, birthYear: Int): DayDetailPersonal {
        val info = DayCalculator.of(jd)
        val deity = HoangDao.of(info)
        val isToday = jd == todayJd
        val P = DayDetailParts
        val g = PurposeRules.apply(DayScorer.score(info, Purpose.TOT_XAU_CHUNG), info)
        val birth = SolarDate(birthYear, 7, 1)
        val p = PurposeRules.applyAge(PurposeRules.apply(DayScorer.score(info, Purpose.TOT_XAU_CHUNG, birth), info), info, birth)
        val ps = p.percentage.roundToInt()
        val compat = AgeCompatibility.of(info, birthYear)
        val (gc, bc) = Traditions.luckyColors(compat.birthElement)
        val sc = P.scored(info, birth)
        val pg = gradeOf(ps, deity.isHacDao)
        val dChi = info.canChiDay.chi.label
        val bChi = compat.birth.chi.label
        val dayWord = if (isToday) "hôm nay" else "ngày này"
        val travelNote = when (compat.chiRelation) {
            "Lục xung" -> "$dChi xung $bChi: tuổi ${compat.birth.label} nên tránh đi xa $dayWord."
            "Tương hại" -> "$dChi hại $bChi: tuổi ${compat.birth.label} đi xa $dayWord nên cẩn thận hơn, giữ đồ kỹ."
            else -> null
        }
        val next = TravelAdvice.nextGood(jd, Chi.entries[(CanChiCalculator.year(birthYear).chi.ordinal + 6) % 12])
        return DayDetailPersonal(
            birthLabel = compat.birth.label, score = ps, grade = pg, label = scoreLabel(ps, deity.isHacDao), gradeAdvice = adviceFor(pg, info, birth),
            reason = withDayBads(personalReason(info, compat), pg, deity, P.issues(g, info)), parts = P.parts(p, true), purposes = P.purposes(sc),
            lines = compatLines(info, birthYear, compat), goodColors = gc, badColors = bc, avoid = P.avoidOf(info, sc, birthYear),
            travelNote = travelNote, travelClash = compat.chiRelation == "Lục xung",
            nextTravelJd = next?.first, nextTravel = next?.second,
        )
    }

    /** Ngày trước mức Bình thường mà câu theo tuổi chỉ nêu cái hợp: nêu cả cái xấu của chính ngày (F-CT-2). */
    fun withDayBads(reason: String, grade: Grade, deity: HoangDao.Deity, issues: List<IssueView>): String {
        if (grade.ordinal > Grade.BINH_THUONG.ordinal) return reason
        val negative = listOf("nhưng", " dù ", "xung", "khắc", "hại", "hình", "phá") + issues.map { it.title }
        if (negative.any { reason.contains(it) }) return reason
        val bads = (listOfNotNull(deity.name.takeIf { deity.isHacDao }) + issues.map { it.title }).distinct().take(3)
        return if (bads.isEmpty()) reason else "$reason, nhưng ngày ${bads.joinToString(", ")}"
    }

    /** Lời khuyên theo mức theo tuổi (HomeData.adviceFor Android): mức Tốt trở lên kèm việc bị kỵ, lời dè chừng theo tuổi. */
    fun adviceFor(grade: Grade, info: DayInfo, birth: SolarDate?): String {
        if (grade.ordinal < Grade.TOT.ordinal) return grade.advice
        val base = DayReason.advice(grade, info, Purpose.entries.filter { it != Purpose.TOT_XAU_CHUNG }.map {
            it to PurposeRules.applyAge(PurposeRules.apply(DayScorer.score(info, it, birth), info), info, birth)
        })
        val notes = birth?.let { ageCautions(info, LunarCalendar.solarToLunar(it).year) }.orEmpty()
        if (notes.isEmpty()) return base
        val tail = "${notes.joinToString(", ")}, việc lớn chọn giờ kỹ."
        return if (base == "Thuận cho việc lớn.") "Ngày tốt chung; $tail" else "${base.trimEnd('.')}; $tail"
    }

    private fun canKhacTuoi(info: DayInfo, birthYear: Int): Boolean =
        (info.canChiDay.can.ordinal / 2 + 2).mod(5) == CanChiCalculator.year(birthYear).can.ordinal / 2

    private fun ageCautions(info: DayInfo, birthYear: Int): List<String> = listOfNotNull(
        "can ngày khắc tuổi bạn".takeIf { canKhacTuoi(info, birthYear) },
        "lục hại nhẹ với tuổi bạn, có nơi kiêng".takeIf { AgeCompatibility.of(info, birthYear).chiRelation == "Tương hại" },
    )

    private fun yearOf(cc: com.rvn.licham.core.calendar.CanChi): Int = (1984 until 2044).first { CanChiCalculator.year(it) == cc }

    /** Lý do của mức theo tuổi (HomeData.personalReason Android): nặng trước nhẹ sau; ngày Tốt nêu cái tốt trước. */
    fun personalReason(day: DayInfo, c: AgeCompatibility.Result): String {
        val d = day.canChiDay.chi.label
        val b = c.birth.chi.label
        val who = c.birth.label
        val menh = "mệnh $who (${Traditions.napAm(c.birth).name})"
        val dayMenh = "mệnh ngày (${c.dayElement})"
        val deity = HoangDao.of(day)
        val g = yearOf(c.birth).let { y ->
            val birth = SolarDate(y, 7, 1)
            gradeOf(PurposeRules.applyAge(PurposeRules.apply(DayScorer.score(day, Purpose.TOT_XAU_CHUNG, birth), day), day, birth).percentage.roundToInt(), deity.isHacDao)
        }
        val lucXung = c.chiRelation == "Lục xung"
        val inTable = day.ageConflict.split(',').any { it.trim() == who }
        val heavy = buildList {
            if (lucXung) add("$d xung $b")
            else if (inTable) add("$who nằm trong bảng tuổi xung ngày ${day.canChiDay.label}")
        }
        val dayCan = day.canChiDay.can.label
        val bads = heavy + listOfNotNull(
            if (c.chiRelation == "Tương hại") "lục hại $d–$b (nhẹ, có nơi kiêng)"
            else if (c.chiIsBad && !lucXung) "${c.chiRelation.lowercase()} $d–$b" else null,
            if (!lucXung && !inTable && canKhacTuoi(day, yearOf(c.birth))) "can $dayCan khắc can ${c.birth.can.label}" else null,
            if (c.element == AgeCompatibility.Element.KHAC_TUOI) "$dayMenh khắc $menh" else null,
            if (c.element == AgeCompatibility.Element.TUOI_KHAC) "$menh khắc $dayMenh" else null,
            day.taboos.firstOrNull { it in PurposeRules.BACH_SU }?.let { "ngày ${it.label}" },
        )
        val good = when {
            c.chiRelation == "Tam hợp" -> "Tam hợp $d–$b"
            c.chiRelation == "Lục hợp" -> "Lục hợp $d–$b"
            c.element == AgeCompatibility.Element.SINH_TUOI -> "$dayMenh sinh $menh"
            c.element == AgeCompatibility.Element.CUNG_HANH -> "$dayMenh cùng hành với $menh"
            else -> null
        }
        val badText = bads.joinToString(", ")
        return when {
            heavy.isNotEmpty() -> badText.replaceFirstChar { it.uppercase() }
            g.ordinal >= Grade.TOT.ordinal -> {
                val dayGood = if (deity.isHoangDao) "Hoàng đạo ${deity.name}" else DayReason.leadStar(day)?.let { "Có sao $it" }
                val lead = good?.replaceFirstChar { it.uppercase() } ?: dayGood ?: "Ngày bình hòa với tuổi $who"
                if (bads.isEmpty()) lead else "$lead, nhưng $badText"
            }
            bads.isNotEmpty() -> badText.replaceFirstChar { it.uppercase() } + (good?.let { ", dù $it" } ?: "")
            good != null -> good.replaceFirstChar { it.uppercase() }
            else -> "Ngày bình hòa với tuổi $who"
        }
    }

    /** Thiên can, địa chi, nạp âm của ngày so với tuổi. */
    fun compatLines(info: DayInfo, birthYear: Int, c: AgeCompatibility.Result): List<CompatLine> {
        val birth = CanChiCalculator.year(birthYear)
        val dc = info.canChiDay.can
        val bc = birth.can
        val de = Traditions.canElement(dc)
        val be = Traditions.canElement(bc)
        val canT = "Thiên can · ${bc.label} – ${dc.label}"
        val can = when (Traditions.canRelation(dc, bc)) {
            Traditions.CanRelation.HOP -> CompatLine(canT, "Tương hợp", 1, "Can ngày hợp can tuổi: dễ hòa thuận, được giúp đỡ.")
            Traditions.CanRelation.XUNG -> CompatLine(canT, "Tương xung", -1, "Can ngày xung can tuổi: dễ va chạm, bất đồng.")
            Traditions.CanRelation.CUNG_HANH -> CompatLine(canT, "Bình hòa", 0, "Cùng hành $be: không sinh, không khắc.")
            Traditions.CanRelation.SINH_TUOI -> CompatLine(canT, "Được trợ lực", 1, "Can ngày ($de) sinh can tuổi ($be).")
            Traditions.CanRelation.TUOI_SINH -> CompatLine(canT, "Hao sức", 0, "Can tuổi ($be) sinh can ngày ($de): hao sức, vẫn ổn.")
            Traditions.CanRelation.KHAC_TUOI -> CompatLine(canT, "Bất lợi", -1, "Can ngày ($de) khắc can tuổi ($be).")
            Traditions.CanRelation.TUOI_KHAC -> CompatLine(canT, "Vất vả", 0, "Can tuổi ($be) khắc can ngày ($de): chủ động được, nhưng vất vả.")
        }
        val dChi = info.canChiDay.chi.label
        val bChi = birth.chi.label
        val chiTitle = "Địa chi · $bChi – $dChi"
        val chi = when (c.chiRelation) {
            "Tam hợp" -> CompatLine(chiTitle, "Tam hợp", 1, "Cùng một bộ tam hợp: hòa thuận, dễ thành.")
            "Lục hợp" -> CompatLine(chiTitle, "Lục hợp", 1, "Cặp lục hợp: thuận lợi.")
            "Lục xung" -> CompatLine(chiTitle, "Lục xung", -1, "$dChi xung $bChi: nên tránh việc lớn.")
            "Tương hại" -> CompatLine(chiTitle, "Tương hại", -1, "Dễ gặp trở ngại ngầm.")
            "Tương hình" -> CompatLine(chiTitle, "Tương hình", -1, "Dễ va chạm, thị phi.")
            "Tương phá" -> CompatLine(chiTitle, "Tương phá", -1, "Dễ đổ vỡ giữa chừng; việc đã bắt đầu nên giữ nhịp, chưa nên mở việc mới.")
            "Tự hình" -> CompatLine(chiTitle, "Tự hình", -1, "Ngày trùng chi tuổi thuộc nhóm tự hình: nên thận trọng.")
            "Trùng (Đồng Chi)" -> CompatLine(chiTitle, "Đồng chi", 0, "Ngày trùng chi tuổi.")
            else -> CompatLine(chiTitle, "Bình thường", 0, "Bình hòa: không xung, không hợp.")
        }
        val bn = Traditions.napAm(birth).name
        val dn = info.napAm.name
        val napTitle = "Nạp âm · $bn – $dn"
        val menh = "mệnh ${birth.label} ($bn)"
        val nap = when (c.element) {
            AgeCompatibility.Element.SINH_TUOI -> CompatLine(napTitle, "Được trợ lực", 1, "Mệnh ngày (${c.dayElement}) sinh $menh.")
            AgeCompatibility.Element.TUOI_SINH -> CompatLine(napTitle, "Hao sức", 0, "${menh.replaceFirstChar { it.uppercase() }} sinh mệnh ngày (${c.dayElement}): hao sức, vẫn ổn.")
            AgeCompatibility.Element.KHAC_TUOI -> CompatLine(napTitle, "Bất lợi", -1, "Mệnh ngày (${c.dayElement}) khắc $menh: dễ hao sức, gặp cản trở.")
            AgeCompatibility.Element.TUOI_KHAC -> CompatLine(napTitle, "Vất vả", 0, "${menh.replaceFirstChar { it.uppercase() }} khắc mệnh ngày (${c.dayElement}): chủ động được, nhưng vất vả.")
            AgeCompatibility.Element.CUNG_HANH -> CompatLine(napTitle, "Bình hòa", 0, "Cùng mệnh ${c.birthElement}.")
            AgeCompatibility.Element.BINH -> CompatLine(napTitle, "Bình thường", 0, "Không sinh, không khắc.")
        }
        return listOf(can, chi, nap)
    }
}
