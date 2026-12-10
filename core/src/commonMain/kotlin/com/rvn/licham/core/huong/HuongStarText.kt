// Sinh tự động ở Android (docs/design/huong/scripts/xh3_star_text.py); chép từ androidApp ui/huong/HuongStarText.kt (origin/main) cho app iOS dùng chung lời; sửa lời thì sửa cả hai nơi.
package com.rvn.licham.core.huong

import com.rvn.licham.core.score.BatTrach.Star
import com.rvn.licham.core.score.HuongHopTuoi.Room


/**
 * Lời 8 sao Bát Trạch riêng cho từng việc (cửa chính, bàn thờ, bếp, giường, bàn làm việc) và cách hóa giải nhẹ cho 4 sao chưa hợp.
 * [INTRO] có "{tuoi}"; câu "later" của [FIX] có "{gan}" (hướng nên xoay tới của người đang xem, xem [ganPhrase]).
 */
object HuongStarText {
    data class Fix(val now: String, val later: String)

    val TITLE: Map<Room, String> = mapOf(
        Room.NHA to "Nghĩa 8 hướng cửa chính",
        Room.BAN_THO to "Nghĩa 8 hướng bàn thờ",
        Room.BEP to "Nghĩa 8 hướng miệng bếp",
        Room.GIUONG to "Nghĩa 8 hướng đầu giường",
        Room.BAN_LAM_VIEC to "Nghĩa 8 hướng chỗ ngồi",
    )

    val INTRO: Map<Room, String> = mapOf(
        Room.NHA to "Mỗi hướng khi cửa chính quay về đó nghĩa là gì, theo {tuoi}.",
        Room.BAN_THO to "Mỗi hướng khi mặt bàn thờ nhìn ra đó nghĩa là gì, theo {tuoi}. Chỉnh hay dời bàn thờ đều nên thong thả, chọn ngày lành.",
        Room.BEP to "Đây là nghĩa theo hướng miệng bếp, theo {tuoi}. Còn chỗ đặt bếp nằm ở phía chưa hợp của nhà thì lại tốt, người xưa gọi “tọa hung, hướng cát”.",
        Room.GIUONG to "Tính theo hướng đỉnh đầu khi nằm, theo {tuoi}. Giường hai người thì xem thêm thẻ “Ngủ cùng ai?”.",
        Room.BAN_LAM_VIEC to "Tính theo hướng mặt người ngồi, theo {tuoi}. Có phái xét theo hướng lưng ghế, tùy nhà.",
    )

