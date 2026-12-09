// Sinh tự động từ time_constants.dart của app Flutter 2.x (scripts/gen_traditions.py). Không sửa tay.
package com.rvn.licham.core.data

/** Một mục tra cứu: tên, mức đánh giá, lời giải; [extra] = bài kệ (Lục Diệu). */
data class Lore(val name: String, val rating: String, val description: String, val extra: String = "")

/** Trực: lời giải, việc nên, việc tránh. */
data class TrucLore(val name: String, val rating: String, val description: String, val good: String, val bad: String)

internal object TraditionTables {
    /** Lục Diệu của mùng 1 theo tháng âm (1..12). */
    val lucDieuStart: Map<Int, String> = mapOf(1 to "Đại An", 2 to "Lưu Liên", 3 to "Tốc Hỷ", 4 to "Xích Khẩu", 5 to "Tiểu Cát", 6 to "Không Vong", 7 to "Đại An", 8 to "Lưu Liên", 9 to "Tốc Hỷ", 10 to "Xích Khẩu", 11 to "Tiểu Cát", 12 to "Không Vong")
    val lucDieuOrder: List<String> = listOf("Đại An", "Lưu Liên", "Tốc Hỷ", "Xích Khẩu", "Tiểu Cát", "Không Vong")
    val lucDieu: Map<String, Lore> = mapOf(
        "Đại An" to Lore("Đại An", "Rất tốt", "Ngày đại cát. Thích hợp cho việc xuất hành, cầu tài, cầu an, cưới hỏi, khai trương. Mọi việc hanh thông, ổn định, dễ thành.", "Đại An chi nhật vạn sự hanh,\nXuất hành cầu phúc lưỡng tương thành."),
        "Lưu Liên" to Lore("Lưu Liên", "Hơi xấu", "Ngày dễ gặp sự trì hoãn, công việc kéo dài, kết quả đến chậm. Không nên bắt đầu việc lớn, thích hợp cho quan sát, chuẩn bị."),
        "Tốc Hỷ" to Lore("Tốc Hỷ", "Tốt", "Ngày có sinh khí vui mừng, dễ nhận tin tốt, cầu duyên, khai trương nhẹ, gặp quý nhân. Tốt cho việc nhanh, không nên kéo dài."),
        "Xích Khẩu" to Lore("Xích Khẩu", "Xấu", "Ngày dễ xảy ra tranh cãi, thị phi, kiện tụng. Không nên họp hành, gặp gỡ, ký kết. Xuất hành dễ gặp khẩu thiệt, bất hòa."),
        "Tiểu Cát" to Lore("Tiểu Cát", "Khá", "Ngày có may mắn nhẹ, làm việc nhỏ ổn định. Phù hợp đi gần, giao tiếp, mở hàng thử vận. Không nên toan tính việc lớn."),
        "Không Vong" to Lore("Không Vong", "Xấu", "Ngày dễ hao tổn, việc khó thành. Không nên xuất hành, cầu tài, ký kết hay khởi sự."),
    )
    /** Lý Thuần Phong: số dư (ngày âm + tháng âm + khắc − 2) mod 6 → loại giờ. */
    val lyThuanPhong: Map<Int, Lore> = mapOf(
        0 to Lore("Không Vong", "Xấu", "Giờ “đi mà như không”, dễ mất mát, lỡ hẹn, hư việc. Xuất hành vào giờ này thường không mang lại kết quả, dễ hao tài, trục trặc dọc đường."),
        1 to Lore("Đại An", "Rất tốt", "Giờ “an lành lớn”, xuất hành gặp bình an, việc lớn hay nhỏ đều thuận lợi. Dễ gặp quý nhân, hành trình suôn sẻ, tốt cả đường tài lộc và nhân duyên."),
        2 to Lore("Tốc Hỷ", "Tốt", "Giờ “tin vui đến nhanh”, xuất hành dễ gặp hỷ sự bất ngờ, gặp người tốt, chốt nhanh việc. Tốt nhất vào buổi sáng, giúp công việc hanh thông ngay."),
        3 to Lore("Lưu Liên", "Hơi xấu", "Xuất hành thường trì trệ, dễ gặp trở ngại nhỏ, chậm giờ hoặc người không như ý. Không gây hại nhưng thiếu may mắn, cần bình tĩnh và chuẩn bị kỹ."),
        4 to Lore("Xích Khẩu", "Xấu", "Giờ “khẩu thiệt, bất hòa”, xuất hành dễ gây tranh cãi, gặp người lời hay ý xấu, hỏng việc vì lời nói. Đặc biệt kỵ đàm phán, họp hành, đi lễ đông người."),
        5 to Lore("Tiểu Cát", "Khá", "May mắn nhẹ nhàng, phù hợp cho việc nhỏ, đi gần, giao tiếp nhẹ, làm nền cho việc sau. Khởi đầu an toàn, dễ tạo đà thành công lâu dài."),
    )
    val banhToCan: Map<String, String> = mapOf("Giáp" to "Bất khai thương tài vật ám tiêu - Không nên mở kho, tiền của âm thầm hao tổn", "Ất" to "Bất tài thực thiên chu bất trưởng - Không gieo trồng, cây trồng khó lên", "Bính" to "Bất tu táo tất kiến hỏa ương - Không sửa bếp, dễ gặp chuyện không may về lửa", "Đinh" to "Bất thế đầu đầu chủ sinh sang - Không cắt tóc, dễ sinh mụn nhọt trên đầu", "Mậu" to "Bất thụ điền điền chủ bất tường - Không nhận ruộng đất, chủ ruộng gặp điều không may", "Kỷ" to "Bất phá khoán nhị chủ tịnh vong - Không phá bỏ giao kèo, hai bên cùng thiệt", "Canh" to "Bất kinh lạc chức cơ hư trương - Không dệt vải, khung cửi dễ hỏng", "Tân" to "Bất hợp tương chủ nhân bất thường - Không làm tương, e chủ nhà không được nếm", "Nhâm" to "Bất ương thủy nan canh đê phòng - Không tháo nước, khó giữ đê điều", "Quý" to "Bất từ tụng lý nhược địch cường - Không kiện tụng, lý mình yếu, đối phương mạnh")
    val banhToChi: Map<String, String> = mapOf("Tý" to "Bất vấn bốc tự nhạ tai ương - Không gieo quẻ hỏi việc, dễ tự rước phiền", "Sửu" to "Bất quan đới chủ bất hoàn hương - Không nhận chức, khó về quê", "Dần" to "Bất tế tự quỷ thần bất hưởng - Không cúng tế, quỷ thần không nhận", "Mão" to "Bất xuyên tỉnh tuyền thủy bất hương - Không đào giếng, nước không thơm", "Thìn" to "Bất khốc khấp tất chủ trọng tang - Dân gian kiêng khóc lóc ngày này", "Tỵ" to "Bất viễn hành tài vật phục tàng - Không đi xa, tiền của khó giữ", "Ngọ" to "Bất thiêm cái thất chủ canh trương - Không lợp nhà, chủ nhà dễ phải dời đổi", "Mùi" to "Bất phục dược độc khí nhập tràng - Dân gian kiêng bắt đầu uống thuốc mới; thuốc đang dùng theo chỉ dẫn của thầy thuốc vẫn dùng bình thường", "Thân" to "Bất an sàng quỷ túy nhập phòng - Không kê giường mới, dễ ngủ không yên", "Dậu" to "Bất hội khách chủ nhân bất tường - Không tiếp khách, chủ gặp bất lợi", "Tuất" to "Bất cật khuyển tác quái thượng sàng - Không ăn thịt chó", "Hợi" to "Bất giá thú tất chủ phân trương - Không cưới hỏi, dễ có điều không thuận")
    /** Ngày xuất hành Khổng Minh: tên → (đánh giá, lời giải). */
    val xuatHanh: Map<String, Pair<String, String>> = mapOf(
        "Hảo Thương" to ("Tốt" to "Xuất hành thuận lợi, gặp quý nhân phù trợ, làm mọi việc vừa lòng, như ý muốn, áo phẩm vinh quy."),
        "Đạo Tặc" to ("Xấu" to "Xuất hành không thuận, dễ hao của; nên giữ đồ cẩn thận."),
        "Thuần Dương" to ("Tốt" to "Xuất hành tốt, lúc về cũng tốt, nhiều thuận lợi, được người tốt giúp đỡ, cầu tài được như ý muốn, tranh luận thường thắng lợi."),
        "Đường Phong" to ("Tốt" to "Rất tốt, xuất hành thuận lợi, cầu tài được như ý muốn, gặp quý nhân phù trợ."),
        "Kim Thổ" to ("Xấu" to "Dân gian xem là ngày dễ lỡ xe, hao của; nếu phải đi, giữ đồ cẩn thận và chọn giờ tốt."),
        "Kim Dương" to ("Tốt" to "Xuất hành tốt, có quý nhân phù trợ, tài lộc thông suốt, thưa kiện có nhiều lý phải."),
        "Thiên Đạo" to ("Xấu" to "Xuất hành cầu tài nên tránh, dù được cũng rất tốn kém, thất lý mà thua."),
        "Thiên Thương" to ("Tốt" to "Xuất hành để gặp cấp trên thì tuyệt vời, cầu tài thì được tài, mọi việc đều thuận lợi."),
        "Thiên Hầu" to ("Xấu" to "Xuất hành dù ít hay nhiều cũng dễ cãi cọ; đi lại nên cẩn thận."),
        "Thiên Dương" to ("Tốt" to "Xuất hành tốt, cầu tài được tài, việc cưới hỏi thuận lợi, mọi việc đều như ý muốn."),
        "Thiên Môn" to ("Tốt" to "Xuất hành làm mọi việc đều vừa ý, cầu được ước thấy mọi việc đều thành đạt."),
        "Thiên Đường" to ("Tốt" to "Xuất hành tốt, quý nhân phù trợ, buôn bán may mắn, mọi việc đều như ý."),
        "Thiên Tài" to ("Tốt" to "Nên xuất hành, cầu tài thắng lợi, được người tốt giúp đỡ, mọi việc đều thuận."),
        "Thiên Tặc" to ("Xấu" to "Xuất hành không thuận, cầu tài khó được, đi đường nên giữ đồ cẩn thận."),
        "Bạch Hổ Đầu" to ("Tốt" to "Xuất hành, cầu tài đều được, đi đâu đều thông đạt cả."),
        "Bạch Hổ Kiếp" to ("Tốt" to "Xuất hành, cầu tài được như ý muốn, đi hướng Nam và Bắc rất thuận lợi."),
        "Bạch Hổ Túc" to ("Xấu" to "Không nên đi xa, làm việc gì cũng khó thành."),
        "Huyền Vũ" to ("Xấu" to "Xuất hành thường gặp cãi cọ, gặp việc xấu, không nên đi."),
        "Chu Tước" to ("Xấu" to "Xuất hành, cầu tài đều xấu, hay mất của, kiện cáo thua vì đuối lý."),
        "Thanh Long Túc" to ("Xấu" to "Đi xa không nên, xuất hành xấu, tài lộc không có, kiện cáo cũng đuối lý."),
        "Thanh Long Kiếp" to ("Tốt" to "Xuất hành 4 phương, 8 hướng đều tốt, trăm sự được như ý."),
        "Thanh Long Đầu" to ("Tốt" to "Xuất hành nên đi vào sáng sớm, cầu tài thắng lợi, mọi việc như ý."),
    )
    /** 12 trực (soát 20/11/2026): mức chữ theo cùng thang với thanh "Vì sao" của màn Chi tiết ngày. */
    val truc: Map<String, TrucLore> = mapOf(
        "Kiến" to TrucLore("Kiến", "Tốt", "Trực Kiến là trực thứ nhất trong 12 trực, mang ý nghĩa khởi đầu, nảy nở. Hợp khai trương, nhậm chức, trồng cây, đền ơn đáp nghĩa; không hợp động thổ, đào giếng, chôn cất, lợp nhà.", "Khai trương, nhậm chức, trồng cây, khởi công nhỏ.", "Động thổ, đào giếng, chôn cất."),
        "Trừ" to TrucLore("Trừ", "Tốt", "Trực Trừ là trực thứ hai trong 12 trực, mang ý nghĩa trừ bỏ cái cũ, cái không hợp để thay bằng cái tốt hơn. Hợp dâng sao giải hạn, tỉa chân nhang, thay bát hương, dọn dẹp; không hợp chi tiền lớn, ký hợp đồng, khai trương, cưới hỏi.", "Giải hạn, dâng sao, tỉa chân nhang, dọn dẹp.", "Ký hợp đồng, chi tiền lớn, khai trương, cưới hỏi."),
        "Mãn" to TrucLore("Mãn", "Tốt", "Trực Mãn là trực thứ ba trong 12 trực, mang ý nghĩa đầy đủ, sung mãn; ngày Mãn có sao Thiên Phú. Hợp cúng lễ, xuất hành, sửa kho, buôn bán; không hợp chôn cất, kiện tụng, nhậm chức.", "Cúng tế, xuất hành, nhập kho, buôn bán.", "Chôn cất, kiện tụng, nhậm chức."),
        "Bình" to TrucLore("Bình", "Tốt", "Trực Bình là trực thứ tư trong 12 trực, mang ý nghĩa bình hòa, yên ổn. Hợp việc thường ngày, di dời bếp, giao thương, mua bán; việc lớn như đầu tư, động thổ nên cân nhắc.", "Giao dịch, di dời bếp, mua bán, việc thường ngày.", "Đầu tư lớn, động thổ."),
        "Định" to TrucLore("Định", "Tốt", "Trực Định là trực thứ năm trong 12 trực, mang ý nghĩa ổn định, vững vàng. Hợp buôn bán, giao thương, cưới hỏi, an vị bàn thờ, làm chuồng trại; không hợp thưa kiện, xuất hành đi xa.", "Buôn bán, giao thương, cưới hỏi, an vị bàn thờ, làm chuồng trại.", "Thưa kiện, xuất hành đi xa."),
        "Chấp" to TrucLore("Chấp", "Tốt", "Trực Chấp là trực thứ sáu trong 12 trực, mang ý nghĩa giữ gìn, bảo toàn. Hợp tu sửa, xây đắp, trồng trọt, thuê người làm; không hợp xuất hành, dọn nhà, mở kho, xuất tiền.", "Tu sửa, xây đắp, trồng trọt, thuê người làm.", "Xuất hành, dọn nhà, mở kho, xuất tiền."),
        "Phá" to TrucLore("Phá", "Xấu", "Trực Phá là trực thứ bảy trong 12 trực, mang ý nghĩa phá bỏ cái cũ kỹ, lỗi thời. Hợp phá dỡ nhà cũ, công trình cũ; không hợp mở hàng, cưới hỏi, hội họp, ký kết.", "Phá dỡ công trình cũ, thanh lý đồ cũ.", "Mở hàng, cưới hỏi, hội họp, ký kết đầu tư."),
        "Nguy" to TrucLore("Nguy", "Xấu", "Trực Nguy là trực thứ tám trong 12 trực, dân gian xem là ngày nên thận trọng. Việc lớn như khai trương, động thổ, cưới hỏi nên chọn ngày khác; hợp lễ bái, cầu an, tụng kinh.", "Lễ cầu an, tụng kinh, lễ bái.", "Khai trương, động thổ, cưới hỏi, việc lớn."),
        "Thành" to TrucLore("Thành", "Tốt", "Trực Thành là trực thứ chín trong 12 trực, mang ý nghĩa thành tựu, hoàn tất. Hợp khai trương, cưới hỏi, nhập học, dọn về nhà mới, nhậm chức; không hợp kiện tụng, tranh chấp.", "Khai trương, cưới hỏi, nhập học, dọn về nhà mới, nhậm chức.", "Kiện tụng, tranh chấp."),
        "Thu" to TrucLore("Thu", "Tốt", "Trực Thu (còn đọc Thâu) là trực thứ mười trong 12 trực, mang ý nghĩa thu về, gặt hái. Hợp mở cửa hàng, lập kho, buôn bán, thu nợ; không hợp ma chay, an táng, tảo mộ.", "Mở kho, thu nợ, lập kho bãi, buôn bán.", "Ma chay, an táng, tảo mộ."),
        "Khai" to TrucLore("Khai", "Tốt", "Trực Khai là trực thứ mười một trong 12 trực, mang ý nghĩa mở ra, hanh thông. Hợp khai trương, động thổ làm nhà, cưới hỏi, mở cửa tiệm; kiêng an táng, động mộ.", "Khai trương, động thổ, cưới hỏi, mở cửa tiệm.", "An táng, động mộ."),
        "Bế" to TrucLore("Bế", "Xấu", "Trực Bế là trực cuối cùng trong 12 trực, mang ý nghĩa khép lại. Hợp đắp đê, ngăn nước, sửa tường vách; không hợp nhậm chức, khai trương, đào giếng, khởi sự việc lớn.", "Đắp đê, ngăn nước, sửa tường vách.", "Nhậm chức, khai trương, đào giếng, khởi sự việc lớn."),
    )
}
