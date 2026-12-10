// Chép từ androidApp ui/huong/HuongStore.kt (origin/main) cho app iOS dùng chung lời; sửa lời thì sửa cả hai nơi.
package com.rvn.licham.core.huong

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.doubleOrNull
import kotlinx.serialization.json.intOrNull
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive

/**
 * Dữ liệu của Xem hướng hợp tuổi (HuongStore Android): hướng nhà, thiết lập "Cả nhà", đồ đo tại chỗ, sơ đồ 9 ô.
 * Cùng dạng JSON với prefs "huong" của Android; app iOS lưu chuỗi JSON vào UserDefaults.
 */
object HuongStore {
    /** Hướng cửa chính: [dir] 0–7; đo bằng la bàn thì có [deg], ngày [jd], giờ [time]. */
    data class House(val dir: Int, val deg: Float? = null, val jd: Int? = null, val time: String? = null)

    /** [live] null = chưa thiết lập (dùng mặc định theo quan hệ). */
    data class Family(val live: Set<String>? = null, val host: String? = null, val cook: String? = null)

    /** Đồ đo tại chỗ theo mã việc ("bep"…): [deg] hướng của việc đó, ngày [jd], giờ [time]. */
    data class Spot(val deg: Float, val jd: Int? = null, val time: String? = null)

    /** Một thứ đánh dấu trên sơ đồ 9 ô: [kind] "cua", "bep", "ngu", "tho", "lam"; [cell] 0–8; [who] id người, null = chủ nhà. */
    data class Mark(val kind: String, val cell: Int, val who: String? = null)

    private val json = Json { ignoreUnknownKeys = true }

    private fun obj(raw: String?): JsonObject? = raw?.let { runCatching { json.parseToJsonElement(it).jsonObject }.getOrNull() }

    fun houseOf(raw: String?): House? = obj(raw)?.let { o ->
        val d = o["dir"]?.jsonPrimitive?.intOrNull ?: return null
        House(d.coerceIn(0, 7), o["deg"]?.jsonPrimitive?.doubleOrNull?.toFloat(), o["jd"]?.jsonPrimitive?.intOrNull, o["time"]?.jsonPrimitive?.contentOrNull?.ifEmpty { null })
    }

    fun houseJson(h: House?): String? = h?.let {
        JsonObject(buildMap {
            put("dir", JsonPrimitive(it.dir)); it.deg?.let { v -> put("deg", JsonPrimitive(v.toDouble())) }
            it.jd?.let { v -> put("jd", JsonPrimitive(v)) }; it.time?.let { v -> put("time", JsonPrimitive(v)) }
        }).toString()
    }

    fun spotsOf(raw: String?): Map<String, Spot> = obj(raw)?.entries?.mapNotNull { (k, v) ->
        runCatching { v.jsonObject }.getOrNull()?.let { o ->
            o["deg"]?.jsonPrimitive?.doubleOrNull?.let { k to Spot(it.toFloat(), o["jd"]?.jsonPrimitive?.intOrNull, o["time"]?.jsonPrimitive?.contentOrNull?.ifEmpty { null }) }
        }
    }?.toMap().orEmpty()

    fun spotsJson(m: Map<String, Spot>): String = JsonObject(m.mapValues { (_, v) ->
        JsonObject(buildMap { put("deg", JsonPrimitive(v.deg.toDouble())); v.jd?.let { put("jd", JsonPrimitive(it)) }; v.time?.let { put("time", JsonPrimitive(it)) } })
    }).toString()

    fun withSpot(m: Map<String, Spot>, room: String, spot: Spot?): Map<String, Spot> = if (spot == null) m - room else m + (room to spot)

    fun marksOf(raw: String?): List<Mark> = raw?.let { r ->
        runCatching { json.parseToJsonElement(r).jsonArray }.getOrNull()?.mapNotNull { e ->
            runCatching { e.jsonObject }.getOrNull()?.let { o ->
                val k = o["k"]?.jsonPrimitive?.contentOrNull ?: return@let null
                val c = o["c"]?.jsonPrimitive?.intOrNull ?: return@let null
                Mark(k, c.coerceIn(0, 8), o["w"]?.jsonPrimitive?.contentOrNull?.ifEmpty { null })
            }
        }
    }.orEmpty()

    fun marksJson(m: List<Mark>): String = JsonArray(m.map { x ->
        JsonObject(buildMap { put("k", JsonPrimitive(x.kind)); put("c", JsonPrimitive(x.cell)); x.who?.let { put("w", JsonPrimitive(it)) } })
    }).toString()

    /** "live" lưu dạng "id1,id2"; null là chưa thiết lập. */
    fun familyOf(live: String?, host: String?, cook: String?): Family =
        Family(live?.split(",")?.filter { it.isNotBlank() }?.toSet(), host, cook)

    fun liveText(f: Family): String? = f.live?.joinToString(",")
}
