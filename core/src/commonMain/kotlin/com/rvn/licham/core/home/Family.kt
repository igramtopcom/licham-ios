package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.CanChiCalculator
import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.calendar.SolarDate
import com.rvn.licham.core.events.EventType
import com.rvn.licham.core.events.Repeat
import com.rvn.licham.core.events.UserEvent
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.booleanOrNull
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.intOrNull
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive

/** Quan hệ (Relation Android): [gender] suy ra được, -1 phải chọn. */
data class FamilyRelation(val code: String, val label: String, val gender: Int)

/**
 * Người thân (Member Android): [year] năm sinh âm lịch; ngày sinh dương [dy]/[dm]/[dd] (0 là chưa có); [gender] -1 chưa rõ,
 * 0 nam, 1 nữ; [hour] giờ sinh 0 (Tý) đến 11 (Hợi), -1 không rõ. [remind] bật thì có sự kiện Sinh nhật "fam-<id>".
 */
data class FamilyMember(
    val id: String, val relation: String, val name: String, val gender: Int, val year: Int,
    val dy: Int, val dm: Int, val dd: Int, val remind: Boolean, val remindLunar: Boolean, val hour: Int,
) {
    val hasDate: Boolean get() = dy > 0
    val eventId: String get() = "fam-$id"
}

/** Gia đình cho iOS: cùng JSON với prefs "profile"/"family" của Android (tệp sao lưu mang qua lại được). */
object Family {
    val RELATIONS: List<FamilyRelation> = listOf(
        FamilyRelation("bo", "Bố", 0), FamilyRelation("me", "Mẹ", 1), FamilyRelation("ong", "Ông", 0), FamilyRelation("ba", "Bà", 1),
        FamilyRelation("vo", "Vợ", 1), FamilyRelation("chong", "Chồng", 0), FamilyRelation("ny", "Người yêu", -1),
        FamilyRelation("ct", "Con trai", 0), FamilyRelation("cg", "Con gái", 1), FamilyRelation("cd", "Con dâu", 1), FamilyRelation("cr", "Con rể", 0),
        FamilyRelation("chau", "Cháu", -1), FamilyRelation("ace", "Anh chị em", -1), FamilyRelation("khac", "Khác", -1),
    )

    fun relation(code: String): FamilyRelation = RELATIONS.firstOrNull { it.code == code } ?: RELATIONS.last()

    private val json = Json { ignoreUnknownKeys = true }

    private fun plausible(y: Int, m: Int, d: Int): Boolean =
        y in 1800..2200 && m in 1..12 && d in 1..31 && runCatching { LunarCalendar.jdToDate(LunarCalendar.jdFromDate(d, m, y)) == SolarDate(y, m, d) }.getOrDefault(false)

    /** Sửa người thân cho hợp lệ (như Member.sanitized); null nếu hỏng (mã trống, năm sai). */
    fun sanitized(m: FamilyMember): FamilyMember? {
        if (m.id.isBlank() || m.id.length > 80 || m.year !in 1800..2200) return null
        val ok = m.hasDate && plausible(m.dy, m.dm, m.dd)
        return m.copy(
            name = m.name.take(100), gender = if (m.gender in 0..1) m.gender else -1,
            dy = if (ok) m.dy else 0, dm = if (ok) m.dm else 0, dd = if (ok) m.dd else 0,
            hour = if (ok && m.hour in 0..11) m.hour else -1,
        )
    }

    fun read(raw: String?): List<FamilyMember> {
        val a = runCatching { json.parseToJsonElement(raw ?: "[]").jsonArray }.getOrNull() ?: return emptyList()
        return a.mapNotNull { el ->
            runCatching {
                val o = el.jsonObject
                fun str(k: String) = o[k]?.jsonPrimitive?.contentOrNull.orEmpty()
                fun int(k: String) = o[k]?.jsonPrimitive?.intOrNull
                fun bool(k: String, def: Boolean) = o[k]?.jsonPrimitive?.booleanOrNull ?: def
                val hasDate = o.containsKey("dy")
                sanitized(
                    FamilyMember(
                        id = o["id"]!!.jsonPrimitive.content, relation = relation(str("rel")).code, name = str("name"),
                        gender = when (str("gender")) { "m" -> 0; "f" -> 1; else -> -1 }, year = int("year")!!,
                        dy = if (hasDate) int("dy") ?: 0 else 0, dm = if (hasDate) int("dm") ?: 0 else 0, dd = if (hasDate) int("dd") ?: 0 else 0,
                        remind = bool("remind", false), remindLunar = bool("remindLunar", true),
                        hour = if (hasDate) int("hour") ?: -1 else -1,
                    ),
                )
            }.getOrNull()
        }
    }

    fun write(list: List<FamilyMember>): String = JsonArray(list.map { m ->
        JsonObject(buildMap {
            put("id", JsonPrimitive(m.id)); put("rel", JsonPrimitive(m.relation)); put("name", JsonPrimitive(m.name))
            when (m.gender) { 0 -> put("gender", JsonPrimitive("m")); 1 -> put("gender", JsonPrimitive("f")) }
            put("year", JsonPrimitive(m.year))
            if (m.hasDate) { put("dy", JsonPrimitive(m.dy)); put("dm", JsonPrimitive(m.dm)); put("dd", JsonPrimitive(m.dd)) }
            put("remind", JsonPrimitive(m.remind)); put("remindLunar", JsonPrimitive(m.remindLunar))
            if (m.hour in 0..11) put("hour", JsonPrimitive(m.hour))
        })
    }).toString()

