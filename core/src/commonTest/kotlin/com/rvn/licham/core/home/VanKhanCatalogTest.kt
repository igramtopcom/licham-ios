package com.rvn.licham.core.home

import com.rvn.licham.core.calendar.LunarCalendar
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** Chạy cả trên iOS (Kotlin/Native): tìm bỏ dấu, nhóm, lễ sắp tới với dữ liệu nhỏ. */
class VanKhanCatalogTest {
    private val json = """
        [
          {"id":"a","title":"Văn khấn Gia tiên ngày Rằm","short":"Gia tiên ngày Rằm","sub":"Cúng tổ tiên","kw":"ram","cats":["gia"],"popular":true,"monthly":15},
          {"id":"b","title":"Văn khấn Thần linh ngày Rằm","short":"Thần linh ngày Rằm","sub":"","kw":"","cats":["gia"],"popular":false,"monthly":15},
          {"id":"c","title":"Văn khấn nhập trạch","short":"Nhập trạch","sub":"Về nhà mới","kw":"nha moi","cats":["nha"],"popular":true,"yearly":null}
        ]
    """.trimIndent()

    @Test
    fun foldAndSearch() {
        VanKhanCatalog.install(json)
        assertEquals("nhap trach dong tho", VanKhanCatalog.fold("Nhập   Trạch Động thổ"))
        assertEquals(listOf("c"), VanKhanCatalog.search("nhập trạch").map { it.id })
        assertEquals(listOf("c"), VanKhanCatalog.search("nha moi").map { it.id })
        assertEquals(listOf("b", "a"), VanKhanCatalog.search("rằm").map { it.id })
        assertTrue(VanKhanCatalog.search("xyz").isEmpty())
        assertEquals("Nhập trạch", VanKhanCatalog.entry("c")!!.name)
    }

    @Test
    fun groupsAndUpcoming() {
        VanKhanCatalog.install(json)
        assertEquals(listOf("b", "a"), VanKhanCatalog.inCategory("gia").map { it.id })
        assertEquals(2, VanKhanCatalog.cats().first { it.key == "gia" }.count)
        val t = LunarCalendar.jdFromDate(9, 12, 2026)
        val up = VanKhanCatalog.upcoming(t, emptyList(), 21, 3)
        assertEquals(1, up.size)
        assertTrue(up[0].label.startsWith("Rằm tháng"))
        assertTrue(up[0].ordered)
    }
}
