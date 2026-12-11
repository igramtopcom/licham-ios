package com.rvn.licham.core.legacy

import com.rvn.licham.core.calendar.LunarCalendar
import com.rvn.licham.core.events.EventType
import com.rvn.licham.core.events.Repeat
import com.rvn.licham.core.events.UserEvent
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.booleanOrNull

/** Đối tượng do adapter sinh tự động của Hive ghi: danh sách (chỉ số trường → giá trị). */
class HiveObj(val typeId: Int, val fields: Map<Int, Any?>)

/** DateTime của Dart: mốc epoch (ms) + cờ UTC. */
data class HiveDate(val millis: Long, val isUtc: Boolean)

/**
 * Đọc file `.hive` (Hive 2.2.3, không mã hóa) của app Flutter 2.x, bản chung cho iOS (Android: migration/HiveReader).
 * Mỗi frame: [uint32 LE độ dài cả frame][khóa][giá trị][uint32 CRC32 của mọi byte trước nó]; frame không còn byte giá trị là frame xóa.
 */
object HiveReader {
    fun read(bytes: ByteArray): Map<Any, Any?> {
        val out = LinkedHashMap<Any, Any?>()
        var offset = 0
        while (bytes.size - offset >= 4) {
            val len = u32(bytes, offset)
            if (len < 8 || offset + len > bytes.size) break
            val end = (offset + len).toInt()
            if (crc32(bytes, offset, end - 4) != u32(bytes, end - 4)) break
            val r = Cursor(bytes, offset + 4, end - 4)
            val key = runCatching { r.key() }.getOrNull() ?: break
            if (r.pos == r.limit) out.remove(key) else runCatching { r.value() }.onSuccess { out[key] = it }
            offset = end
        }
        return out
    }

    private fun u32(b: ByteArray, i: Int): Long =
        (b[i].toLong() and 0xff) or ((b[i + 1].toLong() and 0xff) shl 8) or ((b[i + 2].toLong() and 0xff) shl 16) or ((b[i + 3].toLong() and 0xff) shl 24)

    private val TABLE = LongArray(256) { n ->
        var c = n.toLong()
        repeat(8) { c = if (c and 1L != 0L) 0xEDB88320L xor (c ushr 1) else c ushr 1 }
        c
    }

    internal fun crc32(b: ByteArray, from: Int, to: Int): Long {
        var c = 0xFFFFFFFFL
        for (i in from until to) c = TABLE[((c xor b[i].toLong()) and 0xff).toInt()] xor (c ushr 8)
        return c xor 0xFFFFFFFFL
    }

    private class Cursor(val b: ByteArray, var pos: Int, val limit: Int) {
        private fun need(n: Int) { if (n < 0 || pos + n > limit) error("hết dữ liệu") }
        fun byte(): Int { need(1); return b[pos++].toInt() and 0xff }
        fun uint32(): Int { need(4); val v = u32(b, pos); pos += 4; if (v > Int.MAX_VALUE) error("độ dài lỗi"); return v.toInt() }
        fun double(): Double {
            need(8)
            var bits = 0L
            for (k in 7 downTo 0) bits = (bits shl 8) or (b[pos + k].toLong() and 0xff)
            pos += 8
            return Double.fromBits(bits)
        }
        fun int(): Long = double().toLong()
        fun bytes(n: Int): ByteArray { need(n); return b.copyOfRange(pos, pos + n).also { pos += n } }
        fun string(): String = bytes(uint32()).decodeToString()

        fun key(): Any = when (val t = byte()) {
            0 -> uint32().toLong()
            1 -> bytes(byte()).decodeToString()
            else -> error("khóa kiểu $t")
        }

