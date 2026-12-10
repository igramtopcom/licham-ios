package com.rvn.licham.core.score

import com.rvn.licham.core.calendar.Can
import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.day.DayCalculator
import com.rvn.licham.core.day.XuatHanhDirections
import com.rvn.licham.core.home.Family
import com.rvn.licham.core.home.FamilyMember
import com.rvn.licham.core.home.WEEKDAY_NAMES
import com.rvn.licham.core.home.chiHourRange
import com.rvn.licham.core.home.weekdayIndex
import com.rvn.licham.core.pick.Person
import com.rvn.licham.core.pick.Picks
import com.rvn.licham.core.pick.WeddingYears
import com.rvn.licham.core.score.TuoiHop.Level

/**
 * Lời và bố cục chữ của Xem tuổi hợp và Chọn tuổi xông đất cho iOS: chép từ Android (ui/tuoi TuoiWords, TuoiScreens,
 * ui/tet TetBook.xongTime) để hai bên ra chữ giống nhau; TuoiUiParityTest (androidApp) so với bản Android.
 * Mức một điều: [lv] 0 hợp, 1 bình hòa, 2 chưa hợp.
 */
object TuoiUi {
    // ---------------------------------------------------------------- người chọn nhanh

    /** Một người chọn nhanh: chính bạn hoặc người trong Gia đình; [male] -1 chưa rõ, 1 nam, 0 nữ. */
    data class TPerson(val label: String, val year: Int, val male: Int)

    /** Như rememberPeople Android: bạn (nếu có năm sinh) rồi người trong Gia đình có năm sinh. [selfFemale] -1 chưa rõ, 0 nam, 1 nữ. */
    fun people(selfYear: Int, selfFemale: Int, family: List<FamilyMember>): List<TPerson> = buildList {
        if (selfYear > 0) add(TPerson("Bạn", selfYear, if (selfFemale < 0) -1 else if (selfFemale == 0) 1 else 0))
        family.filter { it.year > 0 }.forEach { m ->
            val g = Family.genderOf(m)
            add(TPerson(Family.display(m), m.year, if (g < 0) -1 else if (g == 0) 1 else 0))
        }
    }

    /** Vợ, chồng trong Gia đình (rồi người yêu): năm sinh, 0 nếu không có. */
    fun spouseYear(family: List<FamilyMember>): Int =
        (family.firstOrNull { it.year > 0 && it.relation in setOf("vo", "chong") } ?: family.firstOrNull { it.year > 0 && it.relation == "ny" })?.year ?: 0

    fun cc(y: Int) = "${CanChiCalculator.year(y).label} $y"

    /** "Kỷ Tỵ 1989 · nam" trong bảng chọn người. */
    fun personSub(p: TPerson) = cc(p.year) + when (p.male) { 1 -> " · nam"; 0 -> " · nữ"; else -> "" }

    val CHI_HAN = listOf("子", "丑", "寅", "卯", "辰", "巳", "午", "未", "申", "酉", "戌", "亥")
    val CAN_HAN = listOf("甲", "乙", "丙", "丁", "戊", "己", "庚", "辛", "壬", "癸")

    fun chiHan(year: Int) = CHI_HAN[CanChiCalculator.year(year).chi.ordinal]
    fun chiHanOf(chi: Chi) = CHI_HAN[chi.ordinal]
    fun yearHan(year: Int) = CanChiCalculator.year(year).let { CAN_HAN[it.can.ordinal] + CHI_HAN[it.chi.ordinal] }

    /** Mệnh nạp âm đủ ("Lộ Bàng Thổ") và hành ("Thổ") của một năm. */
    fun napName(year: Int) = TuoiHop.Person(year, true).napAm.name
    fun napElement(year: Int) = TuoiHop.Person(year, true).napAm.element

    fun lv(l: Level) = when (l) { Level.HOP -> 0; Level.BINH -> 1; Level.KHAC -> 2 }

    // ---------------------------------------------------------------- Xem tuổi hợp: lời bàn (TuoiWords Android)

    data class Talk(val lead: String, val strengths: List<String>, val cautions: List<String>, val closing: String)

