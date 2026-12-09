package com.rvn.licham.core.score

import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.roundToInt

/**
 * Thước Lỗ Ban: 3 loại thước, cung (lớn) và cung nhỏ, tra một kích thước, gợi ý số đẹp gần nhất.
 *
 * - 52,2 cm: khoảng thông thủy (lọt lòng cửa, cửa sổ, ô thoáng): 8 cung × 5 cung nhỏ.
 * - 42,9 cm: khối đặc dương trạch (bếp, bậc, bệ, giường, tủ): 8 cung × 4 cung nhỏ.
 * - 38,8 cm: âm phần (bàn thờ, tủ thờ, đồ thờ): 10 cung × 4 cung nhỏ.
 *
 * Kích thước dài hơn một thước thì tính vòng lại (lấy phần dư). Dữ liệu tên cung theo app 2.x, đã sửa lỗi gõ
 * đối chiếu nguồn (Hiếu tử, Tấn ích, Tài chí, Ôn tài, Quan tài, Đăng khoa, Thoái khẩu, Tài thất).
 *
 * Tên cung nhỏ theo chữ Hán in trên thước thép (vòng chấm F-LBT-1, 12/2026):
 * - Ly (42,9): 長庫 Trường khố (bản cũ ghi nhầm "Trường bệnh", vốn là cung nhỏ của Hiểm họa 52,2).
 * - Đinh (38,8): 及第 Cập đệ (bản cũ ghi tên đã dịch "Đỗ đạt").
 * - 病臨 thống nhất "Bệnh lâm" (đọc theo thứ tự chữ), 進寶 thống nhất "Tiến bảo", 橫財 ghi "Hoạnh tài".
 * Lời nghĩa viết dịu (quy tắc không dùng chữ đáng sợ); tên cung giữ nguyên vì là thuật ngữ truyền thống.
 */
object LoBan {
    data class Sub(val name: String, val meaning: String)
    data class Cung(val name: String, val han: String, val good: Boolean, val subs: List<Sub>)

    /** [tag]: công dụng ngắn, ghi kèm tên thước ("Thước 38,8 cm (đồ thờ)") để người đo cửa không lo vì một thước không dùng cho cửa. */
    enum class Ruler(val length: Double, val label: String, val use: String, val tag: String) {
        THONG_THUY(52.2, "Thước 52,2 cm", "Khoảng thông thủy: lọt lòng cửa, cửa sổ, ô thoáng", "lọt lòng"),
        DUONG_TRACH(42.9, "Thước 42,9 cm", "Khối đặc: bếp, bậc, bệ, giường, tủ, kệ", "khung, đồ đặc"),
        AM_PHAN(38.8, "Thước 38,8 cm", "Âm phần: bàn thờ, tủ thờ, đồ thờ", "đồ thờ"),
    }

    private fun s(vararg p: Pair<String, String>) = p.map { Sub(it.first, it.second) }

