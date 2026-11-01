package com.snapfast.app

import com.snapfast.app.domain.*
import org.junit.Assert.*
import org.junit.Test

class V09Test {
    private fun dish(key: String, tags: Set<String>, cc: String = "", rg: String = "", cuisine: String = "x") =
        Dish(cuisine, key, mapOf("en" to key), 100, 100, 1f, 1f, 1f, "src", "", tags, cc, rg)

    @Test fun vegetarianIsStrict() {
        assertFalse(FoodPrefs.allowed(dish("unknown", emptySet()), setOf("vegetarian")))
        assertTrue(FoodPrefs.allowed(dish("dal", setOf("veg")), setOf("vegetarian")))
        assertFalse(FoodPrefs.allowed(dish("paneer", setOf("veg", "dairy")), setOf("vegan")))
        assertTrue(FoodPrefs.allowed(dish("salad", setOf("veg", "vegan")), setOf("vegan")))
        assertFalse(FoodPrefs.allowed(dish("dal", setOf("veg")), setOf("jain")))
    }
    @Test fun exclusionsAndAllergies() {
        assertEquals(listOf("pork"), FoodPrefs.conflicts(dish("ham", setOf("pork", "meat")), setOf("halal")).filter { it == "pork" })
        assertFalse(FoodPrefs.allowed(dish("wine stew", setOf("alcohol")), setOf("no_alcohol")))
        assertFalse(FoodPrefs.allowed(dish("satay", setOf("nuts")), setOf("nuts")))
        assertTrue(FoodPrefs.allowed(dish("rice", setOf("veg", "vegan")), setOf("nuts", "no_beef")))
        assertTrue("halal_meat" in FoodPrefs.labels(dish("chicken", setOf("meat")), setOf("halal")))
        assertTrue(FoodPrefs.labels(dish("chicken", setOf("meat")), emptySet()).isEmpty())
    }
    @Test fun regionRanking() {
        val a = dish("a", emptySet()); val b = dish("b", emptySet(), "IN", "Kerala"); val c = dish("c", emptySet(), "IN", "Punjab")
        val r = Regions.rank(listOf(a, c, b), setOf("IN/Kerala"))
        assertEquals(listOf("b", "c", "a"), r.map { it.key })
        assertEquals(listOf("a", "c", "b"), Regions.rank(listOf(a, c, b), emptySet()).map { it.key })
        assertEquals(listOf("c", "a"), Regions.rank(listOf(a, c), emptySet(), mapOf("c" to 3)).map { it.key })
    }
    @Test fun quizPlan() {
        val p = QuizPlanner.plan(QuizAnswers(experience = "new", mainMeal = "breakfast", wakeMinute = 6 * 60 + 45))
        assertEquals("12:12", p.protocolId); assertEquals(7 * 60 + 30, p.eatingStartMinute); assertEquals(12, p.windowHours)
        val d = QuizPlanner.plan(QuizAnswers(experience = "regular", mainMeal = "dinner", faith = setOf("ramadan", "lent")))
        assertEquals("16:8", d.protocolId); assertEquals(12 * 60 + 30, d.eatingStartMinute)
        assertTrue(Why.RAMADAN_TIMES in d.why && Why.OBSERVANCES in d.why)
        assertEquals(11 * 60, QuizPlanner.plan(QuizAnswers(experience = "some", mainMeal = "lunch", wakeMinute = 6 * 60)).eatingStartMinute)
    }
    @Test fun adaptive() {
        val short = List(3) { FastResult(14, 10f) }; val ok = List(5) { FastResult(14, 14.5f) }
        assertEquals("12:12", Adaptive.suggest("14:10", short, false, false)?.toProtocol)
        assertEquals("16:8", Adaptive.suggest("14:10", ok, false, false)?.toProtocol)
        assertNull(Adaptive.suggest("14:10", ok, true, false))
        assertNull(Adaptive.suggest("14:10", ok, false, true))
        assertNull(Adaptive.suggest("16:8", ok, false, false))
        assertNull(Adaptive.suggest("14:10", ok.take(4), false, false))
    }
    @Test fun customFoodsRoundTrip() {
        val l = listOf(CustomFood("1", "அம்மா சாம்பார்", 250, 180, 8f, 22f, 6f, fav = true, tags = setOf("veg")), CustomFood("2", "Soup", 300, 90, 2f, 10f, 1f))
        assertEquals(l, CustomFoods.fromJson(CustomFoods.toJson(l)))
        assertTrue(CustomFoods.fromJson("garbage").isEmpty())
        assertFalse(CustomFoods.valid(" ", 100, 10)); assertTrue(CustomFoods.valid("x", 100, 10))
        assertEquals(listOf("soup"), CustomFoods.frequent(listOf("Soup", "soup ", "Tea")))
        assertEquals("1", CustomFoods.ordered(l, mapOf("soup" to 9)).first().id)
    }
    @Test fun pricing() {
        assertEquals(9.99, Pricing.tierFor("in").yearlyUsd, 0.0)
        assertEquals("tier_a", Pricing.tierFor("ZZ").id)
        assertTrue("ramadan_mode" in Pricing.ALWAYS_FREE && "suhoor_iftar_times" in Pricing.ALWAYS_FREE)
        assertEquals(Pricing.TIERS.flatMap { it.countries }.size, Pricing.TIERS.flatMap { it.countries }.toSet().size)
    }
    @Test fun healthCheckNeverBlocks() {
        assertFalse(HealthCheck.shouldWarn(emptySet()))
        assertTrue(HealthCheck.shouldWarn(setOf("diabetes")))
        assertTrue(HealthCheck.CONDITIONS.containsAll(listOf("pregnant", "heart", "kidney", "low_bp", "eating_disorder", "medications", "under18")))
        assertTrue(HealthCheck.isLongFast(23)); assertFalse(HealthCheck.isLongFast(16))
    }
}
