package com.rvn.licham.core.home

/**
 * Lời hiển thị cho dữ liệu chép từ app 2.x (ngày kỵ, sao Ngọc Hạp, Nhị thập bát tú).
 * Dữ liệu gốc giữ nguyên trong lõi vì test đối chiếu engine Dart so từng chữ; chỉ đổi lúc hiển thị.
 * Quy tắc chủ sản phẩm: không dọa ("tang tóc", "tai họa", "tuyệt đối", "đại hung"…), nói rõ dân gian kiêng việc gì.
 * Soát thuật ngữ, nghĩa theo Ngọc Hạp Thông Thư (20/11/2026): sao tốt nay cũng có lời riêng (lời gốc nhiều chỗ sai nghĩa).
 */
object SoftCopy {
    /** Ngày kỵ: tên → lời giải. */
    val TABOO: Map<String, String> = mapOf(
        "Tam Nương" to "Ngày Tam Nương (mùng 3, 7, 13, 18, 22, 27 âm lịch). Dân gian thường tránh cưới hỏi, khai trương, động thổ, đi xa.",
        "Nguyệt Kỵ" to "Ngày Nguyệt Kỵ (mùng 5, 14, 23 âm lịch). Dân gian thường tránh đi xa, khai trương, cưới hỏi, khởi công.",
        "Nguyệt Tận" to "Ngày cuối tháng âm lịch. Dân gian thường không bắt đầu việc lớn vào ngày này.",
        "Dương Công Kỵ Nhật" to "Ngày kỵ theo lịch cổ. Việc lớn như khai trương, cưới hỏi, động thổ, nhập trạch nên chọn ngày khác.",
        "Sát Chủ Âm" to "Ngày kỵ việc âm phần như xây mộ, an táng, cải táng.",
        "Sát Chủ Dương" to "Ngày kỵ việc lớn của người sống như động thổ, xây nhà, cưới hỏi, mua xe, khai trương.",
        "Kim Thần Thất Sát" to "Ngày Kim Thần Thất Sát: dân gian thường tránh cưới hỏi, xây nhà, giao dịch lớn, đi xa.",
        // Bảng Trùng Phục theo lịch phổ thông (tháng 3, 9, 10, 11, 12 khác cách chia của Hiệp Kỷ, xem docs/design/cham-diem-v2/research/sang_cat.md
        // mục 3.3; chưa có chốt đổi bảng nên giữ, F-CTXH-a 4/12/2026).
        "Trùng Phục" to "Ngày Trùng Phục: dân gian tránh an táng, cưới hỏi, động thổ, khai trương; việc thường ngày vẫn làm được. Bảng này theo lịch phổ thông, Hiệp Kỷ Biện Phương Thư xếp khác ở vài tháng; tùy nhà.",
        "Thụ Tử" to "Ngày Thụ Tử (còn gọi Thọ Tử): dân gian tránh cưới hỏi, khai trương, nhập trạch, an táng; việc thường ngày vẫn làm được.",
    )

    private const val MOI_VIEC = "Sao tốt: tốt cho mọi việc."

