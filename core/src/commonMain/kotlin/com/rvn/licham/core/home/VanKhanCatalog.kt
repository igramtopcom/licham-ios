package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.events.EventType
import com.rvn.licham.core.events.UserEvent
import com.rvn.licham.core.events.anniversary
import com.rvn.licham.core.events.nextJd
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.booleanOrNull
import kotlinx.serialization.json.int
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive

/** Một bài trong danh mục Văn khấn (danh sách, tìm, theo dịp). */
data class VkEntry(
    val id: String, val title: String, val short: String, val sub: String, val keywords: String,
    val cats: List<String>, val popular: Boolean,
    val monthly: Int? = null,
    val yearly: List<Pair<Int, Int>> = emptyList(),
) {
    /** Tên ngắn của bài (tên `short` trùng từ khóa C khi xuất sang Swift). */
    val name: String get() = short
}

/** Một nhóm "Theo dịp": mã, tên, dòng gợi ý, số bài. */
data class VkCat(val key: String, val label: String, val hint: String, val count: Int)

/** Một dòng của mục "Lễ sắp tới". [eventId] != null là giỗ trong tab Sự kiện. */
data class VkRow(val id: String, val title: String, val sub: String, val eventId: String?)

/** Một dịp trong "Lễ sắp tới": [ordered] = khấn lần lượt theo số (Thần linh trước, Gia tiên sau). */
data class VkOccasion(val jd: Int, val label: String, val rows: List<VkRow>, val eventId: String?, val ordered: Boolean)

/**
 * Danh mục màn Văn khấn cho iOS (VkList, VkCategory Android): nhóm, bài hay dùng, tìm không dấu, lễ sắp tới (cả giỗ trong tab
 * Sự kiện). Cùng quy tắc với androidApp ui/vankhan/VanKhanModel.kt. Nạp từ vankhan.json bằng [install].
 */
object VanKhanCatalog {
    const val GIO_ID = "67ecde10ac917bbff0203cc2"
    const val GIO_DAU_ID = "gio_dau_tieu_tuong"
    const val GIO_HET_ID = "gio_het_dai_tuong"

    val CATS: List<Pair<String, String>> = listOf(
        "gia" to "Gia tiên", "tt" to "Thần Tài Thổ Địa", "tet" to "Lễ Tết", "phat" to "Lễ Phật & Đền Phủ",
        "vong" to "Vong linh, cô hồn", "tang" to "Việc tang", "nha" to "Nhà cửa, đất đai", "cv" to "Công việc, xuất hành", "cauan" to "Cầu an, giải hạn",
    )
    private val CAT_HINT = mapOf(
        "gia" to "Cúng tổ tiên, ông bà, giỗ", "tt" to "Ban Thần Tài, cửa hàng", "tet" to "Tết, Rằm lớn, lễ trong năm",
        "phat" to "Chùa, đền, phủ, miếu", "vong" to "Cô hồn, mộ phần, cầu siêu", "tang" to "Mở cửa mả, cúng cơm, 49 ngày, 100 ngày",
        "nha" to "Động thổ, nhập trạch, ban thờ", "cv" to "Khai trương, xe mới, đi xa", "cauan" to "Cầu an, giải hạn sao",
    )

    var all: List<VkEntry> = emptyList()
        private set
    private var tokens: List<Pair<VkEntry, Tokens>> = emptyList()

    fun install(json: String) {
        all = Json.parseToJsonElement(json).jsonArray.map { e ->
            val o = e.jsonObject
            VkEntry(
                id = o.str("id"), title = o.str("title"), short = o.str("short"), sub = o.str("sub"), keywords = o.str("kw"),
                cats = o["cats"]?.jsonArray?.map { it.jsonPrimitive.content }.orEmpty(),
                popular = o["popular"]?.takeIf { it !is JsonNull }?.jsonPrimitive?.booleanOrNull ?: false,
                monthly = o["monthly"]?.takeIf { it !is JsonNull }?.jsonPrimitive?.int,
                yearly = (o["yearly"] as? JsonArray)?.map { p -> p.jsonArray.let { it[0].jsonPrimitive.int to it[1].jsonPrimitive.int } }.orEmpty(),
            )
        }
        tokens = all.map { p ->
            val cats = p.cats.joinToString(" ") { k -> catLabel(k) }
            p to Tokens(listOf(p.short, p.title, p.sub, p.keywords, cats))
        }
    }

