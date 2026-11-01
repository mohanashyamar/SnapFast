package com.snapfast.app

import com.snapfast.app.ai.GeminiVisionAnalyzer
import com.snapfast.app.domain.*
import org.junit.Assert.*
import org.junit.Test
import java.io.File
import java.time.LocalDate
import java.time.ZoneId
import java.time.ZonedDateTime

class V06Test {
    private fun loadDb() { if (CuisineDb.dishes.isEmpty()) CuisineDb.load(listOf("src/main/assets/dishes.json", "app/src/main/assets/dishes.json").map(::File).first { it.exists() }.readText()) }

    @Test fun dubaiPrayerTimesPlausible() {
        val c = Cities.byId("Dubai"); val d = LocalDate.of(2026, 3, 1)
        val f = PrayerCalc.fajr(d, c); val m = PrayerCalc.maghrib(d, c)
        val fm = f.hour * 60 + f.minute; val mm = m.hour * 60 + m.minute
        assertTrue("fajr $f", fm in (5 * 60 + 10)..(5 * 60 + 35))
        assertTrue("maghrib $m", mm in (18 * 60 + 15)..(18 * 60 + 35))
    }
    @Test fun londonSummerFajrEarlierThanWinter() {
        val c = Cities.byId("London")
        assertTrue(PrayerCalc.fajr(LocalDate.of(2026, 5, 1), c).toLocalTime() < PrayerCalc.fajr(LocalDate.of(2026, 12, 1), c).toLocalTime())
    }
    @Test fun hijriRamadan() {
        assertTrue(Ramadan.isRamadan(LocalDate.of(2026, 2, 25)))
        assertFalse(Ramadan.isRamadan(LocalDate.of(2026, 11, 1)))
    }
    @Test fun nextEvent() {
        val c = Cities.byId("Dubai"); val z = ZoneId.of("Asia/Dubai")
        assertEquals("iftar", Ramadan.next(ZonedDateTime.of(2026, 3, 1, 13, 0, 0, 0, z), c).first)
        assertEquals("suhoor", Ramadan.next(ZonedDateTime.of(2026, 3, 1, 21, 0, 0, 0, z), c).first)
        assertEquals(LocalDate.of(2026, 3, 2), Ramadan.next(ZonedDateTime.of(2026, 3, 1, 21, 0, 0, 0, z), c).second.toLocalDate())
    }
    @Test fun fastBreakRules() {
        val w = FastBreak.items.first { it.key == "water" }; val l = FastBreak.items.first { it.key == "latte" }
        assertEquals(Verdict.NO, FastBreak.check(w, false)); assertEquals(Verdict.YES, FastBreak.check(w, true))
        assertEquals(Verdict.YES, FastBreak.check(l, false)); assertEquals(Verdict.MINIMAL, FastBreak.checkKcal(10, false))
    }
    @Test fun coachRules() {
        val base = MealCtx(600, 10f, 90f, inWindow = false, hoursFasted = 18.0, dayKcal = 600, target = 2000)
        val t = Coach.afterMeal(base)
        assertTrue(Tip.OUTSIDE_WINDOW in t); assertTrue(t.size <= 2)
        assertEquals(listOf(Tip.IFTAR_DATES_WATER, Tip.HYDRATE_RAMADAN), Coach.afterMeal(base.copy(ramadan = true, iftarMeal = true, hoursFasted = 14.0)))
        assertEquals(Tip.FAST_SHORT, Coach.afterFast(10.0, 16)); assertEquals(Tip.FAST_DONE, Coach.afterFast(16.5, 16))
    }
    @Test fun breakFastIdeas() {
        loadDb()
        val r = BreakFast.suggest("gulf", true); assertEquals("dates", r.first().key); assertEquals(5, r.size)
        assertTrue(BreakFast.suggest("jp", false).all { it.cuisine == "jp" && it.kcal <= 450 })
    }
    @Test fun cyclePhases() {
        assertEquals(CyclePhase.MENSTRUAL, Cycle.phase(2)); assertEquals(CyclePhase.FOLLICULAR, Cycle.phase(8))
        assertEquals(CyclePhase.OVULATION, Cycle.phase(14)); assertEquals(CyclePhase.LUTEAL, Cycle.phase(22))
        assertEquals(13, Cycle.suggestedMaxFast(CyclePhase.LUTEAL, 16)); assertEquals(16, Cycle.suggestedMaxFast(CyclePhase.FOLLICULAR, 16))
    }
    @Test fun geminiParseUsesDb() {
        loadDb()
        val e = GeminiVisionAnalyzer.parse("""{"confidence":0.8,"items":[{"name":"Chicken kabsa","grams":400,"calories":999,"protein_g":1,"carbs_g":1,"fat_g":1},{"name":"Mystery stew xyz","grams":200,"calories":300,"protein_g":20,"carbs_g":10,"fat_g":15}]}""", "gulf")
        assertEquals("gemini+db", e.source)
        val kabsa = CuisineDb.dishes.first { it.key == "kabsa" }
        assertEquals((kabsa.kcal * 400f / kabsa.grams).toInt().toFloat(), e.items[0].kcal.toFloat(), 1.5f)
        assertEquals(300, e.items[1].kcal)
    }
}
