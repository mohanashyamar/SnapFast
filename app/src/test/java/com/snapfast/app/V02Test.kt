package com.snapfast.app

import com.snapfast.app.ai.*
import com.snapfast.app.data.*
import com.snapfast.app.domain.*
import org.junit.Assert.*
import org.junit.Test
import java.time.*

class V02Test {
    @Test fun mifflinMale() {
        // 10*80 + 6.25*180 - 5*30 + 5 = 1780
        val p = Profile(80f, 180f, 30, Sex.MALE, Goal.MAINTAIN, Activity.SEDENTARY)
        assertEquals(1780, TargetCalculator.compute(p).bmr)
        assertEquals(2136, TargetCalculator.compute(p).calories) // 1780 * 1.2
        assertEquals(128, TargetCalculator.compute(p).proteinG)  // 80 * 1.6
    }
    @Test fun mifflinFemaleLoseHasFloor() {
        // 10*50 + 6.25*150 - 5*60 - 161 = 976.5 → *1.2 = 1171.8 - 500 → floored to 1200
        val p = Profile(50f, 150f, 60, Sex.FEMALE, Goal.LOSE, Activity.SEDENTARY)
        assertEquals(977, TargetCalculator.compute(p).bmr)
        assertEquals(1200, TargetCalculator.compute(p).calories)
    }
    @Test fun portionScalesMixedPlate() {
        val e = MealEstimate(listOf(FoodDb.byName("Rice")!!.item(), FoodDb.byName("Curry")!!.item()), 1f, 0.5f, emptyList(), "t")
        assertEquals(530, e.calories)
        assertEquals(795, e.copy(portion = 1.5f).calories)
        assertEquals("Rice + Curry", e.name)
        assertEquals(Confidence.MEDIUM, e.level)
        assertEquals("Fish + Curry", e.replaceItem(0, FoodDb.byName("Fish")!!).name)
    }
    @Test fun cloudParse() {
        val e = CloudNutritionAnalyzer.parse("""{"confidence":0.82,"items":[{"name":"Salmon","grams":150,"calories":300,"protein_g":34,"carbs_g":0,"fat_g":18}]}""")
        assertEquals(300, e.calories); assertEquals(Confidence.HIGH, e.level); assertEquals("cloud", e.source)
    }
    @Test fun manualFastOverridesSchedule() {
        val start = LocalDateTime.of(2026, 11, 2, 13, 0)
        val s = Settings(protocolId = "16:8", activeFastStart = start.atZone(ZoneId.systemDefault()).toInstant().toEpochMilli())
        val st = FastingEngine.status(s, start.plusHours(4))  // 17:00 would normally be inside the window
        assertFalse(st.inEatingWindow); assertTrue(st.manualFast)
        assertEquals(start.plusHours(16), st.nextChange)
        assertEquals(0.25f, st.progress, 0.01f)
    }
    @Test fun fastCompleted() {
        assertTrue(FastEntity(startMs = 0, endMs = 17 * 3_600_000L, targetHours = 16, protocolId = "16:8").completed)
    }
}