    fun of(r: TuoiHop.PairResult, business: Boolean): Talk {
        val strengths = mutableListOf<String>()
        val cautions = mutableListOf<String>()
        val menh = r.criteria[0]; val can = r.criteria[1]; val chi = r.criteria[2]; val cung = r.criteria[3]; val hanh = r.criteria[4]
        if (r.a.year == r.b.year) strengths += if (business) "Bằng tuổi: cùng thế hệ, dễ hiểu ý nhau trong công việc." else "Bằng tuổi: cùng thế hệ, dễ hiểu và đồng cảm với nhau."
        val same = menh.relation.startsWith("Cùng hành")
        val el = r.a.napAm.element
        val (from, to) = menhDirection(r, business)
        when {
            menh.level == Level.HOP && same -> strengths += "Cùng mệnh $el (${TuoiHop.SAME_ELEMENT[el]?.first}): " +
                if (business) "dễ cùng chí hướng, cùng gây dựng." else "dễ cùng chí hướng, cùng vun đắp tương lai."
            menh.level == Level.HOP -> strengths += "Mệnh ${menh.relation}: " +
                if (business) "$from hay góp sức, đỡ việc cho $to." else "$from hay vun vén, nâng đỡ $to."
            menh.level == Level.KHAC && same && el == "Kim" -> cautions += "Cùng mệnh Kim: cả hai đều cứng rắn, dễ không ai nhường ai. Biết lùi một bước thì êm chuyện."
            menh.level == Level.KHAC && same && el == "Hỏa" -> cautions += "Cùng mệnh Hỏa: cả hai đều nhiệt tình nhưng dễ nóng. Khi bất đồng nên để nguội rồi hãy bàn."
            menh.level == Level.KHAC -> cautions += "Mệnh ${menh.relation}: ý của $from dễ át ý của $to. " +
                if (business) "Nên bàn kỹ, ghi rõ điều đã thống nhất." else "Khi bàn việc, $from nên để $to nói hết ý rồi hãy quyết."
            else -> {}
        }
        when {
            can.level == Level.HOP -> strengths += "Thiên can tương hợp: " + if (business) "dễ đồng thuận khi quyết việc lớn." else "dễ đồng lòng khi bàn chuyện lớn."
            can.level == Level.KHAC -> cautions += "Thiên can tương xung: dễ bất đồng khi cả hai cùng muốn quyết. Nên phân việc rõ, ai giỏi việc nào thì người ấy lo."
            r.a.canChi.can == r.b.canChi.can -> strengths += "Cùng can ${r.a.canChi.can.label}: tính tình tương đồng, dễ đoán ý nhau."
            else -> {}
        }
        val rel = chi.relation.substringAfterLast(" – ").substringAfter(' ')
        when {
            chi.level == Level.HOP -> strengths += "Địa chi ${rel}: " + if (business) "dễ làm việc chung, ít va chạm." else "hợp tính, dễ gần gũi và sẻ chia."
            chi.relation.contains("tự hình") -> cautions += "Cùng tuổi ${r.a.canChi.chi.label} (tự hình): hiểu nhau nhưng dễ cùng nóng một lúc. Khi một người căng, người kia nên lắng lại."
            chi.relation.contains("lục xung") -> cautions += "Địa chi lục xung: tính cách khác nhau rõ. Tôn trọng khác biệt, nói chuyện nhẹ nhàng thì dễ hiểu nhau."
            chi.relation.contains("tương hại") -> cautions += "Địa chi tương hại: dễ để bụng chuyện nhỏ. Có gì nên nói thẳng, đừng giữ trong lòng."
            chi.relation.contains("tương hình") -> cautions += "Địa chi tương hình: dễ va chạm khi mệt mỏi, căng thẳng. Lúc nóng giận nên nhường nhau một câu."
            chi.relation.contains("tương phá") -> cautions += "Địa chi tương phá: kế hoạch chung đôi khi lỡ dở. Việc lớn nên bàn kỹ, chia từng bước."
            else -> {}
        }
        when (cung.relation.substringBefore(" (")) {
            "Sinh Khí" -> strengths += if (business) "Cung phi Sinh Khí: theo tuổi là thế thuận, cùng làm dễ có đà." else "Cung phi Sinh Khí: cùng nhau làm ăn, lo toan dễ thuận."
            "Thiên Y" -> strengths += if (business) "Cung phi Thiên Y: biết đỡ đần nhau lúc công việc khó." else "Cung phi Thiên Y: hay quan tâm, chăm sóc nhau."
            "Diên Niên" -> strengths += if (business) "Cung phi Diên Niên: hợp tác dễ bền lâu." else "Cung phi Diên Niên: hòa thuận, gắn bó lâu dài."
            "Phục Vị" -> strengths += if (business) "Cung phi Phục Vị: làm việc ổn định, ít xáo trộn." else "Cung phi Phục Vị: bên nhau yên ổn, vững vàng."
            "Họa Hại" -> cautions += "Cung phi Họa Hại: dễ phiền lòng vì chuyện vặt. Bỏ qua cái nhỏ, ghi nhận cái tốt của nhau."
            "Lục Sát" -> cautions += "Cung phi Lục Sát: lời nói dễ bị hiểu chệch ý. Việc hệ trọng nên nói lại cho rõ, giọng ôn tồn."
            "Ngũ Quỷ" -> cautions += if (business) "Cung phi Ngũ Quỷ: theo tuổi, dễ khác ý chuyện tiền nong. Sổ sách rõ ràng, chia lợi minh bạch thì yên tâm."
            else "Cung phi Ngũ Quỷ: theo tuổi, dễ khác ý chuyện tiền nong. Khoản lớn nên bàn trước, rõ ràng với nhau."
            "Tuyệt Mệnh" -> cautions += if (business) "Cung phi Tuyệt Mệnh: theo tuổi, hai người khá khác nhau về cách nghĩ. Định kỳ ngồi lại rà soát công việc."
            else "Cung phi Tuyệt Mệnh: theo tuổi, hai người khá khác nhau về cách nghĩ. Thường xuyên ngồi lại hỏi han nhau thì chuyện nhỏ không thành lớn."
        }
        if (hanh.level == Level.HOP) strengths += if (hanh.relation.startsWith("Cùng hành")) "Cùng hành của cung: nếp sống giống nhau, dễ hòa hợp."
        else "Hành của cung tương sinh: " + if (business) "cách làm việc dễ hòa hợp." else "nếp sinh hoạt dễ hòa hợp."
        if (hanh.level == Level.KHAC) cautions += if (business) "Hành của cung khắc nhau: cách làm việc khác nhau. Nên thống nhất cách làm từ đầu."
        else "Hành của cung khắc nhau: thói quen ăn ngủ, giờ giấc có thể khác. Thống nhất vài nếp chung, còn lại để nhau thoải mái."

        val g = if (r.grade == TuoiHop.Grade.IT_HOP && strengths.isEmpty()) TuoiHop.Grade.CHUA_HOP else r.grade
        val n = r.good.size
        val k = r.bad.size
        val goal = if (business) " để làm ăn chung" else " nhau"
        val lead = when (g) {
            TuoiHop.Grade.RAT_HOP -> "Hai tuổi rất hợp$goal: hợp $n trong 5 điều."
            TuoiHop.Grade.HOP -> "Hai tuổi hợp$goal: hợp $n trong 5 điều" + if (k == 0) ", không điều nào xung khắc." else ", $k điều cần lưu tâm."
            TuoiHop.Grade.BINH_THUONG -> when {
                k > 0 -> "Hai tuổi hợp $n điều, chưa hợp $k điều"
                n > 0 -> "Hai tuổi hợp $n điều, không điều nào xung khắc"
                else -> "Hai tuổi không xung khắc, cũng chưa hợp rõ"
            } + if (business) "; thuận hay không là ở cách làm việc với nhau." else "; thuận hay không là ở cách đối xử."
            TuoiHop.Grade.IT_HOP -> "Hai tuổi có $n điều hợp, $k điều cần lưu tâm" + if (business) " khi làm chung." else "."
            TuoiHop.Grade.CHUA_HOP -> "Theo tuổi, hai người còn nhiều điểm khác nhau" + (if (business) " khi làm chung" else "") + ": $k trong 5 điều chưa hợp."
        }
        val low = if (g == TuoiHop.Grade.IT_HOP) "ít hợp" else "chưa hợp"
        val closing = if (business) when (g) {
            TuoiHop.Grade.RAT_HOP, TuoiHop.Grade.HOP -> "Tuổi hợp giúp việc chung thuận hơn. Phân việc rõ, giữ chữ tín, có gì bàn thẳng thì làm ăn bền lâu."
            TuoiHop.Grade.BINH_THUONG -> "Làm ăn chung thành hay không chủ yếu ở sự rõ ràng: thỏa thuận có giấy tờ, sổ sách minh bạch, tôn trọng nhau."
            else -> "Tuổi $low vẫn hợp tác tốt được. Thỏa thuận rõ từ đầu, phân việc theo sở trường, định kỳ ngồi lại rà soát thì yên tâm."
        } else when (g) {
            TuoiHop.Grade.RAT_HOP, TuoiHop.Grade.HOP -> "Tuổi hợp là điều thuận lúc đầu. Giữ lời ăn tiếng nói nhẹ nhàng, biết cảm ơn và hỏi han nhau mỗi ngày thì tình cảm bền lâu."
            TuoiHop.Grade.BINH_THUONG -> "Hạnh phúc phần lớn nằm ở cách đối xử hằng ngày: lắng nghe trước khi nói, nhường nhau lúc mệt, cùng nhau lo toan."
            else -> "Tuổi $low không quyết định hạnh phúc. Nhiều cặp đôi vẫn hạnh phúc nhờ biết nhường một câu, nói thật lòng và cùng nhau gánh vác."
        }
        return Talk(lead, strengths, cautions, closing)
    }

