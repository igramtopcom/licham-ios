package com.rvn.licham.core.events

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.intOrNull
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive

/**
 * Nội dung một tệp sao lưu đọc được (iOS). [events] đã kiểm tra từng mục; [gender] -1 chưa rõ, 0 nam, 1 nữ; [birthYear] 0 là
 * không có. [vk] các ô Văn khấn dạng JSON ("fields", "e:…", "b:…"). [keep] phần app iOS chưa dùng (lá số, lời Thầy…),
 * giữ nguyên để xuất lại sang máy Android không mất gì.
 */
data class BackupContent(
    val events: List<UserEvent>, val name: String, val gender: Int, val birthYear: Int,
    val vk: Map<String, String>, val family: Int, val keep: String, val at: Long,
    /** Danh sách người thân dạng JSON như prefs "profile"/"family" (core Family đọc được). */
    val familyRaw: String,
)

/**
 * Tệp sao lưu dùng chung với Android (Backup.kt): {"app":"com.rvn.licham","v":1,"at":…,"prefs":{nhóm:{khóa:{"t":kiểu,"v":giá trị}}}}.
 * iPhone đọc được tệp từ máy Android và ngược lại: sự kiện ("events"/"items"), hồ sơ ("profile"/"me"), năm sinh ("home"/"birthYear"),
 * ô Văn khấn ("vankhan"), người thân ("profile"/"family"). Các nhóm khác giữ nguyên trong [BackupContent.keep].
 */
object BackupFile {
    const val APP = "com.rvn.licham"
    const val MAX_EVENTS = 2000
    private val json = Json { ignoreUnknownKeys = true }

    private fun s(v: String) = JsonObject(mapOf("t" to JsonPrimitive("s"), "v" to JsonPrimitive(v)))
    private fun i(v: Int) = JsonObject(mapOf("t" to JsonPrimitive("i"), "v" to JsonPrimitive(v)))
    private fun str(o: JsonObject?, k: String): String? =
        o?.get(k)?.let { runCatching { it.jsonObject }.getOrNull() }?.takeIf { it["t"]?.jsonPrimitive?.contentOrNull == "s" }?.get("v")?.jsonPrimitive?.contentOrNull
    private fun int(o: JsonObject?, k: String): Int? =
        o?.get(k)?.let { runCatching { it.jsonObject }.getOrNull() }?.get("v")?.jsonPrimitive?.intOrNull
    private fun obj(raw: String?): JsonObject? = raw?.let { runCatching { json.parseToJsonElement(it).jsonObject }.getOrNull() }

    /** Đọc tệp; null nếu không phải tệp của Lịch Âm. */
    fun read(raw: String, today: Int): BackupContent? {
        val root = obj(raw) ?: return null
        if (root["app"]?.jsonPrimitive?.contentOrNull != APP) return null
        val prefs = root["prefs"]?.let { runCatching { it.jsonObject }.getOrNull() } ?: return null
        fun group(f: String) = prefs[f]?.let { runCatching { it.jsonObject }.getOrNull() }
        val events = UserEventsJson.read(str(group("events"), "items"), today).take(MAX_EVENTS)
        val profile = group("profile")
        val me = obj(str(profile, "me"))
        val name = me?.get("name")?.jsonPrimitive?.contentOrNull.orEmpty().trim().take(60)
        val gender = when (me?.get("gender")?.jsonPrimitive?.contentOrNull) { "m" -> 0; "f" -> 1; else -> -1 }
        val by = int(group("home"), "birthYear")?.takeIf { it in 1900..2100 } ?: 0
        val familyRaw = str(profile, "family") ?: "[]"
        val family = runCatching { json.parseToJsonElement(familyRaw).jsonArray.size }.getOrDefault(0)
        val vk = group("vankhan")?.entries?.mapNotNull { (k, _) ->
            if (k == "fields" || k.startsWith("e:") || k.startsWith("b:")) str(group("vankhan"), k)?.takeIf { it.length <= 20_000 }?.let { k to it } else null
        }?.toMap().orEmpty()
        // Phần giữ lại: bỏ những gì iPhone tự quản (sự kiện, năm sinh); còn lại để xuất lại nguyên vẹn.
        val keep = JsonObject(prefs.mapValues { (f, g) ->
            val o = runCatching { g.jsonObject }.getOrNull() ?: return@mapValues g
            when (f) {
                "events" -> JsonObject(o - "items")
                "home" -> JsonObject(o - "birthYear")
                "profile" -> JsonObject(o - "family")
                "vankhan" -> JsonObject(o.filterKeys { it != "fields" && !it.startsWith("e:") && !it.startsWith("b:") })
                else -> o
            }
        }).toString()
        val at = root["at"]?.jsonPrimitive?.contentOrNull?.toLongOrNull() ?: 0L
        return BackupContent(events, name, gender, by, vk, family, keep, at, familyRaw)
    }

    /** Số sự kiện của bạn (không tính sinh nhật đi kèm người thân "fam-…"). */
    fun ownEvents(c: BackupContent): Int = c.events.count { !it.id.startsWith("fam-") }