    private fun JsonObject.str(k: String) = this[k]?.takeIf { it !is JsonNull }?.jsonPrimitive?.content.orEmpty()

    fun entry(id: String): VkEntry? = all.firstOrNull { it.id == id }

    fun entries(ids: List<String>): List<VkEntry> = ids.mapNotNull { entry(it) }

    fun catLabel(key: String): String = CATS.firstOrNull { it.first == key }?.second ?: key

    fun cats(): List<VkCat> = CATS.map { (k, l) -> VkCat(k, l, CAT_HINT[k].orEmpty(), all.count { k in it.cats }) }

    private fun rank(p: VkEntry): Int = Rituals.rank(p.short, p.cats)

    /** Danh sách trong một nhóm: bài hằng tháng trước (Mùng 1 rồi Rằm, Thần linh trước Gia tiên), rồi bài hay dùng, rồi thứ tự gốc. */
    fun categoryOrder(list: List<VkEntry>): List<VkEntry> = list.withIndex().sortedWith(
        compareBy({ if (it.value.monthly != null) 0 else 1 }, { it.value.monthly ?: 0 }, { rank(it.value) }, { if (it.value.popular) 0 else 1 }, { it.index }),
    ).map { it.value }

    fun inCategory(key: String): List<VkEntry> = categoryOrder(all.filter { key in it.cats })

    /** Bài hay dùng, bỏ các bài đã có ở "Lễ sắp tới". */
    fun popular(except: List<String>): List<VkEntry> = categoryOrder(all.filter { it.popular && it.id !in except })

    /** Tên bài trên trang đọc ("Văn khấn gia tiên ngày Rằm"…). */
    fun title(p: VkEntry): String = Rituals.prayerTitle(p.short)

    // ---------------------------------------------------------------- tìm

    /** Bỏ dấu tiếng Việt, chữ thường, gộp khoảng trắng. */
    fun fold(s: String): String {
        val b = StringBuilder(s.length)
        var gap = false
        for (ch in s.lowercase()) {
            val c = FOLD[ch] ?: ch
            if (c.isWhitespace()) { gap = true; continue }
            if (gap && b.isNotEmpty()) b.append(' ')
            gap = false
            b.append(c)
        }
        return b.toString()
    }

    private const val MARKED = "àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ"
    private const val PLAIN = "aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd"
    private val FOLD: Map<Char, Char> = MARKED.indices.associate { MARKED[it] to PLAIN[it] }

    private val FILLER = setOf("xem", "chon", "ngay", "tot", "dep", "cung", "van", "khan", "bai", "le", "tim")
    private val SEPARATORS = Regex("""[\s,.;:/–-]+""")
    /** Tách từ theo chữ cái, chữ số (không dùng lớp Unicode của Regex cho chắc trên Kotlin/Native). */
    private fun words(s: String): List<String> {
        val out = ArrayList<String>()
        val b = StringBuilder()
        for (c in s) {
            if (c.isLetterOrDigit()) b.append(c) else if (b.isNotEmpty()) { out += b.toString(); b.clear() }
        }
        if (b.isNotEmpty()) out += b.toString()
        return out
    }

    private class Tokens(texts: List<String>) {
        val plain: List<String> = texts.flatMap { words(fold(it)) }
        val marked: List<String> = texts.flatMap { words(it.lowercase()) }
        val head: String = fold(texts.firstOrNull().orEmpty())
    }

    /** Tìm bài: mỗi từ khớp đầu một từ của tên, dòng phụ, từ khóa, tên nhóm; gõ có dấu thì so có dấu. Bỏ từ đệm (văn, khấn, cúng…). */
    fun search(query: String): List<VkEntry> {
        val raw = query.lowercase().split(SEPARATORS).filter { it.isNotBlank() }.map { fold(it) to it }
        val words = raw.filter { it.first !in FILLER }.ifEmpty { raw }
        if (words.isEmpty()) return emptyList()
        val lead = words.first().first
        return tokens.filter { (_, t) ->
            words.all { (f, orig) -> if (f != orig) t.marked.any { it.startsWith(orig) } else t.plain.any { it.startsWith(f) } }
        }.sortedWith(compareBy({ !it.second.head.startsWith(lead) }, { rank(it.first) })).map { it.first }
    }