        fun value(): Any? = when (val t = byte()) {
            0 -> null
            1 -> int()
            2 -> double()
            3 -> byte() > 0
            4 -> string()
            5 -> bytes(uint32())
            6 -> List(uint32()) { int() }
            7 -> List(uint32()) { double() }
            8 -> List(uint32()) { byte() > 0 }
            9 -> List(uint32()) { string() }
            10 -> List(uint32()) { value() }
            11 -> { val n = uint32(); LinkedHashMap<Any?, Any?>().apply { repeat(n) { put(value(), value()) } } }
            12 -> { val n = uint32(); bytes(byte()); List(n) { key() } }
            16 -> HiveDate(int(), false)
            18 -> HiveDate(int(), byte() > 0)
            in 32..255 -> {
                val n = byte()
                val fields = HashMap<Int, Any?>()
                repeat(n) { fields[byte()] = value() }
                HiveObj(t - 32, fields)
            }
            else -> error("kiểu $t")
        }
    }
}

/**
 * Chuyển dữ liệu app Flutter 2.x sang bản native trên iOS (cùng luật với Android LegacyConvert / LegacyMigrator).
 * Ngày Dart là giờ địa phương: app truyền [localYmd] đổi mốc epoch (ms) ra năm*10000 + tháng*100 + ngày theo múi giờ máy.
 */
object LegacyIos {
    const val DEFAULT_REMIND = 7 * 60

    class Result(val events: List<UserEvent>, val duplicates: Int, val lossy: Int, val skipped: Int)

    /** Sự kiện từ hộp Hive `events_box_v1.hive`; [categoriesJson]: `flutter.event_categories_v2` (để đoán loại theo tên danh mục). */
    fun events(hive: ByteArray, categoriesJson: String?, localYmd: (Long) -> Int): Result {
        val box = runCatching { HiveReader.read(hive) }.getOrElse { emptyMap() }
        val cats = categoryTitles(categoriesJson)
        var lossy = 0; var skipped = 0
        val all = box.values.filterIsInstance<HiveObj>().filter { it.typeId == 0 && it.fields[5] == "user_event" }.mapNotNull { o ->
            val c = runCatching { event(o, cats[o.fields[15] as? String], localYmd) }.getOrNull()
            if (c == null) { if (o.fields[20] != true) skipped++; null } else { if (c.second) lossy++; c.first }
        }
        val list = dedupe(all)
        return Result(list, all.size - list.size, lossy, skipped)
    }

    private fun ymd(d: HiveDate, localYmd: (Long) -> Int): Triple<Int, Int, Int> {
        val v = localYmd(d.millis)
        return Triple(v / 10000, v / 100 % 100, v % 100)
    }

    private fun event(o: HiveObj, categoryTitle: String?, localYmd: (Long) -> Int): Pair<UserEvent, Boolean>? {
        val f = o.fields
        if (o.typeId != 0 || f[5] != "user_event" || f[20] == true) return null
        val id = (f[0] as? String)?.takeIf { it.isNotBlank() } ?: return null
        val title = (f[1] as? String)?.trim().orEmpty().ifEmpty { "Sự kiện" }
        val date = (f[7] as? HiveDate)?.let { ymd(it, localYmd) } ?: return null
        val lunar = f[21] == true
        val (repeat, lossyNote) = repeat(f[9] as? String)
        val timeAt = clock(f[8] as? String)?.takeIf { it > 0 }
        var (y, m, d) = date
        var leap = false
        if (lunar) {
            val l = LunarCalendar.jdToLunar(LunarCalendar.jdFromDate(d, m, y))
            val orig = (f[23] as? HiveDate)?.let { ymd(it, localYmd) }
            if (orig != null && (orig.second != l.month || orig.third != l.day)) {
                y = orig.first; m = orig.second; d = orig.third
            } else {
                y = l.year; m = l.month; d = l.day; leap = l.isLeap
            }
        }
        val type = guessType(categoryTitle, title) ?: EventType.KHAC
        val created = (f[16] as? HiveDate)?.let { ymd(it, localYmd) }
        val year = when {
            repeat != Repeat.YEARLY -> y
            created != null && date.first < created.first -> y
            else -> 0
        }
        val (reminders, remindAt) = reminders(f[6] == true, f[18] as? HiveObj, timeAt, type)
        val note = listOfNotNull((f[3] as? String)?.trim()?.takeIf { it.isNotEmpty() }, lossyNote).joinToString("\n")
        return UserEvent(id, type, title, lunar, year, m, d, leap, repeat, reminders, remindAt, timeAt, note) to (lossyNote != null)
    }

