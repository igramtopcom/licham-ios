package com.rvn.licham.core.events

/**
 * Bài viết ngắn và lời chúc cho một ngày lễ (offline, viết mới cho bản native; không lấy từ server như bản 2.x).
 * [monthLines] chỉ có ở hai mục chung "ram" và "mung1": một câu riêng cho từng tháng âm (1..12).
 * Lời chúc và lời của app ngày Tết có thể chứa {nam_am}, thay bằng tên năm âm (vd. "Đinh Mùi") qua [HolidayText].
 *
 * Chủ sản phẩm 24/11/2026: chỉ ngày người ta thật sự nhắn nhau ([send]) mới có lời chúc soạn sẵn, xếp theo người nhận;
 * ngày khác chỉ giới thiệu ý nghĩa. Thẻ trang chủ nói bằng lời của app ([appLine]), không hiện lời "con chúc mẹ".
 */
data class HolidayArticle(
    val key: String,
    val title: String,
    val kicker: String,
    val lead: String,
    val sections: List<Section>,
    /** "trang trọng" | "ấm áp" | "vui tươi" | "thân thiện". */
    val tone: String,
    val greetingLabel: String,
    /** Có lời chúc soạn sẵn để gửi đi. */
    val send: Boolean,
    /** Lời chúc theo người nhận; rỗng khi không [send]. */
    val greetings: List<Greeting>,
    /** Có thẻ chúc mừng trên trang chủ đúng ngày. */
    val homeCard: Boolean,
    val homeLine: String,
    /** Câu của app trên thẻ trang chủ (chúc chung hoặc nói ý nghĩa ngày). */
    val appLine: String = "",
    val monthLines: Map<Int, String> = emptyMap(),
) {
    data class Section(val heading: String, val paragraphs: List<String>)

    /** [to]: nhãn người nhận ("Bố mẹ", "Thầy cô cũ"…); nhiều lời có thể chung một nhãn. */
    data class Greeting(val to: String, val text: String)
}

object HolidayText {
    /** Khóa bài viết của một ngày lễ: Rằm, Mùng 1 hằng tháng dùng chung một bài. */
    fun keyOf(h: Holiday): String = when (h.kind) {
        Holiday.Kind.RAM -> "ram"
        Holiday.Kind.MUNG_MOT -> "mung1"
        else -> h.name
    }

    fun of(key: String): HolidayArticle? = HolidayTextData.ALL[key]

    fun of(h: Holiday): HolidayArticle? = of(keyOf(h))

    val keys: Set<String> get() = HolidayTextData.ALL.keys

    /** Lời chúc đã thay {nam_am}. */
    fun greetings(a: HolidayArticle, lunarYearName: String): List<HolidayArticle.Greeting> =
        a.greetings.map { it.copy(text = it.text.replace("{nam_am}", lunarYearName)) }

    /** Lời của app trên thẻ trang chủ, đã thay {nam_am}. */
    fun appLine(a: HolidayArticle, lunarYearName: String): String = a.appLine.replace("{nam_am}", lunarYearName)
}
