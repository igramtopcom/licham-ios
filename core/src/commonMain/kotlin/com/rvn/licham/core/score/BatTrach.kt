package com.rvn.licham.core.score

/**
 * La bàn phong thủy: 8 hướng (Hậu thiên bát quái), 24 sơn và 8 sao Bát Trạch theo cung phi.
 * Góc tính theo độ, chiều kim đồng hồ từ Bắc (0°).
 */
object BatTrach {
    /** 8 hướng, chỉ số 0 = Bắc, 1 = Đông Bắc … 7 = Tây Bắc; mỗi hướng rộng 45°, tâm tại i·45°. */
    val DIRECTIONS = listOf("Bắc", "Đông Bắc", "Đông", "Đông Nam", "Nam", "Tây Nam", "Tây", "Tây Bắc")
    /** Quẻ Hậu thiên ứng với từng hướng. */
    val TRIGRAMS = listOf("Khảm", "Cấn", "Chấn", "Tốn", "Ly", "Khôn", "Đoài", "Càn")
    /** Hào của quẻ, từ dưới lên (true = liền). */
    val LINES: Map<String, List<Boolean>> = mapOf(
        "Khảm" to listOf(false, true, false), "Cấn" to listOf(false, false, true), "Chấn" to listOf(true, false, false),
        "Tốn" to listOf(false, true, true), "Ly" to listOf(true, false, true), "Khôn" to listOf(false, false, false),
        "Đoài" to listOf(true, true, false), "Càn" to listOf(true, true, true),
    )

    /** 24 sơn, chỉ số 0 = Tý (tâm 0°), mỗi sơn 15°. */
    val MOUNTAINS = listOf(
        "Tý", "Quý", "Sửu", "Cấn", "Dần", "Giáp", "Mão", "Ất", "Thìn", "Tốn", "Tỵ", "Bính",
        "Ngọ", "Đinh", "Mùi", "Khôn", "Thân", "Canh", "Dậu", "Tân", "Tuất", "Càn", "Hợi", "Nhâm",
    )

    enum class Star(val label: String, val good: Boolean, val meaning: String) {
        SINH_KHI("Sinh Khí", true, "tài lộc, công danh"),
        THIEN_Y("Thiên Y", true, "sức khỏe, quý nhân"),
        DIEN_NIEN("Diên Niên", true, "hòa thuận, bền lâu"),
        PHUC_VI("Phục Vị", true, "bình yên, vững vàng"),
        // Lời dịu, không dọa (quy tắc chủ sản phẩm); khớp nghĩa trên la bàn và Xem hướng hợp tuổi.
        HOA_HAI("Họa Hại", false, "dễ trắc trở nhỏ"),
        LUC_SAT("Lục Sát", false, "dễ bất hòa, hiểu lầm"),
        NGU_QUY("Ngũ Quỷ", false, "dễ hao tài, thị phi"),
        TUYET_MENH("Tuyệt Mệnh", false, "kém nhất, nên tránh"),
    }

    /**
     * Cung → hướng của từng sao, theo thứ tự Star (Sinh Khí, Thiên Y, Diên Niên, Phục Vị, Họa Hại, Lục Sát, Ngũ Quỷ, Tuyệt Mệnh).
     * Khớp bảng Bát Trạch của app 2.x (feng_shui_calculator.dart); test kiểm thêm các cặp đối xứng.
     */
    private val TABLE: Map<String, IntArray> = mapOf(
        "Khảm" to intArrayOf(3, 2, 4, 0, 6, 7, 1, 5),
        "Khôn" to intArrayOf(1, 6, 7, 5, 2, 4, 3, 0),
        "Chấn" to intArrayOf(4, 0, 3, 2, 5, 1, 7, 6),
        "Tốn" to intArrayOf(0, 4, 2, 3, 7, 6, 5, 1),
        "Càn" to intArrayOf(6, 1, 5, 7, 3, 0, 2, 4),
        "Đoài" to intArrayOf(7, 5, 1, 6, 0, 3, 4, 2),
        "Cấn" to intArrayOf(5, 7, 6, 1, 4, 2, 0, 3),
        "Ly" to intArrayOf(2, 3, 0, 4, 1, 5, 6, 7),
    )

    fun normalize(deg: Float): Float = ((deg % 360f) + 360f) % 360f

    fun directionIndex(deg: Float): Int = (((normalize(deg) + 22.5f) % 360f) / 45f).toInt().coerceIn(0, 7)

    fun mountainIndex(deg: Float): Int = (((normalize(deg) + 7.5f) % 360f) / 15f).toInt().coerceIn(0, 23)

    /** Sao của hướng [direction] (0–7) với người cung [cung]. */
    fun star(cung: String, direction: Int): Star {
        val row = TABLE[cung] ?: error("cung $cung")
        return Star.entries[row.indexOf(direction)]
    }

    /** 8 hướng của một cung, xếp theo sao: 4 tốt trước (Sinh Khí … Phục Vị), rồi 4 xấu (Họa Hại … Tuyệt Mệnh). */
    fun directionsOf(cung: String): List<Pair<Int, Star>> {
        val row = TABLE[cung] ?: error("cung $cung")
        return Star.entries.map { row[it.ordinal] to it }
    }

    /** "Chính Nam", "Đông Nam"… (cách ghi của Hỷ Thần, Tài Thần, Hạc Thần) → chỉ số hướng. */
    fun directionOfName(name: String): Int? = DIRECTIONS.indexOf(name.removePrefix("Chính ").trim()).takeIf { it >= 0 }
}
