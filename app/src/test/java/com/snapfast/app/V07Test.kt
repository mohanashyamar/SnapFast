package com.snapfast.app

import com.snapfast.app.data.*
import com.snapfast.app.domain.*
import org.junit.Assert.*
import org.junit.Test

class V07Test {
    @Test fun programsShapeAndLessons() {
        val p7 = Programs.byId("p7")!!; val p30 = Programs.byId("p30")!!
        assertEquals(listOf(12, 12, 13, 13, 14, 14, 14), p7.targets)
        assertEquals(30, p30.targets.size)
        assertEquals(14, p30.targetFor(14)); assertEquals(16, p30.targetFor(10))
        assertEquals(1, Programs.lessonFor(15)); assertEquals(14, Programs.lessonFor(14))
        assertEquals(3, Programs.dayOf(p7, 100, 102)); assertNull(Programs.dayOf(p7, 100, 99)); assertEquals(21, Programs.dayOf(p7, 100, 120))
        assertEquals(13, Programs.cappedTarget(p30, 10, 13))
    }
    @Test fun stages() {
        assertEquals(Stage.FED, Stages.at(1.0)); assertEquals(Stage.FAT_BURN, Stages.at(12.0))
        assertEquals(Stage.KETOSIS, Stages.at(20.0)); assertEquals(Stage.AUTOPHAGY, Stages.at(30.0))
        assertTrue(Stages.SOURCES.size >= 3 && Stages.SOURCES.all { it.contains("doi") || it.contains("Annu") || it.contains("Rev") })
    }
    @Test fun mealPlanFitsWindowAndTarget() {
        val pool = CuisineDb.parse(java.io.File("src/main/assets/dishes.json").readText())
        val plan = MealPlanner.plan(pool, 1800, 120, 12 * 60, 8, seed = 3)
        assertEquals(3, plan.size)
        assertTrue(plan.all { it.minuteOfDay in 12 * 60..20 * 60 })
        assertEquals(plan.size, plan.map { it.dish.key }.toSet().size)
        val total = plan.sumOf { it.kcal }
        assertTrue("total $total", total in 900..2700)
        assertEquals(1, MealPlanner.plan(pool, 1500, 90, 12 * 60, 2).size)
        assertNotEquals(plan.map { it.dish.key }, MealPlanner.plan(pool, 1800, 120, 12 * 60, 8, seed = 4).map { it.dish.key })
    }
    @Test fun achievements() {
        val none = Achievements.compute(ActivityStats(emptyList(), 0, 0, 0, 0))
        assertTrue(none.none { it.earned })
        val some = Achievements.compute(ActivityStats(listOf(13f, 16.5f, 18.2f), 7, 12, 1, 1)).filter { it.earned }.map { it.badge }.toSet()
        assertTrue(some.containsAll(listOf(Badge.FIRST_FAST, Badge.FAST_16, Badge.FAST_18, Badge.STREAK_7, Badge.MEALS_10, Badge.HYDRATED, Badge.PROGRAM)))
        assertFalse(Badge.STREAK_30 in some)
        assertEquals(3, Achievements.bestStreak(listOf(1L, 2, 3, 7, 8)))
    }
    @Test fun backupRoundTripAndWrongPassword() {
        val d = BackupData(listOf(MealEntity(timestamp = 1000, name = "Dal, \"tadka\"", calories = 300, proteinG = 12f, carbsG = 40f, fatG = 8f, photoPath = null, withinWindow = true, source = "manual")),
            listOf(FastEntity(startMs = 0, endMs = 16 * 3_600_000L, targetHours = 16, protocolId = "16:8")), emptyList(), emptyList(), mapOf("kcal" to 1800, "wKg" to 70.5))
        val json = Backup.toJson(d)
        val enc = Backup.encrypt(json, "correct horse".toCharArray())
        assertTrue(Backup.isEncrypted(enc)); assertFalse(String(enc, Charsets.ISO_8859_1).contains("tadka"))
        val back = Backup.fromJson(Backup.decrypt(enc, "correct horse".toCharArray()))
        assertEquals(d.meals.map { it.copy(id = 0) }, back.meals.map { it.copy(id = 0) })
        assertEquals(16, back.fasts.single().targetHours)
        assertThrows(Exception::class.java) { Backup.decrypt(enc, "wrong password".toCharArray()) }
        val csv = Backup.mealsCsv(d.meals)
        assertTrue(csv.lines()[1].contains("\"Dal, \"\"tadka\"\"\""))
        assertTrue(Backup.fastsCsv(d.fasts).lines()[1].contains("16"))
        assertFalse(Backup.PREF_KEYS.any { it.contains("gemini", true) })
    }
    @Test fun culturalDietRules() {
        val pool = CuisineDb.parse(java.io.File("src/main/assets/dishes.json").readText())
        val ar = java.util.Locale("ar", "AE"); val hi = java.util.Locale("hi", "IN"); val us = java.util.Locale("en", "US")
        assertTrue("pork" in Diet.avoid(ar) && "alcohol" in Diet.avoid(ar))
        assertTrue("beef" in Diet.avoid(hi) && "pork" in Diet.avoid(hi))
        assertFalse("pork" in Diet.avoid(us))
        for (seed in 0..20) for ((loc, bad) in listOf(ar to setOf("pork", "alcohol"), hi to setOf("beef", "pork"), us to setOf("alcohol"))) {
            val plan = MealPlanner.plan(pool, 2000, 100, 12 * 60, 8, seed, Diet.avoid(loc))
            assertTrue(plan.isNotEmpty())
            plan.forEach { m -> assertTrue("${m.dish.key} ${m.dish.tags}", m.dish.tags.none { it in bad || it == "treat" }) }
        }
        assertFalse(pool.filter { "treat" !in it.tags }.any { it.key == "burger" })
        val ribs = pool.first { it.key == "bbqribs" }
        assertTrue(Diet.note(ribs, "ar", ar).isNotEmpty()); assertEquals("", Diet.note(ribs, "en", us))
    }
}
