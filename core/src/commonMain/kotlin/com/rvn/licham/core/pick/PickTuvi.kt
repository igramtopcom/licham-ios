package com.rvn.licham.core.pick

/**
 * Bản thay thế PickTuvi cho repo công khai (không có gói tuvi): chưa xét thiên khắc địa xung, lưu ý năm làm nhà, tuổi mượn.
 * Giữ cùng chữ ký với core/pick/PickTuvi.kt của licham-native.
 */
object PickTuvi {
    const val THIEN_KHAC = "thiên khắc địa xung"

    fun heavyClash(birthYear: Int, lunarYear: Int): Boolean = false

    fun notes(birthYear: Int, lunarYear: Int, female: Boolean): List<String> = emptyList()

    fun houseLight(notes: List<String>): String = ""

    fun borrowers(ownerYear: Int, lunarYear: Int): List<BorrowHint> = emptyList()
}

data class BorrowHint(val year: Int, val label: String, val nextOk: Boolean, val nextYear: Int)
