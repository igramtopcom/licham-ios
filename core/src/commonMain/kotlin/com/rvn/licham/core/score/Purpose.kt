package com.rvn.licham.core.score

/**
 * 21 mục đích "xem ngày" của app. [code] giữ nguyên mã của app 2.1.6 (dùng trong bảng điểm).
 * Hai việc nhà nhỏ thêm ở bản mới (XH5): [DAT_BEP], [KE_GIUONG], luật ở [HomeChores].
 */
enum class Purpose(val code: String, val displayName: String, val shortName: String) {
    TOT_XAU_CHUNG("TOT_XAU_CHUNG", "Đánh giá chung", "Việc chung"),
    KHAI_TRUONG("KHAI_TRUONG", "Khai trương – Mở hàng", "Khai trương"),
    CUOI_HOI("CUOI_HOI", "Cưới hỏi – Kết hôn", "Cưới hỏi"),
    MUA_NHA_DAT("MUA_NHA_DAT", "Mua nhà, đất", "Mua nhà đất"),
    DONG_THO("DONG_THO", "Động thổ – Khởi công", "Động thổ"),
    NHAP_TRACH("NHAP_TRACH", "Nhập trạch – Về nhà mới", "Nhập trạch"),
    XUAT_HANH("XUAT_HANH", "Xuất hành – Du lịch, công tác", "Xuất hành"),
    KY_HOP_DONG("KY_HOP_DONG", "Ký hợp đồng – Giao dịch lớn", "Ký hợp đồng"),
    DINH_HON("DINH_HON", "Đính hôn – Dạm ngõ", "Đính hôn"),
    SANG_CAT("SANG_CAT", "Sang cát – Cải táng – Động mộ", "Sang cát"),
    DOI_BAN_THO("DOI_BAN_THO", "Dời bàn thờ – Chuyển vị trí thờ", "Dời bàn thờ"),
    LAP_BAN_THO("LAP_BAN_THO", "Lập bàn thờ – Khai quang", "Lập bàn thờ"),
    CUNG_SAO_GIAI_HAN("CUNG_SAO_GIAI_HAN", "Cúng sao – Giải hạn", "Cúng sao giải hạn"),
    YEM_TRAN("YEM_TRAN", "Yểm trấn – Trấn trạch", "Yểm trấn"),
    CUU_MANG("CUU_MANG", "Cầu an – Làm phúc – Phóng sinh", "Cầu an"),
    MUA_XE("MUA_XE", "Mua xe – Nhận xe mới", "Mua xe"),
    THI_CU("THI_CU", "Thi cử – Phỏng vấn", "Thi cử"),
    NHAN_CONG("NHAN_CONG", "Bắt đầu công việc mới", "Nhận việc mới"),
    DANG_KY_GIAY_TO("DANG_KY_GIAY_TO", "Làm giấy tờ – Căn cước, hộ chiếu", "Làm giấy tờ"),
    DAT_BEP("DAT_BEP", "Sửa bếp – Đặt bếp", "Đặt bếp"),
    KE_GIUONG("KE_GIUONG", "Kê giường mới", "Kê giường");

    companion object {
        fun ofCode(code: String): Purpose = entries.firstOrNull { it.code == code } ?: TOT_XAU_CHUNG
    }
}
