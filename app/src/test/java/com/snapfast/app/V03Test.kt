package com.snapfast.app

import com.snapfast.app.data.*
import com.snapfast.app.domain.InsightsEngine
import org.json.JSONObject
import org.junit.Assert.*
import org.junit.Test
import java.time.*

class V03Test {
    private val today = LocalDate.of(2026, 11, 8)
    private fun ms(d: LocalDate, h: Int = 13) = d.atTime(h, 0).atZone(ZoneId.systemDefault()).toInstant().toEpochMilli()
    private fun meal(d: LocalDate, kcal: Int, inWin: Boolean = true) =
        MealEntity(timestamp = ms(d), name = "m", calories = kcal, proteinG = 50f, carbsG = 0f, fatG = 0f, photoPath = null, withinWindow = inWin, source = "t")

    @Test fun offParsesPer100gAndServing() {
        val p = OpenFoodFacts.parse(JSONObject("""{"product_name":"Oat bar","brands":"Acme, X","serving_quantity":40,
            "nutriments":{"energy-kcal_100g":400,"proteins_100g":10,"carbohydrates_100g":60,"fat_100g":12}}"""), "123456789")!!
        val i = p.item()
        assertEquals(40, i.grams); assertEquals(160, i.kcal); assertEquals(4f, i.p, 0.01f); assertEquals("Oat bar (Acme)", i.name)
    }
    @Test fun offFallsBackToKj() {
        val p = OpenFoodFacts.parse(JSONObject("""{"product_name":"Juice","nutriments":{"energy_100g":184.1}}"""), "1")!!
        assertEquals(44f, p.kcal100, 0.1f)
    }
    @Test fun offRejectsMissingEnergy() = assertNull(OpenFoodFacts.parse(JSONObject("""{"product_name":"X","nutriments":{}}"""), "1"))

    @Test fun weeklyInsightsCompareWeeks() {
        val s = Settings(calorieTarget = 2000, proteinTarget = 120)
        val meals = (0..6).map { meal(today.minusDays(it.toLong()), 1800) } + (7..9).map { meal(today.minusDays(it.toLong()), 2200, false) }
        val w = listOf(WeightEntity(timestamp = ms(today.minusDays(10)), kg = 80f), WeightEntity(timestamp = ms(today), kg = 79f))
        val ins = InsightsEngine.weekly(s, meals, emptyList(), emptyList(), w, today)
        assertEquals(7, ins.thisWeek.daysLogged); assertEquals(1800, ins.thisWeek.avgKcal); assertEquals(100, ins.thisWeek.inWindowPct)
        assertEquals(7, ins.thisWeek.daysOnTarget); assertEquals(3, ins.lastWeek.daysLogged); assertEquals(0, ins.lastWeek.daysOnTarget)
        assertEquals(-1f, ins.weightChangeKg!!, 0.01f)
        assertTrue(ins.tips.any { it.contains("down 400") })
        assertTrue(ins.tips.any { it.contains("protein") })
    }
}