    fun who(r: TuoiHop.PairResult, business: Boolean, first: Boolean): String =
        if (business) (if (first) "bạn" else "đối tác") else if ((if (first) r.a else r.b).male) "bạn nam" else "bạn nữ"

    fun menhDirection(r: TuoiHop.PairResult, business: Boolean): Pair<String, String> {
        val ea = r.a.napAm.element; val eb = r.b.napAm.element
        val aFirst = !(TuoiHop.sinh(eb, ea) || TuoiHop.khac(eb, ea))
        return if (aFirst) who(r, business, true) to who(r, business, false) else who(r, business, false) to who(r, business, true)
    }

    fun shortName(n: String) = when (n) { "Thiên can" -> "Can"; "Địa chi" -> "Chi"; "Cung phi" -> "Cung"; "Hành của cung" -> "Hành cung"; else -> n }

    fun definition(r: TuoiHop.PairResult, i: Int): String {
        val cc = r.a.canChi
        return when (i) {
            0 -> "Mệnh nạp âm, tính theo năm sinh."
            1 -> "Thiên can là chữ đầu của tuổi: ${cc.can.label} trong ${cc.label}."
            2 -> "Địa chi là con giáp: ${cc.chi.label} trong ${cc.label}."
            3 -> "Cung phi Bát trạch, tính theo năm sinh và nam nữ."
            else -> "Ngũ hành của cung phi, khác với mệnh nạp âm." + if (palaceSplit(r)) " Có thể khác mức với Cung, bấm để xem vì sao." else ""
        }
    }

    private fun cap(t: String) = t.replaceFirstChar { it.uppercase() }

