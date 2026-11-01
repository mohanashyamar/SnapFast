package com.snapfast.wear

import android.content.Context
import java.time.LocalDateTime
import java.time.ZoneId

/** Fasting state mirrored from the phone. Pure calculation in [progress] so it is unit-testable. */
data class FastState(val activeStart: Long, val targetH: Int, val fastH: Int, val eatStartMin: Int, val at: Long) {
    data class View(val fasting: Boolean, val fraction: Float, val remainingMin: Long)

    fun progress(now: Long, zone: ZoneId = ZoneId.systemDefault()): View {
        if (activeStart > 0) {
            val total = targetH * 60L; val el = (now - activeStart) / 60_000
            return View(true, (el.toFloat() / total).coerceIn(0f, 1f), (total - el).coerceAtLeast(0))
        }
        if (fastH <= 0) return View(false, 0f, 0)
        val eatMin = (24 - fastH) * 60L
        val t = LocalDateTime.ofInstant(java.time.Instant.ofEpochMilli(now), zone)
        val mod = ((t.hour * 60 + t.minute) - eatStartMin).mod(1440).toLong()
        return if (mod < eatMin) View(false, mod.toFloat() / eatMin, eatMin - mod)
        else View(true, (mod - eatMin).toFloat() / (fastH * 60), 1440 - mod)
    }

    companion object {
        private const val SP = "fast"
        fun load(ctx: Context): FastState? {
            val p = ctx.getSharedPreferences(SP, Context.MODE_PRIVATE)
            if (!p.contains("at")) return null
            return FastState(p.getLong("activeStart", 0), p.getInt("targetH", 16), p.getInt("fastH", 16), p.getInt("eatStartMin", 720), p.getLong("at", 0))
        }
        fun save(ctx: Context, s: FastState) = ctx.getSharedPreferences(SP, Context.MODE_PRIVATE).edit()
            .putLong("activeStart", s.activeStart).putInt("targetH", s.targetH).putInt("fastH", s.fastH)
            .putInt("eatStartMin", s.eatStartMin).putLong("at", s.at).apply()
        fun fmt(min: Long) = "%d:%02d".format(min / 60, min % 60)
    }
}
