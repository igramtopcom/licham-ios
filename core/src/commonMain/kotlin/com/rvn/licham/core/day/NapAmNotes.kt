package com.rvn.licham.core.day

/**
 * Lời giải mục "Ngũ hành nạp âm" ở Chi tiết ngày (chủ sản phẩm 26/11/2026: mục chỉ một dòng, hụt hẫng).
 * Mỗi nạp âm một câu hình tượng, viết lại theo nghĩa nôm của tên (không chép sách), không nói tốt xấu;
 * kèm quan hệ sinh khắc của hành. Đã qua một vòng soát văn hóa (Thạch Lựu là cây lựu; Kim Bạch là lá mỏng; Phú Đăng là đèn có chụp).
 */
object NapAmNotes {
    /** Nghĩa nôm của 30 nạp âm. */
    val GLOSS: Map<String, String> = mapOf(
        "Hải Trung Kim" to "vàng trong biển", "Kiếm Phong Kim" to "kim loại mũi kiếm", "Bạch Lạp Kim" to "vàng trong sáp trắng",
        "Sa Trung Kim" to "vàng trong cát", "Kim Bạch Kim" to "vàng lá dát mỏng", "Thoa Xuyến Kim" to "vàng trang sức",
        "Đại Lâm Mộc" to "gỗ rừng già", "Dương Liễu Mộc" to "gỗ cây liễu", "Tùng Bách Mộc" to "gỗ tùng bách",
        "Bình Địa Mộc" to "cây đồng bằng", "Tang Đố Mộc" to "gỗ cây dâu", "Thạch Lựu Mộc" to "gỗ cây lựu",
        "Giản Hạ Thủy" to "nước khe suối", "Tuyền Trung Thủy" to "nước giữa giếng", "Trường Lưu Thủy" to "nước sông dài",
        "Thiên Hà Thủy" to "nước trên trời", "Đại Khê Thủy" to "nước khe lớn", "Đại Hải Thủy" to "nước biển lớn",
        "Lư Trung Hỏa" to "lửa trong lò", "Sơn Đầu Hỏa" to "lửa trên núi", "Tích Lịch Hỏa" to "lửa sấm sét",
        "Sơn Hạ Hỏa" to "lửa chân núi", "Phú Đăng Hỏa" to "lửa đèn có chụp", "Thiên Thượng Hỏa" to "lửa mặt trời",
        "Lộ Bàng Thổ" to "đất ven đường", "Thành Đầu Thổ" to "đất mặt thành", "Ốc Thượng Thổ" to "đất mái ngói",
        "Bích Thượng Thổ" to "đất tường vách", "Đại Trạch Thổ" to "đất đầm lớn", "Sa Trung Thổ" to "đất pha cát",
    )
    /** Câu hình tượng của 30 nạp âm (khóa là tên như [com.rvn.licham.core.data.NapAm.name]). */
    val IMAGE: Map<String, String> = mapOf(
        "Hải Trung Kim" to "Kim loại nằm sâu dưới đáy biển: quý mà ẩn, ít ai thấy.",
        "Kiếm Phong Kim" to "Kim loại đã qua lò rèn thành lưỡi kiếm: cứng cỏi và sắc bén.",
        "Bạch Lạp Kim" to "Kim loại mới luyện, còn mềm và trắng như sáp: chưa đúc thành đồ vật.",
        "Sa Trung Kim" to "Vàng lẫn trong cát sông: phải đãi kỹ mới thấy, quý ở sự kiên nhẫn.",
        "Kim Bạch Kim" to "Vàng dát mỏng thành lá: dịu và sáng, đẹp ở sự tinh khéo.",
        "Thoa Xuyến Kim" to "Vàng đã làm thành trâm thoa, vòng xuyến: quý ở vẻ đẹp và sự chăm chút.",
        "Đại Lâm Mộc" to "Rừng cây lâu năm, tán rộng gốc sâu: vững vàng, che chở muôn loài.",
        "Dương Liễu Mộc" to "Cành liễu mềm rủ bên hồ: dẻo dai, gió lay mà không gãy.",
        "Tùng Bách Mộc" to "Tùng bách xanh quanh năm, chịu được sương giá: tượng của sự bền chí.",
        "Bình Địa Mộc" to "Cây cỏ trên đồng bằng: gần gũi, lớn lên nhờ đất và nước nuôi dưỡng.",
        "Tang Đố Mộc" to "Cây dâu nuôi tằm: lá cho tơ, gỗ làm đồ dùng, hiền lành và có ích.",
        "Thạch Lựu Mộc" to "Cây lựu hoa đỏ, quả chín nứt vỏ lộ chi chít hạt: cứng cáp mà sum suê.",
        "Giản Hạ Thủy" to "Dòng nước dưới khe núi: trong mát, len lỏi qua đá mà đi.",
        "Tuyền Trung Thủy" to "Nước mạch trong lòng giếng: trong lành, lặng lẽ nuôi người quanh năm.",
        "Trường Lưu Thủy" to "Sông dài chảy mãi về biển: bền bỉ, không vội mà không ngừng.",
        "Thiên Hà Thủy" to "Nước mưa từ trời rơi xuống: tưới mát khắp ruộng đồng.",
        "Đại Khê Thủy" to "Suối lớn đổ từ núi xuống: mạnh mẽ và trong trẻo.",
        "Đại Hải Thủy" to "Biển cả mênh mông: rộng lòng đón trăm sông đổ về.",
        "Lư Trung Hỏa" to "Lửa đỏ trong lò: ấm áp và có ích khi được giữ đúng chỗ.",
        "Sơn Đầu Hỏa" to "Lửa đốt nương trên đỉnh núi: bùng sáng, gió đưa đi xa.",
        "Tích Lịch Hỏa" to "Lửa của tia chớp giữa cơn mưa: mạnh và nhanh, đến rồi đi.",
        "Sơn Hạ Hỏa" to "Ánh lửa dưới chân núi lúc đêm: nhỏ mà ấm, soi đường người về.",
        "Phú Đăng Hỏa" to "Ngọn đèn có chụp che gió: lửa nhỏ mà giữ được lâu trong đêm.",
        "Thiên Thượng Hỏa" to "Ánh mặt trời trên cao: sưởi ấm và soi sáng muôn vật.",
        "Lộ Bàng Thổ" to "Đất bên đường cái, người qua kẻ lại: bền bỉ và chịu đựng.",
        "Thành Đầu Thổ" to "Đất đắp thành lũy: vững chắc, che chở cho bên trong.",
        "Ốc Thượng Thổ" to "Đất đã nung thành ngói lợp mái: che mưa nắng cho cả nhà.",
        "Bích Thượng Thổ" to "Đất trát tường vách: dựng nên chỗ ở yên ổn.",
        "Đại Trạch Thổ" to "Đất bãi bồi quanh đầm lớn: rộng rãi và màu mỡ.",
        "Sa Trung Thổ" to "Đất phù sa lẫn cát ven sông: tơi xốp, dễ trồng cấy.",
    )

    /** Quan hệ sinh khắc của một hành: (sinh, khắc, được sinh bởi, bị khắc bởi). */
    fun cycle(element: String): List<String>? = when (element) {
        "Kim" -> listOf("Thủy", "Mộc", "Thổ", "Hỏa")
        "Mộc" -> listOf("Hỏa", "Thổ", "Thủy", "Kim")
        "Thủy" -> listOf("Mộc", "Hỏa", "Kim", "Thổ")
        "Hỏa" -> listOf("Thổ", "Kim", "Mộc", "Thủy")
        "Thổ" -> listOf("Kim", "Thủy", "Hỏa", "Mộc")
        else -> null
    }

    /** "Hỏa sinh Thổ, khắc Kim; được Mộc sinh, bị Thủy khắc." */
    fun cycleText(element: String): String? = cycle(element)?.let { (s, k, ds, bk) -> "$element sinh $s, khắc $k; được $ds sinh, bị $bk khắc." }
}
