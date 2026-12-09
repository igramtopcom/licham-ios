package com.rvn.licham.core.pick

import com.rvn.licham.core.score.Purpose

/** Một việc trong danh mục Xem ngày tốt: tên ngắn hiển thị, một dòng gợi ý (người lớn tuổi nhận ra việc mình cần). */
data class PurposeItem(val purpose: Purpose, val label: String, val hint: String)

data class PurposeGroup(val title: String, val items: List<PurposeItem>)

/**
 * Danh mục 20 việc xem ngày, chia 4 nhóm, thứ tự cố định (người lớn tuổi nhớ chỗ). Chuyển từ androidApp ui/tools/ToolCatalog.kt
 * để app iOS dùng chung.
 */
object PurposeCatalog {
    private fun g(title: String, vararg xs: Pair<Purpose, String>) = PurposeGroup(title, xs.map { (p, l) -> PurposeItem(p, l, HINT[p].orEmpty()) })

    private val HINT: Map<Purpose, String> = mapOf(
        Purpose.CUOI_HOI to "Kết hôn, lễ cưới, rước dâu", Purpose.DINH_HON to "Lễ dạm, lễ hỏi, đính hôn",
        Purpose.MUA_NHA_DAT to "Đặt cọc, ký mua", Purpose.DONG_THO to "Khởi công, làm nhà, sửa nhà", Purpose.NHAP_TRACH to "Về nhà mới",
        Purpose.YEM_TRAN to "Yểm trấn, an vị nhà mới", Purpose.KHAI_TRUONG to "Mở hàng, mở cửa hàng", Purpose.KY_HOP_DONG to "Giao dịch, ký kết",
        Purpose.NHAN_CONG to "Ngày đầu đi làm", Purpose.THI_CU to "Đi thi, phỏng vấn", Purpose.DANG_KY_GIAY_TO to "Căn cước, hộ chiếu",
        Purpose.XUAT_HANH to "Đi xa, du lịch, công tác", Purpose.MUA_XE to "Nhận xe, lăn bánh",
        Purpose.CUNG_SAO_GIAI_HAN to "Dâng sao đầu năm", Purpose.CUU_MANG to "Lễ chùa, phóng sinh", Purpose.SANG_CAT to "Bốc mộ, cải táng",
        Purpose.DOI_BAN_THO to "Chuyển bàn thờ, bốc bát hương", Purpose.LAP_BAN_THO to "An vị bàn thờ, thờ Thần Tài",
        Purpose.DAT_BEP to "Đặt bếp mới, dời bếp, sửa bếp", Purpose.KE_GIUONG to "Giường mới, đổi chỗ giường",
    )

    val GROUPS: List<PurposeGroup> = listOf(
        g("Hôn nhân", Purpose.CUOI_HOI to "Cưới hỏi", Purpose.DINH_HON to "Dạm ngõ – Ăn hỏi"),
        // Sửa bếp, kê giường (XH5): việc nhà nhỏ, đứng sau Nhập trạch (về nhà mới thường đặt bếp, kê giường).
        g(
            "Nhà cửa, xe cộ",
            Purpose.MUA_NHA_DAT to "Mua nhà đất", Purpose.DONG_THO to "Động thổ", Purpose.NHAP_TRACH to "Nhập trạch",
            Purpose.DAT_BEP to "Sửa bếp – Đặt bếp", Purpose.KE_GIUONG to "Kê giường mới", Purpose.MUA_XE to "Mua xe",
        ),
        g(
            "Công việc, đi lại",
            Purpose.KHAI_TRUONG to "Khai trương", Purpose.KY_HOP_DONG to "Ký hợp đồng", Purpose.NHAN_CONG to "Nhận việc mới",
            Purpose.THI_CU to "Thi cử – Phỏng vấn", Purpose.DANG_KY_GIAY_TO to "Làm giấy tờ", Purpose.XUAT_HANH to "Xuất hành",
        ),
        g(
            "Tâm linh",
            Purpose.YEM_TRAN to "Trấn trạch", Purpose.CUNG_SAO_GIAI_HAN to "Cúng sao giải hạn", Purpose.CUU_MANG to "Cầu an – Làm phúc",
            Purpose.SANG_CAT to "Sang cát", Purpose.DOI_BAN_THO to "Dời bàn thờ", Purpose.LAP_BAN_THO to "Lập bàn thờ",
        ),
    )

    /** Việc nhiều người xem (lưới đầu mục Xem ngày ở Tiện ích). */
    val POPULAR: List<Purpose> = listOf(Purpose.CUOI_HOI, Purpose.DINH_HON, Purpose.DONG_THO, Purpose.NHAP_TRACH, Purpose.KHAI_TRUONG, Purpose.XUAT_HANH)

    val ALL: List<PurposeItem> get() = GROUPS.flatMap { it.items }

    fun item(p: Purpose): PurposeItem = ALL.firstOrNull { it.purpose == p } ?: PurposeItem(p, p.shortName, HINT[p].orEmpty())

    fun label(p: Purpose): String = ALL.firstOrNull { it.purpose == p }?.label ?: p.shortName

    fun hint(p: Purpose): String = HINT[p].orEmpty()

    /** Tiêu đề màn, ngắn để không xuống dòng ("Xem ngày thi cử – phỏng vấn" thành "Xem ngày đi thi"). */
    fun screenTitle(p: Purpose): String = when (p) {
        Purpose.THI_CU -> "Xem ngày đi thi"
        Purpose.CUNG_SAO_GIAI_HAN -> "Xem ngày cúng sao"
        Purpose.DINH_HON -> "Ngày dạm ngõ, ăn hỏi"
        Purpose.CUU_MANG -> "Xem ngày cầu an"
        Purpose.NHAN_CONG -> "Xem ngày nhận việc"
        Purpose.DAT_BEP -> "Ngày sửa bếp, đặt bếp"
        Purpose.KE_GIUONG -> "Xem ngày kê giường"
        else -> "Xem ngày ${label(p).lowercase()}"
    }
}