    /** Sao Ngọc Hạp: tên gốc trong dữ liệu → lời giải. */
    val STAR: Map<String, String> = mapOf(
        // Sao tốt.
        "Thiên Đức" to MOI_VIEC, "Thiên Đức Hợp" to MOI_VIEC, "Nguyệt Đức" to MOI_VIEC, "Thiên Quý" to MOI_VIEC,
        "Thiên Phúc" to MOI_VIEC, "Thiên Thành" to MOI_VIEC, "Thiên Quan" to MOI_VIEC, "Nguyệt Ân" to MOI_VIEC,
        "Minh Tinh" to MOI_VIEC, "Ngũ Phú" to MOI_VIEC, "Phúc Sinh" to MOI_VIEC, "Cát Khánh" to MOI_VIEC, "Âm Đức" to MOI_VIEC,
        "U Vi Tinh" to MOI_VIEC, "Mãn Đức Tinh" to MOI_VIEC, "Tuế Hợp" to MOI_VIEC, "Nguyệt Giải" to MOI_VIEC, "Quan Nhật" to MOI_VIEC,
        "Tam Hợp" to MOI_VIEC, "Lục Hợp" to MOI_VIEC, "Đại Hồng Sa" to MOI_VIEC, "Dân Nhật" to MOI_VIEC, "Hoàng Ân" to MOI_VIEC,
        "Nguyệt Đức Hợp" to "Sao tốt: tốt cho mọi việc, chỉ kỵ kiện tụng.",
        "Thiên Hỷ" to "Sao tốt: tốt cho mọi việc, nhất là cưới hỏi.",
        "Ích Hậu" to "Sao tốt: tốt cho mọi việc, nhất là cưới hỏi.",
        "Tục Thế" to "Sao tốt: tốt cho mọi việc, nhất là cưới hỏi.",
        "Yếu Yên (Thiên Quý)" to "Sao tốt: tốt cho mọi việc, nhất là cưới hỏi.",
        "Thiên Phú (Trực Mãn)" to "Sao tốt: tốt cho mọi việc, nhất là làm nhà, khai trương, an táng.",
        "Sinh Khí" to "Sao tốt: tốt cho mọi việc, nhất là làm nhà, sửa nhà, động thổ, trồng cây.",
        "Thiên Mã (Lộc Mã)" to "Sao tốt: hợp xuất hành, giao dịch, cầu tài lộc.",
        "Thiên Tài" to "Sao tốt: hợp cầu tài lộc, khai trương.",
        "Địa Tài" to "Sao tốt: hợp cầu tài lộc, khai trương.",
        "Mẫu Thương" to "Sao tốt: hợp cầu tài lộc, khai trương.",
        "Phúc Hậu" to "Sao tốt: hợp cầu tài lộc, khai trương.",
        "Nguyệt Tài" to "Sao tốt: hợp cầu tài lộc, khai trương, xuất hành, chuyển nhà, giao dịch.",
        "Lộc Khố" to "Sao tốt: hợp cầu tài, khai trương, giao dịch.",
        "Nguyệt Không" to "Sao tốt: hợp sửa chữa nhà cửa, kê giường.",
        "Kính Tâm" to "Sao tốt: hợp việc tang lễ, an táng.",
        "Thánh Tâm" to "Sao tốt: tốt cho mọi việc, nhất là cầu phúc, cúng tế.",
        "Hoạt Điệu" to "Sao tốt: tốt cho mọi việc; nếu cùng ngày có sao Thụ Tử thì giảm tốt.",
        "Giải Thần" to "Sao tốt: hợp cúng tế, giải oan, hòa giải kiện tụng; giải được phần nào sao xấu.",
        "Phổ Hộ (Hội Hộ)" to "Sao tốt: tốt cho mọi việc, nhất là làm phúc, cưới hỏi, xuất hành.",
        "Dịch Mã" to "Sao tốt: tốt cho mọi việc, nhất là xuất hành.",
        "Thanh Long Hoàng Đạo" to "Sao tốt: ngày Hoàng đạo, tốt cho mọi việc.",
        "Minh Đường Hoàng Đạo" to "Sao tốt: ngày Hoàng đạo, tốt cho mọi việc.",
        "Kim Quỹ Hoàng Đạo" to "Sao tốt: hợp cầu tài, cất giữ của cải.",
        "Kim Đường Hoàng Đạo" to "Sao tốt: ngày Hoàng đạo, tốt cho mọi việc.",
        "Ngọc Đường Hoàng Đạo" to "Sao tốt: ngày Hoàng đạo, tốt cho mọi việc.",
        "Tư Mệnh Hoàng Đạo" to "Sao tốt: hợp cầu phúc, việc làm ban ngày.",
        "Thiên Xá" to "Sao tốt: hợp cúng tế, cầu an, giải oan, hòa giải; chỉ kỵ động thổ.",
        // Sao xấu.
        "Thiên Cương (hay Diệt Môn)" to "Sao xấu: việc lớn nên chọn ngày khác.",
        "Thiên Lại" to "Sao xấu: việc lớn nên chọn ngày khác.",
        "Thiên Ngục" to "Sao xấu: việc lớn nên chọn ngày khác.",
        "Thiên Hỏa" to "Sao xấu: kỵ lợp nhà, làm bếp; nên giữ hòa khí.",
        "Tiểu Hồng Sa" to "Sao xấu nhẹ: việc lớn nên cân nhắc.",
        "Đại Hao (Tử khí, quan phú)" to "Sao xấu: dễ hao tổn tiền của; kỵ mở kho, giao dịch lớn.",
        "Tiểu Hao" to "Sao xấu nhẹ: kỵ giao dịch, mua bán, cầu tài.",
        "Nguyệt Phá" to "Sao xấu: kỵ xây dựng, làm nhà; việc dễ dở dang.",
        "Kiếp Sát" to "Sao xấu: kỵ xuất hành, cưới hỏi, an táng, xây dựng.",
        "Địa Phá" to "Sao xấu: kỵ đào đất, động thổ.",
        "Thổ Phủ" to "Sao xấu: kỵ động thổ, đào đất.",
        "Thổ Ôn (Thiên Cẩu)" to "Sao xấu: kỵ xây dựng, đào ao, đào giếng, cúng tế.",
        "Thiên Ôn" to "Sao xấu: kỵ xây dựng, làm nhà.",
        "Thụ Tử" to "Sao xấu: dân gian kiêng việc lớn.",
        "Hoang Vu" to "Sao xấu: việc dễ kém kết quả.",
        "Thiên Tặc" to "Sao xấu: kỵ khởi công, động thổ, nhập trạch, khai trương; nên giữ đồ cẩn thận.",
        "Địa Tặc" to "Sao xấu: kỵ động thổ, khởi công; nên giữ đồ cẩn thận.",
        "Hỏa Tai" to "Sao xấu: kỵ làm nhà, lợp mái; nên cẩn thận lửa, điện.",
        "Nguyệt Hỏa (Độc Hỏa)" to "Sao xấu: kỵ lợp nhà, làm bếp.",
        "Nguyệt Yếm Đại Họa" to "Sao xấu: kỵ đi xa, cưới hỏi.",
        "Nguyệt Hư (Nguyệt Sát)" to "Sao xấu nhẹ: kỵ cưới hỏi, khai trương.",
        "Hoàng Sa" to "Sao xấu: kỵ xuất hành.",
        "Lục Bất Thành" to "Sao xấu: kỵ xây dựng; việc lớn khó thành.",
        "Nhân Cách" to "Sao xấu: kỵ cưới hỏi, khởi công.",
        "Thần Cách" to "Sao xấu: kỵ tế lễ, cầu cúng lớn.",
        "Phi Ma Sát (Tai Sát)" to "Sao xấu: kỵ cưới hỏi, nhập trạch.",
        "Ngũ Quỹ" to "Sao xấu: kỵ xuất hành, việc lớn.",
        "Băng Tiêu Ngọa Hãm" to "Sao xấu: việc lớn nên cân nhắc.",
        "Hà Khôi, Cẩu Giảo" to "Sao xấu: kỵ khởi công, làm nhà.",
        "Vãng Vong (Thổ Kỵ)" to "Sao xấu: kỵ xuất hành, cưới hỏi, động thổ.",
        "Cửu Không" to "Sao xấu: kỵ xuất hành, cầu tài, mở hàng.",
        "Trùng Tang" to "Sao xấu: dân gian kiêng cưới hỏi, an táng, làm nhà.",
        "Trùng Phục" to "Sao xấu: dân gian kiêng cưới hỏi, an táng.",
        "Chu Tước Hắc Đạo" to "Sao xấu: kỵ nhập trạch, khai trương; dễ có thị phi.",
        "Bạch Hổ Hắc Đạo" to "Sao xấu: kỵ an táng; việc lớn nên cân nhắc.",
        "Huyền Vũ Hắc Đạo" to "Sao xấu: kỵ an táng; dễ có thị phi.",
        "Câu Trận Hắc Đạo" to "Sao xấu: kỵ động thổ, an táng.",
        "Lôi Công" to "Sao xấu: kỵ xây dựng, làm nhà.",
        "Cô Thần" to "Sao xấu: kỵ cưới hỏi.",
        "Quả Tú" to "Sao xấu: kỵ cưới hỏi.",
        "Sát Chủ" to "Sao xấu: việc lớn nên chọn ngày khác.",
        "Nguyệt Hình" to "Sao xấu: việc lớn nên cân nhắc.",
        "Tội Chỉ" to "Sao xấu: kỵ tế tự, kiện tụng.",
        "Nguyệt Kiến Chuyển Sát" to "Sao xấu: kỵ động thổ.",
        "Thiên Địa Chính Chuyển" to "Sao xấu: kỵ động thổ, việc lớn.",
        "Thiên Địa Chuyển Sát" to "Sao xấu: kỵ động thổ, việc lớn.",
        "Lỗ Ban Sát" to "Sao xấu: kỵ khởi công xây dựng.",
        "Phủ Đầu Dát" to "Sao xấu: kỵ khởi công, làm nhà.",
        "Tam Tang" to "Sao xấu: kỵ cưới hỏi, an táng, khởi công.",
        "Ngũ Hư" to "Sao xấu: kỵ khởi công, cưới hỏi, an táng.",
        "Tứ Thời Đại Mộ" to "Sao xấu: kỵ việc lớn, an táng.",
        "Thổ Cẩm" to "Sao xấu nhẹ: kỵ làm nhà, an táng.",
        "Ly Sàng" to "Sao xấu: kỵ cưới hỏi.",
        "Tứ Thời Cô Quả" to "Sao xấu: kỵ cưới hỏi.",
        "Không Phòng" to "Sao xấu: kỵ cưới hỏi.",
        "Âm Thác" to "Sao xấu: kỵ xuất hành, cưới hỏi.",
        "Dương Thác" to "Sao xấu: kỵ xuất hành, cưới hỏi.",
        "Quỷ Khốc" to "Sao xấu: kỵ tế lễ, an táng.",
        "Thiên Hình Hắc Đạo" to "Sao xấu: dễ thị phi, kiện tụng.",
        "Thiên Lao Hắc Đạo" to "Sao xấu: việc lớn nên cân nhắc.",
    )

