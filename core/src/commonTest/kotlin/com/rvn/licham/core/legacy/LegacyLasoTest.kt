package com.rvn.licham.core.legacy

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** Lá số và gói lá số của app Flutter 2.x trên iOS: cùng luật với Android LaSoStore.legacyRecord, LegacyPremium. */
class LegacyLasoTest {
    private val L = LegacyIos

    @Test fun solarDateWithZoneShiftsToVietnam() {
        // 0 giờ 15/4/1990 giờ Việt Nam lưu theo UTC là 17 giờ ngày 14.
        assertEquals(Triple(1990, 4, 15), L.lasoSolar("1990-04-14T17:00:00.000Z"))
        assertEquals(Triple(1990, 4, 14), L.lasoSolar("1990-04-14T16:59:00.000Z"))
        assertEquals(Triple(1990, 4, 14), L.lasoSolar("1990-04-14T00:00:00.000"))
        assertEquals(Triple(1990, 4, 14), L.lasoSolar("1990-04-14T23:30:00+07:00"))
        assertEquals(Triple(2000, 1, 1), L.lasoSolar("1999-12-31T20:00:00Z"))
        assertEquals(null, L.lasoSolar("abc"))
    }

    @Test fun listReadsStringOrArrayAndSkipsEmpty() {
        val item = """{"ho_ten":"An","gioi_tinh":"Nam","ngay_sinh":"1990-04-15T00:00:00.000","gio_sinh":"Thìn (7h-9h)","is_paid":true}"""
        val girl = """{"ho_ten":"Lan","gioi_tinh":"Nữ","ngay_sinh":"1992-07-21T00:00:00.000","gio_sinh":"Tý muộn (23h-0h)","is_paid":false}"""
        val empty = """{"is_empty":true,"ngay_sinh":"2000-01-01T00:00:00.000"}"""
        val asArray = """{"laso_list":[$item,$girl,$empty]}"""
        val asString = """{"laso_list":${kotlinx.serialization.json.JsonPrimitive("[$item,$girl,$empty]")}}"""
        for (raw in listOf(asArray, asString)) {
            val r = L.lasoList(raw)
            assertEquals(2, r.size)
            assertEquals("An", r[0].name); assertTrue(r[0].male); assertEquals(8, r[0].hour); assertTrue(r[0].paid)
            assertEquals("laso:1990-4-15-m", r[0].key)
            assertEquals(false, r[1].male); assertEquals(23, r[1].hour); assertEquals(30, r[1].minute); assertEquals(false, r[1].paid)
            assertEquals("laso:1992-7-21-f", r[1].key)
        }
        assertEquals(0, L.lasoList(null).size)
        assertEquals(0, L.lasoList("{}").size)
    }

    @Test fun paidNeedsKnownGender() {
        val r = L.lasoList("""{"laso_list":[{"ho_ten":"X","gioi_tinh":"?","ngay_sinh":"1990-01-01T00:00:00.000","is_paid":true}]}""")
        assertEquals(1, r.size); assertEquals(false, r[0].paid); assertEquals(-1, r[0].hour)
    }

    @Test fun slots() {
        assertEquals(0, L.premiumSlots(false, 5))
        assertEquals(0, L.premiumSlots(true, null))
        assertEquals(-1, L.premiumSlots(true, -1))
        assertEquals(3, L.premiumSlots(true, 3))
        assertEquals(999, L.premiumSlots(true, 5000))
        assertEquals(0, L.premiumSlots(true, 0))
    }

    @Test fun indexKeepsPositionInOldList() {
        val r = L.lasoList("""{"laso_list":[{"is_empty":true},{"ho_ten":"B","gioi_tinh":"Nam","ngay_sinh":"1980-02-03T00:00:00.000"}]}""")
        assertEquals(1, r.size); assertEquals(1, r[0].index)
    }

    @Test fun readingsGeneralAndPalaces() {
        val item = """{"ho_ten":"An","gioi_tinh":"Nam","ngay_sinh":"1990-04-15T00:00:00.000","gio_sinh":"Thìn (7h-9h)","is_paid":true,
            "created_at":"2026-04-20T10:00:00.000","interpretation_data":{"raw_content":"# Tổng quan
- **Mệnh** tốt"},
            "data":{"input_summary":{"ho_ten":"An","gioi_tinh":"Nam","duong_lich_str":"15/04/1990","am_lich_str":"20/03/1990","nam_xem":"2026"}}}"""
        val waiting = """{"ho_ten":"C","gioi_tinh":"Nữ","ngay_sinh":"1991-01-01T00:00:00.000","interpretation_data":{"raw_content":"Nội dung đang được xử lý"}}"""
        val cache = """{"an|nam|15/04/1990|20/03/1990|2026_QUAN LỘC":"Quan lộc sáng","an|nam|15/04/1990|20/03/1990|2026_MỆNH":"Mệnh vững",
            "khac|nam|x|y|2026_MỆNH":"không phải"}"""
        val m = L.readings("""{"laso_list":[$item,$waiting]}""", cache)
        assertEquals(setOf("legacy0"), m.keys)
        val r = m.getValue("legacy0")
        assertEquals("20/4/2026", r.made)
        assertTrue(r.general!!.startsWith("# Tổng quan"))
        assertEquals(listOf("Mệnh", "Quan Lộc"), r.palaceNames)
        assertEquals(listOf("Mệnh vững", "Quan lộc sáng"), r.palaceTexts)
        assertTrue(r.matches(1990, 4, 15, true, 8))
        assertEquals(false, r.matches(1990, 4, 15, true, -1))
        assertEquals(0, L.readings(null, null).size)
    }
}