    val MEANING: Map<Room, Map<Star, String>> = mapOf(
        Room.NHA to mapOf(
            Star.SINH_KHI to "Cửa chính đón Sinh Khí: nhà dễ hưng vượng, làm ăn có lộc, người trong nhà hăng hái. Đây là hướng cửa được ưa nhất.",
            Star.THIEN_Y to "Cửa chính hướng Thiên Y: nhà yên, người trong nhà khỏe, hay gặp người tốt giúp. Hợp nhà có người già hoặc người hay yếu.",
            Star.DIEN_NIEN to "Cửa chính hướng Diên Niên: vợ chồng, anh em êm ấm, làm ăn bền chứ không vội. Hợp nhà đông người, nhiều thế hệ.",
            Star.PHUC_VI to "Cửa chính hướng Phục Vị: nhà vững, ít biến động, tiền vào đều mà chậm. Hợp người muốn ở yên lâu dài.",
            Star.HOA_HAI to "Cửa chính hướng Họa Hại: theo lệ, việc nhà hay vướng chuyện nhỏ, giấy tờ lôi thôi, tiền ra lặt vặt. Nhẹ nhất trong bốn hướng chưa hợp.",
            Star.LUC_SAT to "Cửa chính hướng Lục Sát: người xưa cho là trong nhà dễ lời qua tiếng lại, hay hiểu lầm nhau.",
            Star.NGU_QUY to "Cửa chính hướng Ngũ Quỷ: chủ về hao tài, dễ thị phi với người ngoài; người xưa dặn giữ cửa nẻo cẩn thận.",
            Star.TUYET_MENH to "Cửa chính hướng Tuyệt Mệnh: kém nhất trong bốn hướng chưa hợp, việc lớn dễ chững lại. Nhiều nhà ưu tiên hóa giải chỗ này trước.",
        ),
        Room.BAN_THO to mapOf(
            Star.SINH_KHI to "Bàn thờ quay Sinh Khí: cầu con cháu phát đạt, làm ăn lên. Nhà buôn bán hay chọn hướng này.",
            Star.THIEN_Y to "Bàn thờ quay Thiên Y: cầu sức khỏe cho ông bà, cha mẹ, mong gặp quý nhân.",
            Star.DIEN_NIEN to "Bàn thờ quay Diên Niên: cầu gia đạo thuận hòa, người già sống lâu, họ hàng gắn bó.",
            Star.PHUC_VI to "Bàn thờ quay Phục Vị: giữ nếp nhà, cầu bình an, con cháu vững vàng. App xếp đầu như app cũ; có sách đặt Sinh Khí hoặc Diên Niên lên đầu, tùy nhà.",
            Star.HOA_HAI to "Bàn thờ quay Họa Hại: theo lệ, việc cúng lễ hay vướng, dễ lỡ dịp; nhà có chuyện vặt.",
            Star.LUC_SAT to "Bàn thờ quay Lục Sát: người xưa cho là con cháu dễ bất đồng, họ hàng ít qua lại.",
            Star.NGU_QUY to "Bàn thờ quay Ngũ Quỷ: chủ về hao tốn, lời ra tiếng vào quanh việc nhà.",
            Star.TUYET_MENH to "Bàn thờ quay Tuyệt Mệnh: hướng người xưa kiêng nhất cho bàn thờ. Có dịp thì nên chỉnh, không cần vội.",
        ),
        Room.BEP to mapOf(
            Star.SINH_KHI to "Miệng bếp quay Sinh Khí: lửa bếp đón khí tốt, chủ về tài lộc, nhà đông vui. Có sách xếp hướng này đầu tiên cho bếp.",
            Star.THIEN_Y to "Miệng bếp quay Thiên Y: chủ về sức khỏe, bữa ăn nuôi người. Hợp nhà có người già, trẻ nhỏ, người cần bồi bổ.",
            Star.DIEN_NIEN to "Miệng bếp quay Diên Niên: bữa cơm êm ấm, vợ chồng thuận hòa, của để dành bền. App xếp đầu cho bếp như app cũ.",
            Star.PHUC_VI to "Miệng bếp quay Phục Vị: cơm nước đều đặn, đủ ăn đủ tiêu, ít đột biến.",
            Star.HOA_HAI to "Miệng bếp quay Họa Hại: theo lệ, đồ bếp hay hỏng vặt, bữa ăn dễ lục đục chuyện nhỏ.",
            Star.LUC_SAT to "Miệng bếp quay Lục Sát: người xưa cho là nhà hay to tiếng quanh chuyện ăn uống, tiền chợ.",
            Star.NGU_QUY to "Miệng bếp quay Ngũ Quỷ: chủ về hao tài; người xưa còn dặn để ý lửa, ga, điện trong bếp.",
            Star.TUYET_MENH to "Miệng bếp quay Tuyệt Mệnh: kém nhất cho miệng bếp, người nấu dễ thấy mệt. Nên chỉnh khi sửa bếp.",
        ),
        Room.GIUONG to mapOf(
            Star.SINH_KHI to "Đầu giường về Sinh Khí: sáng dậy phấn chấn, nhiều sức làm việc. Nhà mong con cũng hay chọn hướng này, tùy sách.",
            Star.THIEN_Y to "Đầu giường về Thiên Y: ngủ sâu, mau lại sức. Hợp người lớn tuổi, người hay mệt; app xếp đầu cho giường.",
            Star.DIEN_NIEN to "Đầu giường về Diên Niên: chủ về hòa thuận vợ chồng, tình cảm bền lâu.",
            Star.PHUC_VI to "Đầu giường về Phục Vị: giấc ngủ yên, tâm tĩnh. Hợp người hay lo nghĩ và trẻ nhỏ.",
            Star.HOA_HAI to "Đầu giường về Họa Hại: theo lệ, giấc ngủ chập chờn, hay mệt vặt.",
            Star.LUC_SAT to "Đầu giường về Lục Sát: người xưa cho là vợ chồng dễ hiểu lầm, chuyện nhỏ thành to.",
            Star.NGU_QUY to "Đầu giường về Ngũ Quỷ: nằm hay nghĩ ngợi, khó vào giấc, lo toan tiền bạc.",
            Star.TUYET_MENH to "Đầu giường về Tuyệt Mệnh: kém nhất cho chỗ ngủ, sáng dậy dễ uể oải. Nên đổi giường trước các đồ khác.",
        ),
        Room.BAN_LAM_VIEC to mapOf(
            Star.SINH_KHI to "Ngồi nhìn về Sinh Khí: công việc có đà, dễ nảy ý hay. Hợp người làm ăn, cần thăng tiến.",
            Star.THIEN_Y to "Ngồi nhìn về Thiên Y: làm lâu ít mỏi, hay gặp người chỉ dẫn, giúp đỡ.",
            Star.DIEN_NIEN to "Ngồi nhìn về Diên Niên: hợp việc cần hợp tác, giữ khách; đồng nghiệp êm thấm.",
            Star.PHUC_VI to "Ngồi nhìn về Phục Vị: dễ tập trung, ngồi được lâu. Nhiều nhà chọn hướng này cho bàn học, ôn thi.",
            Star.HOA_HAI to "Ngồi nhìn về Họa Hại: theo lệ, việc hay vướng thủ tục, làm đi làm lại.",
            Star.LUC_SAT to "Ngồi nhìn về Lục Sát: dễ phân tâm, nơi làm việc lắm lời ra tiếng vào.",
            Star.NGU_QUY to "Ngồi nhìn về Ngũ Quỷ: chủ về thị phi, dễ va chạm với người cùng làm, tiền khó giữ.",
            Star.TUYET_MENH to "Ngồi nhìn về Tuyệt Mệnh: kém nhất cho chỗ ngồi lâu, dễ nản, việc khó thành. Nên xoay khi tiện.",
        ),
    )