    val CUNG: Map<Ruler, List<Cung>> = mapOf(
        Ruler.THONG_THUY to listOf(
            Cung("Quý nhân", "貴人", true, s("Quyền lộc" to "Thuận về công việc, chức phận", "Trung tín" to "Được người tin cậy", "Tác quan" to "Đường công danh rộng mở",
                "Phát đạt" to "Làm ăn thuận lợi", "Thông minh" to "Con cháu sáng dạ, chăm học")),
            Cung("Hiểm họa", "險禍", false, s("Án thành" to "Dễ vướng chuyện kiện tụng", "Hỗn nhân" to "Dễ bất hòa trong nhà", "Thất hiếu" to "Con cháu dễ khó bảo",
                "Tai họa" to "Dễ gặp chuyện không may", "Trường bệnh" to "Nên chăm lo sức khỏe")),
            Cung("Thiên tai", "天災", false, s("Hoàn tử" to "Việc con cái dễ không thuận", "Quan tài" to "Dễ gặp chuyện buồn", "Thân tàn" to "Nên cẩn thận sức khỏe",
                "Thất tài" to "Dễ hao tiền của", "Hệ quả" to "Việc làm dễ để lại hệ lụy")),
            Cung("Thiên tài", "天財", true, s("Thi thơ" to "Có năng khiếu văn chương", "Văn học" to "Học hành thuận lợi", "Thanh quý" to "Được người kính trọng",
                "Tác lộc" to "Có lộc, tiền bạc đủ đầy", "Thiên lộc" to "Có lộc bất ngờ")),
            Cung("Nhân lộc", "人祿", true, s("Trí tồn" to "Sáng suốt khi làm việc", "Phú quý" to "Đủ đầy, được trọng vọng", "Tiến bảo" to "Của cải thêm lên",
                "Thập thiện" to "Làm việc thiện, gặp điều lành", "Văn chương" to "Học vấn tốt")),
            Cung("Cô độc", "孤獨", false, s("Bạc nghịch" to "Dễ xa cách người thân", "Vô vọng" to "Dễ nản lòng", "Ly tán" to "Người nhà dễ xa nhau",
                "Tửu thục" to "Dễ sa vào ăn chơi", "Dâm dục" to "Dễ sa ngã")),
            Cung("Thiên tặc", "天賊", false, s("Phong bệnh" to "Nên giữ gìn sức khỏe", "Chiêu ôn" to "Dễ ốm vặt", "Ôn tài" to "Tiền bạc bấp bênh",
                "Ngục tù" to "Dễ vướng chuyện pháp lý", "Quan tài" to "Dễ gặp chuyện buồn")),
            Cung("Tể tướng", "宰相", true, s("Đại tài" to "Có tài, làm việc lớn", "Thi thơ" to "Có năng khiếu văn chương", "Hoạnh tài" to "Có tiền của bất ngờ",
                "Hiếu tử" to "Con cháu hiếu thảo", "Quý nhân" to "Gặp người giúp đỡ")),
        ),
        Ruler.DUONG_TRACH to listOf(
            Cung("Tài", "財", true, s("Tài đức" to "Có tài, có đức", "Bảo khố" to "Tích lũy được của cải", "Lục hợp" to "Mọi việc hòa thuận", "Nghênh phúc" to "Đón điều lành")),
            Cung("Bệnh", "病", false, s("Thoát tài" to "Khó giữ tiền của", "Công sự" to "Dễ vướng thủ tục, kiện tụng", "Lao chấp" to "Dễ vướng chuyện pháp lý", "Cô quả" to "Dễ thấy cô đơn")),
            Cung("Ly", "離", false, s("Trường khố" to "Của cải khó giữ lâu", "Kiếp tài" to "Dễ mất của", "Quan quỷ" to "Dễ vướng chuyện với chính quyền", "Thất thoát" to "Dễ thất lạc đồ đạc")),
            Cung("Nghĩa", "義", true, s("Thêm đinh" to "Thêm người, thêm con cháu", "Ích lợi" to "Làm gì cũng có lợi", "Quý tử" to "Con cháu giỏi giang", "Đại cát" to "Mọi việc hanh thông")),
            Cung("Quan", "官", true, s("Thuận khoa" to "Thi cử thuận lợi", "Hoạnh tài" to "Có tiền của bất ngờ", "Tấn ích" to "Ngày càng thêm lợi", "Phú quý" to "Đủ đầy, được trọng vọng")),
            Cung("Kiếp", "劫", false, s("Tử biệt" to "Dễ gặp chuyện buồn", "Thoái khẩu" to "Dễ hao tốn, người nhà vất vả", "Ly hương" to "Dễ phải xa quê", "Tài thất" to "Tiền đến rồi đi")),
            Cung("Hại", "害", false, s("Tai chí" to "Dễ gặp chuyện không may", "Tử tuyệt" to "Việc con cháu dễ không thuận", "Bệnh lâm" to "Nên giữ gìn sức khỏe", "Khẩu thiệt" to "Dễ cãi vã, thị phi")),
            Cung("Bản", "本", true, s("Tài chí" to "Tiền tài đến", "Đăng khoa" to "Thi cử đỗ đạt", "Tiến bảo" to "Của cải thêm lên", "Hưng vượng" to "Gia đạo hưng thịnh")),
        ),
        Ruler.AM_PHAN to listOf(
            Cung("Đinh", "丁", true, s("Phúc tinh" to "Có phúc, bình an", "Cập đệ" to "Công danh thăng tiến", "Tài vượng" to "Tiền bạc dồi dào", "Đăng khoa" to "Thi cử đỗ đạt")),
            Cung("Hại", "害", false, s("Khẩu thiệt" to "Dễ thị phi, cãi vã", "Bệnh lâm" to "Nên giữ gìn sức khỏe", "Tử tuyệt" to "Việc con cháu dễ không thuận", "Tai chí" to "Dễ gặp chuyện không may")),
            Cung("Vượng", "旺", true, s("Thiên đức" to "Được che chở, có đức", "Hỷ sự" to "Trong nhà có chuyện vui", "Tiến bảo" to "Của cải thêm lên", "Nạp phúc" to "Đón phúc lành")),
            Cung("Khổ", "苦", false, s("Thất thoát" to "Dễ thất lạc của cải", "Quan quỷ" to "Dễ vướng chuyện pháp lý", "Kiếp tài" to "Dễ mất của", "Vô tự" to "Việc con cháu dễ không thuận")),
            Cung("Nghĩa", "義", true, s("Đại cát" to "Mọi việc hanh thông", "Tài vượng" to "Tiền bạc dồi dào", "Ích lợi" to "Làm gì cũng có lợi", "Thiên khố" to "Của cải dồi dào")),
            Cung("Quan", "官", true, s("Phú quý" to "Đủ đầy, được trọng vọng", "Tiến bảo" to "Của cải thêm lên", "Hoạnh tài" to "Có tiền của bất ngờ", "Thuận khoa" to "Học hành thuận lợi")),
            Cung("Tử", "死", false, s("Ly hương" to "Dễ phải xa quê", "Tử biệt" to "Dễ gặp chuyện buồn", "Thoát đinh" to "Nhà dễ vắng người, ít sum vầy", "Thất tài" to "Dễ hao tiền của")),
            Cung("Hưng", "興", true, s("Đăng khoa" to "Thi cử đỗ đạt", "Quý tử" to "Con cháu giỏi giang", "Thêm đinh" to "Thêm người, thêm con cháu", "Hưng vượng" to "Gia đạo hưng thịnh")),
            Cung("Thất", "失", false, s("Cô quả" to "Dễ thấy cô đơn", "Lao chấp" to "Dễ vướng chuyện pháp lý", "Công sự" to "Công việc dễ trở ngại", "Thoát tài" to "Khó giữ tiền của")),
            Cung("Tài", "財", true, s("Nghênh phúc" to "Đón phúc lành", "Lục hợp" to "Mọi việc hòa thuận", "Tiến bảo" to "Của cải thêm lên", "Tài đức" to "Có tài, có đức")),
        ),
    )

