package com.rvn.licham.core.score

import com.rvn.licham.core.calendar.Can
import com.rvn.licham.core.calendar.Chi

/**
 * Hai việc nhỏ trong nhà (SPEC-033, kế hoạch 8 điểm XH5): sửa, đặt bếp ([Purpose.DAT_BEP]) và kê giường mới ([Purpose.KE_GIUONG]).
 * Việc nhỏ: không xét Kim Lâu, Hoang Ốc, Tam Tai, không mượn tuổi; chỉ tránh ngày xung tuổi người nấu (bếp) hoặc hai vợ chồng (giường).
 *
 * Bảng điểm = bảng chung v2 ([ScoreFixesV2], TOT_XAU_CHUNG) cộng các ô riêng có nguồn (docs/design/cham-diem-v2/research):
 * - Trực (truc.md): Hiệp Kỷ quyển 10 cho Nguy "宜安牀" (nên kê giường), Bế "忌安牀" (kỵ kê giường); lời trực của app (TrucLore)
 *   ghi Bình "hợp di dời bếp", Chấp "tốt tu sửa, xây đắp", Trừ "dọn dẹp". Việt xem Nguy là xấu, Hoa xem là tốt: lấy mức giữa.
 * - 28 tú (tu28.md): Tâm, Vĩ, Cơ, Khuê, Lâu, Mão, Sâm ghi kỵ "đóng giường"; Nguy (bản Việt) hợp "lót giường". Nhiều sách chỉ nói
 *   đóng giường (làm giường), không nói kê giường, nên chỉ hạ về trung tính, trừ Tâm, Mão vốn xấu.
 * - Ngọc Hạp (ngochap_hung.md, ngochap_cat.md): Nguyệt Hỏa (Độc Hỏa) "xấu làm bếp", Hỏa Tai "chỉ kỵ làm nhà, lợp nhà, bếp";
 *   Nguyệt Không bản Việt "sửa nhà, làm giường"; Ly Sàng (rời giường) bản Việt chỉ ghi kỵ cưới gả, app hạ thêm cho kê giường vì tên sao
 *   nói ngược việc (tùy nhà).
 * - Bành Tổ bách kỵ (TraditionTables.banhTo): "Bính bất tu táo" (ngày Bính không sửa bếp), "Thân bất an sàng" (ngày Thân không kê giường).
 * Tầng chặn (ngày tránh hẳn, hạ mức) ở [PurposeRules].
 */
object HomeChores {
    val PURPOSES: Set<Purpose> = setOf(Purpose.DAT_BEP, Purpose.KE_GIUONG)

    private const val BASE = "TOT_XAU_CHUNG"

    private val TRUC: Map<Purpose, Map<String, Double>> = mapOf(
        // Bình +0,5: Hiệp Kỷ xếp hung, lịch Việt "hợp di dời bếp". Kiến −0,5: trực Kiến là Thổ Phủ, sửa bếp có đục, xây bệ thì nên tránh.
        // Chấp +1: lời trực Việt "tốt tu sửa, xây đắp". Bế −1,5: Hiệp Kỷ cấm xây cất ngày Bế.
        Purpose.DAT_BEP to mapOf("Kiến" to -0.5, "Bình" to 0.5, "Chấp" to 1.0, "Bế" to -1.5),
        // Nguy +0,5 (Hiệp Kỷ: nên kê giường; Việt: xấu mọi việc); Bế −2 (Hiệp Kỷ cấm kê giường); Kiến 0.
        Purpose.KE_GIUONG to mapOf("Kiến" to 0.0, "Nguy" to 0.5, "Bế" to -2.0),
    )

    private val STAR28: Map<Purpose, Map<String, Double>> = mapOf(
        Purpose.KE_GIUONG to mapOf(
            "Tâm" to -2.0, "Mão" to -2.0, "Khuê" to -1.0, "Sâm" to -0.5, "Vĩ" to 0.0, "Cơ" to 0.0, "Lâu" to 0.0, "Nguy" to 0.5,
        ),
    )

    private val NGOC_HAP: Map<Purpose, Map<String, Double>> = mapOf(
        Purpose.DAT_BEP to mapOf(
            "Nguyệt Hỏa (Độc Hỏa)" to -2.0, "Hỏa Tai" to -2.0, "Thiên Hỏa" to -1.5, "Nguyệt Không" to 1.0,
            // Sửa bếp có thể đục, xây bệ: sao động đất nặng hơn bảng chung một chút.
            "Thổ Phủ" to -1.5, "Thổ Cẩm" to -1.5,
        ),
        Purpose.KE_GIUONG to mapOf(
            "Ly Sàng" to -2.0, "Không Phòng" to -1.5, "Nguyệt Không" to 1.5,
            // Sao gây động đất không liên quan việc kê giường.
            "Thổ Phủ" to -0.5, "Thổ Cẩm" to -0.5, "Thổ Ôn (Thiên Cẩu)" to -0.5,
        ),
    )

    /** Điểm trực v2 của việc nhà; null nếu không phải việc nhà. */
    internal fun truc(p: Purpose, name: String): Double? =
        if (p !in PURPOSES) null else TRUC[p]?.get(name) ?: ScoreFixesV2.TRUC_FULL[BASE]?.get(name)

    internal fun star28(p: Purpose, name: String): Double? =
        if (p !in PURPOSES) null else STAR28[p]?.get(name) ?: ScoreFixesV2.STAR28_FULL[BASE]?.get(name)

    internal fun ngocHap(p: Purpose, name: String): Double? =
        if (p !in PURPOSES) null else NGOC_HAP[p]?.get(name) ?: ScoreFixesV2.NGOC_HAP_FULL[BASE]?.get(name)

    /** Bành Tổ bách kỵ cho việc này: can hoặc chi của ngày và lời nói ngắn. */
    data class BanhTo(val can: Can? = null, val chi: Chi? = null, val text: String)

    val BANH_TO: Map<Purpose, BanhTo> = mapOf(
        Purpose.DAT_BEP to BanhTo(can = Can.BINH, text = "Bành Tổ kiêng sửa bếp"),
        Purpose.KE_GIUONG to BanhTo(chi = Chi.THAN, text = "Bành Tổ kiêng kê giường mới"),
    )
}
