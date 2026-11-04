package com.snapfast.app

import com.snapfast.app.data.Settings
import com.snapfast.app.domain.*
import org.junit.Assert.*
import org.junit.Test
import java.time.LocalDate

class V10Test {
    private val mon = LocalDate.of(2026, 11, 2) // a Monday

    @Test fun collectionNeverShrinksAndOnePerDay() {
        var items = Collections.migrate(emptyList(), listOf(1L, 2L, 2L, 5L), "plant")
        assertEquals(3, items.size)
        val before = items.size
        items = Collections.add(items, 5L, "herb") // same day again
        assertEquals(before, items.size)
        items = Collections.add(items, 9L, "herb") // a missed gap never removes anything
        assertEquals(before + 1, items.size)
        assertEquals(items, Collections.decode(Collections.encode(items)))
    }

    @Test fun missedDayPausesNotResets() {
        val today = mon.plusDays(3).toEpochDay()
        val fasts = setOf(today - 3, today - 2)
        assertTrue(Weekly.paused(fasts, emptySet(), emptySet(), mon.plusDays(3)))
        assertEquals(2, Weekly.fastsThisWeek(fasts, emptySet(), emptySet(), mon.plusDays(3)))
    }

    @Test fun restAndRepairedDaysCount() {
        val d = mon.plusDays(3); val t = d.toEpochDay()
        val fasts = setOf(t - 3)
        assertFalse(Weekly.paused(fasts, setOf(t - 1), emptySet(), d))
        assertFalse(Weekly.paused(fasts, emptySet(), setOf(t - 1), d))
        assertEquals(3, Weekly.fastsThisWeek(fasts, setOf(t - 2), setOf(t - 1), d))
    }

    @Test fun oneFreeRepairPerWeek() {
        val ws = Weekly.weekStart(mon.plusDays(2))
        assertEquals(1, Weekly.repairsLeft(0L, 0, mon.plusDays(2)))
        assertEquals(0, Weekly.repairsLeft(ws, 1, mon.plusDays(2)))
        assertEquals(1, Weekly.repairsLeft(ws, 1, mon.plusDays(8))) // new week, free again
    }

    @Test fun faithPersonasFlaggedAndYomKippurNotThemed() {
        assertTrue(Persona.LANTERN.faith && Persona.DIYA.faith && Persona.OLIVE.faith)
        assertFalse(Persona.PLANT.faith)
        assertNull(Persona.of("yom_kippur"))
        assertEquals(Persona.LANTERN, Personas.autoPick(Settings(ramadanMode = "on"), true))
        assertEquals(Persona.PLANT, Personas.resolve(Settings(themeId = "plant", ramadanMode = "on"), true))
    }

    @Test fun stagesNeverSkipBackwards() {
        var last = 0
        for (i in 0..100) { val s = Personas.stage(i / 100f); assertTrue(s >= last); last = s }
        assertEquals(4, last)
    }

    @Test fun calmHapticsOnlyForKeyMoments() {
        assertNull(HapticsMap.forMoment(Moment.STAGE))
        assertNull(HapticsMap.forMoment(Moment.EARLY_END))
        assertNotNull(HapticsMap.forMoment(Moment.GOAL))
    }

    @Test fun noGuiltWordsInV10Strings() {
        val f = listOf("src/main/res/values/strings_v10.xml", "app/src/main/res/values/strings_v10.xml").map { java.io.File(it) }.first { it.exists() }
        val txt = f.readText().lowercase()
        listOf("missed", "failed", "broke", "lost your", "points", "level up").forEach { assertFalse(it, it in txt) }
    }
}