    data class Reading(
        val ruler: Ruler, val cm: Double, val cungIndex: Int, val subIndex: Int,
        /** Vị trí trong một vòng thước (0 ≤ pos < length). */
        val pos: Double,
        /** Cách ranh giới cung nhỏ gần nhất (cm). */
        val edgeDistance: Double,
        /** Cách mép cung (lớn) bên dưới / bên trên (cm). */
        val toLower: Double, val toUpper: Double,
    ) {
        val cung: Cung get() = CUNG.getValue(ruler)[cungIndex]
        val sub: Sub get() = cung.subs[subIndex]
        val good: Boolean get() = cung.good
        /** Sát mép cung lớn: đo lệch vài mm là sang cung khác. */
        val nearEdge: Boolean get() = minOf(toLower, toUpper) < EDGE - EPS
        /** Cung liền kề phía gần mép hơn. */
        val neighbor: Cung get() = CUNG.getValue(ruler).let { l -> l[((cungIndex + if (toLower < toUpper) -1 else 1) + l.size) % l.size] }
        val toNeighbor: Double get() = minOf(toLower, toUpper)
        /** Cung đỏ, cách mép ít nhất [SAFE]: đủ chắc để gợi ý cho người dùng. */
        val safe: Boolean get() = good && minOf(toLower, toUpper) >= SAFE - EPS
    }

    /** Sát mép cung lớn (cm). Làm theo lời "Thêm / Bớt" thì số mới cách mép ít nhất chừng này. */
    const val EDGE = 0.5
    /** Số gợi ý ("Số đẹp gần nhất", "Cỡ đẹp hay dùng", "Nên dùng") cách mép cung ít nhất chừng này (cm). */
    const val SAFE = 1.0
    /** Sai số dấu phẩy động. */
    private const val EPS = 1e-9

    fun cungWidth(r: Ruler) = r.length / CUNG.getValue(r).size
    fun subWidth(r: Ruler) = cungWidth(r) / CUNG.getValue(r).first().subs.size

    fun read(cm: Double, r: Ruler): Reading {
        val pos = ((cm % r.length) + r.length) % r.length
        val cw = cungWidth(r); val sw = subWidth(r)
        val ci = floor(pos / cw).toInt().coerceIn(0, CUNG.getValue(r).size - 1)
        val inCung = pos - ci * cw
        val si = floor(inCung / sw).toInt().coerceIn(0, CUNG.getValue(r).first().subs.size - 1)
        val inSub = inCung - si * sw
        return Reading(r, cm, ci, si, pos, minOf(inSub, sw - inSub), inCung, cw - inCung)
    }