    /**
     * Xuất tệp: sự kiện, tên và giới tính trong hồ sơ, năm sinh, ô Văn khấn, cộng phần [keep] của tệp đã nhập trước đó.
     * Hồ sơ "me" giữ ngày, giờ sinh có sẵn trong [keep] (máy Android đã nhập).
     */
    fun export(events: List<UserEvent>, name: String, gender: Int, birthYear: Int, vk: Map<String, String>, family: String, keep: String, at: Long): String {
        val kept = obj(keep) ?: JsonObject(emptyMap())
        fun group(f: String): MutableMap<String, JsonElement> = (kept[f]?.let { runCatching { it.jsonObject }.getOrNull() } ?: JsonObject(emptyMap())).toMutableMap()
        val prefs = kept.toMutableMap()
        prefs["events"] = JsonObject(group("events").apply { put("items", s(UserEventsJson.write(events))) })
        prefs["home"] = JsonObject(group("home").apply { if (birthYear in 1900..2100) put("birthYear", i(birthYear)) })
        val profile = group("profile")
        val me = (obj(str(JsonObject(profile), "me")) ?: JsonObject(emptyMap())).toMutableMap()
        me["name"] = JsonPrimitive(name)
        when (gender) { 0 -> me["gender"] = JsonPrimitive("m"); 1 -> me["gender"] = JsonPrimitive("f"); else -> me.remove("gender") }
        profile["me"] = s(JsonObject(me).toString())
        profile["family"] = s(family.ifBlank { "[]" })
        prefs["profile"] = JsonObject(profile)
        prefs["vankhan"] = JsonObject(group("vankhan").apply { vk.forEach { (k, v) -> put(k, s(v)) } })
        return JsonObject(mapOf("app" to JsonPrimitive(APP), "v" to JsonPrimitive(1), "at" to JsonPrimitive(at), "prefs" to JsonObject(prefs))).toString()
    }

    /** Sổ lời Thầy trong tệp ("thaybook"/"items", JSON danh sách lời); null nếu tệp không có. */
    fun thayBook(raw: String): String? {
        val prefs = obj(raw)?.get("prefs")?.let { runCatching { it.jsonObject }.getOrNull() } ?: return null
        return str(prefs["thaybook"]?.let { runCatching { it.jsonObject }.getOrNull() }, "items")
    }

    /** Đặt Sổ lời Thầy của máy này vào tệp đã xuất (đè bản cũ trong phần giữ lại). */
    fun withThayBook(file: String, items: String): String {
        val root = obj(file)?.toMutableMap() ?: return file
        val prefs = root["prefs"]?.let { runCatching { it.jsonObject }.getOrNull() }?.toMutableMap() ?: return file
        val g = (prefs["thaybook"]?.let { runCatching { it.jsonObject }.getOrNull() } ?: JsonObject(emptyMap())).toMutableMap()
        g["items"] = s(items)
        prefs["thaybook"] = JsonObject(g)
        root["prefs"] = JsonObject(prefs)
        return JsonObject(root).toString()
    }

    /** Một khóa chữ trong prefs [group] của tệp (như "laodai"/"notes": ghi nhớ của Thầy). */
    fun pref(raw: String, group: String, key: String): String? {
        val prefs = obj(raw)?.get("prefs")?.let { runCatching { it.jsonObject }.getOrNull() } ?: return null
        return str(prefs[group]?.let { runCatching { it.jsonObject }.getOrNull() }, key)
    }

    /** Đặt một khóa chữ vào prefs [group] của tệp đã xuất. */
    fun withPref(file: String, group: String, key: String, value: String): String {
        val root = obj(file)?.toMutableMap() ?: return file
        val prefs = root["prefs"]?.let { runCatching { it.jsonObject }.getOrNull() }?.toMutableMap() ?: return file
        val g = (prefs[group]?.let { runCatching { it.jsonObject }.getOrNull() } ?: JsonObject(emptyMap())).toMutableMap()
        g[key] = s(value)
        prefs[group] = JsonObject(g)
        root["prefs"] = JsonObject(prefs)
        return JsonObject(root).toString()
    }

    /** Gộp phần giữ lại của tệp mới vào phần đã có: chỉ thêm khóa chưa có (như merge của Android, không đè). */
    fun mergeKeep(old: String, new: String): String {
        val a = obj(old) ?: return new
        val b = obj(new) ?: return old
        val out = a.toMutableMap()
        b.forEach { (f, g) ->
            val go = runCatching { g.jsonObject }.getOrNull() ?: return@forEach
            val ao = out[f]?.let { runCatching { it.jsonObject }.getOrNull() }
            out[f] = if (ao == null) go else JsonObject(ao + go.filterKeys { it !in ao })
        }
        return JsonObject(out).toString()
    }

    /** "lich-am-sao-luu-2026-12-10.json" như Android. */
    fun fileName(y: Int, m: Int, d: Int): String = "lich-am-sao-luu-$y-${m.toString().padStart(2, '0')}-${d.toString().padStart(2, '0')}.json"

    /** Lời báo sau khi mở tệp. */
    fun mergeLine(events: Int, profile: Boolean, family: Int): String = buildList {
        add(if (events > 0) "Đã thêm $events sự kiện" else "Không có sự kiện mới")
        if (profile) add("điền hồ sơ còn trống")
        if (family > 0) add("thêm $family người thân")
    }.joinToString(", ") + "."
}