    fun fact(r: TuoiHop.PairResult, i: Int, business: Boolean): String {
        val k = r.criteria[i]
        val a = r.a; val b = r.b
        return when (i) {
            0 -> {
                val (from, to) = menhDirection(r, business)
                val fromFirst = from == who(r, business, true)
                val fa = if (fromFirst) a.napAm.name else b.napAm.name
                val tb = if (fromFirst) b.napAm.name else a.napAm.name
                when {
                    k.relation.startsWith("Cùng hành") -> if (a.napAm.name == b.napAm.name) "Cùng là ${a.napAm.name}" else "Cùng mệnh ${a.napAm.element}: ${a.napAm.name} và ${b.napAm.name}"
                    k.relation.contains(" sinh ") -> "${cap(from)} ($fa) sinh $to ($tb)"
                    else -> "${cap(from)} ($fa) khắc $to ($tb)"
                }
            }
            1 -> {
                val x = a.canChi.can; val y = b.canChi.can
                when {
                    k.level != Level.BINH -> k.relation.replace(" (", ", ").removeSuffix(")")
                    x == y -> "Cùng can ${x.label}"
                    else -> TuoiHop.canKhac(x, y)?.let { (p, q) -> "${p.label} khắc ${q.label}; nhiều sách coi là bình hòa" } ?: "${x.label} và ${y.label}: không xung, không hợp"
                }
            }
            2 -> if (k.relation == "Bình hòa") "${a.canChi.chi.label} và ${b.canChi.chi.label}: không xung, không hợp" else k.relation
            3 -> {
                val star = k.relation.substringBefore(" (")
                "${a.cung.name} và ${b.cung.name}: sao $star, " + if (k.level == Level.HOP) "sao tốt theo Bát trạch" else "sao chưa tốt theo Bát trạch"
            }
            else -> "${a.cung.name} (${a.cungElement}) và ${b.cung.name} (${b.cungElement}): " +
                k.relation.replace("Cùng hành", "cùng hành").let { if (it == "Bình hòa") "không sinh, không khắc" else it }
        }
    }

    fun schoolNote(r: TuoiHop.PairResult, i: Int): String? {
        if (i != 1) return null
        val (p, q) = TuoiHop.canKhac(r.a.canChi.can, r.b.canChi.can) ?: return null
        return "${p.label} (${TuoiHop.canElement(p)}) khắc ${q.label} (${TuoiHop.canElement(q)}). Nhiều sách chỉ tính 4 cặp tương xung " +
            "(Giáp–Canh, Ất–Tân, Bính–Nhâm, Đinh–Quý) là chưa hợp, nên app coi cặp này là bình hòa; có sách coi mọi cặp can khắc là tương khắc, tùy nhà."
    }

    fun palaceSplit(r: TuoiHop.PairResult): Boolean {
        val cung = r.criteria[3].level; val hanh = r.criteria[4].level
        return (cung == Level.HOP && hanh == Level.KHAC) || (cung == Level.KHAC && hanh == Level.HOP)
    }

    fun palaceNote(r: TuoiHop.PairResult, i: Int): String? {
        if ((i != 3 && i != 4) || !palaceSplit(r)) return null
        val cung = r.criteria[3]; val hanh = r.criteria[4]
        val star = cung.relation.substringBefore(" (")
        val el = hanh.relation.replace("Cùng hành", "cùng hành").replace(" (", ", ").removeSuffix(")")
        return "Cung và Hành cung cùng tính từ cung phi nhưng xét hai việc khác nhau: Cung xem sao Bát trạch giữa hai cung, " +
            "Hành cung xem ngũ hành của hai cung sinh hay khắc nhau. " +
            "Ở cặp này, Cung ${levelWord(cung.level).lowercase()} (sao $star), Hành cung ${levelWord(hanh.level).lowercase()} ($el). " +
            "Có cặp hợp cung mà khắc hành, có cặp ngược lại; sách xem tuổi vẫn ghi cả hai, mỗi điều tính một phần."
    }

    data class BedPerson(val who: String, val sub: String, val dirs: String)

    fun bedPeople(r: TuoiHop.PairResult): List<BedPerson> = listOf(r.a to true, r.b to false).map { (p, first) ->
        val cung = p.cung
        BedPerson(
            "${cap(who(r, false, first))} · ${p.canChi.label} ${p.year}", "Cung ${cung.name} · ${cung.group}",
            BatTrach.directionsOf(cung.name).take(4).joinToString(", ") { (d, s) -> "${BatTrach.DIRECTIONS[d]} (${s.label})" },
        )
    }

    const val BED_LINK_SUB = "Xem cho từng người miễn phí; hướng giường chung trong bản đầy đủ."
    const val BED_LEAD = "Theo Bát trạch, đầu giường nên quay về một trong 4 hướng tốt theo tuổi người nằm. Đây là hướng tốt của từng người, như La bàn hợp tuổi."
    const val BED_FULL = "Hướng giường chung cho hai người (hướng chung hoặc hướng dung hòa, kèm vì sao) nằm trong bản đầy đủ của Xem hướng."

    fun levelWord(l: Level) = when (l) { Level.HOP -> "Hợp"; Level.BINH -> "Bình hòa"; Level.KHAC -> "Chưa hợp" }

    fun shareText(r: TuoiHop.PairResult, business: Boolean, years: List<String>): String = buildString {
        fun person(p: TuoiHop.Person, first: Boolean) =
            "${p.canChi.label} ${p.year} (" + (if (business) who(r, true, first) + ", " + (if (p.male) "nam" else "nữ") else if (p.male) "nam" else "nữ") + ", ${p.napAm.name})"
        val talk = of(r, business)
        appendLine(if (business) "Xem tuổi làm ăn" else "Xem tuổi cặp đôi")
        appendLine("${person(r.a, true)} và ${person(r.b, false)}")
        appendLine("Kết quả: ${r.grade.label}. ${talk.lead}")
        r.criteria.forEachIndexed { i, c -> appendLine("· ${shortName(c.name)} (${levelWord(c.level)}): ${fact(r, i, business)}.") }
        if (years.isNotEmpty()) {
            appendLine("Năm cưới:")
            years.forEach { appendLine("· $it") }
        }
        appendLine(talk.closing)
        append("Xem tuổi chỉ để tham khảo. Gửi từ app Lịch Âm.")
    }

