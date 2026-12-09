package com.rvn.licham.core.events

import com.rvn.licham.core.calendar.LunarCalendar
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

class EventRemindersTest {
    private fun jd(y: Int, m: Int, d: Int) = LunarCalendar.jdFromDate(d, m, y)

    private val gio = UserEvent(
        "g1", EventType.GIO, "Giỗ ông nội", lunar = true, year = 2009, month = 11, day = 20, repeat = Repeat.YEARLY,
        reminders = setOf(1, 7), remindAt = 7 * 60, eve = true,
    )

    @Test
    fun gioRemindersAndEve() {
        val today = jd(2026, 12, 9)
        val next = assertNotNull(gio.nextJd(today))
        val plans = EventReminders.planOf(listOf(gio), today)
        val first = plans.filter { it.jd == next }
        assertEquals(listOf("Còn 1 tuần: Giỗ ông nội", "Ngày mai: Giỗ ông nội", "Ngày mai giỗ: Giỗ ông nội"), first.map { it.title })
        assertEquals(next - 7, first[0].notifyJd)
        assertEquals(next - 1, first[2].notifyJd)
        assertEquals(EVE_REMIND_AT, first[2].minutes)
        assertTrue(first[2].text.contains("tiên thường"))
        assertTrue(plans.zipWithNext().all { (a, b) -> a.notifyJd < b.notifyJd || (a.notifyJd == b.notifyJd && a.minutes <= b.minutes) })
    }

    @Test
    fun eveMergesIntoAfternoonReminder() {
        val today = jd(2026, 12, 9)
        val e = gio.copy(remindAt = 15 * 60)
        val plans = EventReminders.planOf(listOf(e), today).filter { it.jd == e.nextJd(today) }
        assertEquals(2, plans.size)
        assertTrue(plans.last().text.contains("tiên thường"))
    }

    @Test
    fun noReminderNoPlan() {
        assertTrue(EventReminders.planOf(listOf(gio.copy(reminders = emptySet())), jd(2026, 12, 9)).isEmpty())
    }

    @Test
    fun saturdayBefore() {
        // 2026-12-10 là thứ Năm: thứ Bảy trước đó là 5/12.
        assertEquals(jd(2026, 12, 5), EventReminders.saturdayBefore(jd(2026, 12, 10)))
        assertNull(EventReminders.saturdayBefore(jd(2026, 12, 12)))
    }

    @Test
    fun texts() {
        assertEquals("hôm nay", EventText.countdown(0))
        assertEquals("còn 5 ngày", EventText.countdown(5))
        assertEquals("Thứ Tư, 9/12/2026", EventText.solarLabel(jd(2026, 12, 9)))
        assertEquals("Nhắc trước 1 tuần, trước 1 ngày, chiều hôm trước", EventText.remindersLabel(gio))
        val toggled = EventText.toggled(gio.copy(reminders = emptySet()))
        assertEquals(EventType.GIO.reminders, toggled.reminders)
    }

    @Test
    fun jsonRoundTrip() {
        val raw = UserEventsJson.write(listOf(gio))
        assertEquals(listOf(gio), UserEventsJson.read(raw, jd(2026, 12, 9)))
    }

    @Test
    fun holidayPage() {
        val t = jd(2026, 12, 9)
        val h = EventsData.holidays(t, t + 120).first { !it.monthly && it.holiday != null }
        val p = assertNotNull(HolidayPageData.of(h.jd, h.holiday!!))
        assertEquals(h.key, p.remindKey)
        assertTrue(p.lead.isNotBlank())
    }
}
