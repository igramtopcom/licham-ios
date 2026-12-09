package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.LunarCalendar
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.int
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive

/**
 * Phần văn khấn mà Trang chủ cần (thẻ cúng lễ, thẻ hôm trước): bài nào rơi vào ngày nào, thứ tự khấn, tên bài trên thẻ.
 * Dữ liệu là assets/vankhan.json của Android (app iOS đóng gói cùng tệp, gọi [Rituals.install] lúc mở app).
 * Màn Văn khấn đầy đủ (lời khấn, ô điền) vẫn ở androidApp ui/vankhan, chuyển sang sau.
 */
data class RitualPrayer(
    val id: String, val title: String, val short: String, val cats: List<String>,
    /** Ngày âm cúng hằng tháng (1 hoặc 15). */
    val monthly: Int? = null,
    /** Ngày / tháng âm cúng hằng năm; ngày 0 = ngày cuối năm âm (29 hoặc 30 Chạp tùy năm). */
    val yearly: List<Pair<Int, Int>> = emptyList(),
)

/** Một bài trên thẻ cúng: tên ngắn ("Văn khấn gia tiên") và dòng phụ (bài nào khấn trước…). */
data class RitualLine(val id: String, val title: String, val note: String?)

object Rituals {
    var all: List<RitualPrayer> = emptyList()
        private set

    /** Nạp danh sách bài từ nội dung vankhan.json (gọi một lần). */
    fun install(json: String) { all = parse(json) }

    fun parse(json: String): List<RitualPrayer> = Json.parseToJsonElement(json).jsonArray.map { e ->
        val o = e.jsonObject
        RitualPrayer(
            id = o.str("id"), title = o.str("title"), short = o.str("short"),
            cats = o["cats"]?.jsonArray?.map { it.jsonPrimitive.content }.orEmpty(),
            monthly = o["monthly"]?.jsonPrimitive?.int,
            yearly = (o["yearly"] as? JsonArray)?.map { p -> p.jsonArray.let { it[0].jsonPrimitive.int to it[1].jsonPrimitive.int } }.orEmpty(),
        )
    }

    private fun JsonObject.str(k: String) = this[k]?.jsonPrimitive?.content.orEmpty()

    fun lastDayOfLunarYear(ly: Int): Int = (LunarCalendar.lunarMonthStartJd(ly + 1, 1, false) ?: error("năm âm $ly")) - 1

    fun fallsOn(monthly: Int?, yearly: List<Pair<Int, Int>>, jd: Int): Boolean {
        val l = LunarCalendar.jdToLunar(jd)
        monthly?.let { return l.day == it }
        return yearly.any { (d, m) -> if (d == 0) jd == lastDayOfLunarYear(l.year) else !l.isLeap && l.month == m && l.day == d }
    }

    /** Khấn Thần linh trước, Gia tiên sau; Thần Tài sau cùng trong cùng một dịp. */
    fun rank(short: String, cats: List<String>): Int = when {
        short.startsWith("Thần linh") -> 0
        "gia" in cats -> 1
        short.startsWith("Thần Tài") -> 3
        else -> 2
    }

    /** Bài cúng đúng ngày [jd], theo thứ tự khấn (bài hằng năm trước bài hằng tháng cùng hạng). */
    fun on(jd: Int, list: List<RitualPrayer> = all): List<RitualPrayer> =
        list.filter { fallsOn(it.monthly, it.yearly, jd) }.sortedWith(compareBy({ rank(it.short, it.cats) }, { if (it.monthly != null) 1 else 0 }))

    /** "Văn khấn " + tên ngắn; tên bắt đầu bằng từ thường ("Ngày", "Cúng"…) thì viết thường chữ đầu. */
    fun prayerTitle(short: String): String {
        val first = short.substringBefore(' ')
        val common = setOf("Ngày", "Cúng", "Cầu", "Xin", "Xuất", "Khai", "Mở", "Nhập", "Tân", "Đi", "An", "Giải", "Giao", "Tất", "Giỗ")
        return "Văn khấn " + if (first in common) short.replaceFirstChar { it.lowercase() } else short
    }

    /**
     * Tên bài trên thẻ cúng: "Văn khấn thần linh", "Văn khấn gia tiên", "Văn khấn Thần Tài – Thổ Địa".
     * Bỏ "ngày Rằm" / "ngày Mùng 1" vì thẻ đã nói hôm nay là ngày gì. Trang đọc vẫn dùng tên đầy đủ.
     */
    fun cardTitle(short: String): String {
        val b = short.removeSuffix(" ngày Rằm").removeSuffix(" ngày Mùng 1")
        return if (b.startsWith("Thần linh") || b.startsWith("Gia tiên")) "Văn khấn " + b.replaceFirstChar { it.lowercase() }
        else prayerTitle(short).removeSuffix(" ngày Rằm").removeSuffix(" ngày Mùng 1")
    }

    /** Dòng phụ giúp người dùng tự chọn bài theo hoàn cảnh (ở nhà / có cửa hàng…). */
    fun cardNote(short: String): String? = when {
        short.startsWith("Thần linh") -> "Khấn trước, mời thần linh cai quản trong nhà"
        short.startsWith("Gia tiên") -> "Khấn tại ban thờ gia tiên"
        short.startsWith("Thần Tài") -> "Nhà có ban Thần Tài, cửa hàng, công ty"
        else -> null
    }

    /** Dòng phụ dưới tiêu đề thẻ cúng. [ranks]: hạng ([rank]) của các bài trong ngày. */
    fun cardSub(motif: LeMotif, ranks: List<Int>): String? = when {
        motif == LeMotif.CARP -> "Cúng ở bếp hoặc ban thờ gia tiên"
        0 in ranks && 1 in ranks -> "Thường khấn Thần linh trước, rồi Gia tiên"
        else -> null
    }
}
