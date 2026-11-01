package com.snapfast.app.domain

import com.snapfast.app.L10n
import com.snapfast.app.R

import com.snapfast.app.data.*
import java.time.*
import kotlin.math.roundToInt

data class WeekStats(val daysLogged: Int, val avgKcal: Int, val avgProtein: Int, val inWindowPct: Int,
                     val daysOnTarget: Int, val fastsCompleted: Int, val avgFastH: Float, val avgWaterMl: Int)

data class WeeklyInsights(val thisWeek: WeekStats, val lastWeek: WeekStats, val weightChangeKg: Float?, val tips: List<String>)

/** Premium weekly insights: last 7 days vs the 7 before, computed locally. */
object InsightsEngine {
    private fun day(ms: Long) = Instant.ofEpochMilli(ms).atZone(ZoneId.systemDefault()).toLocalDate()

    fun stats(s: Settings, meals: List<MealEntity>, fasts: List<FastEntity>, water: List<WaterEntity>, from: LocalDate, to: LocalDate): WeekStats {
        fun inRange(ms: Long) = day(ms).let { !it.isBefore(from) && !it.isAfter(to) }
        val m = meals.filter { inRange(it.timestamp) }
        val byDay = m.groupBy { day(it.timestamp) }
        val f = fasts.filter { inRange(it.startMs) }
        val w = water.filter { inRange(it.timestamp) }
        val days = byDay.size
        return WeekStats(
            daysLogged = days,
            avgKcal = if (days == 0) 0 else (m.sumOf { it.calories } / days.toFloat()).roundToInt(),
            avgProtein = if (days == 0) 0 else (m.sumOf { it.proteinG.toDouble() } / days).roundToInt(),
            inWindowPct = if (m.isEmpty()) 0 else m.count { it.withinWindow } * 100 / m.size,
            daysOnTarget = byDay.count { (d, l) -> l.sumOf { it.calories } <= FastingEngine.status(s, d.atTime(12, 0)).calorieTarget },
            fastsCompleted = f.count { it.completed },
            avgFastH = if (f.isEmpty()) 0f else f.map { it.hours }.average().toFloat(),
            avgWaterMl = w.groupBy { day(it.timestamp) }.let { g -> if (g.isEmpty()) 0 else g.values.sumOf { l -> l.sumOf { it.ml } } / 7 },
        )
    }

    fun weekly(s: Settings, meals: List<MealEntity>, fasts: List<FastEntity>, water: List<WaterEntity>, weights: List<WeightEntity>,
               today: LocalDate = LocalDate.now()): WeeklyInsights {
        val a = stats(s, meals, fasts, water, today.minusDays(6), today)
        val b = stats(s, meals, fasts, water, today.minusDays(13), today.minusDays(7))
        val recent = weights.filter { !day(it.timestamp).isBefore(today.minusDays(13)) }.sortedBy { it.timestamp }
        val change = if (recent.size >= 2) recent.last().kg - recent.first().kg else null
        val tips = buildList {
            if (a.daysLogged < 5) add(L10n.f(R.string.tip_days, "You logged %1\$d of 7 days. Logging most days makes the trends more reliable.", a.daysLogged))
            if (a.avgProtein in 1 until s.proteinTarget) add(L10n.f(R.string.tip_protein, "Average protein %1\$d g is below your %2\$d g target.", a.avgProtein, s.proteinTarget))
            if (a.inWindowPct in 1..79) add(L10n.f(R.string.tip_window, "%1\$d%% of meals were outside your eating window.", 100 - a.inWindowPct))
            if (a.avgWaterMl in 1 until s.waterTargetMl) add(L10n.f(R.string.tip_water, "Average water %1\$d ml/day vs %2\$d ml target.", a.avgWaterMl, s.waterTargetMl))
            if (b.daysLogged > 0 && a.avgKcal > 0) {
                val d = a.avgKcal - b.avgKcal
                add(if (d >= 0) L10n.f(R.string.tip_kcal_up, "Average calories up %1\$d kcal vs the previous week.", d)
                    else L10n.f(R.string.tip_kcal_down, "Average calories down %1\$d kcal vs the previous week.", -d))
            }
            if (a.fastsCompleted > b.fastsCompleted) add(L10n.f(R.string.tip_fasts, "You completed more fasts than last week (%1\$d vs %2\$d).", a.fastsCompleted, b.fastsCompleted))
            if (isEmpty()) add(L10n.f(R.string.tip_keep, "Keep logging. Insights appear as data builds up."))
        }
        return WeeklyInsights(a, b, change, tips)
    }
}
