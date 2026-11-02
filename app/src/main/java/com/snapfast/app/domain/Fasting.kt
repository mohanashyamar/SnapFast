package com.snapfast.app.domain

import com.snapfast.app.L10n
import com.snapfast.app.R

import com.snapfast.app.data.MealEntity
import com.snapfast.app.data.Settings
import java.time.*

enum class Protocol(val id: String, private val en: String, val labelRes: Int, val fastHours: Int, val premium: Boolean = false) {
    P12_12("12:12", "12:12 — gentle start, 12h fast", R.string.proto_12_12, 12),
    P14_10("14:10", "14:10 — 14h fast, 10h eating", R.string.proto_14_10, 14),
    P16_8("16:8", "16:8 — 16h fast, 8h eating", R.string.proto_16_8, 16),
    P18_6("18:6", "18:6 — 18h fast, 6h eating", R.string.proto_18_6, 18),
    OMAD("OMAD", "OMAD — one meal (23:1)", R.string.proto_omad, 23),
    P5_2("5:2", "5:2 — 2 low-calorie days/week", R.string.proto_5_2, 0),
    CUSTOM("custom", "Custom fasting hours", R.string.proto_custom, -1, premium = true);

    val label: String get() = L10n.f(labelRes, en)

    companion object { fun of(id: String) = entries.firstOrNull { it.id == id } ?: P16_8 }
}

data class FastingStatus(
    val inEatingWindow: Boolean,
    val windowStart: LocalDateTime?,  // today's/current window start (null for 5:2)
    val windowEnd: LocalDateTime?,
    val nextChange: LocalDateTime?,   // when the phase flips
    val progress: Float,              // 0..1 progress through the current phase
    val isLowDay: Boolean,
    val calorieTarget: Int,
    val manualFast: Boolean = false,  // a "Start fast now" fast is running
    val fastStartedAt: LocalDateTime? = null,
)

object FastingEngine {
    fun fastHours(s: Settings): Int {
        val p = Protocol.of(s.protocolId)
        val h = if (p == Protocol.CUSTOM) s.customFastHours.coerceIn(12, 23) else p.fastHours
        return EdSafeguard.cap(h, s.edSafeguard)
    }

    /** Target hours for a manual fast (5:2 has no daily fast, so 16h is used). */
    fun manualTargetHours(s: Settings) = EdSafeguard.cap(programTarget(s) ?: fastHours(s).takeIf { it > 0 } ?: 16, s.edSafeguard)
    /** Today's target from an active guided program, if any. */
    fun programTarget(s: Settings, today: LocalDate = LocalDate.now()): Int? = Programs.byId(s.programId)?.let { p ->
        Programs.dayOf(p, s.programStart, today.toEpochDay())?.takeIf { it <= p.days }?.let { p.targetFor(it) } }

    fun status(s: Settings, now: LocalDateTime = LocalDateTime.now()): FastingStatus {
        val p = Protocol.of(s.protocolId)
        if (s.activeFastStart > 0) {
            val start = LocalDateTime.ofInstant(Instant.ofEpochMilli(s.activeFastStart), ZoneId.systemDefault())
            val target = start.plusHours(manualTargetHours(s).toLong())
            val low = p == Protocol.P5_2 && now.dayOfWeek.value in s.lowDays
            return FastingStatus(false, null, null, target,
                Duration.between(start, now).toMinutes() / (manualTargetHours(s) * 60f), low,
                if (low) s.lowDayCalories else s.calorieTarget, manualFast = true, fastStartedAt = start)
        }
        if (p == Protocol.P5_2) {
            val low = now.dayOfWeek.value in s.lowDays
            val dayStart = now.toLocalDate().atStartOfDay()
            val frac = Duration.between(dayStart, now).toMinutes() / 1440f
            return FastingStatus(true, null, null, dayStart.plusDays(1), frac, low,
                if (low) s.lowDayCalories else s.calorieTarget)
        }
        val eatMinutes = (24 - fastHours(s)) * 60L
        // Find the most recent window start <= now.
        var start = now.toLocalDate().atStartOfDay().plusMinutes(s.eatingStartMinute.toLong())
        if (start.isAfter(now)) start = start.minusDays(1)
        val end = start.plusMinutes(eatMinutes)
        return if (now.isBefore(end)) {
            FastingStatus(true, start, end, end,
                Duration.between(start, now).toMinutes() / eatMinutes.toFloat(), false, s.calorieTarget)
        } else {
            val nextStart = start.plusDays(1)
            val fastMin = Duration.between(end, nextStart).toMinutes().toFloat()
            FastingStatus(false, nextStart, nextStart.plusMinutes(eatMinutes), nextStart,
                Duration.between(end, now).toMinutes() / fastMin, false, s.calorieTarget)
        }
    }

    fun isWithinWindow(s: Settings, at: LocalDateTime) = status(s, at).inEatingWindow

    /**
     * Streak = consecutive days (ending today, or yesterday if nothing logged yet today) with at
     * least one meal, every meal inside the window, and calories at or under that day's target.
     */
    fun streak(s: Settings, meals: List<MealEntity>, today: LocalDate = LocalDate.now()): Int {
        val byDay = meals.groupBy { Instant.ofEpochMilli(it.timestamp).atZone(ZoneId.systemDefault()).toLocalDate() }
        fun good(d: LocalDate): Boolean {
            val m = byDay[d] ?: return false
            val target = status(s, d.atTime(12, 0)).calorieTarget
            return m.all { it.withinWindow } && m.sumOf { it.calories } <= target
        }
        var d = if (byDay.containsKey(today)) today else today.minusDays(1)
        var n = 0
        while (good(d)) { n++; d = d.minusDays(1) }
        return n
    }
}
