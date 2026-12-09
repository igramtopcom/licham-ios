package com.rvn.licham.core.day

import com.rvn.licham.core.calendar.SolarTerm
import kotlin.test.Test
import kotlin.test.assertTrue

/** Lời giải nghĩa ca dao và nội dung 24 tiết khí (docs/design/ca-dao-v1). */
class ProverbNotesTest {
    private val everything = Proverbs.ALL + Proverbs.LUNAR_PINS.map { it.text } + Proverbs.SOLAR_PINS.values + Proverbs.SEASONAL.values.flatten()
    private val fearWord = Regex("""(?i)(?<![\p{L}])(chết|quỷ|ma quỷ|tai họa|xui xẻo|đen đủi|bệnh tật)(?![\p{L}])""")
    private val oldTone = Regex("""(?i)(?<![\p{L}])(hoá|hoà|hoả|khoẻ|thuỷ|tuỳ|huỷ|xoá|xoè)(?![\p{L}])""")

    @Test
    fun everyProverbHasAMeaning() {
        val missing = everything.filter { ProverbNotes.of(it).isNullOrBlank() }
        assertTrue(missing.isEmpty(), "thiếu lời giải nghĩa: $missing")
    }

    @Test
    fun meaningsShortCleanNewToneMarks() {
        for (p in everything) {
            val m = ProverbNotes.of(p) ?: continue
            val words = m.split(Regex("""\s+""")).size
            assertTrue(words <= 50, "giải nghĩa dài quá ($words chữ): $p")
            assertTrue(!oldTone.containsMatchIn(m), "dấu kiểu cũ: $m")
            assertTrue(!fearWord.containsMatchIn(m), "chữ dọa: $m")
        }
    }

    @Test
    fun allTermsCoveredAndSayingsNotReused() {
        val used = everything.map { it.lowercase().filter { c -> c.isLetter() } }.toSet()
        for (t in SolarTerm.entries) {
            val n = SolarTermNotes.of(t)
            assertTrue(n != null && n.meaning.isNotBlank() && n.note.isNotBlank(), "thiếu tiết ${t.label}")
            n!!
            assertTrue(!oldTone.containsMatchIn(n.note + n.meaning + n.sayingMeaning), "dấu kiểu cũ ở tiết ${t.label}")
            if (n.saying.isNotBlank()) assertTrue(n.saying.lowercase().filter { it.isLetter() } !in used, "câu tiết ${t.label} trùng câu đã dùng: ${n.saying}")
        }
        val sayings = SolarTerm.entries.mapNotNull { SolarTermNotes.of(it)?.saying?.takeIf { s -> s.isNotBlank() } }
        assertTrue(sayings.size == sayings.toSet().size, "hai tiết dùng chung một câu")
    }
}