    /** Phiếu kết quả dạng ảnh (TuoiShareImage Android): [facts], [years] mỗi mục là [tiêu đề, lời]. Chỉ in tuổi, không tên. */
    class ShareCard(val head: String, val title: String, val people: List<String>, val grade: String, val lead: String,
                    val facts: List<List<String>>, val years: List<List<String>>, val closing: String)

    const val SHARE_FOOT = "Xem tuổi chỉ để tham khảo; cách cư xử với nhau mỗi ngày mới là điều quan trọng."

    fun shareCard(r: TuoiHop.PairResult, business: Boolean, years: List<WeddingYears.Year>): ShareCard {
        val talk = of(r, business)
        fun person(p: TuoiHop.Person, first: Boolean): String {
            val role = if (business) who(r, true, first).replaceFirstChar { it.uppercase() } + " (" + (if (p.male) "nam" else "nữ") + ")"
            else if (p.male) "Nam" else "Nữ"
            return "$role: ${p.canChi.label} ${p.year}, ${p.napAm.name}, cung ${p.cung.name}"
        }
        return ShareCard(
            head = if (business) "XEM TUỔI LÀM ĂN" else "XEM TUỔI CẶP ĐÔI",
            title = "${r.a.canChi.label} ${r.a.year} và ${r.b.canChi.label} ${r.b.year}",
            people = listOf(person(r.a, true), person(r.b, false)),
            grade = r.grade.label, lead = talk.lead,
            facts = r.criteria.mapIndexed { i, c -> listOf("${shortName(c.name)}: ${levelWord(c.level)}", fact(r, i, business) + ".") },
            years = if (business) emptyList() else years.map { y -> listOf("${WeddingYears.title(y)}: ${WeddingYears.label(y)}", WeddingYears.brief(y, forShare = true)) },
            closing = talk.closing,
        )
    }

    // ---------------------------------------------------------------- Xem tuổi hợp: bố cục màn (XemTuoiPage Android)

    /** Cặp đang xem: cặp đôi (nam [h], nữ [w]) hoặc làm ăn ([a], [b] kèm nam nữ); năm 0 là chưa chọn. */
    fun pairOf(business: Boolean, h: Int, w: Int, a: Int, aMale: Boolean, b: Int, bMale: Boolean): TuoiHop.PairResult? =
        if (!business) { if (h > 0 && w > 0) TuoiHop.pair(TuoiHop.Person(h, true), TuoiHop.Person(w, false)) else null }
        else { if (a > 0 && b > 0) TuoiHop.pair(TuoiHop.Person(a, aMale), TuoiHop.Person(b, bMale)) else null }

    /** Chữ giữa hai huy hiệu: quan hệ mệnh ("Kim khắc Mộc"), chưa đủ hai tuổi thì "và". */
    fun linkText(p: TuoiHop.PairResult?) = p?.criteria?.get(0)?.relation?.substringBefore(" (") ?: "và"

    fun sealLevel(p: TuoiHop.PairResult) = when (p.grade) { TuoiHop.Grade.RAT_HOP -> 2; TuoiHop.Grade.HOP -> 1; else -> 0 }

    fun emptyText(business: Boolean) =
        if (business) "Chọn tuổi của bạn và đối tác để xem hai người làm ăn chung có thuận không." else "Chọn tuổi hai bạn nam, nữ để xem hợp nhau ở những điều nào."

    const val FOOT_EMPTY = "Xem theo năm sinh âm lịch: mệnh, thiên can, địa chi, cung phi và hành của cung."
    const val FOOT = "Xem tuổi chỉ để tham khảo; cách cư xử với nhau mỗi ngày mới là điều quan trọng."
    const val PICK_LEAD = "Chọn người trong mục Gia đình, hoặc nhập năm sinh."
    const val PICK_YEAR = "Chọn năm sinh âm lịch. Sinh trước Tết (tháng 1, tháng 2 dương) thì tính theo năm âm trước đó."

    fun pickTitle(who: String) = when (who) { "husband" -> "Tuổi bạn nam"; "wife" -> "Tuổi bạn nữ"; "a" -> "Tuổi của bạn"; "b" -> "Tuổi đối tác"; "host" -> "Tuổi gia chủ"; else -> "Tuổi người định mời" }

    fun firstSentence(t: String) = if (t.contains(". ")) t.substringBefore(". ") + "." else t

    /** Lời bàn rút gọn: mỗi ý một câu. */
    fun strengthsShort(t: Talk) = t.strengths.map { firstSentence(it) }
    fun cautionsShort(t: Talk) = t.cautions.map { firstSentence(it) }
    fun moreCount(t: Talk) = (t.strengths.size - 2).coerceAtLeast(0) + (t.cautions.size - 2).coerceAtLeast(0)
    fun closingText(t: Talk) = firstSentence(t.closing) + if (t.closing.contains(". ")) " " + t.closing.substringAfter(". ") else ""
    fun goodTitle(business: Boolean) = if (business) "Điểm thuận khi làm chung" else "Điểm hợp của hai người"

    /** Bảng giải thích một điều. */
    data class Sheet(
        val title: String, val sub: String, val left: String, val right: String, val meaning: String, val definition: String,
        val school: String?, val palace: String?, val advice: String?, val level: Int,
    )