    /**
     * Số đẹp gần [cm] nhất ở hai phía: rơi vào cung tốt, cách mép cung ít nhất [SAFE].
     * Ưu tiên số chẵn cm, không có thì nửa cm. Tìm trong vòng [within] cm.
     */
    fun nearestGood(cm: Double, r: Ruler, within: Double = 20.0): Pair<Double?, Double?> =
        nearestBy(cm, within) { read(it, r).safe }

    /**
     * Số đẹp gần nhất mỗi phía, ưu tiên số đẹp trên cả thước [other] (bàn thờ: tùy nhà đo bằng 38,8 hay 42,9).
     * Số ưu tiên cách mép ít nhất [SAFE] trên cả hai thước, tìm trong vòng [prefer] cm; phía nào không có
     * thì lấy số đẹp trên riêng thước [r] như [nearestGood].
     */
    fun nearestGoodBoth(cm: Double, r: Ruler, other: Ruler, prefer: Double = 10.0): Pair<Double?, Double?> {
        val single = nearestGood(cm, r)
        val both = nearestBy(cm, prefer) { read(it, r).safe && read(it, other).safe }
        return (both.first ?: single.first) to (both.second ?: single.second)
    }

    private fun nearestBy(cm: Double, within: Double, good: (Double) -> Boolean): Pair<Double?, Double?> {
        fun ok(v: Double) = v > 0 && good(v)
        fun search(dir: Int): Double? {
            val start = (cm * 2).roundToInt() / 2.0
            for (k in 1..(within * 2).toInt()) {
                val v = start + dir * k * 0.5
                if (!ok(v)) continue
                if (v % 1.0 == 0.0) return v
                // Gặp nửa cm trước: nếu số chẵn cm kế tiếp cùng phía cũng đẹp thì lấy số chẵn cho dễ đo.
                val whole = v + dir * 0.5
                return if (ok(whole)) whole else v
            }
            return null
        }
        return search(-1) to search(1)
    }

    /**
     * Cách sang cung đỏ khi đang ở cung đen.
     * @property delta số cm cần thêm (+) / bớt (−), bội của 1 mm, luôn khác 0.
     * @property target số đo mới (= cm + delta): nằm trong [cung], cách mép ít nhất [EDGE].
     * @property suggest số chẵn nên dùng cùng phía, cách mép ít nhất [SAFE] (null nếu trùng [target] hoặc không có).
     */
    data class Fix(val delta: Double, val cung: Cung, val target: Double, val suggest: Double?)

    /**
     * Cung đỏ gần nhất khi đang ở cung đen. Tính tới điểm nằm trong cung đỏ, cách mép [EDGE] (5 mm),
     * làm tròn LÊN theo mm: làm đúng lời "Thêm / Bớt X cm" thì chắc chắn vào cung đỏ, không sát mép.
     */
    fun nearestGoodCung(cm: Double, r: Ruler): Fix? {
        val rd = read(cm, r)
        if (rd.good) return null
        val l = CUNG.getValue(r)
        val cw = cungWidth(r)
        fun idx(i: Int) = ((i % l.size) + l.size) % l.size
        fun option(dir: Int): Fix? {
            val steps = (1..l.size).firstOrNull { l[idx(rd.cungIndex + dir * it)].good } ?: return null
            val cung = l[idx(rd.cungIndex + dir * steps)]
            val toEdge = (if (dir < 0) rd.toLower else rd.toUpper) + (steps - 1) * cw
            // Số mm cần dời, làm tròn lên; kiểm lại trên thước để chắc không vướng sai số làm tròn.
            var mm = ceil((toEdge + EDGE) * 10 - 1e-6).toInt()
            repeat(3) {
                val t = ((cm * 10).roundToInt() + dir * mm) / 10.0
                val x = read(t, r)
                if (t > 0 && x.good && minOf(x.toLower, x.toUpper) >= EDGE - EPS) {
                    val (lo, hi) = nearestGood(cm, r)
                    val sug = (if (dir < 0) lo else hi)?.takeIf { abs(it - t) > 0.05 && read(it, r).cung == cung }
                    return Fix(dir * mm / 10.0, cung, t, sug)
                }
                mm++
            }
            return null
        }
        return listOfNotNull(option(-1), option(1)).minByOrNull { abs(it.delta) }
    }

