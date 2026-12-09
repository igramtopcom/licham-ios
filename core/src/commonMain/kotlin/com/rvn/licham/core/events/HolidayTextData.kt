package com.rvn.licham.core.events

// Sinh tự động từ docs/design/ngay-le-v1/content/ev_lunar.json, ev_solar.json (gen_holiday.py). Sửa bản viết rồi sinh lại, không sửa tay.

internal object HolidayTextData {
    val ALL: Map<String, HolidayArticle> = listOf<HolidayArticle>(
        HolidayArticle(
            key = "Giao thừa", title = "Giao thừa", kicker = "Đêm cuối tháng Chạp âm lịch",
            lead = "Giao thừa là phút năm cũ trao lại cho năm mới, đúng nửa đêm cuối tháng Chạp, giữa giờ Tý. Lúc ấy nồi bánh đã vớt, bếp đã tắt, cả nhà ngồi lại chờ kim đồng hồ chỉ số mười hai.",
            sections = listOf(
                HolidayArticle.Section("Cũ giao, mới thừa", listOf(
                    "Chữ “giao thừa” có nghĩa là cũ trao lại, mới tiếp nhận. Lễ cúng lúc này còn gọi là lễ Trừ tịch, tức đêm trừ bỏ năm cũ. Với nhiều người, đó là vài phút lặng hiếm hoi trong năm, nhìn lại những gì đã qua rồi khẽ gửi một điều mong cho năm sắp tới.",
                )),
                HolidayArticle.Section("Hai mâm cúng", listOf(
                    "Nhiều gia đình làm hai lễ. Mâm ngoài trời đặt trên chiếc bàn nhỏ ở sân hay trước cửa. Theo quan niệm dân gian, mỗi năm có một vị Hành khiển coi việc nhân gian, đêm nay là lúc vị cũ bàn giao cho vị mới, nên người ta cúng để tiễn và đón. Ở miền Bắc, nhiều nhà đặt con gà trống luộc ngậm một bông hồng đỏ.",
                    "Lễ trong nhà dâng lên bàn thờ gia tiên, mời ông bà về đón Tết cùng con cháu. Miền Nam nhiều nhà cúng giản dị hơn, với mâm ngũ quả, trái dừa, bình cúc vạn thọ. Mâm lễ mỗi vùng mỗi khác, không có khuôn chung bắt buộc.",
                )),
                HolidayArticle.Section("Sau tiếng pháo hoa", listOf(
                    "Ở thành phố, nhiều người ra bờ hồ, bờ sông xem pháo hoa rồi vội về thắp nén hương đầu năm. Có người đi chùa, đi đền gần nhà, xin một nhành lộc nhỏ mang về. Trong nhà, ai cũng nói năng nhỏ nhẹ hơn, và người xông đất sáng mùng Một thường đã được nhờ từ trước.",
                )),
            ),
            tone = "ấm áp", greetingLabel = "Lời chúc",
            send = true,
            greetings = listOf(
                HolidayArticle.Greeting("Bố mẹ", "Giao thừa rồi, con chúc ba mẹ năm mới thật khỏe, ăn ngon ngủ yên. Cảm ơn ba mẹ một năm qua đã chờ cửa, giữ lửa cho cả nhà."),
                HolidayArticle.Greeting("Bạn bè", "Phút Giao thừa gửi bạn lời chúc đầu tiên của năm {nam_am}: bình an, thong thả, và có thêm thật nhiều thời gian cho những người mình thương."),
                HolidayArticle.Greeting("Bạn bè", "Dù đêm nay bạn đang ở nhà hay còn ở nơi xa, mong bạn có một khoảnh khắc ấm lòng khi năm mới sang. Chúc bạn và gia đình một năm êm đềm, mọi việc hanh thông."),
                HolidayArticle.Greeting("Ông bà", "Giao thừa rồi, cháu chúc ông bà năm mới thật mạnh khỏe, ăn ngon ngủ yên, để sang năm con cháu lại về đông đủ quanh ông bà."),
            ),
            homeCard = true, homeLine = "Đón Giao thừa bên người thân",
            appLine = "Phút năm cũ trao lại cho năm mới. Chúc nhà bạn một đêm Giao thừa ấm cúng, năm {nam_am} bình an, thong thả.",
        ),
        HolidayArticle(
            key = "Tết Nguyên Đán", title = "Tết Nguyên Đán", kicker = "Mùng 1 tháng Giêng âm lịch",
            lead = "Tết Nguyên Đán bắt đầu từ sáng mùng Một tháng Giêng, nhưng cái Tết thật ra đã về từ trước đó, trong mùi lá gói bánh, mùi nồi thịt kho và tiếng chổi quét sân cuối năm.",
            sections = listOf(
                HolidayArticle.Section("Buổi sớm đầu tiên", listOf(
                    "“Nguyên” là khởi đầu, “đán” là buổi sớm, ghép lại là buổi sáng đầu tiên của năm. Đây là dịp người đi làm xa, đi học xa trở về, con cháu quây quần bên ông bà, cha mẹ và thắp hương nhớ tổ tiên. Bộ luật Lao động dành cho Tết Âm lịch năm ngày nghỉ, dài nhất trong các dịp lễ.",
                )),
                HolidayArticle.Section("Mỗi miền một mâm", listOf(
                    "Miền Bắc có cành đào, bánh chưng xanh, dưa hành, giò lụa. Miền Nam rực mai vàng, có bánh tét, củ kiệu, thịt kho hột vịt, và nhiều nhà nấu nồi canh khổ qua với mong cái khổ sẽ qua đi. Miền Trung đào mai tùy nơi, có bánh tét, tré, dưa món. Đâu đâu cũng có mâm ngũ quả trên bàn thờ.",
                )),
                HolidayArticle.Section("Sáng mùng Một", listOf(
                    "Con cháu mặc áo mới, chúc Tết ông bà cha mẹ và nhận phong bao lì xì đỏ. Người bước vào nhà đầu tiên là người xông đất, nên nhiều nhà nhờ trước một người vui tính, hợp ý. Câu “Mùng một Tết cha, mùng hai Tết mẹ, mùng ba Tết thầy” vẫn được nhiều gia đình giữ, ngày đầu năm dành cho bên nội.",
                )),
            ),
            tone = "ấm áp", greetingLabel = "Lời chúc",
            send = true,
            greetings = listOf(
                HolidayArticle.Greeting("Ông bà, bố mẹ", "Năm mới con kính chúc ông bà, cha mẹ thật nhiều sức khỏe, sáng nào thức dậy cũng thấy vui. Con mong năm nay được về nhà nhiều hơn, ngồi ăn cơm với cả nhà nhiều bữa hơn."),
                HolidayArticle.Greeting("Bạn bè", "Chúc mừng năm mới. Năm {nam_am} chúc bạn công việc vững vàng, sức khỏe dồi dào, nhà cửa ấm êm, và có thật nhiều chuyến đi vui cùng người thân."),
                HolidayArticle.Greeting("Đồng nghiệp, đối tác", "Xuân {nam_am} chúc anh chị và gia đình mạnh khỏe, bình an. Cảm ơn anh chị đã đồng hành suốt năm qua, mong năm mới mình tiếp tục làm việc cùng nhau thật thuận lợi."),
                HolidayArticle.Greeting("Thầy cô", "Năm mới em kính chúc thầy cô mạnh khỏe, gia đình an vui. Cảm ơn thầy cô đã dạy dỗ em, năm nay em sẽ cố gắng để thầy cô vui lòng."),
            ),
            homeCard = true, homeLine = "Chúc mừng năm mới, cả nhà bình an",
            appLine = "Kính chúc bạn và gia đình năm {nam_am} mạnh khỏe, bình an, mọi việc hanh thông.",
        ),
        HolidayArticle(
            key = "Mùng 2 Tết", title = "Mùng 2 Tết", kicker = "Mùng 2 tháng Giêng âm lịch",
            lead = "Sang mùng Hai, nhịp Tết chậm lại một chút. Sau ngày đầu năm dành cho bên nội, nhiều gia đình khăn gói về thăm bên ngoại.",
            sections = listOf(
                HolidayArticle.Section("Mùng Hai Tết mẹ", listOf(
                    "Câu “mùng Hai Tết mẹ” nhắc con cháu về thăm ông bà ngoại, mang theo hộp mứt, gói trà hay chai rượu nhỏ. Với người con gái đã lấy chồng, đây là dịp đưa chồng con về nhà cha mẹ đẻ, ngồi bên ấm trà kể chuyện cả năm. Bà ngoại thường đã để phần đĩa bánh, nồi canh từ sáng.",
                )),
                HolidayArticle.Section("Bếp lại đỏ lửa", listOf(
                    "Ngoài phố còn thưa người, cửa hiệu phần lớn vẫn đóng. Trong nhà, bếp lại đỏ lửa để hâm nồi thịt đông, nồi thịt kho, rán thêm đĩa bánh chưng vàng giòn hay thái vài khoanh bánh tét. Trẻ con theo cha mẹ đi chúc Tết, túi áo cứ dày dần lên vì phong bao đỏ.",
                )),
                HolidayArticle.Section("Mỗi nhà một nếp", listOf(
                    "Không phải nơi nào cũng chia ngày rạch ròi. Có nhà về ngoại ngay chiều mùng Một, có nơi cả họ tụ lại vào mùng Hai, có người dành ngày này đi lễ chùa hay du xuân hội làng. Miễn là thong thả, vui vẻ, thì ngày nào cũng là Tết.",
                )),
            ),
            tone = "vui tươi", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = true, homeLine = "Mùng 2 Tết, về thăm bên ngoại",
            appLine = "Mùng 2 Tết, nhiều nhà về thăm bên ngoại. Chúc nhà bạn những ngày Tết rộn ràng, đông vui.",
        ),
        HolidayArticle(
            key = "Mùng 3 Tết", title = "Mùng 3 Tết", kicker = "Mùng 3 tháng Giêng âm lịch",
            lead = "Mùng Ba là ngày cuối của ba ngày Tết chính. Theo nếp xưa, học trò đi chúc Tết thầy, còn nhiều gia đình chuẩn bị làm lễ tiễn ông bà.",
            sections = listOf(
                HolidayArticle.Section("Mùng Ba Tết thầy", listOf(
                    "Câu “mùng Ba Tết thầy” giữ lại nếp tôn sư trọng đạo. Ngày xưa học trò mang đến nhà thầy đồ cân gạo, buồng chuối, gói chè. Bây giờ, có nhóm bạn cũ rủ nhau đến thăm cô chủ nhiệm, có người chỉ kịp gọi một cuộc điện thoại. Điều thầy cô nhớ lâu thường không phải món quà, mà là việc học trò còn nhớ đến mình.",
                )),
                HolidayArticle.Section("Lễ hóa vàng", listOf(
                    "Nhiều nhà làm lễ hóa vàng vào chiều mùng Ba hoặc mùng Bốn, dâng mâm cơm tiễn ông bà sau mấy ngày về ăn Tết cùng con cháu. Ngày làm lễ tùy vùng, tùy nhà, có nơi để đến mùng Bảy, cùng lúc hạ nêu. Lễ xong, mâm cơm được hạ xuống cho cả nhà ngồi ăn bữa sum họp cuối kỳ nghỉ.",
                )),
                HolidayArticle.Section("Trở lại nhịp thường", listOf(
                    "Sau mùng Ba, phố xá đông dần, vài hàng quán mở cửa. Người đi xa bắt đầu xếp đồ, nhét thêm vào túi hũ dưa, đòn bánh, gói lạp xưởng mẹ chuẩn bị. Tết chưa hết hẳn, nhưng ai cũng đã nghĩ đến một năm làm việc mới.",
                )),
            ),
            tone = "vui tươi", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = true, homeLine = "Mùng 3 Tết, nhớ ơn thầy cô",
            appLine = "Mùng 3 Tết thầy, dịp nhớ ơn những người đã dạy mình. Chúc bạn khép lại mấy ngày Tết thật trọn vẹn.",
        ),
        HolidayArticle(
            key = "Khai hạ", title = "Lễ Khai hạ", kicker = "Mùng 7 tháng Giêng âm lịch",
            lead = "Mùng Bảy tháng Giêng, nhiều nơi làm lễ Khai hạ và hạ cây nêu. Với người xưa, đó là lúc khép lại những ngày Tết để trở về với ruộng đồng, buôn bán.",
            sections = listOf(
                HolidayArticle.Section("Cây nêu ngày Tết", listOf(
                    "Theo tục cũ, cây nêu thường được dựng từ ngày 23 tháng Chạp. Đó là một cây tre cao, ngọn còn để lại túm lá, treo thêm khánh đất nung và vài chiếc chuông nhỏ kêu leng keng mỗi khi gió thổi. Dân gian tin cây nêu báo rằng đất này có chủ, giữ cho nếp nhà yên ổn suốt những ngày đón Tết.",
                )),
                HolidayArticle.Section("Mở lại việc thường ngày", listOf(
                    "Khai hạ nghĩa là mở ra, bắt đầu lại việc thường ngày. Mâm cúng hôm nay thường giản dị, có xôi, gà hoặc mâm cơm, để tạ ơn tổ tiên, thần linh sau những ngày Tết và mong một năm mưa thuận gió hòa, làm ăn suôn sẻ.",
                )),
                HolidayArticle.Section("Những lễ hội mang tên Khai hạ", listOf(
                    "Ở TP Hồ Chí Minh, lễ Khai hạ tại lăng Ông Bà Chiểu có hạ nêu, khai bút, khai ấn và hát bội đầu năm, nay là di sản văn hóa phi vật thể quốc gia. Người Mường vùng Mường Bi, Mường Vang cũng mở hội Khai hạ, tiếng chiêng rộn cả bản. Ở phố ít nhà còn dựng nêu, nhưng mâm cơm mùng Bảy vẫn còn.",
                )),
            ),
            tone = "thân thiện", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = false, homeLine = "Khai hạ, vào năm mới nhẹ nhàng",
            appLine = "",
        ),
        HolidayArticle(
            key = "Vía Thần Tài", title = "Vía Thần Tài", kicker = "Mùng 10 tháng Giêng âm lịch",
            lead = "Mùng 10 tháng Giêng, dân gian gọi là ngày vía Thần Tài. Sáng hôm ấy, nhiều cửa hàng mở cửa sớm, lau bàn thờ, thắp nén hương cầu một năm buôn bán thuận lợi.",
            sections = listOf(
                HolidayArticle.Section("Thần Tài và ông Địa", listOf(
                    "Tục thờ Thần Tài có từ lâu trong cộng đồng người Hoa và người Việt, phổ biến nhất ở Nam Bộ. Trên chiếc bàn thờ nhỏ đặt sát đất, Thần Tài thường ngồi cạnh ông Địa bụng tròn, cười hiền khô. “Vía” là ngày lễ riêng của một vị thần, và mùng 10 tháng Giêng được xem là ngày của Thần Tài.",
                )),
                HolidayArticle.Section("Bàn thờ sáng mùng Mười", listOf(
                    "Mâm cúng tùy nhà, thường có bình hoa, đĩa trái cây, chén nước, chén gạo muối. Nhiều nơi ở miền Nam bày bộ tam sên gồm miếng thịt luộc, con tôm, quả trứng, nhà khá hơn thì thêm heo quay. Những năm gần đây, nhiều người còn mua một món vàng nhỏ lấy hên. Lễ lớn hay nhỏ là tùy sức, không cần sắm sửa quá tay.",
                )),
                HolidayArticle.Section("Lộc bền từ đâu", listOf(
                    "Người buôn bán vẫn hay nói vui rằng Thần Tài chỉ ghé những tiệm giữ chữ tín. Hàng tốt, cân đủ, nói thật với khách thì khách quay lại, ấy mới là lộc bền. Vì thế, lời chúc ngày vía thường là mong buôn bán thuận hòa, vui vẻ, hơn là mong giàu thật nhanh.",
                )),
            ),
            tone = "vui tươi", greetingLabel = "Lời chúc",
            send = true,
            greetings = listOf(
                HolidayArticle.Greeting("Người buôn bán", "Mùng 10 vía Thần Tài, chúc anh chị mở cửa là có khách, khách quen nhớ đường ghé lại, khách mới đến rồi thành khách quen. Cả năm buôn bán vui vẻ nhé."),
                HolidayArticle.Greeting("Bạn bè", "Chúc bạn ngày vía Thần Tài nhiều niềm vui, việc làm suôn sẻ, thu nhập đều đặn, và quan trọng nhất là luôn đủ sức khỏe để tận hưởng thành quả của mình."),
                HolidayArticle.Greeting("Cả nhà", "Vía Thần Tài, chúc nhà mình năm nay làm ăn thuận lợi, tiêu xài vừa phải, để dành có thêm, và lúc nào cũng có tiếng cười quanh mâm cơm."),
            ),
            homeCard = false, homeLine = "Vía Thần Tài, chúc buôn may bán đắt",
            appLine = "",
        ),
        HolidayArticle(
            key = "Tết Nguyên Tiêu", title = "Tết Nguyên Tiêu", kicker = "Rằm tháng Giêng âm lịch",
            lead = "Rằm tháng Giêng là đêm trăng tròn đầu tiên của năm, còn gọi là Tết Nguyên Tiêu hay Tết Thượng Nguyên. Dân gian có câu “Lễ Phật quanh năm không bằng Rằm tháng Giêng”, nên tối hôm ấy cổng chùa nào cũng đông.",
            sections = listOf(
                HolidayArticle.Section("Đêm rằm đầu năm", listOf(
                    "“Nguyên tiêu” nghĩa là đêm rằm đầu tiên. Tết này có gốc từ Trung Hoa, vào nước ta thì gắn với cửa chùa và bàn thờ gia tiên. Cùng với Trung Nguyên vào Rằm tháng Bảy và Hạ Nguyên vào Rằm tháng Mười, đây là một trong ba ngày rằm lớn của năm.",
                )),
                HolidayArticle.Section("Ngày của thơ", listOf(
                    "Năm 1948, giữa những ngày kháng chiến ở Việt Bắc, Chủ tịch Hồ Chí Minh viết bài “Nguyên tiêu”, có hình ảnh con thuyền bàn việc quân trở về chở đầy ánh trăng. Từ năm 2003, Hội Nhà văn Việt Nam lấy ngày Rằm tháng Giêng làm Ngày Thơ Việt Nam. Nhiều năm liền, người yêu thơ kéo về Văn Miếu nghe đọc thơ, xin chữ đầu năm.",
                )),
                HolidayArticle.Section("Đi lễ, cúng rằm", listOf(
                    "Nhiều gia đình làm mâm cỗ cúng gia tiên, có nhà chọn mâm chay với xôi, chè, các món đậu, nấm. Tối đến, người ta rủ nhau lên chùa cầu an cho cả năm. Sau những ngày Tết ồn ào, đây là lúc lòng người lắng lại trước khi bước hẳn vào một năm làm việc.",
                )),
            ),
            tone = "thân thiện", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = false, homeLine = "Rằm tháng Giêng, an yên cả năm",
            appLine = "",
        ),
        HolidayArticle(
            key = "Tết Hàn Thực", title = "Tết Hàn Thực", kicker = "Mùng 3 tháng Ba âm lịch",
            lead = "Mùng 3 tháng Ba âm lịch, nhiều nhà ở miền Bắc lại ngồi quanh mâm bột nếp, nặn bánh trôi, bánh chay dâng lên tổ tiên. Ngày ấy có tên là Tết Hàn Thực.",
            sections = listOf(
                HolidayArticle.Section("Theo tích Giới Tử Thôi", listOf(
                    "“Hàn thực” nghĩa là ăn đồ nguội. Theo tích Trung Hoa, Giới Tử Thôi theo hầu công tử Trùng Nhĩ suốt những năm lưu lạc, có lần cắt cả thịt đùi nấu cho chủ ăn. Khi Trùng Nhĩ lên ngôi, tức Tấn Văn Công, ông cõng mẹ vào núi ở ẩn, không nhận bổng lộc. Vua cho đốt rừng mong ông ra, nhưng ông nhất định không ra.",
                    "Thương tiếc người trung nghĩa, vua cấm đốt lửa ít ngày, dân chỉ ăn đồ nguội nấu sẵn. Sang Việt Nam, ngày này mang sắc thái riêng: không kiêng lửa, chỉ có đĩa bánh trôi, bánh chay giản dị trên bàn thờ.",
                )),
                HolidayArticle.Section("Mâm bột chiều mùng Ba", listOf(
                    "Bánh trôi nặn từ bột nếp, bọc một viên đường phên nhỏ, thả vào nồi nước sôi, chín thì nổi lên. Bánh chay to hơn, nhân đậu xanh, chan nước đường gừng sánh, rắc vừng rang. Người nặn, người luộc, trẻ con ngồi canh nồi chờ từng viên bánh nổi, thường là cảnh vui nhất của buổi chiều.",
                )),
                HolidayArticle.Section("Ở các vùng", listOf(
                    "Tục này đậm nhất ở miền Bắc. Ở nhiều nơi khác, ngày mùng 3 tháng Ba trôi qua lặng lẽ, chỉ một số gia đình còn giữ nếp. Miền Nam có chè trôi nước nhân đậu xanh, nước đường gừng, khá giống bánh chay, nhưng thường ăn quanh năm chứ không gắn riêng với ngày này.",
                )),
            ),
            tone = "thân thiện", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = false, homeLine = "Tết Hàn Thực, bánh trôi tròn đầy",
            appLine = "",
        ),
        HolidayArticle(
            key = "Giỗ Tổ Hùng Vương", title = "Giỗ Tổ Hùng Vương", kicker = "Mùng 10 tháng Ba âm lịch",
            lead = "Mùng 10 tháng Ba âm lịch là ngày Giỗ Tổ Hùng Vương, ngày người Việt tưởng nhớ các Vua Hùng, những người theo truyền thuyết đã dựng nên nước Văn Lang. Theo Bộ luật Lao động, đây là ngày nghỉ lễ được hưởng nguyên lương.",
            sections = listOf(
                HolidayArticle.Section("Con Rồng cháu Tiên", listOf(
                    "Truyền thuyết kể Lạc Long Quân và Âu Cơ sinh ra một bọc trăm trứng, nở thành trăm người con. Năm mươi người theo cha xuống biển, năm mươi người theo mẹ lên núi, người con trưởng được tôn làm vua, lấy hiệu Hùng Vương. Hai chữ “đồng bào” mà người Việt dùng để gọi nhau có nghĩa là cùng một bọc.",
                )),
                HolidayArticle.Section("Về Đền Hùng", listOf(
                    "Đền Hùng nằm trên núi Nghĩa Lĩnh, Phú Thọ. Mùa Giỗ Tổ, dòng người nối nhau leo hàng trăm bậc đá lên đền Thượng dâng hương. Lễ hội có rước kiệu, hát Xoan, dâng bánh chưng, bánh giầy, gợi lại tích Lang Liêu. Ở nhiều địa phương khác, các đền thờ Vua Hùng cũng làm lễ dâng hương cùng ngày.",
                )),
                HolidayArticle.Section("Uống nước nhớ nguồn", listOf(
                    "Câu ca “Dù ai đi ngược về xuôi, nhớ ngày Giỗ Tổ mùng mười tháng Ba” ai cũng thuộc. Năm 1954, tại Đền Giếng, Chủ tịch Hồ Chí Minh căn dặn bộ đội: “Các Vua Hùng đã có công dựng nước, Bác cháu ta phải cùng nhau giữ lấy nước”.",
                    "Năm 2012, UNESCO ghi danh Tín ngưỡng thờ cúng Hùng Vương ở Phú Thọ là di sản văn hóa phi vật thể của nhân loại.",
                )),
            ),
            tone = "trang trọng", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = true, homeLine = "Giỗ Tổ Hùng Vương, nhớ về nguồn cội",
            appLine = "Mùng 10 tháng Ba, con cháu khắp nơi hướng về Đền Hùng, tưởng nhớ các Vua Hùng đã có công dựng nước.",
        ),
        HolidayArticle(
            key = "Lễ Phật Đản", title = "Lễ Phật Đản", kicker = "Rằm tháng Tư âm lịch",
            lead = "Rằm tháng Tư âm lịch, Giáo hội Phật giáo Việt Nam tổ chức Đại lễ Phật Đản, kỷ niệm ngày Đức Phật Thích Ca đản sinh. Những ngày này, cổng chùa treo cờ Phật giáo, đèn hoa sáng đến khuya.",
            sections = listOf(
                HolidayArticle.Section("Ngày Thái tử ra đời", listOf(
                    "Theo kinh sách, Thái tử Tất Đạt Đa sinh ra tại vườn Lâm Tỳ Ni, nay thuộc Nepal. Tích kể khi Ngài vừa đản sinh, có chín rồng phun nước thơm tắm cho Ngài. Vì vậy trong ngày lễ, Phật tử xếp hàng dùng chiếc gáo nhỏ dội nước thơm lên tượng Phật sơ sinh, gọi là tắm Phật.",
                )),
                HolidayArticle.Section("Vesak, một ngày của thế giới", listOf(
                    "Ngài rời cung điện đi tìm đạo, giác ngộ thành Phật và dành cả đời giảng dạy con đường từ bi, trí tuệ. Năm 1999, Đại hội đồng Liên Hợp Quốc công nhận Vesak là ngày lễ văn hóa, tôn giáo quốc tế, tưởng niệm ngày Đức Phật đản sinh, thành đạo và nhập Niết bàn. Việt Nam đã nhiều lần đăng cai Đại lễ Vesak Liên Hợp Quốc.",
                )),
                HolidayArticle.Section("Ở chùa, ở nhà", listOf(
                    "Phật tử về chùa dự lễ, tụng kinh, rước kiệu, thả hoa đăng. Nhiều đạo tràng nấu cơm chay, gói quà gửi người khó khăn. Ở nhà, không ít gia đình ăn chay một ngày, thắp nén hương, đọc vài trang kinh. Với người không theo đạo, đó cũng là một ngày bình lặng để sống chậm và tử tế hơn với người bên cạnh.",
                )),
            ),
            tone = "trang trọng", greetingLabel = "Lời nguyện",
            send = false,
            greetings = listOf(
            ),
            homeCard = true, homeLine = "Mừng Phật Đản, thân tâm an lạc",
            appLine = "Mừng ngày Đức Phật đản sinh. Nguyện chúc bạn và gia đình thân tâm an lạc.",
        ),
        HolidayArticle(
            key = "Tết Đoan Ngọ", title = "Tết Đoan Ngọ", kicker = "Mùng 5 tháng Năm âm lịch",
            lead = "Mùng 5 tháng Năm âm lịch là Tết Đoan Ngọ, đúng lúc trời vào hè, nắng bắt đầu gắt. Nhiều nơi gọi vui là Tết giết sâu bọ, vì sáng hôm ấy trẻ con được ăn rượu nếp, hoa quả ngay khi vừa ngủ dậy.",
            sections = listOf(
                HolidayArticle.Section("Tên gọi và tích xưa", listOf(
                    "“Đoan” là mở đầu, “Ngọ” là giờ giữa trưa, cũng là tên tháng Năm theo cách tính xưa. Người Trung Hoa gắn ngày này với tích Khuất Nguyên gieo mình xuống sông Mịch La, nên có đua thuyền rồng, ăn bánh ú. Ở ta, dân gian lại kể chuyện ông lão Đôi Truân dạy dân bày bánh tro, hoa quả, rượu nếp để trừ sâu bọ.",
                )),
                HolidayArticle.Section("Sáng sớm mùng Năm", listOf(
                    "Ở miền Bắc, bát rượu nếp cái hoa vàng cùng đĩa mận, đĩa vải gần như không thể thiếu. Người lớn đi hái lá thuốc vào giờ Ngọ, tin rằng lúc ấy lá tốt nhất, đem phơi khô dùng dần. Có nơi còn nhuộm móng tay, đeo chỉ ngũ sắc cho trẻ, hoặc nấu nồi thịt vịt vì tháng Năm vịt đang béo.",
                )),
                HolidayArticle.Section("Miền Trung, miền Nam", listOf(
                    "Miền Trung và miền Nam hay làm bánh ú tro màu vàng trong như hổ phách, chấm đường cát, cùng cơm rượu và chè trôi nước. Nhiều nhà dọn mâm cơm cúng ông bà. Cách mỗi vùng một khác, nhưng ai cũng mong cả nhà khỏe mạnh qua mùa nắng nóng.",
                )),
            ),
            tone = "thân thiện", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = false, homeLine = "Tết Đoan Ngọ, chúc cả nhà khỏe mạnh",
            appLine = "",
        ),
        HolidayArticle(
            key = "Lễ Thất Tịch", title = "Lễ Thất Tịch", kicker = "Mùng 7 tháng Bảy âm lịch",
            lead = "Đêm mùng 7 tháng Bảy âm lịch là lễ Thất Tịch, gắn với chuyện Ngưu Lang, Chức Nữ. Những năm gần đây, nhiều bạn trẻ xem đây là một ngày dành cho tình yêu.",
            sections = listOf(
                HolidayArticle.Section("Chuyện bên sông Ngân", listOf(
                    "Truyện kể Chức Nữ, nàng tiên dệt vải trên trời, nên duyên với chàng chăn trâu Ngưu Lang. Mải bên nhau mà bỏ bê công việc, hai người bị trời phạt, mỗi người một bờ sông Ngân. Thương tình, mỗi năm đàn quạ và chim khách bắc cầu cho họ gặp nhau một đêm. Tên cầu Ô Thước cũng từ đó mà ra, “ô” là quạ, “thước” là chim khách.",
                )),
                HolidayArticle.Section("Mưa ngâu", listOf(
                    "Dân gian bảo những cơn mưa rả rích đầu tháng Bảy là nước mắt của đôi vợ chồng lúc gặp lại và lúc chia tay, gọi là mưa ngâu. Ngoài Bắc, mùa này hay có những trận mưa dầm dai dẳng cả ngày, nên câu chuyện cứ thế gắn vào thời tiết, vào ca dao, thơ nhạc, thành một nỗi nhớ man mác rất riêng của tháng Bảy.",
                )),
                HolidayArticle.Section("Chè đậu đỏ và lời cầu duyên", listOf(
                    "Ở Trung Hoa xưa có tục khất xảo, các cô gái bày kim chỉ, hoa quả cầu cho mình khéo tay. Ở ta bây giờ, giới trẻ truyền tai nhau ăn chè đậu đỏ để sớm gặp người thương, quán chè vì thế đông hẳn lên. Tin hay không thì tùy, nhưng một bát chè chia đôi với người mình quý cũng là một tối dễ thương.",
                )),
            ),
            tone = "vui tươi", greetingLabel = "Lời chúc",
            send = true,
            greetings = listOf(
                HolidayArticle.Greeting("Người yêu", "Thất Tịch chúc em luôn được thương, được nhớ. Mưa ngâu cứ rơi, mình thì chẳng cần đợi cầu Ô Thước, vì anh ở ngay đây rồi."),
                HolidayArticle.Greeting("Bạn bè", "Đêm mùng 7 tháng Bảy, chúc bạn sớm gặp một người hiểu mình, thương mình. Trong lúc chờ, cứ ăn một bát chè đậu đỏ cho vui đã nhé."),
                HolidayArticle.Greeting("Một cặp đôi", "Thất Tịch chúc hai bạn ngày càng thương nhau, giận nhau ít, cười nhiều, cùng đi qua những ngày nắng lẫn những ngày mưa ngâu dai dẳng."),
            ),
            homeCard = true, homeLine = "Thất Tịch, chúc yêu thương trọn vẹn",
            appLine = "Mùng 7 tháng Bảy, ngày Ngưu Lang Chức Nữ gặp nhau trên cầu Ô Thước. Chúc những người thương nhau luôn được ở gần nhau.",
        ),
        HolidayArticle(
            key = "Lễ Vu Lan", title = "Lễ Vu Lan", kicker = "Rằm tháng Bảy âm lịch",
            lead = "Rằm tháng Bảy âm lịch là lễ Vu Lan, mùa báo hiếu trong Phật giáo, khi con cái nhớ đến công ơn cha mẹ, ông bà. Trong dân gian, ngày này còn là Tết Trung Nguyên.",
            sections = listOf(
                HolidayArticle.Section("Tích Mục Kiền Liên", listOf(
                    "Theo kinh Vu Lan, ngài Mục Kiền Liên, một đại đệ tử của Đức Phật, thấy mẹ đang chịu khổ nơi cõi âm, dâng cơm mà không cứu được. Đức Phật dạy ngài sắm lễ cúng dường chư tăng vào ngày Rằm tháng Bảy, khi chư tăng vừa mãn mùa an cư. Nhờ công đức ấy, mẹ ngài được thoát khổ, và Vu Lan thành ngày báo hiếu.",
                )),
                HolidayArticle.Section("Bông hồng cài áo", listOf(
                    "Năm 1962, thiền sư Thích Nhất Hạnh viết “Bông hồng cài áo”, một bài văn ngắn về tình mẹ. Từ đó, nhiều chùa có nghi thức cài hoa mùa Vu Lan: ai còn mẹ cài bông hồng đỏ, ai không còn mẹ cài bông hồng trắng. Nhạc sĩ Phạm Thế Mỹ sau này phổ nhạc từ bài viết ấy thành ca khúc cùng tên.",
                )),
                HolidayArticle.Section("Mâm cơm cho người xa lạ", listOf(
                    "Dân gian gọi Rằm tháng Bảy là ngày xá tội vong nhân. Ngoài mâm cúng gia tiên, nhiều nhà bày thêm một mâm nhỏ ngoài hiên với cháo trắng, gạo muối, bánh kẹo, gọi là cúng cô hồn, để sẻ chia với những người đã khuất không nơi nương tựa. Cúng xong, bánh kẹo thường được chia cho trẻ con trong xóm.",
                )),
                HolidayArticle.Section("Báo hiếu mỗi ngày", listOf(
                    "Vu Lan không cần mâm cao cỗ đầy. Một bữa cơm ngồi cùng cha mẹ, một cuộc gọi hỏi han, hay một nén hương thắp cho người đã đi xa, đều là cách báo hiếu.",
                )),
            ),
            tone = "ấm áp", greetingLabel = "Lời chúc",
            send = true,
            greetings = listOf(
                HolidayArticle.Greeting("Bố mẹ", "Mùa Vu Lan, con chúc ba mẹ thật khỏe, thật bình an. Cảm ơn ba mẹ đã thương con theo cách lặng lẽ nhất. Con mong được ở bên ba mẹ thật lâu."),
                HolidayArticle.Greeting("Bạn bè", "Vu Lan về, chúc bạn còn được nghe tiếng mẹ gọi, được ngồi ăn cơm với ba thật nhiều năm nữa. Có lời thương nào thì nói sớm một chút nhé."),
                HolidayArticle.Greeting("Người đang nhớ cha mẹ", "Vu Lan năm nay, gửi bạn một cái ôm thật nhẹ. Ba mẹ không còn ngồi đó nữa, nhưng vẫn ở trong giọng nói, nết ăn ở và từng điều tử tế bạn làm mỗi ngày."),
            ),
            homeCard = true, homeLine = "Mùa Vu Lan, nhớ ơn cha mẹ",
            appLine = "Rằm tháng Bảy là mùa Vu Lan báo hiếu, dịp nhớ ơn cha mẹ, dù cha mẹ còn bên cạnh hay đã đi xa.",
        ),
        HolidayArticle(
            key = "Tết Trung Thu", title = "Tết Trung Thu", kicker = "Rằm tháng Tám âm lịch",
            lead = "Rằm tháng Tám âm lịch là Tết Trung Thu, khi trăng được xem là tròn và sáng nhất năm. Người lớn gọi là Tết đoàn viên, còn trẻ con gọi đơn giản là Tết của mình.",
            sections = listOf(
                HolidayArticle.Section("Giữa mùa thu", listOf(
                    "Trung Thu nghĩa là giữa mùa thu. Xưa kia, lúc việc đồng tạm nhàn, người ta bày cỗ trông trăng, nhìn màu trăng đoán mùa màng. Gắn với đêm rằm là chuyện chú Cuội ngồi gốc cây đa, chị Hằng ở cung trăng, đã được kể cho trẻ con nghe qua bao nhiêu thế hệ.",
                )),
                HolidayArticle.Section("Mâm cỗ và con chó bưởi", listOf(
                    "Mâm cỗ có bánh nướng, bánh dẻo, bưởi, hồng, na, cốm. Ở Hà Nội, nhiều nhà còn giữ lối xếp múi bưởi thành con chó bông, gắn hai hạt nhỏ làm mắt, trông ngộ nghĩnh đến mức trẻ con chẳng nỡ ăn. Phá cỗ xong, cả nhà ngồi ngoài hiên ngắm trăng.",
                )),
                HolidayArticle.Section("Đèn lồng khắp phố", listOf(
                    "Trẻ em rước đèn ông sao, đèn cá chép, đèn kéo quân, trống múa lân rộn khắp xóm. Phố Hàng Mã ở Hà Nội mùa này đỏ rực đèn lồng, người lớn trẻ nhỏ chen nhau chụp ảnh. Ở TP Hồ Chí Minh, đường Lương Nhữ Học trong khu Chợ Lớn sáng rực lồng đèn giấy kiếng đủ hình con thỏ, ông sao, cá chép.",
                )),
            ),
            tone = "vui tươi", greetingLabel = "Lời chúc",
            send = true,
            greetings = listOf(
                HolidayArticle.Greeting("Cả nhà", "Trung Thu chúc cả nhà mình đoàn viên đầm ấm, bánh ngọt trà thơm, ngồi với nhau thật lâu dưới trăng mà không ai vội cầm điện thoại."),
                HolidayArticle.Greeting("Các bé", "Chúc các con Trung Thu thật vui, rước đèn thật sáng, phá cỗ thật no, và lúc nào cũng hồn nhiên, ngoan ngoãn, chóng lớn."),
                HolidayArticle.Greeting("Bạn ở xa", "Trăng Rằm tháng Tám sáng lắm, dù bạn đang ở đâu cũng là cùng một vầng trăng với nhà. Chúc bạn một Trung Thu vui, có miếng bánh ngon và người để cùng chia."),
                HolidayArticle.Greeting("Đối tác, đồng nghiệp", "Nhân dịp Trung Thu, chúc anh chị và gia đình đoàn viên đầm ấm, công việc tròn đầy như trăng Rằm tháng Tám."),
            ),
            homeCard = true, homeLine = "Trung Thu vui vẻ, đoàn viên",
            appLine = "Rằm tháng Tám, trăng tròn nhất năm. Chúc nhà bạn một tối Trung Thu đoàn viên, các bé rước đèn thật vui.",
        ),
        HolidayArticle(
            key = "Tết Trùng Cửu", title = "Tết Trùng Cửu", kicker = "Mùng 9 tháng Chín âm lịch",
            lead = "Mùng 9 tháng Chín âm lịch là Tết Trùng Cửu, còn gọi là Tết Trùng Dương. Ở nước ta, ngày này không phổ biến rộng, nhưng vẫn có những gia đình, những người yêu thơ cổ còn nhớ và giữ.",
            sections = listOf(
                HolidayArticle.Section("Hai số chín gặp nhau", listOf(
                    "Người xưa coi chín là số dương lớn nhất, ngày chín tháng Chín có hai số chín nên gọi là Trùng Cửu, Trùng Dương. Tết có gốc từ Trung Hoa, theo đường Nho học vào nước ta. Ngày này, nho sĩ hay rủ nhau lên cao, uống rượu hoa cúc, ngắm cảnh thu và làm thơ.",
                )),
                HolidayArticle.Section("Một bài thơ nhớ nhà", listOf(
                    "Nhắc đến Trùng Cửu, người yêu thơ Đường hay nhớ bài của Vương Duy, viết năm mười bảy tuổi khi đang sống xa nhà. Ông hình dung anh em ở quê cùng nhau lên núi, ai cũng cài cành thù du, chỉ thiếu mỗi mình. Câu thơ nói rằng cứ đến ngày lễ, nỗi nhớ người thân lại dâng gấp bội, đến nay vẫn được nhiều người thuộc.",
                )),
                HolidayArticle.Section("Trùng Cửu bây giờ", listOf(
                    "Tháng Chín cũng là mùa cúc, loài hoa vốn được xem là biểu tượng của sự thanh cao và sống lâu. Có nhà pha ấm trà hoa cúc, làm mâm xôi, đĩa chè thắp hương gia tiên. Ở Trung Hoa, ngày này còn dành để kính trọng người cao tuổi, nên đây cũng là cái cớ dễ thương để gọi điện hỏi thăm ông bà, cha mẹ.",
                )),
            ),
            tone = "thân thiện", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = false, homeLine = "Trùng Cửu, chúc ông bà mạnh khỏe",
            appLine = "",
        ),
        HolidayArticle(
            key = "Tết Thường Tân", title = "Tết Thường Tân", kicker = "Mùng 10 tháng Mười âm lịch",
            lead = "Mùng 10 tháng Mười âm lịch là Tết Thường Tân, quen gọi là Tết cơm mới, có nơi gọi là Tết Trùng Thập. Lúc này lúa mùa vừa gặt, nhà nông dâng bát cơm đầu vụ lên tổ tiên.",
            sections = listOf(
                HolidayArticle.Section("Nếm cái mới", listOf(
                    "“Thường tân” nghĩa là nếm cái mới. Ngày xưa thóc gạo quý, nên khi lúa mùa vừa về, người ta nấu nồi cơm, đồ chõ xôi bằng gạo mới, dâng lên bàn thờ tạ ơn tổ tiên, trời đất rồi cả nhà mới cùng ăn. Hai số mười gặp nhau nên ngày này còn gọi là Trùng Thập.",
                )),
                HolidayArticle.Section("Mùi gạo mới", listOf(
                    "Gạo mới nấu lên dẻo và thơm hơn hẳn gạo cũ, mở vung nồi là mùi cơm lan khắp gian bếp. Mâm cúng tùy vùng, có xôi, cốm, gà luộc, chè, bánh giầy. Dân gian còn gọi đây là Tết của các thầy thuốc, vì tin rằng cây thuốc vào độ này đã tích đủ tinh chất.",
                )),
                HolidayArticle.Section("Mỗi vùng một mùa", listOf(
                    "Tết cơm mới không còn phổ biến như trước, và thời điểm mừng gạo mới mỗi nơi một khác theo mùa vụ, có nơi làm vào Rằm tháng Mười, có nơi sớm hơn. Nhiều dân tộc thiểu số vẫn giữ lễ mừng lúa mới với nghi thức riêng. Ở đâu thì bát cơm mới cũng chứa lòng biết ơn đất trời và người làm ra hạt gạo.",
                )),
            ),
            tone = "thân thiện", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = false, homeLine = "Tết cơm mới, chúc nhà mình no ấm",
            appLine = "",
        ),
        HolidayArticle(
            key = "Ông Công Ông Táo", title = "Ông Công Ông Táo", kicker = "Ngày 23 tháng Chạp âm lịch",
            lead = "Ngày 23 tháng Chạp, nhiều gia đình làm lễ tiễn ông Công ông Táo về trời. Từ hôm ấy, không khí Tết bắt đầu thật sự, nhà nhà dọn dẹp, chợ búa đông hẳn lên.",
            sections = listOf(
                HolidayArticle.Section("Hai ông một bà", listOf(
                    "Theo truyền thuyết dân gian Việt, Táo quân gồm hai ông một bà. Chuyện kể về Trọng Cao, Thị Nhi và Phạm Lang, ba người nặng nghĩa với nhau, được Ngọc Hoàng thương mà phong làm thần coi bếp lửa và việc nhà. Cuối năm, các vị cưỡi cá chép về trời kể chuyện một năm của gia đình, rồi trở lại vào đêm Giao thừa.",
                )),
                HolidayArticle.Section("Mâm cúng và cá chép", listOf(
                    "Ở miền Bắc, lễ thường làm trước giờ Ngọ ngày 23, có nhà làm sớm hơn, đó là nếp quen chứ không phải quy định. Mâm cúng tùy nhà, thường có hương hoa, trầu cau, xôi, gà hoặc mâm cơm, cùng bộ mũ áo ông Công và cá chép sống. Nhiều gia đình miền Nam cúng vào buổi tối, dùng cá chép giấy, áo mũ giấy.",
                )),
                HolidayArticle.Section("Thả cá cho khéo", listOf(
                    "Cá chép trong tích dân gian vượt vũ môn hóa rồng, nên được chọn làm phương tiện đưa ông Táo lên trời. Khi thả, nhiều người chọn chỗ nước sạch, thả nhẹ tay sát mặt nước và mang túi nilon về, để cá bơi khỏe và ao hồ không thêm rác. Tiễn ông Táo xong, căn bếp được lau sạch, sẵn sàng cho những ngày nấu cỗ.",
                )),
            ),
            tone = "thân thiện", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = false, homeLine = "Tiễn ông Táo, đón Tết về",
            appLine = "",
        ),
        HolidayArticle(
            key = "ram", title = "Ngày Rằm", kicker = "Ngày 15 âm lịch hằng tháng",
            lead = "Rằm là ngày 15 âm lịch, khi trăng tròn đầy. Cùng với mùng Một, đây là ngày nhiều gia đình thắp hương, đi chùa hoặc ăn chay.",
            sections = listOf(
                HolidayArticle.Section("Trăng giữa tháng", listOf(
                    "Với người làm nông, trăng tròn là cái mốc giữa tháng, dễ nhớ, dễ đếm. Trăng rằm cũng là hình ảnh của sự đủ đầy, sum vầy. Trong nhà Phật, ngày Rằm là ngày chay, ngày tu tập, nhắc người ta sống chậm lại một chút và nghĩ điều lành.",
                )),
                HolidayArticle.Section("Thắp nén hương", listOf(
                    "Nhiều gia đình dọn bàn thờ, thay nước, cắm bình hoa tươi, bày đĩa trái cây và thắp hương vào tối 14 hoặc sáng 15. Có nhà làm mâm cơm, có nhà chỉ cần hương hoa. Cách cúng mỗi vùng, mỗi nhà một khác, cứ theo nếp gia đình mình là được, quan trọng là lòng thành.",
                )),
                HolidayArticle.Section("Bữa chay và tiếng chuông chùa", listOf(
                    "Không ít người ăn chay ngày Rằm, có khi chỉ là đĩa đậu phụ, rau luộc, bát canh nấm. Tối Rằm, cổng chùa đông hơn ngày thường, tiếng chuông, tiếng tụng kinh vọng ra tận ngõ. Ở phố cổ Hội An, cứ đêm 14 âm lịch hằng tháng, đèn điện được tắt đi, chỉ còn đèn lồng và hoa đăng trôi trên sông Hoài.",
                )),
            ),
            tone = "thân thiện", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = false, homeLine = "Ngày Rằm, chúc an yên tròn đầy",
            appLine = "",
            monthLines = mapOf(
                1 to "Rằm tháng Giêng là Tết Nguyên Tiêu, đêm trăng tròn đầu năm, cũng là Ngày Thơ Việt Nam. Nhiều người lên chùa cầu an.",
                2 to "Rằm tháng Hai, nhiều chùa Bắc tông làm lễ tưởng niệm Đức Phật nhập Niết bàn. Ngoài Bắc còn mưa phùn, cây cối đang ra lộc non.",
                3 to "Rằm tháng Ba đến ngay sau Giỗ Tổ Hùng Vương. Miền Bắc trời chớm nóng, miền Nam đang giữa mùa khô nắng.",
                4 to "Rằm tháng Tư là Đại lễ Phật Đản, các chùa treo cờ, thắp đèn hoa mừng Đức Phật đản sinh.",
                5 to "Rằm tháng Năm giữa mùa hè, vải chín đỏ cành, sen nở trong đầm, nhiều nhà dâng đĩa quả đầu mùa lên bàn thờ.",
                6 to "Rằm tháng Sáu vào giữa mùa mưa, ruộng đồng xanh mướt. Một nén hương, một đĩa nhãn mới là đủ ấm bàn thờ.",
                7 to "Rằm tháng Bảy là lễ Vu Lan báo hiếu, cũng là Tết Trung Nguyên, dịp nhớ ơn cha mẹ, ông bà.",
                8 to "Rằm tháng Tám là Tết Trung Thu, trẻ em rước đèn, cả nhà quây quần phá cỗ dưới trăng.",
                9 to "Rằm tháng Chín, trời thu ngoài Bắc trong xanh, lúa mùa bắt đầu chín, còn miền Tây đang mùa nước nổi.",
                10 to "Rằm tháng Mười là Tết Hạ Nguyên, cũng vào mùa gặt lúa mùa, nhiều nơi dâng cơm mới lên tổ tiên.",
                11 to "Rằm tháng Mười Một đã vào đông, gió lạnh tràn về miền Bắc, bữa cơm nóng sau nén hương thêm ấm.",
                12 to "Rằm tháng Chạp là rằm cuối cùng của năm, nhiều nhà vừa thắp hương vừa tính chuyện sắm sửa đón Tết.",
            ),
        ),
        HolidayArticle(
            key = "mung1", title = "Ngày mùng Một", kicker = "Ngày đầu tháng âm lịch",
            lead = "Mùng Một là ngày đầu mỗi tháng âm lịch, khi trăng non còn chưa thấy trên trời. Nhiều gia đình thắp hương, ăn chay và mong một tháng mới suôn sẻ.",
            sections = listOf(
                HolidayArticle.Section("Đầu xuôi đuôi lọt", listOf(
                    "Dân gian tin đầu xuôi thì đuôi lọt, khởi đầu êm thì cả tháng thuận. Vì vậy ngày mùng Một, người ta thường cư xử nhẹ nhàng hơn, nói lời vui vẻ, tránh to tiếng, cố làm một việc tốt. Với nhà Phật, mùng Một cũng là ngày chay, ngày sám hối và tu tập.",
                )),
                HolidayArticle.Section("Chợ hoa sáng mùng Một", listOf(
                    "Từ tối cuối tháng hoặc sáng mùng Một, nhiều nhà lau bàn thờ, thay hoa, bày trái cây, thắp hương gia tiên và Thổ công. Ở thành phố, sáng mùng Một chợ hoa đông hơn hẳn, những gánh cúc, hồng, huệ bày kín vỉa hè từ lúc trời còn tối. Nhiều người ghé chùa thắp nén hương trước giờ đi làm.",
                )),
                HolidayArticle.Section("Nếp nhỏ đầu tháng", listOf(
                    "Có nhà giữ nếp ăn chay một bữa, có người dọn lại góc làm việc, tính lại chuyện chi tiêu cho tháng mới. Những thói quen ấy không bắt buộc, nhưng giúp người ta có cảm giác được bắt đầu lại. Mỗi nhà một cách, giữ được chút nếp nhỏ đã là đủ.",
                )),
            ),
            tone = "thân thiện", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = false, homeLine = "Mùng Một đầu tháng, chúc mọi điều suôn sẻ",
            appLine = "",
            monthLines = mapOf(
                1 to "Mùng Một tháng Giêng là Tết Nguyên Đán, ngày đầu năm mới, con cháu sum họp chúc Tết ông bà, cha mẹ.",
                2 to "Mùng Một tháng Hai, hội xuân vẫn còn ở nhiều vùng, ngoài Bắc mưa phùn lất phất, cây cối đâm chồi.",
                3 to "Mùng Một tháng Ba mở đầu tháng có Tết Hàn Thực và Giỗ Tổ Hùng Vương, tiết trời ấm dần.",
                4 to "Mùng Một tháng Tư, trời vào hè, các chùa bắt đầu chuẩn bị cho Đại lễ Phật Đản vào ngày Rằm.",
                5 to "Mùng Một tháng Năm đón tháng có Tết Đoan Ngọ, đồng ruộng miền Bắc vào vụ gặt chiêm.",
                6 to "Mùng Một tháng Sáu giữa mùa hè, mưa rào chiều làm dịu cái nóng, sen nở thơm các đầm hồ.",
                7 to "Mùng Một tháng Bảy mở đầu tháng có lễ Thất Tịch, mưa ngâu và mùa Vu Lan báo hiếu.",
                8 to "Mùng Một tháng Tám, phố phường bắt đầu rực rỡ đèn lồng, bánh Trung Thu bày bán chờ Rằm.",
                9 to "Mùng Một tháng Chín, trời vào thu, hoa cúc nở, tháng này có Tết Trùng Cửu vào mùng 9.",
                10 to "Mùng Một tháng Mười, lúa mùa chín vàng, nhiều nơi chuẩn bị mừng cơm mới vào mùng 10.",
                11 to "Mùng Một tháng Mười Một, tiết trời chuyển lạnh, miền Bắc vào đông, miền Nam dần bước vào mùa khô.",
                12 to "Mùng Một tháng Chạp mở đầu tháng cuối năm, nhiều nơi đi tảo mộ, dọn dẹp nhà cửa, chuẩn bị đón Tết.",
            ),
        ),
        HolidayArticle(
            key = "Tết Dương lịch", title = "Tết Dương lịch", kicker = "1 tháng 1",
            lead = "Ngày 1/1 mở đầu năm mới theo dương lịch, loại lịch người Việt dùng hằng ngày cho công việc, học hành và giấy tờ.",
            sections = listOf(
                HolidayArticle.Section("Mười ngày biến mất", listOf(
                    "Dương lịch ngày nay là lịch Gregory, do Giáo hoàng Gregory XIII ban hành năm 1582 để sửa độ lệch của lịch Julius cũ. Muốn lịch khớp lại với Mặt Trời, người ta bỏ hẳn mười ngày: liền sau thứ Năm 4/10/1582 là thứ Sáu 15/10/1582. Dần dần, lịch này thành chuẩn chung của phần lớn thế giới.",
                    "Ở Việt Nam, dương lịch và âm lịch sống cạnh nhau. Lương, lịch học, hạn nộp hồ sơ tính theo dương lịch; Tết cổ truyền, ngày giỗ, rằm, mùng một vẫn theo âm lịch. Vì thế Tết Dương lịch thường nhẹ nhàng, như một lần khởi động trước Tết Nguyên đán.",
                )),
                HolidayArticle.Section("Nghỉ mấy ngày", listOf(
                    "Theo Bộ luật Lao động 2019, người lao động được nghỉ 1 ngày hưởng nguyên lương vào ngày 1/1. Nếu ngày này trùng ngày nghỉ hằng tuần thì được nghỉ bù vào ngày làm việc kế tiếp.",
                )),
                HolidayArticle.Section("Đêm cuối năm", listOf(
                    "Nhiều thành phố có màn đếm ngược, có nơi bắn pháo hoa. Ai ngại chỗ đông có thể ở nhà ăn một bữa tối giản dị, mỗi người kể một chuyện đáng nhớ của năm cũ và viết ra vài việc muốn làm trong năm mới. Sáng 1/1 cũng là lúc hợp để dọn lại góc làm việc và gọi cho người thân ở xa.",
                )),
            ),
            tone = "vui tươi", greetingLabel = "Lời chúc",
            send = true,
            greetings = listOf(
                HolidayArticle.Greeting("Bạn bè", "Năm mới rồi, chúc bạn khỏe, ngủ đủ, làm gì cũng suôn sẻ. Mong những dự định bạn còn để dành từ năm ngoái, năm nay lần lượt thành hình."),
                HolidayArticle.Greeting("Cả nhà", "Chúc cả nhà mình năm mới bình an, vui vẻ. Năm nay mình hẹn nhau ăn cơm cùng nhau nhiều hơn, và đi chơi xa ít nhất một chuyến nhé."),
                HolidayArticle.Greeting("Bạn bè", "Chúc bạn một năm mới ít lo âu, nhiều tiếng cười, ngày nào cũng có một niềm vui nho nhỏ. Cảm ơn bạn đã ở bên mình suốt năm qua."),
                HolidayArticle.Greeting("Đồng nghiệp", "Chúc mọi người năm mới khỏe mạnh, công việc suôn sẻ. Cảm ơn cả nhóm đã cùng nhau đi qua một năm nhiều việc, năm nay mình tiếp tục phối hợp ăn ý nhé."),
            ),
            homeCard = true, homeLine = "Chúc mừng năm mới",
            appLine = "Năm mới theo dương lịch bắt đầu. Chúc bạn một năm khỏe mạnh, công việc suôn sẻ, có thêm nhiều ngày vui bên người thân.",
        ),
        HolidayArticle(
            key = "Thành lập Đảng Cộng sản Việt Nam", title = "Ngày thành lập Đảng Cộng sản Việt Nam", kicker = "3 tháng 2",
            lead = "Ngày 3/2 hằng năm là ngày kỷ niệm thành lập Đảng Cộng sản Việt Nam, gắn với Hội nghị hợp nhất các tổ chức cộng sản họp đầu năm 1930.",
            sections = listOf(
                HolidayArticle.Section("Hội nghị ở Hương Cảng", listOf(
                    "Cuối thập niên 1920, trong nước có một số tổ chức cộng sản hoạt động riêng rẽ. Đầu năm 1930, tại Cửu Long, Hương Cảng (Trung Quốc), lãnh tụ Nguyễn Ái Quốc, với tư cách đại diện Quốc tế Cộng sản, triệu tập và chủ trì Hội nghị hợp nhất.",
                    "Hội nghị thống nhất các tổ chức thành một đảng, lấy tên Đảng Cộng sản Việt Nam, và thông qua những văn kiện đầu tiên như Chánh cương vắn tắt, Sách lược vắn tắt.",
                )),
                HolidayArticle.Section("Ba mươi năm sau mới chọn ngày", listOf(
                    "Có một chi tiết ít người để ý: ngày kỷ niệm được ấn định khá muộn. Phải đến Đại hội đại biểu toàn quốc lần thứ III năm 1960, tức ba mươi năm sau hội nghị, Đảng mới quyết định lấy ngày 3/2 hằng năm làm ngày kỷ niệm thành lập.",
                )),
                HolidayArticle.Section("Những tên gọi", listOf(
                    "Tháng 10/1930, Đảng đổi tên thành Đảng Cộng sản Đông Dương. Năm 1951, Đại hội lần thứ II lấy tên Đảng Lao động Việt Nam. Năm 1976, Đại hội lần thứ IV trở lại tên Đảng Cộng sản Việt Nam.",
                )),
                HolidayArticle.Section("Mừng Đảng, mừng Xuân", listOf(
                    "Ngày 3/2 thường rơi vào khoảng trước hoặc sau Tết Nguyên đán, nên nhiều địa phương treo cờ, trang trí đường phố và tổ chức văn nghệ với tinh thần mừng Đảng, mừng Xuân. Đây là ngày kỷ niệm, không nằm trong danh sách ngày nghỉ lễ của Bộ luật Lao động.",
                )),
            ),
            tone = "trang trọng", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = false, homeLine = "Kỷ niệm ngày thành lập Đảng Cộng sản Việt Nam",
            appLine = "",
        ),
        HolidayArticle(
            key = "Lễ Tình nhân", title = "Lễ Tình nhân", kicker = "14 tháng 2",
            lead = "Ngày 14/2, hay Valentine, là dịp nói lời thương với người mình yêu, và với cả những người thân thiết bên cạnh.",
            sections = listOf(
                HolidayArticle.Section("Một cái tên, nhiều truyền thuyết", listOf(
                    "Ngày này mang tên thánh Valentine, gắn với thời La Mã cổ đại. Chuyện về ông có nhiều dị bản, chẳng hạn truyền thuyết về một linh mục lén làm lễ cưới cho các đôi trẻ, nhưng sử sách không đủ để kiểm chứng.",
                    "Mối liên hệ với tình yêu đôi lứa rõ hơn trong văn chương. Cuối thế kỷ 14, nhà thơ Anh Geoffrey Chaucer có một bài thơ kể chuyện muôn loài chim tụ họp để chọn bạn đời, đúng vào ngày thánh Valentine. Đây thường được xem là một trong những văn bản sớm nhất nối ngày này với tình yêu.",
                )),
                HolidayArticle.Section("Ở Việt Nam", listOf(
                    "Valentine quen thuộc với giới trẻ Việt từ vài thập niên nay. Hoa hồng, sô-cô-la và thiệp là quà phổ biến, nhưng điều được nhớ lâu thường là sự chú tâm: một bữa cơm tự nấu, một buổi đi dạo không cầm điện thoại.",
                )),
                HolidayArticle.Section("Vài gợi ý", listOf(
                    "Đôi đã cưới lâu năm có thể lôi album ảnh cũ ra xem, hoặc quay lại quán ăn của buổi hẹn đầu. Người độc thân cứ dành ngày cho bạn bè, gia đình hay cho chính mình. Nếu định tặng hoa, nên đặt sớm vì sát ngày hoa thường khan và đắt hơn.",
                )),
            ),
            tone = "vui tươi", greetingLabel = "Lời chúc",
            send = true,
            greetings = listOf(
                HolidayArticle.Greeting("Vợ, người yêu", "Cảm ơn em đã làm những ngày bình thường của anh dễ chịu hơn nhiều. Valentine này anh không hứa gì to tát, chỉ mong mình còn nắm tay nhau đi chợ, nấu cơm như thế thật lâu."),
                HolidayArticle.Greeting("Chồng", "Chúc chồng một ngày Valentine thật vui. Cảm ơn anh vì bao nhiêu năm vẫn để phần em miếng ngon nhất. Tối nay gửi con sang bà, hai đứa mình đi ăn như hồi mới quen nhé."),
                HolidayArticle.Greeting("Bạn bè", "Valentine vui nhé, dù hôm nay bạn đi cùng ai hay chỉ đi với chính mình. Chúc bạn luôn được thương đúng cách, và nhớ thương bản thân trước tiên."),
            ),
            homeCard = true, homeLine = "Chúc mừng Lễ Tình nhân",
            appLine = "Ngày của những người thương nhau. Một lời nhắn nhỏ hôm nay cũng đủ làm ai đó vui cả ngày.",
        ),
        HolidayArticle(
            key = "Quốc tế Phụ nữ", title = "Ngày Quốc tế Phụ nữ", kicker = "8 tháng 3",
            lead = "Ngày 8/3 là Ngày Quốc tế Phụ nữ, dịp ghi nhận đóng góp của phụ nữ và nhắc lại câu chuyện bình đẳng giới trên khắp thế giới.",
            sections = listOf(
                HolidayArticle.Section("Từ Copenhagen", listOf(
                    "Đầu thế kỷ 20, phụ nữ ở nhiều nước đấu tranh đòi điều kiện làm việc tốt hơn và quyền bầu cử. Năm 1910, tại hội nghị phụ nữ quốc tế ở Copenhagen (Đan Mạch), bà Clara Zetkin, người Đức, đề xuất mỗi năm có một ngày quốc tế dành cho phụ nữ. Đề xuất được tán thành, nhưng khi ấy chưa chốt ngày cụ thể.",
                    "Mốc 8/3 gắn với năm 1917: đúng ngày này theo lịch hiện nay, phụ nữ ở Petrograd (Nga) xuống đường đòi bánh mì và hòa bình. Năm 1975, Liên Hợp Quốc bắt đầu kỷ niệm ngày 8/3, và năm 1977, Đại hội đồng kêu gọi các nước dành một ngày cho quyền phụ nữ và hòa bình.",
                )),
                HolidayArticle.Section("Ở Việt Nam", listOf(
                    "Ngày 8/3 được kỷ niệm ở Việt Nam qua nhiều thập kỷ. Ở cơ quan, trường học, đây là dịp tặng hoa, gửi lời cảm ơn tới chị em; ở nhà, là lúc con cái và người chồng chăm lo cho mẹ, cho vợ.",
                )),
                HolidayArticle.Section("Quà nào cho ấm", listOf(
                    "Một bó hoa là đẹp, nhưng nhận nấu bữa tối, đón con thay vợ hay ngồi nghe hết câu chuyện của mẹ đôi khi còn đáng quý hơn. Ở nơi làm việc, một lời cảm ơn cụ thể về việc chị em đã làm sẽ ấm hơn những lời chúc chung chung.",
                )),
            ),
            tone = "thân thiện", greetingLabel = "Lời chúc",
            send = true,
            greetings = listOf(
                HolidayArticle.Greeting("Mẹ", "Con chúc mẹ ngày 8/3 thật vui. Hôm nay mẹ nghỉ tay nhé, cơm nước để con lo. Cảm ơn mẹ bao nhiêu năm lúc nào cũng nghĩ cho cả nhà trước rồi mới đến mình."),
                HolidayArticle.Greeting("Vợ, người yêu", "Chúc em ngày 8/3 nhiều niềm vui. Cảm ơn em đã cùng anh vun vén cái nhà này. Tối nay anh nấu, em cứ ngồi xem phim, rửa bát cũng để anh."),
                HolidayArticle.Greeting("Đồng nghiệp", "Chúc các chị em trong phòng một ngày 8/3 thật vui, khỏe và rạng rỡ. Cảm ơn mọi người vì sự chu đáo đã giúp cả nhóm qua được bao nhiêu đợt việc gấp."),
                HolidayArticle.Greeting("Bạn bè", "Chúc bạn ngày 8/3 thật xinh, thật vui, được nghỉ ngơi và được chiều một chút. Hôm nào rảnh mình hẹn nhau đi cà phê nhé."),
            ),
            homeCard = true, homeLine = "Chúc mừng Ngày Quốc tế Phụ nữ 8/3",
            appLine = "Chúc các bà, các mẹ, các chị em một ngày 8/3 thật vui, được nghỉ tay và được quan tâm nhiều hơn.",
        ),
        HolidayArticle(
            key = "Ngày Thống nhất", title = "Ngày Giải phóng miền Nam, thống nhất đất nước", kicker = "30 tháng 4",
            lead = "Ngày 30/4/1975, Chiến dịch Hồ Chí Minh toàn thắng, miền Nam được giải phóng hoàn toàn, mở đường cho đất nước thống nhất.",
            sections = listOf(
                HolidayArticle.Section("Trưa 30/4/1975", listOf(
                    "Hiệp định Genève năm 1954 lấy vĩ tuyến 17 làm giới tuyến quân sự tạm thời, đất nước bị chia cắt hai miền. Hơn hai mươi năm sau, cuộc Tổng tiến công và nổi dậy mùa Xuân 1975 khép lại bằng Chiến dịch Hồ Chí Minh.",
                    "Trưa 30/4/1975, xe tăng quân giải phóng tiến vào Dinh Độc Lập, chính quyền Sài Gòn tuyên bố đầu hàng. Khoảng 11 giờ 30 phút, lá cờ giải phóng được cắm trên nóc Dinh. Tháng 7/1976, Quốc hội chung của cả nước đặt tên nước là Cộng hòa xã hội chủ nghĩa Việt Nam, hoàn thành thống nhất về mặt nhà nước.",
                )),
                HolidayArticle.Section("Kỳ nghỉ cuối tháng 4", listOf(
                    "Bộ luật Lao động 2019 gọi đây là Ngày Chiến thắng; người lao động được nghỉ 1 ngày hưởng nguyên lương. Vì liền với ngày 1/5 nên hai ngày lễ thường nối thành một kỳ nghỉ, có năm được hoán đổi ngày làm việc để nghỉ dài hơn.",
                )),
                HolidayArticle.Section("Bên mâm cơm", listOf(
                    "Nếu nhà có ông bà, cha mẹ từng sống qua những năm tháng ấy, một buổi ngồi nghe kể chuyện có khi nhớ lâu hơn nhiều trang sách. Nhiều gia đình treo cờ Tổ quốc, đưa con cháu đi thăm bảo tàng hay di tích lịch sử.",
                )),
            ),
            tone = "trang trọng", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = true, homeLine = "Kỷ niệm ngày đất nước thống nhất",
            appLine = "Ngày đất nước thống nhất, non sông liền một dải. Chúc nhà bạn kỳ nghỉ lễ đầm ấm, đi đâu cũng bình an.",
        ),
        HolidayArticle(
            key = "Quốc tế Lao động", title = "Ngày Quốc tế Lao động", kicker = "1 tháng 5",
            lead = "Ngày 1/5 là Ngày Quốc tế Lao động, dịp ghi nhận công sức của người lao động ở mọi ngành nghề.",
            sections = listOf(
                HolidayArticle.Section("Đòi ngày làm 8 giờ", listOf(
                    "Ngày 1/5/1886, công nhân ở Chicago (Mỹ) và nhiều thành phố khác bãi công, đòi ngày làm việc 8 giờ với khẩu hiệu “8 giờ làm việc, 8 giờ nghỉ ngơi, 8 giờ vui chơi”. Cuộc đấu tranh bị đàn áp nhưng để lại dấu ấn lớn trong phong trào công nhân.",
                    "Năm 1889, đại hội thành lập Quốc tế thứ hai họp ở Paris chọn ngày 1/5 làm ngày đấu tranh chung của công nhân các nước. Năm sau, ngày này được tổ chức ở nhiều nơi trên thế giới.",
                )),
                HolidayArticle.Section("Ở Việt Nam", listOf(
                    "Ngày 1/5/1930, công nhân, nông dân nhiều nơi ở Việt Nam lần đầu xuống đường kỷ niệm ngày này, dưới sự lãnh đạo của Đảng Cộng sản vừa ra đời. Ngày nay, theo Bộ luật Lao động 2019, người lao động được nghỉ 1 ngày hưởng nguyên lương vào ngày 1/5, thường nối liền với ngày 30/4.",
                )),
                HolidayArticle.Section("Nghỉ cho ra nghỉ", listOf(
                    "Nếu đi xa, nên đặt vé và chỗ ở sớm vì đây là dịp cao điểm. Nếu ở nhà, hãy tắt bớt thông báo công việc, ngủ đủ giấc, nấu một bữa ngon. Và đừng quên những người vẫn đi làm hôm ấy: y bác sĩ trực, công nhân vệ sinh, người giao hàng.",
                )),
            ),
            tone = "thân thiện", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = true, homeLine = "Chúc mừng Ngày Quốc tế Lao động",
            appLine = "Ngày của những người lao động. Chúc bạn kỳ nghỉ thật thoải mái, nạp lại sức cho chặng tới.",
        ),
        HolidayArticle(
            key = "Ngày của Mẹ", title = "Ngày của Mẹ", kicker = "Chủ nhật thứ hai của tháng 5",
            lead = "Ngày của Mẹ rơi vào Chủ nhật thứ hai của tháng 5, là dịp con cái cảm ơn mẹ và những người đã chăm sóc, nuôi nấng mình.",
            sections = listOf(
                HolidayArticle.Section("Những bông cẩm chướng trắng", listOf(
                    "Ngày này bắt nguồn từ Mỹ. Tháng 5/1908, bà Anna Jarvis tổ chức buổi lễ tưởng nhớ mẹ mình tại một nhà thờ ở Grafton, bang West Virginia, kèm những bông cẩm chướng trắng, loài hoa mẹ bà yêu thích. Sau nhiều năm bà vận động, ngày 9/5/1914, Tổng thống Woodrow Wilson ra tuyên bố lấy Chủ nhật thứ hai của tháng 5 làm Ngày của Mẹ.",
                    "Điều thú vị là về sau, chính bà Jarvis lại lên tiếng phản đối việc ngày này bị thương mại hóa bằng thiệp in sẵn và quà đắt tiền.",
                )),
                HolidayArticle.Section("Ở Việt Nam", listOf(
                    "Đây không phải ngày lễ chính thức ở Việt Nam, nhưng ngày càng nhiều gia đình quan tâm. Người Việt vốn trọng chữ hiếu, tình mẹ có sẵn trong ca dao, lời ru. Ngày của Mẹ chỉ thêm một cái cớ để nói ra điều vẫn để trong lòng.",
                )),
                HolidayArticle.Section("Món quà vừa vặn", listOf(
                    "Một cuộc gọi dài hơn mọi khi, một bữa cơm con tự nấu, hay một lần đưa mẹ đi khám sức khỏe định kỳ đều thiết thực. Nếu mẹ đã đi xa, có thể thắp nén hương, nấu món mẹ thích và kể cho con cháu nghe về bà.",
                )),
            ),
            tone = "ấm áp", greetingLabel = "Lời chúc",
            send = true,
            greetings = listOf(
                HolidayArticle.Greeting("Mẹ", "Con chúc mẹ luôn khỏe và vui. Cảm ơn mẹ vì những bữa cơm, những đêm thức canh con ốm, cả những lời dặn mà ngày bé con thấy phiền. Giờ con hiểu rồi, con thương mẹ nhiều."),
                HolidayArticle.Greeting("Mẹ", "Mẹ ơi, hôm nay là Ngày của Mẹ. Con ở xa không về được, tối nay con gọi video nói chuyện thật lâu nhé. Mẹ nhớ ăn uống đầy đủ, đừng để dành đồ ngon cho con nữa."),
                HolidayArticle.Greeting("Mẹ chồng", "Con chúc mẹ một Ngày của Mẹ thật vui. Cảm ơn mẹ đã thương con như con gái trong nhà và trông các cháu cho chúng con đi làm. Cuối tuần con đưa mẹ đi ăn món mẹ thích nhé."),
            ),
            homeCard = true, homeLine = "Gửi mẹ một lời thương",
            appLine = "Hôm nay là ngày dành cho mẹ. Một cuộc gọi hay một bữa cơm cùng mẹ là món quà mẹ thích nhất.",
        ),
        HolidayArticle(
            key = "Quốc tế Thiếu nhi", title = "Ngày Quốc tế Thiếu nhi", kicker = "1 tháng 6",
            lead = "Ngày 1/6 là Ngày Quốc tế Thiếu nhi, dịp người lớn dành nhiều quan tâm hơn cho trẻ em và quyền được lớn lên an toàn, vui vẻ của các em.",
            sections = listOf(
                HolidayArticle.Section("Sau chiến tranh", listOf(
                    "Chiến tranh thế giới thứ hai để lại rất nhiều trẻ em mồ côi, đói khổ. Tháng 11/1949, tại Moskva, Liên đoàn Phụ nữ Dân chủ Quốc tế quyết định lấy ngày 1/6 hằng năm làm ngày quốc tế bảo vệ thiếu nhi. Ngày 1/6/1950, ngày này được tổ chức lần đầu ở nhiều nước.",
                    "Có một chi tiết thú vị: Liên Hợp Quốc lại chọn ngày 20/11 làm Ngày Trẻ em Thế giới. Còn ở Việt Nam, 1/6 từ lâu đã là ngày hội quen thuộc của thiếu nhi ở trường học và khu phố.",
                )),
                HolidayArticle.Section("Đầu mùa hè", listOf(
                    "Ngày 1/6 thường rơi vào lúc học sinh bắt đầu nghỉ hè, nên nhiều nơi tổ chức vui chơi, văn nghệ, tặng quà. Sau niềm vui ấy là lời nhắc người lớn về việc chăm sóc, lắng nghe và giữ an toàn cho trẻ.",
                )),
                HolidayArticle.Section("Chơi cùng con", listOf(
                    "Thay vì chỉ mua đồ chơi, hãy để con chọn một hoạt động cho cả nhà: đi công viên, làm bánh, xếp hình, hay chơi với con một buổi không điện thoại. Đầu hè cũng là lúc hợp để cho trẻ học bơi và dặn con không chơi gần ao hồ khi vắng người lớn.",
                )),
            ),
            tone = "vui tươi", greetingLabel = "Lời chúc",
            send = true,
            greetings = listOf(
                HolidayArticle.Greeting("Con", "Chúc con yêu ngày 1/6 thật vui, ăn ngon, chơi nhiều và ngủ thật say. Bố mẹ chỉ mong con lớn lên khỏe mạnh, tự tin và lúc nào cũng cười giòn như bây giờ."),
                HolidayArticle.Greeting("Các bé", "Chúc các bạn nhỏ một ngày Quốc tế Thiếu nhi có thật nhiều bánh kẹo, trò chơi và tiếng cười. Hè này nhớ đội mũ khi ra nắng và chỉ xuống nước khi có người lớn đi cùng nhé."),
                HolidayArticle.Greeting("Bạn bè", "Gửi đứa trẻ vẫn còn trốn trong mỗi người lớn: hôm nay cứ ăn kem, xem hoạt hình, cười thật to. Chúc bạn một ngày 1/6 vui như hồi còn đeo khăn quàng đỏ."),
            ),
            homeCard = true, homeLine = "Chúc mừng Ngày Quốc tế Thiếu nhi",
            appLine = "Chúc các bạn nhỏ một ngày Quốc tế Thiếu nhi thật vui, nhiều quà, nhiều tiếng cười.",
        ),
        HolidayArticle(
            key = "Ngày của Cha", title = "Ngày của Cha", kicker = "Chủ nhật thứ ba của tháng 6",
            lead = "Ngày của Cha rơi vào Chủ nhật thứ ba của tháng 6, là dịp cảm ơn cha, người thường lặng lẽ gánh vác và ít khi nói ra tình thương.",
            sections = listOf(
                HolidayArticle.Section("Suýt nữa là ngày 5/6", listOf(
                    "Ngày này khởi nguồn từ Mỹ. Bà Sonora Smart Dodd lớn lên trong vòng tay người cha một mình nuôi sáu đứa con. Bà vận động để có một ngày tôn vinh người cha, và buổi lễ đầu tiên diễn ra ở Spokane, bang Washington, ngày 19/6/1910.",
                    "Bà muốn chọn ngày 5/6, sinh nhật cha mình, nhưng các mục sư địa phương chọn Chủ nhật thứ ba của tháng 6. Năm 1972, Tổng thống Richard Nixon ký luật đưa ngày này thành ngày lễ cố định trên toàn nước Mỹ.",
                )),
                HolidayArticle.Section("Ở Việt Nam", listOf(
                    "Đây không phải ngày lễ chính thức ở Việt Nam nhưng đã quen với nhiều gia đình. Nhiều ông bố Việt thương con bằng việc làm hơn lời nói: sửa chiếc xe, đưa đón con đi học, lo những chuyện con không nhìn thấy. Ngày của Cha là dịp con nói lời cảm ơn trước.",
                )),
                HolidayArticle.Section("Ngồi cạnh bố", listOf(
                    "Rủ bố làm một việc bố thích: đi câu, đánh cờ, xem bóng đá hay pha ấm trà buổi sáng. Quà có thể rất giản dị, như đôi giày đi bộ, chiếc áo mới, hay một lần đưa bố đi khám sức khỏe. Quý nhất vẫn là thời gian ở bên nhau.",
                )),
            ),
            tone = "ấm áp", greetingLabel = "Lời chúc",
            send = true,
            greetings = listOf(
                HolidayArticle.Greeting("Bố", "Con chúc bố luôn khỏe. Có nhiều điều con chưa bao giờ nói được, như chuyện bố đã âm thầm gánh bao nhiêu thứ để con được đi học. Con biết hết, và con thương bố lắm."),
                HolidayArticle.Greeting("Bố", "Ngày của Cha, con chỉ mong bố bớt lo, ngủ ngon hơn và có thời gian cho mấy chậu cây của bố. Cuối tuần này con về, hai bố con mình làm ván cờ nhé."),
                HolidayArticle.Greeting("Chồng", "Gửi anh nhân Ngày của Cha: cảm ơn anh vì những sáng đưa con đi học, những tối ngồi kèm con làm bài. Các con may mắn có bố như anh, và em cũng vậy."),
            ),
            homeCard = true, homeLine = "Gửi bố một lời cảm ơn",
            appLine = "Hôm nay là ngày dành cho bố. Có điều gì chưa kịp nói với bố, hôm nay là dịp tốt để nói.",
        ),
        HolidayArticle(
            key = "Thương binh Liệt sĩ", title = "Ngày Thương binh – Liệt sĩ", kicker = "27 tháng 7",
            lead = "Ngày 27/7 là Ngày Thương binh – Liệt sĩ, còn gọi là Ngày Tổ quốc tri ân, dịp cả nước tưởng nhớ những người đã hy sinh vì Tổ quốc và tri ân thương binh, gia đình liệt sĩ, người có công với cách mạng.",
            sections = listOf(
                HolidayArticle.Section("Chiếc áo lụa năm 1947", listOf(
                    "Tháng 6/1947, giữa kháng chiến chống thực dân Pháp, Chủ tịch Hồ Chí Minh đề nghị chọn một ngày trong năm làm Ngày Thương binh. Ngày 27/7/1947, lễ kỷ niệm đầu tiên được tổ chức ở Đại Từ, Thái Nguyên. Trong thư gửi ban tổ chức, Người góp một chiếc áo lụa, một tháng lương và một bữa ăn của mình cùng nhân viên Phủ Chủ tịch.",
                    "Từ tháng 7/1955, ngày này được gọi là Ngày Thương binh – Liệt sĩ, để ghi nhận cả những người đã hy sinh.",
                )),
                HolidayArticle.Section("Thành ngày nghỉ lễ", listOf(
                    "Quốc hội đã thông qua luật sửa đổi Bộ luật Lao động, bổ sung ngày 27/7 vào các ngày nghỉ lễ hưởng nguyên lương. Quy định áp dụng từ khi luật có hiệu lực, để mỗi gia đình có trọn một ngày thắp hương, thăm hỏi người có công.",
                )),
                HolidayArticle.Section("Uống nước nhớ nguồn", listOf(
                    "Vào dịp này, nghĩa trang liệt sĩ khắp nơi sáng nến, gia đình chính sách được thăm hỏi. Công việc tìm kiếm, quy tập hài cốt liệt sĩ vẫn đang tiếp tục, và nhiều gia đình vẫn chờ tin người thân.",
                )),
                HolidayArticle.Section("Một nén hương", listOf(
                    "Cả nhà có thể đến nghĩa trang liệt sĩ gần nơi ở thắp nén hương, hoặc dự lễ thắp nến tri ân mà nhiều địa phương tổ chức vào tối 26/7. Nếu trong họ hàng, khu phố có thương binh hay thân nhân liệt sĩ, một lần ghé thăm và ngồi nghe chuyện cũ là cách tri ân gần gũi nhất.",
                )),
            ),
            tone = "trang trọng", greetingLabel = "Lời tri ân",
            send = false,
            greetings = listOf(
            ),
            homeCard = true, homeLine = "Tri ân các anh hùng liệt sĩ",
            appLine = "Ngày tưởng nhớ những người đã ngã xuống vì độc lập, tự do của Tổ quốc, và tri ân các thương binh, gia đình liệt sĩ.",
        ),
        HolidayArticle(
            key = "Quốc khánh", title = "Ngày Quốc khánh", kicker = "2 tháng 9",
            lead = "Ngày 2/9 là Ngày Quốc khánh nước Cộng hòa xã hội chủ nghĩa Việt Nam, kỷ niệm ngày Chủ tịch Hồ Chí Minh đọc bản Tuyên ngôn Độc lập năm 1945.",
            sections = listOf(
                HolidayArticle.Section("Chiều 2/9/1945", listOf(
                    "Sau thắng lợi của Cách mạng Tháng Tám, chiều 2/9/1945, tại Quảng trường Ba Đình (Hà Nội), Chủ tịch Hồ Chí Minh đọc bản Tuyên ngôn Độc lập, khai sinh nước Việt Nam Dân chủ Cộng hòa. Đang đọc, Người dừng lại hỏi đồng bào có nghe rõ không, và cả quảng trường đồng thanh đáp lại.",
                    "Bản Tuyên ngôn mở đầu bằng việc dẫn Tuyên ngôn Độc lập năm 1776 của Mỹ về quyền bình đẳng, quyền sống, quyền tự do và mưu cầu hạnh phúc. Năm 1976, tên nước đổi thành Cộng hòa xã hội chủ nghĩa Việt Nam, ngày 2/9 tiếp tục là Ngày Quốc khánh.",
                )),
                HolidayArticle.Section("Hai ngày nghỉ", listOf(
                    "Từ năm 2021, theo Bộ luật Lao động 2019, người lao động được nghỉ 2 ngày hưởng nguyên lương dịp Quốc khánh: ngày 2/9 và một ngày liền kề trước hoặc sau. Thủ tướng Chính phủ quyết định ngày nghỉ cụ thể mỗi năm.",
                )),
                HolidayArticle.Section("Cờ đỏ trước cửa", listOf(
                    "Nhiều gia đình treo cờ từ hôm trước, cùng xem lễ chào cờ hay chương trình nghệ thuật trên truyền hình. Có thể đọc cho trẻ nghe đoạn mở đầu bản Tuyên ngôn, hoặc đưa các em tới bảo tàng, di tích. Kỳ nghỉ là cao điểm du lịch, nên đặt chỗ sớm.",
                )),
            ),
            tone = "trang trọng", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = true, homeLine = "Chúc mừng Quốc khánh 2/9",
            appLine = "Ngày Chủ tịch Hồ Chí Minh đọc Tuyên ngôn Độc lập, khai sinh nước Việt Nam mới. Chúc nhà bạn một ngày Quốc khánh bình an, đầm ấm.",
        ),
        HolidayArticle(
            key = "Phụ nữ Việt Nam", title = "Ngày Phụ nữ Việt Nam", kicker = "20 tháng 10",
            lead = "Ngày 20/10 là Ngày Phụ nữ Việt Nam, gắn với ngày thành lập Hội Liên hiệp Phụ nữ Việt Nam, dịp tôn vinh phụ nữ trong gia đình lẫn ngoài xã hội.",
            sections = listOf(
                HolidayArticle.Section("Từ năm 1930", listOf(
                    "Ngày 20/10/1930, Hội Phụ nữ phản đế Việt Nam ra đời, là tổ chức tiền thân của Hội Liên hiệp Phụ nữ Việt Nam. Qua các thời kỳ, Hội mang nhiều tên gọi khác nhau nhưng vẫn là nơi tập hợp phụ nữ và lên tiếng cho quyền lợi của họ.",
                    "Ít người biết rằng dù đã được kỷ niệm từ lâu, phải đến năm 2010, Ban Bí thư Trung ương Đảng mới có thông báo chính thức đồng ý lấy ngày 20/10 hằng năm làm Ngày Phụ nữ Việt Nam.",
                )),
                HolidayArticle.Section("Khác gì 8/3", listOf(
                    "Ngày 8/3 mang tính quốc tế, còn 20/10 là ngày riêng của phụ nữ Việt Nam. Từ Hai Bà Trưng, Bà Triệu đến những người mẹ, người chị trong kháng chiến và trong đời thường, phụ nữ Việt hiện lên đảm đang và bền bỉ.",
                )),
                HolidayArticle.Section("Quà có dấu ấn", listOf(
                    "Một tấm thiệp viết tay, cuốn sách người ấy nhắc mãi, hay một ngày không phải đụng tay vào việc nhà thường được nhớ lâu hơn quà đắt tiền. Với chị em nơi làm việc, một lời cảm ơn rõ ràng về việc cụ thể họ đã giúp là món quà dễ chịu nhất.",
                )),
            ),
            tone = "thân thiện", greetingLabel = "Lời chúc",
            send = true,
            greetings = listOf(
                HolidayArticle.Greeting("Mẹ", "Nhân ngày 20/10, con chúc mẹ luôn khỏe, vui và bớt lo cho tụi con đi một chút. Cảm ơn mẹ đã dành cả thanh xuân để vun vén cho cái nhà này."),
                HolidayArticle.Greeting("Vợ", "Chúc vợ yêu ngày Phụ nữ Việt Nam thật vui. Cảm ơn em đã kiên nhẫn với anh và giữ cho căn nhà lúc nào cũng ấm. Hôm nay việc nhà anh nhận hết, em chỉ việc nghỉ."),
                HolidayArticle.Greeting("Đồng nghiệp", "Chúc các chị, các em trong phòng ngày 20/10 thật rạng rỡ. Cảm ơn mọi người đã luôn đỡ đần nhau những lúc việc dồn, và giữ cho cả nhóm không khí dễ chịu như bây giờ."),
            ),
            homeCard = true, homeLine = "Chúc mừng Ngày Phụ nữ Việt Nam",
            appLine = "Chúc các bà, các mẹ, các chị em một ngày Phụ nữ Việt Nam rạng rỡ, được yêu thương và trân trọng.",
        ),
        HolidayArticle(
            key = "Nhà giáo Việt Nam", title = "Ngày Nhà giáo Việt Nam", kicker = "20 tháng 11",
            lead = "Ngày 20/11 là Ngày Nhà giáo Việt Nam, dịp học trò và phụ huynh cảm ơn những người đã dạy mình biết chữ, biết nghĩ, biết sống.",
            sections = listOf(
                HolidayArticle.Section("Từ một bản hiến chương", listOf(
                    "Ngày 20/11 bắt nguồn từ Hiến chương các nhà giáo do Liên hiệp quốc tế các công đoàn giáo dục (FISE) xây dựng. Tháng 8/1957, hội nghị của FISE ở Warszawa (Ba Lan) chọn ngày 20/11 làm Ngày Quốc tế Hiến chương các nhà giáo; Công đoàn Giáo dục Việt Nam có mặt tại hội nghị.",
                    "Ngày 20/11/1958, ngày này lần đầu được kỷ niệm ở miền Bắc, rồi lan dần tới các vùng giải phóng ở miền Nam. Tháng 9/1982, Hội đồng Bộ trưởng ban hành Quyết định 167-HĐBT, lấy ngày 20/11 hằng năm làm Ngày Nhà giáo Việt Nam.",
                )),
                HolidayArticle.Section("Tôn sư trọng đạo", listOf(
                    "Câu “Không thầy đố mày làm nên” ai cũng thuộc từ bé. Ngày 20/11 dành cho thầy cô đang đứng lớp, cho cả những thầy cô đã nghỉ hưu và bất kỳ ai từng dẫn dắt mình trong học tập lẫn cuộc sống.",
                )),
                HolidayArticle.Section("Món quà nhỏ", listOf(
                    "Phụ huynh có thể cùng con viết tấm thiệp, kể một điều cụ thể con học được từ cô. Học trò cũ có thể gọi điện, nhắn tin hay ghé thăm thầy cô năm xưa. Nghe học trò kể vẫn còn nhớ một bài giảng cũ thường làm thầy cô vui hơn mọi món quà.",
                )),
            ),
            tone = "thân thiện", greetingLabel = "Lời chúc",
            send = true,
            greetings = listOf(
                HolidayArticle.Greeting("Thầy cô đang dạy", "Em chúc cô ngày 20/11 thật vui và thật khỏe. Cảm ơn cô đã kiên nhẫn giảng lại cho em những bài em chưa hiểu, và chưa bao giờ làm em ngại giơ tay hỏi."),
                HolidayArticle.Greeting("Cô giáo của con", "Nhân ngày Nhà giáo Việt Nam, gia đình xin cảm ơn cô đã tận tình dạy dỗ và để ý từng chút đến cháu. Từ ngày học cô, cháu về hay kể chuyện lớp hơn hẳn. Chúc cô mạnh khỏe, vững vàng với nghề."),
                HolidayArticle.Greeting("Thầy cô cũ", "Thầy ơi, đã nhiều năm rời trường mà em vẫn nhớ câu thầy dặn trước kỳ thi cuối cấp. Nhân ngày 20/11, em kính chúc thầy khỏe mạnh, an vui bên gia đình."),
            ),
            homeCard = true, homeLine = "Chúc mừng Ngày Nhà giáo Việt Nam",
            appLine = "Kính chúc các thầy cô một ngày thật nhiều niềm vui, mạnh khỏe và vững vàng với nghề.",
        ),
        HolidayArticle(
            key = "Văn hóa Việt Nam", title = "Ngày Văn hóa Việt Nam", kicker = "24 tháng 11",
            lead = "Ngày 24/11 là Ngày Văn hóa Việt Nam, nay là ngày nghỉ lễ hưởng nguyên lương, dịp cả nhà cùng tìm lại những nét đẹp văn hóa Việt.",
            sections = listOf(
                HolidayArticle.Section("Văn hóa soi đường", listOf(
                    "Ngày 24/11/1946, Hội nghị Văn hóa toàn quốc lần thứ nhất khai mạc tại Hà Nội. Tại hội nghị, Chủ tịch Hồ Chí Minh nói: “Văn hóa phải soi đường cho quốc dân đi”.",
                    "Lấy mốc ngày đó, 24/11 hằng năm được chọn làm Ngày Văn hóa Việt Nam. Quốc hội đã ra nghị quyết đưa ngày này thành ngày nghỉ lễ: người lao động được nghỉ một ngày, hưởng nguyên lương.",
                )),
                HolidayArticle.Section("Một ngày cho văn hóa nhà mình", listOf(
                    "Có thể đưa con tới bảo tàng, đình làng, phố cổ; nghe một buổi chèo, ca trù, quan họ; hay đơn giản là cùng nấu một món quê, giở album ảnh cũ để ông bà kể chuyện ngày xưa.",
                    "Văn hóa không chỉ ở lễ hội lớn. Lời chào hỏi, bữa cơm gia đình, cách nhớ ngày giỗ, giữ nếp nhà cũng là văn hóa, và là thứ con cháu học được rõ nhất từ người lớn.",
                )),
            ),
            tone = "thân thiện", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = true, homeLine = "Chúc mừng Ngày Văn hóa Việt Nam",
            appLine = "Hôm nay là Ngày Văn hóa Việt Nam. Chúc nhà bạn một ngày nghỉ thong thả, có bữa cơm quê và chuyện xưa của ông bà.",
        ),
        HolidayArticle(
            key = "Quân đội Nhân dân Việt Nam", title = "Ngày thành lập Quân đội nhân dân Việt Nam", kicker = "22 tháng 12",
            lead = "Ngày 22/12 là ngày thành lập Quân đội nhân dân Việt Nam và cũng là Ngày hội Quốc phòng toàn dân, dịp tri ân những người lính và cựu chiến binh.",
            sections = listOf(
                HolidayArticle.Section("Ba mươi tư người đầu tiên", listOf(
                    "Ngày 22/12/1944, theo chỉ thị của lãnh tụ Hồ Chí Minh, Đội Việt Nam Tuyên truyền Giải phóng quân được thành lập tại khu rừng Trần Hưng Đạo, châu Nguyên Bình, tỉnh Cao Bằng. Đồng chí Võ Nguyên Giáp được giao tổ chức và lãnh đạo đội; đội trưởng là Hoàng Sâm, chính trị viên là Xích Thắng.",
                    "Đội chỉ có 34 người, vũ khí còn thô sơ. Vậy mà chỉ vài ngày sau lễ thành lập, đội đã đánh thắng hai trận đầu tiên ở Phai Khắt và Nà Ngần. Năm 1989, Ban Bí thư chọn ngày 22/12 đồng thời làm Ngày hội Quốc phòng toàn dân.",
                )),
                HolidayArticle.Section("Bộ đội Cụ Hồ", listOf(
                    "Cái tên ấy gắn với sự giản dị, kỷ luật và gần dân. Thời bình, người lính vẫn ở biên giới, hải đảo, và thường có mặt sớm nhất khi bà con gặp bão lũ, sạt lở.",
                )),
                HolidayArticle.Section("Nghe ông kể chuyện", listOf(
                    "Nếu trong nhà có ông, có bố từng đi bộ đội, hãy dành một buổi nghe kể chuyện thời quân ngũ, xem lại tấm ảnh cũ hay món kỷ vật còn giữ. Trẻ nhỏ có thể làm thiệp tặng chú bộ đội, hoặc cùng bố mẹ thăm bảo tàng, di tích ở địa phương.",
                )),
            ),
            tone = "trang trọng", greetingLabel = "Lời chúc",
            send = false,
            greetings = listOf(
            ),
            homeCard = true, homeLine = "Mừng ngày thành lập Quân đội nhân dân Việt Nam",
            appLine = "Ngày thành lập Quân đội nhân dân Việt Nam. Kính chúc các cựu chiến binh và những người lính đang làm nhiệm vụ luôn mạnh khỏe.",
        ),
        HolidayArticle(
            key = "Lễ Giáng sinh", title = "Lễ Giáng sinh", kicker = "Đêm 24 và ngày 25 tháng 12",
            lead = "Lễ Giáng sinh mừng ngày Chúa Giê-su ra đời, là lễ trọng của người theo Kitô giáo và đã thành dịp vui chung của nhiều người Việt.",
            sections = listOf(
                HolidayArticle.Section("Ngày 25/12 từ đâu mà có", listOf(
                    "Kinh Thánh không ghi ngày sinh của Chúa Giê-su. Tài liệu sớm nhất còn lại ghi ngày 25/12 là ngày Chúa Giáng sinh nằm trong một bộ lịch soạn ở Rome năm 354. Từ đó, tập quán mừng lễ vào ngày này lan dần khắp thế giới Kitô giáo. Đêm 24/12, các nhà thờ cử hành Thánh lễ đêm để mừng Chúa ra đời.",
                )),
                HolidayArticle.Section("Phố xá mùa Noel", listOf(
                    "Ở nhiều thành phố, từ vài tuần trước lễ đã thấy cây thông, hang đá và đèn trang trí. Đêm 24/12, quanh các nhà thờ lớn rất đông người đi lễ, dạo phố, chụp ảnh. Giáng sinh không phải ngày nghỉ lễ theo Bộ luật Lao động, nên nhiều người vẫn đi làm, đi học như thường.",
                )),
                HolidayArticle.Section("Cho cả nhà", listOf(
                    "Cả nhà có thể trang trí một cây thông nhỏ, nướng bánh quy hoặc gói quà cho nhau. Trẻ con rất thích viết thư cho ông già Noel. Nếu ra phố đêm 24/12, nên đi sớm, giữ trẻ sát bên và tránh những tuyến đường hay ùn tắc.",
                )),
            ),
            tone = "vui tươi", greetingLabel = "Lời chúc",
            send = true,
            greetings = listOf(
                HolidayArticle.Greeting("Bạn bè", "Giáng sinh an lành nhé. Chúc bạn và gia đình một mùa Noel ấm áp, có đèn lấp lánh, có bánh ngọt và có người thương ngồi cạnh."),
                HolidayArticle.Greeting("Bạn bè", "Ông già Noel nhờ mình nhắn: năm nay bạn đã cố gắng nhiều rồi, phần quà là một kỳ nghỉ thật ngon giấc. Chúc bạn Giáng sinh ngọt như ly cacao nóng giữa đêm đông."),
                HolidayArticle.Greeting("Ông bà, bố mẹ", "Con chúc ông bà, bố mẹ Giáng sinh vui vẻ. Tối nay cả nhà mình cùng tụi nhỏ trang trí cây thông nhé, năm nay con mua thêm dây đèn rồi."),
            ),
            homeCard = true, homeLine = "Chúc mừng Giáng sinh an lành",
            appLine = "Chúc bạn và gia đình một mùa Giáng sinh an lành, ấm áp bên những người thân yêu.",
        ),
    ).associateBy { it.key }
}
