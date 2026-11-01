package com.snapfast.wear

import org.junit.Assert.*
import org.junit.Test
import java.time.ZoneOffset
import java.time.ZonedDateTime

class FastStateTest {
    private val z = ZoneOffset.UTC
    private fun at(h: Int, m: Int = 0) = ZonedDateTime.of(2026, 11, 1, h, m, 0, 0, z).toInstant().toEpochMilli()
    @Test fun scheduledWindow() {
        val s = FastState(0, 16, 16, 12 * 60, 0)
        val eat = s.progress(at(14), z); assertFalse(eat.fasting); assertEquals(6 * 60L, eat.remainingMin)
        val fast = s.progress(at(22), z); assertTrue(fast.fasting); assertEquals(14 * 60L, fast.remainingMin); assertEquals(2f / 16, fast.fraction, 0.01f)
    }
    @Test fun manualFast() {
        val v = FastState(at(8), 16, 16, 720, 0).progress(at(16), z)
        assertTrue(v.fasting); assertEquals(0.5f, v.fraction, 0.001f); assertEquals(8 * 60L, v.remainingMin)
    }
}