    fun dedupe(list: List<UserEvent>): List<UserEvent> =
        list.distinctBy { listOf(it.type, it.title.trim().lowercase(), it.lunar, it.year, it.month, it.day, it.leap, it.repeat, it.timeAt, it.note.trim()) }

    private fun reminders(isNotify: Boolean, cfg: HiveObj?, timeAt: Int?, type: EventType): Pair<Set<Int>, Int> {
        if (!isNotify) return emptySet<Int>() to DEFAULT_REMIND
        if (cfg == null) return type.reminders to DEFAULT_REMIND
        val onDay = cfg.fields[0] == true
        val minutes = (cfg.fields[1] as? List<*>)?.mapNotNull { (it as? Number)?.toInt() }.orEmpty()
        val notifyTime = clock(cfg.fields[2] as? String)
        val days = minutes.filter { it >= 1440 }.map { when { it < 2880 -> 1; it < 10080 -> 3; else -> 7 } }.toSet()
        val sameDay = minutes.filter { it in 1 until 1440 }
        val set = days + (if (onDay || sameDay.isNotEmpty()) setOf(0) else emptySet())
        if (set.isEmpty()) return emptySet<Int>() to DEFAULT_REMIND
        val at = when {
            days.isNotEmpty() -> notifyTime ?: DEFAULT_REMIND
            timeAt != null -> (timeAt - (sameDay.maxOrNull() ?: 0)).coerceAtLeast(0)
            else -> notifyTime ?: DEFAULT_REMIND
        }
        return set to at
    }

    private fun repeat(raw: String?): Pair<Repeat, String?> {
        val s = fold(raw.orEmpty())
        return when {
            s == "yearly" || "nam" in s -> Repeat.YEARLY to null
            s == "monthly" || "thang" in s -> Repeat.MONTHLY to null
            s == "daily" || "ngay" in s -> Repeat.ONCE to "(Ở phiên bản trước, sự kiện này lặp lại hằng ngày. Phiên bản mới chưa có kiểu lặp này nên tạm để một lần. Bạn có thể sửa lại nếu cần.)"
            s == "weekly" || "tuan" in s -> Repeat.ONCE to "(Ở phiên bản trước, sự kiện này lặp lại hằng tuần. Phiên bản mới chưa có kiểu lặp này nên tạm để một lần. Bạn có thể sửa lại nếu cần.)"
            else -> Repeat.ONCE to null
        }
    }

    private val DEFAULT_NAMES = setOf("Bạn", "Lịch Âm", "Khách")

    /** Hồ sơ `user` 2.x (chuỗi JSON): [năm sinh âm hoặc -1, giới tính -1/0 nam/1 nữ] và tên (rỗng nếu tên mặc định). */
    class Profile(val birthYear: Int, val female: Int, val name: String)

    fun profile(userJson: String?, skippedForm: Boolean): Profile? {
        val o = userJson?.let { runCatching { Json.parseToJsonElement(it) }.getOrNull() } as? JsonObject ?: return null
        fun s(k: String) = (o[k] as? JsonPrimitive)?.takeIf { it.isString }?.content
        val name = s("name")
        val lunarFlag = (o["birthDateLunar"] as? JsonPrimitive)?.booleanOrNull ?: false
        val by = birthLunarYear(name, s("birthDate"), lunarFlag, skippedForm)
        val g = when (fold(s("gender").orEmpty())) { "male", "nam", "m", "trai" -> 0; "female", "nu", "f", "gai" -> 1; else -> -1 }
        val cleanName = name?.trim()?.takeUnless { it.isEmpty() || it in DEFAULT_NAMES }.orEmpty()
        return Profile(by ?: -1, if (by != null) g else -1, cleanName)
    }

