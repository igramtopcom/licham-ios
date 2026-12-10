package com.rvn.licham.core.events

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

class BackupFileTest {
    private val today = 2461385

    /** Tệp như Backup.export của Android: mỗi giá trị bọc {"t","v"}, chuỗi JSON lồng trong chuỗi. */
    private val android = """
        {"app":"com.rvn.licham","v":1,"at":1765300000000,"prefs":{
          "events":{"items":{"t":"s","v":"[{\"id\":\"a1\",\"type\":\"gio\",\"title\":\"Giỗ ông\",\"lunar\":true,\"y\":2009,\"m\":11,\"d\":20,\"leap\":false,\"repeat\":\"yearly\",\"rem\":[1,7],\"remAt\":420,\"note\":\"\"},{\"id\":\"bad\",\"type\":\"gio\",\"title\":\"x\",\"lunar\":true,\"y\":2009,\"m\":13,\"d\":40}]"}},
          "profile":{"me":{"t":"s","v":"{\"name\":\"An\",\"gender\":\"m\",\"by\":1990,\"bm\":3,\"bd\":5}"},"family":{"t":"s","v":"[{\"id\":\"f1\",\"rel\":\"bo\",\"name\":\"Bố\",\"year\":1960}]"},"hasLaso":{"t":"b","v":true}},
          "home":{"birthYear":{"t":"i","v":1990},"region":{"t":"s","v":"b"}},
          "vankhan":{"fields":{"t":"s","v":"{\"ten_nguoi_khan\":\"Nguyễn Văn An\"}"},"e:a1":{"t":"s","v":"{\"rel\":\"2\"}"},"pins":{"t":"s","v":"[]"}},
          "laso":{"list":{"t":"s","v":"[]"}}
        }}
    """.trimIndent()

    @Test fun docTepAndroid() {
        val c = BackupFile.read(android, today)!!
        assertEquals(listOf("a1"), c.events.map { it.id }.filter { it == "a1" })
        assertEquals("An", c.name); assertEquals(0, c.gender); assertEquals(1990, c.birthYear); assertEquals(1, c.family)
        assertEquals(setOf("fields", "e:a1"), c.vk.keys)
        assertTrue("laso" in c.keep && "hasLaso" in c.keep && "region" in c.keep && "pins" in c.keep)
        assertTrue("birthYear" !in c.keep && "ten_nguoi_khan" !in c.keep && "\"family\"" !in c.keep)
        assertTrue("f1" in c.familyRaw)
    }

    @Test fun xuatLaiGiuNguyen() {
        val c = BackupFile.read(android, today)!!
        val out = BackupFile.export(c.events, "An Nguyễn", 1, 1991, c.vk, c.familyRaw, c.keep, 1L)
        val back = BackupFile.read(out, today)!!
        assertEquals(c.events.map { it.id }, back.events.map { it.id })
        assertEquals("An Nguyễn", back.name); assertEquals(1, back.gender); assertEquals(1991, back.birthYear)
        assertEquals(c.vk, back.vk); assertEquals(1, back.family)
        assertTrue("\\\"by\\\":1990" in out, "giữ ngày sinh trong hồ sơ")
        assertTrue("laso" in back.keep && "hasLaso" in back.keep)
    }

    @Test fun khongPhaiTep() {
        assertNull(BackupFile.read("{}", today))
        assertNull(BackupFile.read("không phải json", today))
        assertNull(BackupFile.read("""{"app":"khac","prefs":{}}""", today))
    }

    @Test fun gopPhanGiu() {
        val m = BackupFile.mergeKeep("""{"home":{"region":{"t":"s","v":"b"}}}""", """{"home":{"region":{"t":"s","v":"n"},"x":{"t":"i","v":1}},"laso":{}}""")
        assertTrue("\"v\":\"b\"" in m && "\"x\"" in m && "laso" in m && "\"v\":\"n\"" !in m)
    }
}
