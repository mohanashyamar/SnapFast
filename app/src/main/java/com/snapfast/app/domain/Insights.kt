package com.snapfast.app.domain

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
            if (a.daysLogged < 5) add("You logged ${a.daysLogged} of 7 days. Logging most days makes the trends more reliable.")
            if (a.avgProtein in 1 until s.proteinTarget) add("Average protein ${a.avgProtein} g is below your ${s.proteinTarget} g target.")
            if (a.inWindowPct in 1..79) add("${100 - a.inWindowPct}% of meals were outside your eating window.")
            if (a.avgWaterMl in 1 until s.waterTargetMl) add("Average water ${a.avgWaterMl} ml/day vs ${s.waterTargetMl} ml target.")
            if (b.daysLogged > 0 && a.avgKcal > 0) {
                val d = a.avgKcal - b.avgKcal
                add("Average calories ${if (d >= 0) "up" else "down"} ${kotlin.math.abs(d)} kcal vs the previous week.")
            }
            if (a.fastsCompleted > b.fastsCompleted) add("You completed more fasts than last week (${a.fastsCompleted} vs ${b.fastsCompleted}).")
            if (isEmpty()) add("Keep logging. Insights appear as data builds up.")
        }
        return WeeklyInsights(a, b, change, tips)
    }
}