    fun sheet(pair: TuoiHop.PairResult, i: Int, business: Boolean): Sheet {
        val talk = of(pair, business)
        val k = pair.criteria[i]
        val prefix = when (k.name) { "Mệnh" -> listOf("Mệnh ", "Cùng mệnh"); "Thiên can" -> listOf("Thiên can", "Cùng can"); "Địa chi" -> listOf("Địa chi", "Cùng tuổi")
            "Cung phi" -> listOf("Cung phi"); else -> listOf("Hành của cung", "Cùng hành của cung") }
        val line = (talk.strengths + talk.cautions).firstOrNull { l -> prefix.any { l.startsWith(it) } }
        val school = schoolNote(pair, i)
        val meaning = line?.substringAfter(": ")?.let { firstSentence(it).replaceFirstChar { ch -> ch.uppercase() } }
            ?: if (school != null) "Theo cách tính của nhiều sách, hai bên không xung, không hợp ở điều này." else "Hai bên không xung, không hợp rõ ở điều này."
        val advice = line?.takeIf { it.contains(". ") }?.substringAfter(". ")
        val (left, right) = when (k.name) {
            "Mệnh" -> pair.a.napAm.name to pair.b.napAm.name
            "Thiên can" -> pair.a.canChi.can.label to pair.b.canChi.can.label
            "Địa chi" -> pair.a.canChi.chi.label to pair.b.canChi.chi.label
            "Cung phi" -> pair.a.cung.name to pair.b.cung.name
            else -> "${pair.a.cung.name} (${pair.a.cungElement})" to "${pair.b.cung.name} (${pair.b.cungElement})"
        }
        val sub = k.relation.substringBefore(" (").let { r ->
            when {
                k.name == "Cung phi" -> "Sao $r theo Bát trạch"
                r == "Bình hòa" -> TuoiHop.canKhac(pair.a.canChi.can, pair.b.canChi.can)?.takeIf { k.name == "Thiên can" }
                    ?.let { (x, y) -> "${x.label} khắc ${y.label}, tùy sách" } ?: "Không xung, không hợp"
                else -> r
            }
        }
        return Sheet(k.name, sub, left, right, meaning, definition(pair, i), school, palaceNote(pair, i), advice, lv(k.level))
    }

    /** Các năm cưới (năm nay và 2 năm tới), như thẻ năm ở Xem ngày cưới. */
    fun weddingYears(groom: Int, bride: Int, today: Int, dongChi: Boolean): List<WeddingYears.Year> =
        WeddingYears.years(listOf(Person("Chú rể", groom), Person("Cô dâu", bride)), today, 3, Picks.profile(Purpose.CUOI_HOI).month7Filter, dongChi)

    fun yearTitle(y: WeddingYears.Year) = WeddingYears.title(y)
    fun yearLabel(y: WeddingYears.Year) = WeddingYears.label(y)
    fun yearBrief(y: WeddingYears.Year) = WeddingYears.brief(y, false)
    /** 0 Tốt (nền xanh), 1 Dùng được nếu (viền xanh), 2 Nên tránh (viền xám). */
    fun yearVerdict(y: WeddingYears.Year) = y.verdict.ordinal
    fun yearShareLines(list: List<WeddingYears.Year>) = list.map { y -> "${WeddingYears.title(y)}: ${WeddingYears.label(y)}. ${WeddingYears.brief(y, true)}" }

    // ---------------------------------------------------------------- Xông đất (XongDatPage Android)

    /** Năm âm của Tết sắp tới: đang trong 7 ngày Tết thì là năm nay, không thì năm sau. */
    fun xongYear(today: Int): Int {
        val l = LunarCalendar.jdToLunar(today)
        return if (l.month == 1 && !l.isLeap && l.day <= 7) l.year else l.year + 1
    }

    fun xongAvoidAdvice(name: String, chi: String): String =
        "${name.replaceFirstChar { it.uppercase() }} tuổi $chi: nếu ở cùng nhà, đừng là người ra ngoài rồi bước vào đầu tiên sau giao thừa; " +
            "nếu ở riêng, đến chúc Tết sau người xông đất."

    /** Dải Tết: tiêu đề, đếm ngược, dòng mùng 1. */
    data class Band(val kicker: String, val count: String, val day: String, val han: String)

    fun band(today: Int): Band {
        val ly = xongYear(today)
        val ycc = CanChiCalculator.year(ly)
        val tet = Picks.lunarNewYear(ly)
        val left = tet?.let { it - today }
        return Band(
            "XÔNG ĐẤT TẾT ${ycc.label.uppercase()}",
            when { left == null -> "Tết ${ycc.label}"; left > 0 -> "Còn $left ngày"; else -> "Đang Tết" },
            tet?.let { jd -> val d = LunarCalendar.jdToDate(jd); "Mùng 1: ${WEEKDAY_NAMES[weekdayIndex(jd)]}, ${d.day}/${d.month}/${d.year}" } ?: "",
            yearHan(ly),
        )
    }

    const val XONG_EMPTY = "Tuổi xông đất được chọn theo tuổi gia chủ (người đứng tên trong nhà) và năm mới."

    fun bandLabel(i: Int) = TuoiHop.AGE_BANDS[i].let { "${it.first}–${it.last} tuổi" }

    /** Người nhà (trừ người cùng năm gia chủ) theo năm sinh: "bạn", "Mẹ"…; dùng cho thẻ tuổi và lời dặn. */
    private fun fam(people: List<TPerson>, host: Int) = people.filter { it.year != host }.map { (if (it.label == "Bạn") "bạn" else it.label) to it.year }

