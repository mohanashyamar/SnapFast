package com.snapfast.app

import com.snapfast.app.data.MealEntity
import com.snapfast.app.data.Settings
import com.snapfast.app.domain.FastingEngine
import org.junit.Assert.*
import org.junit.Test
import java.time.*

class FastingEngineTest {
    private val s = Settings(protocolId = "16:8", eatingStartMinute = 12 * 60)
    private val day = LocalDate.of(2026, 11, 2) // Monday

    @Test fun insideWindow() = assertTrue(FastingEngine.status(s, day.atTime(15, 0)).inEatingWindow)
    @Test fun beforeWindowIsFasting() = assertFalse(FastingEngine.status(s, day.atTime(9, 0)).inEatingWindow)
    @Test fun afterWindowIsFasting() = assertFalse(FastingEngine.status(s, day.atTime(21, 0)).inEatingWindow)
    @Test fun omadWindowIsOneHour() {
        val st = FastingEngine.status(s.copy(protocolId = "OMAD"), day.atTime(12, 30))
        assertEquals(Duration.ofHours(1), Duration.between(st.windowStart, st.windowEnd))
    }
    @Test fun fiveTwoLowDay() {
        val st = FastingEngine.status(s.copy(protocolId = "5:2", lowDays = setOf(1)), day.atTime(10, 0))
        assertTrue(st.isLowDay); assertEquals(500, st.calorieTarget)
    }
    @Test fun streakCountsGoodDays() {
        fun meal(d: LocalDate) = MealEntity(timestamp = d.atTime(13, 0).atZone(ZoneId.systemDefault()).toInstant().toEpochMilli(),
            name = "x", calories = 600, proteinG = 0f, carbsG = 0f, fatG = 0f, photoPath = null, withinWindow = true, source = "manual")
        assertEquals(3, FastingEngine.streak(s, listOf(meal(day), meal(day.minusDays(1)), meal(day.minusDays(2))), day))
    }
}