    /** Tên đầy đủ (sao · tinh · tướng tinh) của 28 tú. */
    val STAR28_FULL: Map<String, String> = mapOf(
        "Giác" to "Giác Mộc Giao", "Cang" to "Cang Kim Long", "Đê" to "Đê Thổ Lạc", "Phòng" to "Phòng Nhật Thố", "Tâm" to "Tâm Nguyệt Hồ",
        "Vĩ" to "Vĩ Hỏa Hổ", "Cơ" to "Cơ Thủy Báo", "Đẩu" to "Đẩu Mộc Giải", "Ngưu" to "Ngưu Kim Ngưu", "Nữ" to "Nữ Thổ Bức",
        "Hư" to "Hư Nhật Thử", "Nguy" to "Nguy Nguyệt Yến", "Thất" to "Thất Hỏa Trư", "Bích" to "Bích Thủy Du", "Khuê" to "Khuê Mộc Lang",
        "Lâu" to "Lâu Kim Cẩu", "Vị" to "Vị Thổ Trĩ", "Mão" to "Mão Nhật Kê", "Tất" to "Tất Nguyệt Ô", "Chủy" to "Chủy Hỏa Hầu",
        "Sâm" to "Sâm Thủy Viên", "Tỉnh" to "Tỉnh Mộc Hãn", "Quỷ" to "Quỷ Kim Dương", "Liễu" to "Liễu Thổ Chương", "Tinh" to "Tinh Nhật Mã",
        "Trương" to "Trương Nguyệt Lộc", "Dực" to "Dực Hỏa Xà", "Chẩn" to "Chẩn Thủy Dẫn",
    )