    fun namesOf(people: List<TPerson>, host: Int, year: Int): List<String> = fam(people, host).filter { it.second == year }.map { it.first }.distinct()

    /** Một thẻ tuổi xông đất. [names] "Tuổi của Mẹ"; [canSelf] tự xông nhà được; [tag] chỗ tùy sách. */
    data class XongCard(val year: Int, val han: String, val name: String, val ageLine: String, val names: String?, val canSelf: Boolean, val reason: String, val tag: String?)

    /** Thẻ theo nhóm tuổi [band]: các tuổi Hợp trở lên (tối đa 8); chưa đủ 3 thì thêm tuổi Bình thường tốt nhất. */
    fun cards(host: Int, today: Int, band: Int, people: List<TPerson>): List<XongCard> {
        val ly = xongYear(today)
        val list = TuoiHop.xongCandidates(host, ly)
        val inBand = list.filter { it.ageMu in TuoiHop.AGE_BANDS[band] && it.grade != TuoiHop.XongGrade.NEN_TRANH }
        val good = inBand.filter { it.grade.ordinal <= TuoiHop.XongGrade.HOP.ordinal }
        val shown = if (good.size >= 3) good.take(8) else (good + inBand.filter { it.grade == TuoiHop.XongGrade.BINH_THUONG }).take(3)
        return shown.map { r ->
            val names = namesOf(people, host, r.year)
            XongCard(
                r.year, chiHanOf(r.canChi.chi), r.canChi.label, "${r.year} · ${r.ageMu} tuổi",
                names.takeIf { it.isNotEmpty() }?.let { "Tuổi của ${it.joinToString(", ")}" },
                names.isNotEmpty() && r.grade.ordinal <= TuoiHop.XongGrade.HOP.ordinal,
                TuoiHop.xongReasons(r).first(), TuoiHop.xongTuySachTag(r),
            )
        }
    }

    /** Tuổi nên tránh: chữ Hán, "Tuổi Hợi", "xung tuổi gia chủ". */
    data class Avoid(val han: String, val title: String, val why: String)

    fun avoids(host: Int, today: Int): List<Avoid> {
        val ycc = CanChiCalculator.year(xongYear(today))
        val xh = TuoiHop.xungOf(CanChiCalculator.year(host).chi)
        val xy = TuoiHop.xungOf(ycc.chi)
        return listOfNotNull(xh to "xung tuổi gia chủ", (xy to "xung năm ${ycc.chi.label}").takeIf { xy != xh })
            .map { (chi, why) -> Avoid(chiHanOf(chi), "Tuổi ${chi.label}", why) }
    }

    /** Lời dặn người trong nhà mang tuổi nên tránh. */
    fun avoidAdvices(host: Int, today: Int, people: List<TPerson>): List<String> {
        val ycc = CanChiCalculator.year(xongYear(today))
        val xh = TuoiHop.xungOf(CanChiCalculator.year(host).chi)
        val xy = TuoiHop.xungOf(ycc.chi)
        val f = fam(people, host)
        return listOfNotNull(xh, xy.takeIf { it != xh }).flatMap { chi ->
            f.filter { CanChiCalculator.year(it.second).chi == chi }.map { it.first }.distinct().map { n -> xongAvoidAdvice(n, chi.label) }
        }
    }

    /** Giờ xông đất (TetBook.XongTime Android): giờ Tý sau giao thừa có Hoàng đạo không, 2–3 giờ Hoàng đạo buổi sáng. */
    data class XongTime(val tyGood: Boolean, val morning: List<Chi>) {
        val morningText: String get() = morning.joinToString(", ") { "${it.label} ${chiHourRange(it)}" }
        val midnightLine: String get() = "Nhiều nhà không xét giờ, người bước vào nhà đầu tiên là người xông đất. " +
            if (tyGood) "Năm nay giờ Tý (23h–1h) cũng là giờ Hoàng đạo." else "Năm nay giờ Tý không phải giờ Hoàng đạo; nhà nào xem giờ thì đợi sáng mùng 1."
        val morningLine: String get() = if (morning.isEmpty()) "Chọn giờ tốt trong ngày ở Chi tiết ngày." else "Giờ Hoàng đạo: $morningText."
    }

    private val XONG_WINDOW = listOf(Chi.MAO, Chi.THIN, Chi.TI, Chi.NGO)

    fun xongTime(year: Int): XongTime? {
        val tet = Picks.lunarNewYear(year) ?: return null
        val hd = DayCalculator.of(tet).gioHoangDao
        return XongTime(Chi.TY in hd, XONG_WINDOW.filter { it in hd }.take(3))
    }

    const val HY_TAI_NOTE = "Hỷ Thần là hướng đón niềm vui, Tài Thần là hướng đón tài lộc; đầu năm đi về hướng này để lấy may."

    /** "Gia chủ xuất hành: hướng Tây Nam (Hỷ Thần)" theo ngày mùng 1 (TetTravel Android, tránh hướng Hạc Thần). */
    fun dirLine(year: Int): String? {
        val tet = Picks.lunarNewYear(year) ?: return null
        val can: Can = DayCalculator.of(tet).canChiDay.can
        val hy = XuatHanhDirections.hyThan(can)
        val tai = XuatHanhDirections.taiThan(can).direction
        val avoid = XuatHanhDirections.hacThan(DayCalculator.of(tet).canChiDay)
        val dir = listOf(hy, tai).firstOrNull { avoid == null || !XuatHanhDirections.sameDirection(it, avoid) } ?: hy
        val god = when { hy == tai -> "Hỷ Thần, Tài Thần"; dir == hy -> "Hỷ Thần"; else -> "Tài Thần" }
        return "Gia chủ xuất hành: hướng $dir ($god)"
    }