    private val CHI_NAMES = listOf("Tý", "Sửu", "Dần", "Mão", "Thìn", "Tỵ", "Ngọ", "Mùi", "Thân", "Dậu", "Tuất", "Hợi")

    /** Giờ sinh 2.x: "Giờ Mão (05-07h)" hoặc "HH:mm" → 0 (Tý) … 11 (Hợi), -1 không rõ (Android LegacyConvert.birthHour). */
    fun birthHour(raw: String?): Int {
        val s = raw?.trim().orEmpty()
        if (s.isEmpty()) return -1
        CHI_NAMES.indexOfFirst { Regex("(^|[^\\p{L}])" + it + "($|[^\\p{L}])", RegexOption.IGNORE_CASE).containsMatchIn(s) }.takeIf { it >= 0 }?.let { return it }
        val h = Regex("""^(\d{1,2}):(\d{2})""").find(s)?.groupValues?.get(1)?.toIntOrNull() ?: return -1
        return if (h in 0..23) ((h + 1) / 2) % 12 else -1
    }

    /** Quan hệ 2.x → [mã quan hệ mới, giới tính -1/0/1] (Android LegacyConvert.relation). */
    fun relation(raw: String?): Pair<String, Int> = when (fold(raw.orEmpty())) {
        "bo", "cha", "ba bo" -> "bo" to 0
        "me", "ma" -> "me" to 1
        "ong", "ong noi", "ong ngoai" -> "ong" to 0
        "ba", "ba noi", "ba ngoai" -> "ba" to 1
        "vo" -> "vo" to 1
        "chong" -> "chong" to 0
        "con trai" -> "ct" to 0
        "con gai" -> "cg" to 1
        "con dau" -> "cd" to 1
        "con re" -> "cr" to 0
        "anh trai", "anh", "em trai" -> "ace" to 0
        "chi gai", "chi", "em gai" -> "ace" to 1
        "nguoi yeu" -> "ny" to -1
        else -> "khac" to -1
    }

    private val RELATION_LABEL = mapOf("bo" to "Bố", "me" to "Mẹ", "ong" to "Ông", "ba" to "Bà", "vo" to "Vợ", "chong" to "Chồng", "ct" to "Con trai",
        "cg" to "Con gái", "cd" to "Con dâu", "cr" to "Con rể", "ace" to "Anh chị em", "ny" to "Người yêu", "khac" to "Khác")

    /**
     * Người thân 2.x: `family_members` trong GetStorage (chuỗi JSON hoặc mảng) hoặc `familyMembers` trong `user` (Android LegacyMigrator).
     * Bỏ người không có ngày sinh hợp lệ; mã "v2-<id cũ>" để chạy lại không thêm trùng.
     */
    fun family(getStorageRaw: String?, userJson: String?): List<com.rvn.licham.core.home.FamilyMember> {
        fun arr(v: JsonElement?): JsonArray? = when (v) {
            is JsonArray -> v
            is JsonPrimitive -> if (v.isString) runCatching { Json.parseToJsonElement(v.content) as? JsonArray }.getOrNull() else null
            else -> null
        }
        val root = getStorageRaw?.let { runCatching { Json.parseToJsonElement(it) }.getOrNull() } as? JsonObject
        val user = userJson?.let { runCatching { Json.parseToJsonElement(it) }.getOrNull() } as? JsonObject
        val list = arr(root?.get("family_members")) ?: arr(user?.get("familyMembers")) ?: return emptyList()
        val out = mutableListOf<com.rvn.licham.core.home.FamilyMember>()
        val ids = mutableSetOf<String>()
        list.forEachIndexed { i, e ->
            val o = e as? JsonObject ?: return@forEachIndexed
            fun s(k: String) = (o[k] as? JsonPrimitive)?.takeIf { it.isString }?.content
            val p = Regex("""(\d{4})-(\d{2})-(\d{2})""").find(s("birthDate") ?: return@forEachIndexed)?.groupValues ?: return@forEachIndexed
            val y = p[1].toInt(); val m = p[2].toInt(); val d = p[3].toInt()
            if (y !in 1900..2100 || m !in 1..12 || d !in 1..31) return@forEachIndexed
            val id = "v2-" + (o["id"] as? JsonPrimitive)?.content.orEmpty().ifEmpty { "$i" }
            if (!ids.add(id)) return@forEachIndexed
            val (rel, relGender) = relation(s("relationship"))
            val g = if (relGender >= 0) relGender else when (fold(s("gender").orEmpty())) { "male", "nam", "m", "trai" -> 0; "female", "nu", "f", "gai" -> 1; else -> -1 }
            val ly = LunarCalendar.jdToLunar(LunarCalendar.jdFromDate(d, m, y)).year
            val name = s("name")?.trim().orEmpty().ifEmpty { RELATION_LABEL[rel] ?: "Khác" }
            com.rvn.licham.core.home.Family.sanitized(
                com.rvn.licham.core.home.FamilyMember(id, rel, name, g, ly, y, m, d, remind = false, remindLunar = false, hour = birthHour(s("birthTime")))
            )?.let { out += it }
        }
        return out
    }