    // ---------------------------------------------------------------- lễ sắp tới

    /** Lần cúng gần nhất kể từ [from] (tính cả hôm đó); null = bài không gắn ngày. */
    fun nextOccurrence(p: VkEntry, from: Int): Int? {
        p.monthly?.let { d -> return (from..from + 31).firstOrNull { LunarCalendar.jdToLunar(it).day == d } }
        if (p.yearly.isEmpty()) return null
        val ly = LunarCalendar.jdToLunar(from).year
        return p.yearly.flatMap { (d, m) ->
            (ly - 1..ly + 1).mapNotNull { y ->
                if (d == 0) Rituals.lastDayOfLunarYear(y) else LunarCalendar.lunarMonthStartJd(y, m, false)?.let { it + d - 1 }
            }
        }.filter { it >= from }.minOrNull()
    }

    fun occasionLabel(jd: Int, first: VkEntry): String {
        val l = LunarCalendar.jdToLunar(jd)
        return when {
            jd == Rituals.lastDayOfLunarYear(l.year) -> "Tất niên, giao thừa"
            l.month == 1 && l.day == 1 && !l.isLeap -> "Mùng 1 Tết"
            l.day == 15 -> "Rằm tháng ${lunarMonthName(l.month)}"
            l.day == 1 -> "Mùng 1 tháng ${lunarMonthName(l.month)}"
            else -> first.short
        }
    }

    /** Giỗ đầu (1), giỗ hết (2), giỗ thường (3) của lần giỗ tới; null nếu không phải giỗ hoặc không biết năm mất. */
    fun gioNumberOf(e: UserEvent, jd: Int): Int? {
        if (e.type != EventType.GIO) return null
        val occ = e.nextJd(jd) ?: return null
        val a = e.anniversary(occ) ?: return null
        return when {
            a.startsWith("Giỗ đầu") -> 1
            a.startsWith("Giỗ hết") -> 2
            else -> 3
        }
    }

    fun gioRowTitle(e: UserEvent?, jd: Int): String = when (e?.let { gioNumberOf(it, jd) }) {
        1 -> "Văn khấn giỗ đầu"
        2 -> "Văn khấn giỗ hết"
        else -> "Văn khấn ngày giỗ"
    }

    fun gioPrayerId(e: UserEvent?, jd: Int): String = when (e?.let { gioNumberOf(it, jd) }) {
        1 -> if (entry(GIO_DAU_ID) != null) GIO_DAU_ID else GIO_ID
        2 -> if (entry(GIO_HET_ID) != null) GIO_HET_ID else GIO_ID
        else -> GIO_ID
    }

    /** "Lễ sắp tới": các dịp trong [days] ngày (tính cả hôm nay) có bài khấn, cộng giỗ trong tab Sự kiện; tối đa [max] dịp. */
    fun upcoming(today: Int, events: List<UserEvent>, days: Int, max: Int): List<VkOccasion> {
        val byDay = all.mapNotNull { p -> nextOccurrence(p, today)?.takeIf { it - today <= days }?.let { it to p } }.groupBy({ it.first }, { it.second })
        val fixed = byDay.map { (jd, ps) ->
            val sorted = ps.sortedWith(compareBy({ rank(it) }, { if (it.monthly != null) 1 else 0 }))
            VkOccasion(
                jd, occasionLabel(jd, sorted.first()),
                sorted.take(4).map { VkRow(it.id, it.short, if (it.monthly == null) it.sub else "", null) },
                null, sorted.size > 1 && sorted.any { it.short.startsWith("Thần linh") },
            )
        }
        val own = if (entry(GIO_ID) == null) emptyList() else events.filter { it.type == EventType.GIO }.mapNotNull { e ->
            val jd = e.nextJd(today) ?: return@mapNotNull null
            if (jd - today !in 0..days) return@mapNotNull null
            VkOccasion(jd, e.title, listOf(VkRow(gioPrayerId(e, jd), gioRowTitle(e, jd), "Lần giỗ này của ${e.title.removePrefix("Giỗ ").removePrefix("giỗ ")}", e.id)), e.id, false)
        }
        return (fixed + own).sortedWith(compareBy({ it.jd }, { it.eventId == null })).take(max)
    }
}