    /** Bề dày khung cửa mặc định, mỗi bên (cm). */
    const val FRAME_DEFAULT = 5.0

    /** Khung cửa phủ bì (mép ngoài khung), tính từ số lọt lòng. */
    data class Frame(val width: Double, val height: Double)

    /**
     * Khung phủ bì từ số lọt lòng và bề dày khung mỗi bên: rộng cộng bề dày hai bên (rộng + 2 × dày),
     * cao cộng bề dày khung trên (cao + 1 × dày). Làm tròn tới 1 mm.
     */
    fun frameOuter(innerW: Double, innerH: Double, thick: Double): Frame =
        Frame(((innerW + 2 * thick) * 10).roundToInt() / 10.0, ((innerH + thick) * 10).roundToInt() / 10.0)

    /**
     * Bảng cung tra nhanh: các khoảng số đo trong [[from], [to]] rơi vào cung đỏ của thước [r], mỗi đầu đã chừa
     * [margin] cách mép cung (làm tròn vào trong theo mm). Theo thứ tự cung trên thước; mỗi cung lặp lại sau một thước.
     */
    fun goodRanges(r: Ruler, from: Double = 60.0, to: Double = 250.0, margin: Double = EDGE): List<Pair<Cung, List<ClosedFloatingPointRange<Double>>>> {
        val l = CUNG.getValue(r); val cw = cungWidth(r)
        fun inside(v: Double) = read(v, r).let { it.good && minOf(it.toLower, it.toUpper) >= margin - EPS }
        return l.indices.filter { l[it].good }.map { i ->
            val list = mutableListOf<ClosedFloatingPointRange<Double>>()
            var k = floor(from / r.length).toInt() - 1
            while (k * r.length + i * cw <= to) {
                val b0 = k * r.length + i * cw
                var a = ceil((b0 + margin) * 10 - 1e-6).toInt()
                var b = floor((b0 + cw - margin) * 10 + 1e-6).toInt()
                // Kiểm lại trên thước (sai số dấu phẩy động): chưa đủ cách mép thì lùi vào 1 mm.
                while (a <= b && !inside(a / 10.0)) a++
                while (b >= a && !inside(b / 10.0)) b--
                a = maxOf(a, ceil(from * 10 - 1e-6).toInt()); b = minOf(b, floor(to * 10 + 1e-6).toInt())
                if (a < b) list += (a / 10.0)..(b / 10.0)
                k++
            }
            l[i] to list
        }.filter { it.second.isNotEmpty() }
    }

    /** Vật / chiều cần đo, mỗi thứ một thước và danh sách cỡ quen dùng. */
    enum class Part(val ruler: Ruler, internal val sizes: List<Double>) {
        /** Cửa đi, cửa sổ: chiều rộng lọt lòng. */
        DOOR_W(Ruler.THONG_THUY, listOf(75.0, 81.0, 107.0, 127.0, 136.0, 155.0, 160.0, 180.0)),
        /** Cửa đi, cửa sổ: chiều cao lọt lòng (cửa sổ 127, 136; cửa đi 188 đến 230). Tránh 196 đến 202 (Thiên tặc). */
        DOOR_H(Ruler.THONG_THUY, listOf(127.0, 136.0, 188.0, 204.0, 210.0, 212.0, 213.0, 230.0)),
        /** Khối đặc: bậc 18, bệ bếp 82, 88, 90, giường, tủ. */
        SOLID(Ruler.DUONG_TRACH, listOf(18.0, 61.0, 82.0, 88.0, 90.0, 106.0, 127.0, 153.0, 175.0, 197.0, 212.0)),
        ALTAR_W(Ruler.AM_PHAN, listOf(107.0, 127.0, 153.0, 176.0, 196.0, 216.0)),
        ALTAR_D(Ruler.AM_PHAN, listOf(48.0, 61.0, 67.0, 88.0, 107.0)),
        ALTAR_H(Ruler.AM_PHAN, listOf(88.0, 107.0, 127.0, 133.0)),
    }

    /** Cỡ hay dùng (đã lọc: chỉ giữ số rơi vào cung đỏ, cách mép ≥ [SAFE], cùng ngưỡng với "Số đẹp gần nhất"). */
    fun commonGood(p: Part): List<Double> = p.sizes.filter { read(it, p.ruler).safe }
}