    /**
     * Một lá của `laso_list` app cũ (Android LaSoStore.legacyRecord): [hour] giờ đồng hồ 0..23, -1 chưa rõ; [paid] mở bằng lượt trả tiền ở app cũ.
     * [index]: vị trí trong `laso_list` (mã lá ở bản mới là "legacy" + vị trí, như Android). [key]: khóa quyền "laso:y-m-d-m|f" (Android Items.laso), để lá đã trả tiền mở mãi như ở app cũ.
     */
    class LegacyLaso(val index: Int, val name: String, val male: Boolean, val year: Int, val month: Int, val day: Int, val hour: Int, val minute: Int, val paid: Boolean) {
        val key: String get() = "laso:$year-$month-$day-${if (male) "m" else "f"}"
    }

    /** Các lá của `laso_list` trong GetStorage.gs (chuỗi JSON hay mảng); bỏ lá trống, lá thiếu ngày sinh. */
    fun lasoList(getStorageRaw: String?): List<LegacyLaso> {
        val root = getStorageRaw?.let { runCatching { Json.parseToJsonElement(it) }.getOrNull() } as? JsonObject ?: return emptyList()
        val list = when (val v = root["laso_list"]) {
            is JsonArray -> v
            is JsonPrimitive -> v.takeIf { it.isString }?.let { runCatching { Json.parseToJsonElement(it.content) }.getOrNull() } as? JsonArray
            else -> null
        } ?: return emptyList()
        return lasoListOf(list).filterNotNull()
    }

    /** Lá ở từng vị trí của `laso_list` (null nếu lá trống, thiếu ngày sinh). */
    private fun lasoListOf(list: JsonArray): List<LegacyLaso?> {
        return list.mapIndexed { i, e ->
            val o = e as? JsonObject ?: return@mapIndexed null
            fun s(k: String) = (o[k] as? JsonPrimitive)?.takeIf { it.isString }?.content
            fun b(k: String) = (o[k] as? JsonPrimitive)?.booleanOrNull == true
            if (b("is_empty")) return@mapIndexed null
            val (y, m, d) = lasoSolar(s("ngay_sinh")) ?: return@mapIndexed null
            if (y < 1800) return@mapIndexed null
            val gio = s("gio_sinh").orEmpty()
            val chi = birthHour(gio)
            val f = fold(gio)
            val (h, min) = when {
                "khuya" in f || "muon" in f -> 23 to 30
                chi == 0 -> 0 to 30
                chi > 0 -> chi * 2 to 0
                else -> -1 to 0
            }
            val sex = s("gioi_tinh").orEmpty()
            val male = when (fold(sex)) { "male", "nam", "m", "trai" -> true; "female", "nu", "f", "gai" -> false; else -> !sex.contains("Nữ", true) }
            LegacyLaso(i, s("ho_ten").orEmpty(), male, y, m, d, h, min, b("is_paid") && fold(sex) in GENDER_WORDS)
        }
    }