    fun tips(today: Int): List<String> {
        val ly = xongYear(today)
        val ycc = CanChiCalculator.year(ly)
        val xt = xongTime(ly)
        return listOf(
            "Người xông đất đến ngay sau giao thừa, hoặc sáng mùng 1 trong giờ tốt; chúc Tết rồi về, không ở lâu.",
            "Nên mời người vui vẻ, khỏe mạnh, làm ăn thuận; tránh người đang có tang. Xưa thường mời nam giới; nay nam hay nữ đều được.",
            "Không mời được người hợp tuổi thì gia chủ tự xông nhà: ra ngoài một lát trước giao thừa, bước vào nhà ngay sau giao thừa." +
                (xt?.morning?.takeIf { it.isNotEmpty() }?.let { " Nhà nào xem giờ thì sáng mùng 1 xuất hành theo hướng tốt, về nhà trong giờ ${xt.morningText}." } ?: ""),
            "Có sách kiêng người năm tuổi (tuổi ${ycc.chi.label} xông năm ${ycc.chi.label}) hoặc người có can khắc can gia chủ, phần đông thì không tính. App ghi \"tùy sách\" ngay trên thẻ tuổi và, trong cùng mức hợp, xếp những tuổi này sau.",
            "Tính theo mệnh, thiên can, địa chi của người xông với gia chủ (là chính) và với năm ${ycc.label}. Chỉ để tham khảo.",
        )
    }

    /** Một nút tròn: tên ngắn, mức (0 hợp, 1 bình hòa, 2 chưa hợp). */
    data class Pip(val name: String, val level: Int)

    /** Bảng một người xông đất (XongSheet Android). */
    data class XongSheet(
        val nameLine: String?, val title: String, val han: String, val age: String, val element: String,
        val seal: String, val sealLevel: Int, val summary: String?, val pros: List<String>, val tuySach: List<String>, val family: String?,
        val hostTitle: String, val hostPips: List<Pip>, val hostLines: List<String>,
        val yearTitle: String, val yearPips: List<Pip>, val yearLines: List<String>,
    )

    fun xongSheet(guest: Int, host: Int, today: Int, name: String, people: List<TPerson>): XongSheet {
        val ly = xongYear(today)
        val ycc = CanChiCalculator.year(ly)
        val r = TuoiHop.xong(guest, host, ly)
        val family = namesOf(people, host, guest)
        val bad = r.withHost.filter { it.level == Level.KHAC }.map { "${shortName(it.name).lowercase()} với gia chủ" } +
            r.withYear.filter { it.level == Level.KHAC }.map { "${shortName(it.name).lowercase()} với năm" }
        val summary = when {
            r.grade == TuoiHop.XongGrade.NEN_TRANH -> "Tuổi này xung ${if (r.withHost[2].relation.contains("lục xung")) "tuổi gia chủ" else "năm ${ycc.chi.label}"}; nên mời người khác."
            r.grade == TuoiHop.XongGrade.IT_HOP -> "Tuổi này ít hợp; nếu có thể nên mời người khác."
            bad.isNotEmpty() -> "Chỉ ${bad.joinToString(", ")} chưa hợp."
            else -> null
        }
        val avoid = r.grade == TuoiHop.XongGrade.NEN_TRANH
        val pros = if (avoid) emptyList() else TuoiHop.xongReasons(r).takeIf { (r.withHost + r.withYear).any { it.level == Level.HOP } }.orEmpty()
        fun line(k: TuoiHop.Criterion) = k.relation.let { t -> if (t == "Bình hòa") "${k.detail.replace(" và ", " – ")}: bình hòa" else t }
        return XongSheet(
            name.ifBlank { null } ?: family.takeIf { it.isNotEmpty() }?.let { "Tuổi của ${it.joinToString(", ")}" },
            cc(r.year), chiHanOf(r.canChi.chi), "${r.ageMu} tuổi", r.napAm.element,
            r.grade.label, when (r.grade) { TuoiHop.XongGrade.RAT_HOP -> 2; TuoiHop.XongGrade.HOP -> 1; else -> 0 },
            summary, pros, if (avoid) emptyList() else r.tuySach,
            if (family.isNotEmpty() && r.grade.ordinal <= TuoiHop.XongGrade.BINH_THUONG.ordinal)
                "${family.joinToString(", ").replaceFirstChar { it.uppercase() }} mang tuổi này: nếu ở cùng nhà, có thể tự xông nhà, bước vào nhà đầu tiên sau giao thừa." else null,
            "Với gia chủ ${CanChiCalculator.year(host).label}", r.withHost.map { Pip(shortName(it.name), lv(it.level)) }, r.withHost.map { line(it) },
            "Với năm ${ycc.label}", r.withYear.map { Pip(shortName(it.name), lv(it.level)) }, r.withYear.map { line(it) },
        )
    }

    /** Hàng nút tròn 5 điều của cặp. */
    fun pips(p: TuoiHop.PairResult) = p.criteria.map { Pip(shortName(it.name), lv(it.level)) }
}