    val FIX: Map<Room, Map<Star, Fix>> = mapOf(
        Room.NHA to mapOf(
            Star.HOA_HAI to Fix(
                "Giữ cửa chính sáng sủa; bản lề, ổ khóa hỏng thì sửa sớm, thềm cửa không để đồ vướng chân.",
                "Khi sửa nhà, có thể làm cửa mới quay về {gan}.",
            ),
            Star.LUC_SAT to Fix(
                "Nếu có cửa phụ, cửa hông quay hướng tốt, dùng cửa đó đi lại hằng ngày; cửa chính mở khi có khách, ngày lễ.",
                "Làm lại cổng cho người vào nhà đi qua hướng tốt trước: mở cổng về {gan}.",
            ),
            Star.NGU_QUY to Fix(
                "Cửa khóa chốt chắc, hiên có đèn buổi tối; tiền bạc, giấy tờ cất xa lối cửa.",
                "Khi thay cửa, có thể dời cửa sang phía nhìn về {gan}.",
            ),
            Star.TUYET_MENH to Fix(
                "Làm thêm lớp cửa thứ hai hoặc hiên nhỏ để người vào nhà rẽ một nhịp trước khi bước vào.",
                "Khi xây sửa, ưu tiên dời cửa chính về {gan}.",
            ),
        ),
        Room.BAN_THO to mapOf(
            Star.HOA_HAI to Fix(
                "Giữ bàn thờ sạch, hương đèn đều; bày gọn, không để đồ lặt vặt lên bàn thờ.",
                "Khi tiện dời thì chọn ngày lành, xoay mặt bàn thờ về {gan}.",
            ),
            Star.LUC_SAT to Fix(
                "Ngày giỗ, rằm, mùng một con cháu cùng thắp hương; bàn thờ sạch, đèn sáng.",
                "Có dịp sửa nhà thì đặt lại bàn thờ nhìn ra {gan}.",
            ),
            Star.NGU_QUY to Fix(
                "Đèn thờ để sáng dịu, đồ thờ lau chùi thường xuyên; không để tiền, giấy tờ lên bàn thờ.",
                "Khi dời bàn thờ, khấn xin phép gia tiên theo lệ rồi quay mặt về {gan}.",
            ),
            Star.TUYET_MENH to Fix(
                "Chưa dời được thì không sao; bàn thờ trang nghiêm, sạch sẽ là điều các cụ coi trọng hơn hướng.",
                "Có dịp, nhờ người lo việc thờ cúng trong họ chọn ngày lành, đặt lại cho mặt bàn thờ nhìn ra {gan}.",
            ),
        ),
        Room.BEP to mapOf(
            Star.HOA_HAI to Fix(
                "Bếp đặt rời (bếp ga dương, bếp từ đơn) thì xoay mặt bếp cho núm vặn quay hướng tốt, không cần dời chỗ.",
                "Khi sửa bếp, kê lại để miệng bếp về {gan}.",
            ),
            Star.LUC_SAT to Fix(
                "Đặt thêm một bếp từ đơn quay hướng tốt cho các bữa hằng ngày; bếp chính để nấu lúc đông người.",
                "Làm lại tủ bếp thì quay mặt bếp về {gan}.",
            ),
            Star.NGU_QUY to Fix(
                "Kiểm tra van ga, dây điện, ổ cắm quanh bếp, tốt cho cả an toàn; mặt bếp lau sạch dầu mỡ.",
                "Khi thay bếp, quay núm vặn về {gan}.",
            ),
            Star.TUYET_MENH to Fix(
                "Nồi cơm điện, ấm siêu tốc đặt cho mặt nút bấm quay hướng tốt, nhiều nhà vẫn làm vậy.",
                "Đây là việc nên chỉnh trước khi sửa bếp: miệng bếp về {gan}.",
            ),
        ),
        Room.GIUONG to mapOf(
            Star.HOA_HAI to Fix(
                "Đầu giường dùng tấm tựa cao, chắc, kê sát tường; phía trên đầu không treo đồ nặng.",
                "Kê lại giường cho đỉnh đầu về {gan}.",
            ),
            Star.LUC_SAT to Fix(
                "Phòng ngủ chỉ để ngủ: đưa bàn làm việc, tivi ra ngoài, rèm đủ tối.",
                "Khi dọn lại phòng, xoay giường để đỉnh đầu về {gan}.",
            ),
            Star.NGU_QUY to Fix(
                "Đưa ổ điện, sạc điện thoại ra xa đầu giường; đèn ngủ ánh vàng dịu.",
                "Có dịp thì đổi đầu giường về {gan}.",
            ),
            Star.TUYET_MENH to Fix(
                "Gối đầu cao vừa phải, phòng mở cửa cho thoáng ban ngày, đêm kéo rèm tối.",
                "Nên đổi chỗ nằm sớm nhất trong các việc: đỉnh đầu về {gan}.",
            ),
        ),
        Room.BAN_LAM_VIEC to mapOf(
            Star.HOA_HAI to Fix(
                "Giấy tờ xếp gọn, việc dở ghi ra sổ; mặt bàn thoáng thì đỡ vướng.",
                "Xoay bàn hoặc ghế cho mặt nhìn về {gan}.",
            ),
            Star.LUC_SAT to Fix(
                "Bớt đồ rực rỡ, ồn ào trước mặt; kê kệ sách thấp làm vách ngăn nếu ngồi gần lối đi.",
                "Khi kê lại phòng, quay bàn để ngồi nhìn về {gan}.",
            ),
            Star.NGU_QUY to Fix(
                "Ghế có lưng cao, sau lưng là tường hoặc tủ, không trống ra lối đi.",
                "Có dịp thì đổi chỗ ngồi cho mặt nhìn về {gan}.",
            ),
            Star.TUYET_MENH to Fix(
                "Đèn bàn đủ sáng, một chậu cây nhỏ trên bàn cho chỗ ngồi đỡ bí.",
                "Nên xoay chỗ ngồi sớm: mặt nhìn về {gan}.",
            ),
        ),
    )

    const val NOTE = "Cách hóa giải nhẹ theo lệ phổ biến, tùy nhà. Không cần mua vật phẩm gì; xếp đặt gọn gàng, thuận tay là chính."
}