    /**
     * Bài luận của lá số lập ở app cũ (Android LegacyReading): giữ nguyên để người dùng đọc lại sau khi cập nhật.
     * [hour] như [LegacyLaso.hour]; [made] ngày lập "20/4/2026"; [general] bài chung; [palaceNames], [palaceTexts]: luận từng cung theo thứ tự Role.
     */
    class LegacyReading(
        val year: Int, val month: Int, val day: Int, val male: Boolean, val hour: Int,
        val made: String?, val general: String?, val palaceNames: List<String>, val palaceTexts: List<String>,
    ) {
        val isEmpty: Boolean get() = general.isNullOrBlank() && palaceTexts.isEmpty()
        /** Còn đúng lá đã chuyển sang (chưa sửa ngày, giờ sinh, giới tính). */
        fun matches(year: Int, month: Int, day: Int, male: Boolean, hour: Int): Boolean =
            this.year == year && this.month == month && this.day == day && this.male == male && this.hour == hour
    }

    /** Chữ app cũ đặt tạm khi máy chủ chưa trả xong: không phải bài luận. */
    private val PLACEHOLDER = listOf("đang được xử lý", "đang tải", "Nội dung luận giải sẽ được cập nhật")

    private fun readingText(s: String?): String? = s?.trim()?.takeIf { t -> t.isNotEmpty() && PLACEHOLDER.none { t.contains(it, ignoreCase = true) } }

    private fun str(o: JsonObject?, k: String): String? = (o?.get(k) as? JsonPrimitive)?.takeIf { it.isString }?.content?.takeIf { it.isNotBlank() }

    /**
     * Bài luận của các lá trong `laso_list` theo mã lá ở bản mới ("legacy" + vị trí, như [lasoList] khi nhập vào Lá số).
     * [interpCacheRaw]: `interpretation_cache.gs` của app cũ (luận từng cung, khóa "<mã lá>_<TÊN CUNG>"), null nếu không có.
     */
    fun readings(getStorageRaw: String?, interpCacheRaw: String?): Map<String, LegacyReading> {
        val root = getStorageRaw?.let { runCatching { Json.parseToJsonElement(it) }.getOrNull() } as? JsonObject ?: return emptyMap()
        val list = when (val v = root["laso_list"]) {
            is JsonArray -> v
            is JsonPrimitive -> v.takeIf { it.isString }?.let { runCatching { Json.parseToJsonElement(it.content) }.getOrNull() } as? JsonArray
            else -> null
        } ?: return emptyMap()
        val cache = interpCacheRaw?.let { runCatching { Json.parseToJsonElement(it) }.getOrNull() } as? JsonObject
        val lasos = lasoListOf(list)
        val roles = com.rvn.licham.core.laso.Role.entries
        val out = LinkedHashMap<String, LegacyReading>()
        list.forEachIndexed { i, e ->
            val o = e as? JsonObject ?: return@forEachIndexed
            val rec = lasos[i] ?: return@forEachIndexed
            val interp = o["interpretation_data"] as? JsonObject
            val general = readingText(str(interp, "raw_content")) ?: readingText(str(interp?.get("sections") as? JsonObject, "overview"))
            val byRole = HashMap<Int, String>()
            if (cache != null) {
                val input = (o["data"] as? JsonObject)?.get("input_summary") as? JsonObject
                fun f(k: String) = str(input, k)?.trim().orEmpty()
                val prefix = "${f("ho_ten").lowercase()}|${f("gioi_tinh").lowercase()}|${f("duong_lich_str")}|${f("am_lich_str")}|${f("nam_xem")}_"
                for ((k, v) in cache) {
                    if (!k.startsWith(prefix)) continue
                    val name = fold(k.removePrefix(prefix))
                    val r = roles.indexOfFirst { fold(it.label) == name }.takeIf { it >= 0 } ?: continue
                    readingText((v as? JsonPrimitive)?.takeIf { it.isString }?.content)?.let { byRole[r] = it }
                }
            }
            val made = (str(interp, "created_at") ?: str(o, "created_at"))?.let { s ->
                Regex("""^(\d{4})-(\d{2})-(\d{2})""").find(s)?.groupValues?.let { g -> "${g[3].toInt()}/${g[2].toInt()}/${g[1]}" }
            }
            val idx = byRole.keys.sorted()
            val r = LegacyReading(rec.year, rec.month, rec.day, rec.male, rec.hour, made, general, idx.map { roles[it].label }, idx.map { byRole.getValue(it) })
            if (!r.isEmpty) out["legacy$i"] = r
        }
        return out
    }