    /** Nhị thập bát tú: lời gốc sai nghĩa, sai chữ hoặc dọa thì viết lại; sao khác giữ lời gốc (bỏ dấu "…" cuối). */
    val STAR28: Map<String, String> = mapOf(
        "Trương" to "Sao Trương thuộc Nguyệt tinh (Thái Âm), tướng tinh con nai, là sao tốt. Chủ về vinh hoa, tài lộc, công danh; hợp khởi công, xây dựng, khai trương, cưới hỏi, nhập học, nhận chức.",
        "Tỉnh" to "Sao Tỉnh thuộc Mộc tinh, chòm Chu Tước phương Nam, là sao tốt. Hợp xây dựng nhà cửa, thi cử, nhận chức; nên tránh an táng, sửa mộ.",
        "Hư" to "Sao Hư thuộc Nhật tinh, là sao xấu, việc lớn khó thành. Nên tránh cưới hỏi, khởi công; nếu rơi vào ngày Thân, Tý, Thìn thì đỡ xấu hơn.",
        "Cơ" to "Sao Cơ thuộc Thủy tinh, tướng tinh con báo, là sao tốt. Thuận cho khởi công, xây dựng, khai trương, xuất hành, tu sửa mồ mả; nên tránh đóng giường, đi đường thủy.",
        "Sâm" to "Sao Sâm thuộc Thủy tinh, tướng tinh con vượn. Hợp cầu công danh, tài lộc, khởi công, khai trương, nhận chức; nên tránh cưới hỏi, an táng.",
        "Tâm" to "Sao Tâm thuộc Nguyệt tinh (Thái Âm), là sao xấu. Việc lớn như cưới hỏi, xây cất, an táng, kiện tụng nên chọn ngày khác; việc thường ngày vẫn làm được.",
        "Dực" to "Sao Dực thuộc Hỏa tinh, chòm Chu Tước phương Nam, tướng tinh là con rắn. Sao xấu, chủ về thị phi, xung đột; dân gian kiêng cưới hỏi, mai táng, trổ cửa, xây dựng.",
        "Mão" to "Sao Mão thuộc Nhật tinh, là sao xấu. Nên tránh cưới hỏi, an táng, khai trương, trổ cửa, đóng giường; việc xây dựng thông thường vẫn có thể làm.",
        "Ngưu" to "Sao Ngưu thuộc Kim tinh, là sao xấu, chủ hao tài. Nên tránh khởi công, cưới hỏi, khai trương; nên giữ gìn tiền bạc.",
        "Đẩu" to "Sao Đẩu thuộc Mộc tinh, là sao tốt, thuận cho khởi công, sửa chữa, may mặc, buôn bán. Nếu đi đường thủy hoặc đi xa, nên chuẩn bị chu đáo.",
        "Chủy" to "Sao Chủy thuộc Hỏa tinh, là sao xấu, việc dễ trục trặc, hao tốn. Nên tránh nhận chức, ký kết hợp đồng, hợp tác làm ăn vào ngày này.",
        "Quỷ" to "Sao Quỷ thuộc Kim tinh, là sao xấu. Ngày này hợp việc an táng, tang lễ; nên tránh cưới hỏi, xây nhà, trổ cửa.",
        "Vĩ" to "Sao Vĩ thuộc Hỏa tinh, tướng tinh con hổ, là sao tốt. Thuận cho cưới hỏi, ký kết giao dịch, đào ao, nhập học, nhận chức.",
        "Lâu" to "Sao Lâu thuộc Kim tinh, chủ hưng thịnh. Rất hợp cầu công danh, xuất hành đi xa, xây dựng nhà cửa, buôn bán, gieo trồng.",
    )

