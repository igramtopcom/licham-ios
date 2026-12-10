package com.rvn.licham.core.pick

import com.rvn.licham.core.tuvi.HouseRule
import com.rvn.licham.core.tuvi.HouseYears
import com.rvn.licham.core.tuvi.YearlyText

/**
 * Cầu nối Xem ngày tốt với gói tuvi (luật đứng tên làm nhà, tuổi mượn). Repo công khai cho CI iOS không có gói tuvi:
 * tools/ios/export-public.sh thay tệp này bằng tools/ios/stubs/PickTuvi.kt (không xét thiên khắc địa xung, lưu ý năm, tuổi mượn).
 * Thêm hàm ở đây thì thêm cùng chữ ký vào bản thay thế.
 */
object PickTuvi {
    const val THIEN_KHAC = HouseRule.THIEN_KHAC

    fun heavyClash(birthYear: Int, lunarYear: Int): Boolean = HouseRule.heavyClash(birthYear, lunarYear)

    fun notes(birthYear: Int, lunarYear: Int, female: Boolean): List<String> = HouseRule.notes(birthYear, lunarYear, female)

    fun houseLight(notes: List<String>): String = YearlyText.houseLight(notes)

    /** Tuổi mượn đứng lễ làm nhà năm [lunarYear] cho gia chủ [ownerYear]. */
    fun borrowers(ownerYear: Int, lunarYear: Int): List<BorrowHint> =
        HouseYears.borrowers(ownerYear, lunarYear).map { BorrowHint(it.year, it.label, it.nextOk, it.nextYear) }
}

/** Một tuổi mượn, phần Xem ngày tốt cần (HouseYears.Borrower ở gói tuvi). */
data class BorrowHint(val year: Int, val label: String, val nextOk: Boolean, val nextYear: Int)