    private val GENDER_WORDS = setOf("male", "nam", "m", "trai", "female", "nu", "f", "gai")

    /**
     * Ngày dương của `ngay_sinh` app cũ (ISO của Dart). Không múi giờ: lấy phần ngày; có múi giờ (UTC "Z", "+07:00"): đổi sang giờ Việt Nam
     * trước, để lá sinh lúc 0 giờ không lùi một ngày (Android LegacyPremium.solarOf).
     */
    fun lasoSolar(raw: String?): Triple<Int, Int, Int>? {
        val m = Regex("""^\s*(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2})(?::\d{2}(?:\.\d+)?)?(Z|[+-]\d{2}:?\d{2})?)?""").find(raw ?: return null) ?: return null
        val g = m.groupValues
        val y = g[1].toInt(); val mo = g[2].toInt(); val d = g[3].toInt()
        if (mo !in 1..12 || d !in 1..31) return null
        val zone = g[6]
        if (zone.isEmpty() || g[4].isEmpty()) return Triple(y, mo, d)
        val off = if (zone == "Z") 0 else {
            val digits = zone.drop(1).replace(":", "")
            (digits.take(2).toInt() * 60 + digits.drop(2).toInt()) * (if (zone[0] == '-') -1 else 1)
        }
        val vn = g[4].toInt() * 60 + g[5].toInt() - off + 7 * 60
        val shift = vn.floorDiv(24 * 60)
        if (shift == 0) return Triple(y, mo, d)
        val s = LunarCalendar.jdToDate(LunarCalendar.jdFromDate(d, mo, y) + shift)
        return Triple(s.year, s.month, s.day)
    }

    /**
     * Quyền gói lá số app cũ (`flutter.premium_status_v2_isPremium`, `..._totalSlots`): -1 vô hạn lá số (thành Plus trọn đời),
     * n > 0 số lá còn lại (thành lượt mở lá số, tối đa 999), 0 không có gì (Android LegacyPremium.apply).
     */
    fun premiumSlots(isPremium: Boolean, slots: Int?): Int = when {
        !isPremium || slots == null -> 0
        slots < 0 -> -1
        else -> slots.coerceAtMost(999)
    }

    /** GetStorage.gs: một tệp JSON {khóa: giá trị}; `user` lưu dạng chuỗi JSON hoặc đối tượng. Trả chuỗi JSON của `user`. */
    fun userFromGetStorage(raw: String?): String? {
        val root = raw?.let { runCatching { Json.parseToJsonElement(it) }.getOrNull() } as? JsonObject ?: return null
        return when (val u = root["user"]) {
            is JsonObject -> u.toString()
            is JsonPrimitive -> u.takeIf { it.isString }?.content
            else -> null
        }
    }

    private fun birthLunarYear(name: String?, birthDate: String?, birthDateLunar: Boolean, skippedForm: Boolean): Int? {
        val iso = birthDate?.trim()?.take(10) ?: return null
        val p = Regex("""(\d{4})-(\d{2})-(\d{2})""").matchEntire(iso)?.groupValues ?: return null
        val y = p[1].toInt(); val m = p[2].toInt(); val d = p[3].toInt()
        if (y !in 1900..2100 || m !in 1..12 || d !in 1..31) return null
        val isDefault = y == 1975 && m == 4 && d == 30 && (skippedForm || name.isNullOrBlank() || name.trim() in DEFAULT_NAMES)
        if (isDefault) return null
        return if (birthDateLunar) y else LunarCalendar.jdToLunar(LunarCalendar.jdFromDate(d, m, y)).year
    }