    /** Ý nghĩa 24 tiết khí: mô tả mùa và một lời nhắc nhẹ, không dự đoán bệnh tật. */
    val TERM: Map<String, String> = mapOf(
        "Lập Xuân" to "Bắt đầu mùa xuân, khí trời ấm dần, cây cối đâm chồi; nhà nông chuẩn bị vụ mới.",
        "Vũ Thủy" to "Mưa xuân bắt đầu, độ ẩm tăng; thuận cho gieo trồng.",
        "Kinh Trập" to "Sấm đầu mùa, sâu bọ thức giấc; trời ẩm, nên giữ nhà cửa khô thoáng.",
        "Xuân Phân" to "Giữa mùa xuân, ngày và đêm dài bằng nhau.",
        "Thanh Minh" to "Trời trong sáng; mùa tảo mộ, con cháu đi thăm mộ ông bà.",
        "Cốc Vũ" to "Mưa rào cho lúa thóc; cuối xuân, thuận cho cây trồng.",
        "Lập Hạ" to "Bắt đầu mùa hè, nắng nóng dần lên.",
        "Tiểu Mãn" to "Lúa bắt đầu vào hạt, nắng nhiều; nên uống đủ nước.",
        "Mang Chủng" to "Mùa gieo cấy lúa mùa, ngày nóng ẩm.",
        "Hạ Chí" to "Giữa mùa hè, ngày dài nhất năm.",
        "Tiểu Thử" to "Nóng dần, bắt đầu những ngày oi bức.",
        "Đại Thử" to "Nóng nhất năm; nên tránh nắng gắt giữa trưa.",
        "Lập Thu" to "Bắt đầu mùa thu, nắng dịu dần.",
        "Xử Thử" to "Hết nóng, trời mát dần; mùa mưa ngâu.",
        "Bạch Lộ" to "Sương sớm bắt đầu xuất hiện, sáng tối se lạnh.",
        "Thu Phân" to "Giữa mùa thu, ngày và đêm dài bằng nhau.",
        "Hàn Lộ" to "Sương lạnh, trời chuyển hanh; nên giữ ấm buổi sáng sớm.",
        "Sương Giáng" to "Sương muối bắt đầu, cuối thu; nhà nông thu hoạch vụ mùa.",
        "Lập Đông" to "Bắt đầu mùa đông, trời lạnh dần, ngày ngắn đêm dài; nên giữ ấm cổ, chân khi ra ngoài sớm.",
        "Tiểu Tuyết" to "Trời lạnh hơn, vùng núi phía Bắc có thể có sương muối.",
        "Đại Tuyết" to "Rét đậm dần; nên giữ ấm cho người già, trẻ nhỏ.",
        "Đông Chí" to "Giữa mùa đông, đêm dài nhất năm; nhiều nhà làm lễ cúng Đông chí.",
        "Tiểu Hàn" to "Bắt đầu những ngày rét đậm.",
        "Đại Hàn" to "Rét nhất năm, sắp đến Tết; nên giữ ấm.",
    )

    fun taboo(name: String, raw: String): String = TABOO[name] ?: raw
    fun star(name: String, raw: String): String = STAR[name] ?: raw
    fun star28(name: String, raw: String): String = STAR28[name] ?: tidy28(name, raw)

    /** Sửa lỗi chữ trong lời gốc còn giữ: dấu "…" cuối, "yên tấm", "Thổ Tinh", "Thái âm", ", tuy nhiên"; sao Tinh thiếu câu mở. */
    private fun tidy28(name: String, raw: String): String {
        var s = raw.trim().replace("yên tấm", "yên ấm").replace("Thổ Tinh", "Thổ tinh").replace("Thái âm", "Thái Âm").replace(", tuy nhiên", "; tuy nhiên")
        if (s.endsWith("…") || s.endsWith("...")) s = s.trimEnd('…', '.').trimEnd() + "."
        if (name == "Tinh" && !s.startsWith("Sao Tinh")) s = "Sao Tinh thuộc Nhật tinh, là sao xấu. $s"
        return s
    }
}
