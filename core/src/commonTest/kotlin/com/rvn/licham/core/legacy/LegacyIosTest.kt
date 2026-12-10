package com.rvn.licham.core.legacy

import com.rvn.licham.core.events.EventType
import com.rvn.licham.core.events.Repeat
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** Chuyển dữ liệu Flutter 2.x trên iOS: cùng ca với MigrationTest Android (M1, M2, M4, M9). Byte Hive dựng theo định dạng Hive 2.2.3. */
class LegacyIosTest {
    private class W {
        val out = ArrayList<Byte>()
        fun b(v: Int) { out.add(v.toByte()) }
        fun u32(v: Int) { for (k in 0..3) b((v ushr (8 * k)) and 0xff) }
        fun dbl(v: Double) { val bits = v.toRawBits(); for (k in 0..7) b(((bits ushr (8 * k)) and 0xff).toInt()) }
        fun str(s: String) { val x = s.encodeToByteArray(); u32(x.size); x.forEach { out.add(it) } }
        fun key(k: Any) { if (k is String) { b(1); val x = k.encodeToByteArray(); b(x.size); x.forEach { out.add(it) } } else { b(0); u32((k as Number).toInt()) } }
        fun value(v: Any?) {
            when (v) {
                null -> b(0)
                is Boolean -> { b(3); b(if (v) 1 else 0) }
                is Int -> { b(1); dbl(v.toDouble()) }
                is String -> { b(4); str(v) }
                is List<*> -> { b(6); u32(v.size); v.forEach { dbl((it as Int).toDouble()) } }
                is HiveDate -> { b(18); dbl(v.millis.toDouble()); b(if (v.isUtc) 1 else 0) }
                is HiveObj -> { b(v.typeId + 32); b(v.fields.size); v.fields.forEach { (i, x) -> b(i); value(x) } }
                else -> error("kiểu")
            }
        }
    }

    private fun frame(key: Any, value: Any?, delete: Boolean = false): List<Byte> {
        val w = W()
        w.key(key)
        if (!delete) w.value(value)
        val body = w.out
        val len = body.size + 8
        val f = W()
        f.u32(len); f.out.addAll(body)
        val crc = HiveReader.crc32(f.out.toByteArray(), 0, f.out.size).toInt()
        f.u32(crc)
        return f.out
    }

    // Mốc ms giả lập: số ngày kể từ 1/1/1970 nhân 86 400 000 (đổi lại bằng localYmd bên dưới, không phụ thuộc múi giờ).
    private fun date(y: Int, m: Int, d: Int): HiveDate {
        val jd = com.rvn.licham.core.calendar.LunarCalendar.jdFromDate(d, m, y)
        return HiveDate((jd - 2440588).toLong() * 86_400_000L, false)
    }
    private val ymd: (Long) -> Int = { ms ->
        val s = com.rvn.licham.core.calendar.LunarCalendar.jdToDate((ms / 86_400_000L).toInt() + 2440588)
        s.year * 10000 + s.month * 100 + s.day
    }

    private fun event(title: String, date: HiveDate, repeat: String = "yearly", lunar: Boolean = false, origLunar: HiveDate? = null,
                      minutes: List<Int> = listOf(1440), created: HiveDate = date(2026, 11, 1)) = HiveObj(0, mapOf(
        0 to "id-$title", 1 to title, 3 to "", 5 to "user_event", 6 to true, 7 to date, 8 to "00:00", 9 to repeat,
        15 to null, 16 to created, 18 to HiveObj(1, mapOf(0 to false, 1 to minutes, 2 to "06:30")), 20 to false, 21 to lunar, 23 to origLunar,
    ))

    @Test fun m1_docFrame_xoa_dungOFrameHong() {
        val bytes = (frame("a", event("Giỗ ông nội", date(2026, 11, 28), lunar = true, origLunar = date(2026, 10, 20))) +
            frame("b", event("Sinh nhật mẹ", date(1960, 5, 12))) + frame("b", null, delete = true) +
            listOf<Byte>(9, 0, 0, 0, 1, 2)).toByteArray()
        val m = HiveReader.read(bytes)
        assertEquals(setOf<Any>("a"), m.keys)
        val r = LegacyIos.events(bytes, null, ymd)
        assertEquals(1, r.events.size)
        val e = r.events[0]
        assertEquals(EventType.GIO, e.type)
        assertTrue(e.lunar)
        assertEquals(10 to 20, e.month to e.day)
        assertEquals(0, e.year)
        assertEquals(Repeat.YEARLY, e.repeat)
        assertEquals(setOf(1), e.reminders)
        assertEquals(6 * 60 + 30, e.remindAt)
    }

    @Test fun m4_lapHangTuan_thanhMotLan() {
        val bytes = frame("w", event("Họp tổ", date(2026, 12, 1), repeat = "weekly")).toByteArray()
        val r = LegacyIos.events(bytes, null, ymd)
        assertEquals(Repeat.ONCE, r.events[0].repeat)
        assertEquals(1, r.lossy)
    }

    @Test fun m9_hoSo() {
        val p = LegacyIos.profile("""{"name":"Minh","birthDate":"1990-03-15T00:00:00.000","birthDateLunar":false,"gender":"male"}""", false)!!
        assertEquals(1990, p.birthYear)
        assertEquals(0, p.female)
        assertEquals("Minh", p.name)
        val d = LegacyIos.profile("""{"name":"Bạn","birthDate":"1975-04-30","gender":"male"}""", false)!!
        assertEquals(-1, d.birthYear)
        assertEquals("", d.name)
        assertEquals("""{"name":"Lan"}""", LegacyIos.userFromGetStorage("""{"user":"{\"name\":\"Lan\"}"}"""))
    }

    @Test fun m10_nguoiThan() {
        val gs = """{"family_members":"[{\"id\":\"a\",\"name\":\"Mẹ Hoa\",\"relationship\":\"Mẹ\",\"birthDate\":\"1962-02-05T00:00:00.000\",\"birthTime\":\"Giờ Tỵ (09-11h)\"},{\"id\":\"b\",\"relationship\":\"Em trai\",\"birthDate\":\"1995-08-20\",\"birthTime\":\"07:30\"},{\"id\":\"c\",\"name\":\"Không ngày\"}]"}"""
        val f = LegacyIos.family(gs, null)
        assertEquals(2, f.size)
        assertEquals("v2-a", f[0].id)
        assertEquals("me", f[0].relation)
        assertEquals(1, f[0].gender)
        assertEquals(1962, f[0].year)
        assertEquals(5, f[0].hour)
        assertEquals("ace", f[1].relation)
        assertEquals(0, f[1].gender)
        assertEquals("Anh chị em", f[1].name)
        assertEquals(4, f[1].hour)
        val u = LegacyIos.family(null, """{"familyMembers":[{"id":"x","relationship":"Bà nội","birthDate":"1940-01-10"}]}""")
        assertEquals(1, u.size)
        assertEquals(1939, u[0].year)
        assertEquals(0, LegacyIos.birthHour("Giờ Tý (23-01h)"))
        assertEquals(-1, LegacyIos.birthHour(""))
    }
}