    fun guessType(vararg texts: String?): EventType? {
        for (t in texts) {
            if (t.isNullOrBlank()) continue
            val raw = t.lowercase()
            val s = " ${fold(t)} "
            if (" hop lop " in s || " hop mat " in s) continue
            when {
                "giỗ" in raw || "kỵ nhật" in raw || "húy nhật" in raw || "huý nhật" in raw ||
                    Regex(""" (gio|ky nhat|huy nhat) (ong|ba|bo|me|cha|cu|to|chu|bac|co|di|cau|thim|mo|anh|chi|em|ong ba|noi|ngoai) """).containsMatchIn(s) ||
                    " ngay gio " in s -> return EventType.GIO
                Regex(""" (sinh nhat|birthday|thoi noi|day thang|sn) """).containsMatchIn(s) -> return EventType.SINH_NHAT
                Regex(""" (ky niem|ngay cuoi|anniversary|ngay quen|ngay yeu) """).containsMatchIn(s) -> return EventType.KY_NIEM
                Regex(""" (cung|le|ram|mung 1|mong 1|tat nien|ong cong|ong tao|dat dai|than tai|giai han|dang sao|cau an|tao quan|vu lan|xa toi) """).containsMatchIn(s) -> return EventType.CUNG_LE
                Regex(""" (hop|hop dong|khai truong|deadline|phong van|hen|cong viec|lam viec|nop|bao cao|meeting) """).containsMatchIn(s) -> return EventType.CONG_VIEC
            }
        }
        return null
    }

    private const val MARKED = "àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ"
    private const val PLAIN = "aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd"

    /** Bỏ dấu, chữ thường, mọi ký tự khác chữ số và a–z thành một khoảng trắng. */
    fun fold(s: String): String {
        val b = StringBuilder(s.length)
        var gap = false
        for (ch in s.lowercase()) {
            val i = MARKED.indexOf(ch)
            val c = if (i >= 0) PLAIN[i] else ch
            if (c in 'a'..'z' || c in '0'..'9') { if (gap && b.isNotEmpty()) b.append(' '); gap = false; b.append(c) } else gap = true
        }
        return b.toString()
    }

    fun clock(raw: String?): Int? {
        val g = Regex("""(\d{1,2}):(\d{2})\s*([AaPpSsCc][MmAaHh])?""").find(raw ?: return null)?.groupValues ?: return null
        var h = g[1].toInt(); val mi = g[2].toInt()
        when (g[3].lowercase()) { "pm", "ch" -> if (h < 12) h += 12; "am", "sa" -> if (h == 12) h = 0 }
        return if (h in 0..23 && mi in 0..59) h * 60 + mi else null
    }

    private fun categoryTitles(raw: String?): Map<String, String> {
        val out = HashMap<String, String>()
        fun walk(v: JsonElement?) {
            when (v) {
                is JsonObject -> {
                    val id = (v["id"] as? JsonPrimitive)?.content.orEmpty()
                    val title = (v["title"] as? JsonPrimitive)?.content.orEmpty()
                    if (id.isNotEmpty() && title.isNotEmpty()) out[id] = title
                    v.values.forEach { walk(it) }
                }
                is JsonArray -> v.forEach { walk(it) }
                is JsonPrimitive -> if (v.isString && (v.content.startsWith("{") || v.content.startsWith("["))) walk(runCatching { Json.parseToJsonElement(v.content) }.getOrNull())
                else -> {}
            }
        }
        if (raw != null) walk(runCatching { Json.parseToJsonElement(raw) }.getOrNull())
        return out
    }
}
