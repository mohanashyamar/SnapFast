package com.snapfast.app

import com.snapfast.app.domain.Achievements
import com.snapfast.app.domain.Observances
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate
import java.time.ZoneId
import kotlin.math.abs

class V08Test {
    private val ist = ZoneId.of("Asia/Kolkata")
    private fun near(expected: LocalDate, actual: LocalDate?, tol: Long = 1) =
        assertTrue("expected ~$expected got $actual", actual != null && abs(actual.toEpochDay() - expected.toEpochDay()) <= tol)

    @Test fun streakIsOneDefinition() {
        val t = LocalDate.of(2026, 11, 1).toEpochDay()
        val days = listOf(t - 10, t - 9, t - 8, t - 7, t - 2, t - 1)
        assertEquals(2, Achievements.currentStreak(days, t))        // today's fast not finished yet -> still 2
        assertEquals(3, Achievements.currentStreak(days + t, t))
        assertEquals(0, Achievements.currentStreak(listOf(t - 3), t))
        assertEquals(4, Achievements.bestStreak(days))
        assertTrue(Achievements.currentStreak(days, t) <= Achievements.bestStreak(days))
    }

    @Test fun lentDates() {
        assertEquals(LocalDate.of(2026, 4, 5), Observances.westernEaster(2026))
        assertEquals(LocalDate.of(2027, 3, 28), Observances.westernEaster(2027))
        assertEquals(LocalDate.of(2026, 2, 18), Observances.lent(2026).start)      // Ash Wednesday
        assertEquals(LocalDate.of(2026, 4, 12), Observances.orthodoxEaster(2026))
        assertEquals(LocalDate.of(2027, 5, 2), Observances.orthodoxEaster(2027))
        assertEquals(LocalDate.of(2026, 2, 23), Observances.orthodoxLent(2026).start) // Clean Monday
    }

    @Test fun navratriApprox() {
        val n25 = Observances.navratris(2025, ist); val n26 = Observances.navratris(2026, ist)
        near(LocalDate.of(2025, 3, 30), n25.getOrNull(0)?.start)
        near(LocalDate.of(2025, 9, 22), n25.getOrNull(1)?.start)
        near(LocalDate.of(2026, 3, 19), n26.getOrNull(0)?.start)
        near(LocalDate.of(2026, 10, 11), n26.getOrNull(1)?.start)
    }

    @Test fun ekadashiApprox() {
        val e = Observances.ekadashis(LocalDate.of(2025, 10, 25), LocalDate.of(2025, 12, 20), ist)
        listOf(LocalDate.of(2025, 11, 1), LocalDate.of(2025, 11, 15), LocalDate.of(2025, 12, 1), LocalDate.of(2025, 12, 15)).forEach { x ->
            near(x, e.minByOrNull { abs(it.toEpochDay() - x.toEpochDay()) })
        }
        assertEquals(4, e.size)
    }
}
