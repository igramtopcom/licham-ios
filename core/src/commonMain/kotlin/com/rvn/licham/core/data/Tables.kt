package com.rvn.licham.core.data

import com.rvn.licham.core.calendar.Can
import com.rvn.licham.core.calendar.CanChi
import com.rvn.licham.core.calendar.Chi
import com.rvn.licham.core.calendar.SolarTerm
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.boolean
import kotlinx.serialization.json.int
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive

/** Sao trong Nhị thập bát tú. */
data class Star28(val name: String, val element: String, val nature: String, val description: String)

/** Sao Ngọc Hạp (cát tinh hoặc hung sát). */
data class NgocHapStar(val name: String, val description: String)

/** Nạp âm của một cặp can chi. */
data class NapAm(val name: String, val element: String)

/** Bảng Ngọc Hạp của một tháng âm: sao theo can, theo chi, theo cặp can chi (giữ thứ tự gốc). */
internal class NgocHapMonth(
    val byCan: List<Pair<Set<Can>, List<String>>>,
    val byChi: List<Pair<Set<Chi>, List<String>>>,
    val byCanChi: Map<CanChi, List<String>>,
)

/**
 * Bảng tra cứu sinh từ engine Dart (GeneratedData). Chuyển nhãn tiếng Việt sang enum ngay khi nạp;
 * nhãn lạ (sai chính tả, lỗi mã hóa) làm hỏng ngay thay vì âm thầm ra kết quả sai.
 */
internal object Tables {
    val root: JsonObject by lazy { Json.parseToJsonElement(GeneratedData.TABLES_JSON).jsonObject }

    private fun obj(key: String) = root[key]!!.jsonObject
    private fun str(e: kotlinx.serialization.json.JsonElement) = e.jsonPrimitive.content

    fun can(label: String): Can = Can.entries.firstOrNull { it.label == label } ?: error("Can lạ: '$label'")
    fun chi(label: String): Chi =
        Chi.entries.firstOrNull { it.label.equals(label, ignoreCase = true) } ?: error("Chi lạ: '$label'")

    fun canChi(label: String): CanChi {
        val (c, ch) = label.split(' ')
        return CanChi(can(c), chi(ch))
    }

    /** Thần trực theo nhóm tháng (1..6) → chi của ngày. Giữ thứ tự gốc của bảng. */
    val deityTable: List<Triple<String, Boolean, Map<Int, Chi>>> by lazy {
        val types = obj("accurateDeityTypes")
        obj("accurateHoangHacDaoTable").map { (deity, months) ->
            Triple(
                deity,
                types[deity]!!.jsonPrimitive.boolean,
                months.jsonObject.entries.associate { (g, c) -> g.toInt() to chi(str(c)) },
            )
        }
    }

    private fun chiGroups(key: String): Map<Chi, List<Chi>> =
        obj(key).entries.flatMap { (k, v) ->
            val hours = v.jsonArray.map { chi(str(it)) }
            k.split('|').map { chi(it) to hours }
        }.toMap()

    val gioHoangDao: Map<Chi, List<Chi>> by lazy { chiGroups("hoangDaoByChi") }
    val gioHacDao: Map<Chi, List<Chi>> by lazy { chiGroups("hacDaoByChi") }

    val napAm: Map<CanChi, NapAm> by lazy {
        obj("napAmTable").entries.associate { (k, v) ->
            canChi(k) to NapAm(str(v.jsonObject["napAm"]!!), str(v.jsonObject["hanh"]!!))
        }
    }

    val stars28: List<Star28> by lazy {
        root["nhiThapBatTu"]!!.jsonArray.map {
            val o = it.jsonObject
            Star28(str(o["name"]!!), str(o["element"]!!), str(o["nature"]!!), str(o["description"]!!))
        }
    }
    val stars28BaseIndex: Int by lazy { root["nhiThapBatTuBaseIndex"]!!.jsonPrimitive.int }

    /**
     * Chi của Nguyệt kiến theo tiết khí. Tái hiện đúng cách app cũ tra: duyệt bảng theo thứ tự,
     * lấy mục đầu tiên mà tên tiết khí CHỨA khóa (không phân biệt hoa thường).
     */
    val kienChiBySolarTerm: Map<SolarTerm, Chi> by lazy {
        val entries = obj("tietKhiToKienChi").entries.map { (k, v) -> k to chi(str(v)) }
        SolarTerm.entries.associateWith { term ->
            entries.first { (k, _) -> term.label.lowercase().contains(k.lowercase()) }.second
        }
    }

    val tamNuongDays: Set<Int> by lazy { root["tamNuongDays"]!!.jsonArray.map { it.jsonPrimitive.int }.toSet() }
    val nguyetKyDays: Set<Int> by lazy { root["nguyetKyDays"]!!.jsonArray.map { it.jsonPrimitive.int }.toSet() }
    val duongCongKyNhat: Map<Int, Set<Int>> by lazy {
        obj("duongCongKyNhat").entries.associate { (k, v) -> k.toInt() to v.jsonArray.map { it.jsonPrimitive.int }.toSet() }
    }

    private fun monthToChi(key: String) = obj(key).entries.associate { (k, v) -> k.toInt() to chi(str(v)) }
    val satChuAm: Map<Int, Chi> by lazy { monthToChi("satChuAm") }
    val satChuDuong: Map<Int, Chi> by lazy { monthToChi("satChuDuong") }
    val thuTu: Map<Int, Chi> by lazy { monthToChi("thuTu") }
    val trungPhuc: Map<Int, Can> by lazy { obj("trungPhuc").entries.associate { (k, v) -> k.toInt() to can(str(v)) } }
    val kimThanThatSat: Map<Can, Set<Chi>> by lazy {
        obj("kimThanThatSat").entries.associate { (k, v) -> can(k) to v.jsonArray.map { chi(str(it)) }.toSet() }
    }
    val tabooDescriptions: Map<String, String> by lazy {
        obj("tabooDayDescriptions").entries.associate { (k, v) -> k to str(v) }
    }

    private fun ngocHap(dataKey: String): Map<Int, NgocHapMonth> =
        obj(dataKey).entries.associate { (month, v) ->
            val m = v.jsonObject
            fun list(a: JsonArray) = a.map { str(it) }
            month.toInt() to NgocHapMonth(
                byCan = m["can"]?.jsonObject?.entries?.map { (k, stars) ->
                    k.split(',').map { can(it.trim()) }.toSet() to list(stars.jsonArray)
                } ?: emptyList(),
                byChi = m["chi"]?.jsonObject?.entries?.map { (k, stars) ->
                    k.split(',').map { chi(it.trim()) }.toSet() to list(stars.jsonArray)
                } ?: emptyList(),
                byCanChi = m["can_chi"]?.jsonObject?.entries?.associate { (k, stars) ->
                    canChi(k) to list(stars.jsonArray)
                } ?: emptyMap(),
            )
        }

    val catTinh: Map<Int, NgocHapMonth> by lazy { ngocHap("catTinhData") }
    val hungSat: Map<Int, NgocHapMonth> by lazy { ngocHap("hungSatData") }
    val catTinhDescriptions: Map<String, String> by lazy {
        obj("catTinhDescription").entries.associate { (k, v) -> k to str(v) }
    }
    val hungSatDescriptions: Map<String, String> by lazy {
        obj("hungSatDescription").entries.associate { (k, v) -> k to str(v) }
    }

    /** Tuổi xung theo can chi ngày (chuỗi hiển thị nguyên bản). */
    val ageConflict: Map<CanChi, String> by lazy {
        obj("listAgeConflict").entries.associate { (k, v) -> canChi(k) to str(v) }
    }
}