    /** Năm âm lịch của ngày sinh dương. */
    fun lunarYearOf(y: Int, m: Int, d: Int): Int = LunarCalendar.jdToLunar(LunarCalendar.jdFromDate(d, m, y)).year

    /** Giới tính dùng tính toán: theo quan hệ nếu suy được, không thì theo đã chọn. */
    fun genderOf(m: FamilyMember): Int = relation(m.relation).gender.takeIf { it >= 0 } ?: m.gender

    /** Sự kiện Sinh nhật đi kèm (null nếu không nhắc hoặc chưa có ngày sinh), như Member.birthdayEvent. */
    fun birthdayEvent(m: FamilyMember): UserEvent? {
        if (!m.hasDate || !m.remind) return null
        val title = "Sinh nhật ${m.name.ifBlank { relation(m.relation).label }}"
        return if (m.remindLunar) {
            val l = LunarCalendar.jdToLunar(LunarCalendar.jdFromDate(m.dd, m.dm, m.dy))
            UserEvent(m.eventId, EventType.SINH_NHAT, title, true, l.year, l.month, l.day, l.isLeap, Repeat.YEARLY, setOf(0))
        } else UserEvent(m.eventId, EventType.SINH_NHAT, title, false, m.dy, m.dm, m.dd, false, Repeat.YEARLY, setOf(0))
    }

    /** Sinh nhật đồng bộ (syncBirthday Android): giữ mốc nhắc, giờ nhắc, ghi chú đã chỉnh ở tab Sự kiện; chỉ cập nhật tên, ngày, lịch. */
    fun syncedEvent(m: FamilyMember, cur: UserEvent?): UserEvent? =
        birthdayEvent(m)?.let { b -> cur?.let { b.copy(reminders = it.reminders, remindAt = it.remindAt, timeAt = it.timeAt, note = it.note) } ?: b }

    /** Sự kiện Sinh nhật hằng năm khác đã có cùng ngày (duplicateBirthday Android): lần đầu bật nhắc thì hỏi gộp. */
    fun duplicate(m: FamilyMember, events: List<UserEvent>): UserEvent? {
        if (!m.hasDate || !m.remind) return null
        val l = LunarCalendar.jdToLunar(LunarCalendar.jdFromDate(m.dd, m.dm, m.dy))
        return events.firstOrNull { e ->
            e.id != m.eventId && !e.id.startsWith("fam-") && e.type == EventType.SINH_NHAT && e.repeat == Repeat.YEARLY &&
                if (e.lunar) e.month == l.month && e.day == l.day else e.month == m.dm && e.day == m.dd
        }
    }

    /** Gộp sinh nhật cũ vào sinh nhật người thân: giữ cách nhắc, ghi chú của sự kiện cũ (bản cũ do app xóa). */
    fun merged(m: FamilyMember, old: UserEvent): UserEvent? =
        birthdayEvent(m)?.let { b -> b.copy(reminders = old.reminders.ifEmpty { b.reminders }, remindAt = old.remindAt, timeAt = old.timeAt, note = old.note) }

    fun dupMessage(old: UserEvent): String =
        "Tab Sự kiện đã có “${old.title}” cùng ngày (${old.day}/${old.month}${if (old.lunar) " âm" else ""}). Gộp làm một để không bị nhắc hai lần?"

    /** "5/3/1990 · 9/2 âm · Có nhắc" hoặc "Sinh năm 1990 · chưa có ngày sinh". */
    fun dateLine(m: FamilyMember): String {
        if (!m.hasDate) return "Sinh năm ${m.year} · chưa có ngày sinh"
        val l = LunarCalendar.jdToLunar(LunarCalendar.jdFromDate(m.dd, m.dm, m.dy))
        return "${m.dd}/${m.dm}/${m.dy} · ${l.day}/${l.month}${if (l.isLeap) " nhuận" else ""} âm" + if (m.remind) " · Có nhắc" else ""
    }

    /** "Nhâm Ngọ · Dương Liễu Mộc: gỗ cây dương liễu". */
    fun factLine(m: FamilyMember): String {
        val f = ProfileFacts.facts(m.year, genderOf(m)).first { it.key == "menh" }
        return "${CanChiCalculator.year(m.year).label} · ${f.sub}"
    }

    /** Tên hiện: tên gọi, hoặc quan hệ nếu chưa đặt tên. */
    fun display(m: FamilyMember): String = m.name.ifBlank { relation(m.relation).label }

    fun make(id: String, relation: String, name: String, gender: Int, year: Int, dy: Int, dm: Int, dd: Int, remind: Boolean, remindLunar: Boolean, hour: Int): FamilyMember? =
        sanitized(FamilyMember(id, relation, name.trim().ifEmpty { relation(relation).label }, gender, year, dy, dm, dd, remind && dy > 0, remindLunar, hour))
}
