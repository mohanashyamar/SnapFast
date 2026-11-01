package com.snapfast.app.domain

import kotlin.math.abs
import kotlin.math.roundToInt

// ---------- Guided programs (offline) ----------
data class Program(val id: String, val days: Int, val targets: List<Int>) {
    fun targetFor(day: Int) = targets[(day - 1).coerceIn(0, days - 1)]
}

object Programs {
    const val LESSONS = 14
    val ALL = listOf(
        Program("p7", 7, listOf(12, 12, 13, 13, 14, 14, 14)),
        Program("p14", 14, listOf(13, 13, 14, 14, 15, 15, 16, 16, 16, 16, 16, 16, 16, 16)),
        Program("p30", 30, List(30) { d -> when { d < 4 -> 14; d < 8 -> 15; d % 7 == 6 -> 14; else -> 16 } }),
    )
    fun byId(id: String) = ALL.firstOrNull { it.id == id }
    /** 1-based day in program, or null if not started / finished long ago. */
    fun dayOf(p: Program, startEpochDay: Long, todayEpochDay: Long): Int? {
        val d = (todayEpochDay - startEpochDay + 1).toInt()
        return if (d < 1) null else d
    }
    fun lessonFor(day: Int) = (day - 1).mod(LESSONS) + 1
    /** Days (1-based) on which a fast reaching that day's target ended. [fastEnds] = (epochDay, hours). */
    fun completedDays(p: Program, startEpochDay: Long, fastEnds: List<Pair<Long, Float>>): Set<Int> =
        fastEnds.mapNotNull { (day, h) ->
            val n = (day - startEpochDay + 1).toInt()
            if (n in 1..p.days && h >= p.targetFor(n)) n else null
        }.toSet()
    /** Lower targets for gentle / cycle-aware users: never above [cap]. */
    fun cappedTarget(p: Program, day: Int, cap: Int?) = cap?.let { minOf(it, p.targetFor(day)) } ?: p.targetFor(day)
}

// ---------- Fasting stages (general information) ----------
enum class Stage(val fromH: Int) { FED(0), EARLY(4), FAT_BURN(12), KETOSIS(18), AUTOPHAGY(24) }
object Stages {
    fun at(hours: Double): Stage = Stage.entries.last { hours >= it.fromH }
    val SOURCES = listOf(
        "Anton SD et al. Flipping the metabolic switch. Obesity 2018;26:254-268. doi:10.1002/oby.22065",
        "de Cabo R, Mattson MP. Effects of intermittent fasting on health, aging, and disease. N Engl J Med 2019;381:2541-2551. doi:10.1056/NEJMra1905136",
        "Cahill GF Jr. Fuel metabolism in starvation. Annu Rev Nutr 2006;26:1-22. doi:10.1146/annurev.nutr.26.061505.111258",
        "Bagherniya M et al. The effect of fasting or calorie restriction on autophagy induction: a review of the literature. Ageing Res Rev 2018;47:183-197. doi:10.1016/j.arr.2018.08.004",
    )
}

// ---------- Meal plans from the dish DB ----------
enum class Slot { FIRST, SECOND, SNACK }
data class PlannedMeal(val slot: Slot, val minuteOfDay: Int, val dish: Dish, val portion: Float) {
    val kcal get() = (dish.kcal * portion).roundToInt()
    val protein get() = dish.p * portion
}
object MealPlanner {
    /** Splits the day's calories over the eating window and picks dishes from [pool] closest to each slot,
     *  preferring protein-dense ones. Rich/fried/dessert dishes ("treat") and culturally avoided tags are skipped. Portions are scaled 0.5–1.5× (rounded to 0.25). Deterministic per [seed]. */
    fun plan(pool: List<Dish>, kcal: Int, proteinG: Int, windowStartMin: Int, windowHours: Int, seed: Int = 0,
             avoid: Set<String> = Diet.avoid()): List<PlannedMeal> {
        if (pool.isEmpty()) return emptyList()
        val slots = when {
            windowHours <= 2 -> listOf(Slot.FIRST to 1.0)
            windowHours <= 6 -> listOf(Slot.FIRST to 0.55, Slot.SECOND to 0.45)
            else -> listOf(Slot.FIRST to 0.4, Slot.SECOND to 0.4, Slot.SNACK to 0.2)
        }
        val used = mutableSetOf<String>()
        val pDensityGoal = proteinG * 4f / kcal.coerceAtLeast(1)
        return slots.mapIndexed { i, (slot, share) ->
            val target = kcal * share
            val offset = when (slot) { Slot.FIRST -> 0; Slot.SECOND -> (windowHours * 60 * 0.6).toInt(); Slot.SNACK -> (windowHours * 60 * 0.3).toInt() }
            val ranked = pool.filter { it.key !in used && it.kcal > 40 && "treat" !in it.tags && it.tags.none { t -> t in avoid } && (!FoodPrefs.custom || FoodPrefs.allowed(it)) }
                .filter { if (slot == Slot.SNACK) it.kcal <= target * 1.6 else it.kcal >= 150 }
                .sortedBy { d ->
                    val portion = portionFor(d, target)
                    abs(d.kcal * portion - target) / target + maxOf(0f, pDensityGoal - d.p * 4f / d.kcal) * 2f
                }.take(5)
            val d = ranked.getOrNull((seed + i) % ranked.size.coerceAtLeast(1)) ?: return@mapIndexed null
            used += d.key
            PlannedMeal(slot, (windowStartMin + offset) % 1440, d, portionFor(d, target))
        }.filterNotNull().sortedBy { (it.minuteOfDay - windowStartMin).mod(1440) }
    }
    fun portionFor(d: Dish, target: Double): Float = ((target / d.kcal).coerceIn(0.5, 1.5) * 4).roundToInt() / 4f
}

// ---------- Achievements ----------
enum class Badge(val goal: Int) { FIRST_FAST(1), FAST_16(1), FAST_18(1), STREAK_3(3), STREAK_7(7), STREAK_30(30), FASTS_10(10), MEALS_10(10), MEALS_50(50), HYDRATED(1), PROGRAM(1) }
data class BadgeState(val badge: Badge, val progress: Int) { val earned get() = progress >= badge.goal }
data class ActivityStats(val fastHours: List<Float>, val bestStreak: Int, val meals: Int, val waterGoalDays: Int, val programsDone: Int)
object Achievements {
    fun compute(s: ActivityStats): List<BadgeState> {
        val completed = s.fastHours.count { it >= 12f }
        val longest = s.fastHours.maxOrNull() ?: 0f
        return Badge.entries.map { b ->
            BadgeState(b, when (b) {
                Badge.FIRST_FAST -> completed.coerceAtMost(1)
                Badge.FAST_16 -> if (longest >= 16f) 1 else 0
                Badge.FAST_18 -> if (longest >= 18f) 1 else 0
                Badge.STREAK_3, Badge.STREAK_7, Badge.STREAK_30 -> s.bestStreak.coerceAtMost(b.goal)
                Badge.FASTS_10 -> completed.coerceAtMost(10)
                Badge.MEALS_10, Badge.MEALS_50 -> s.meals.coerceAtMost(b.goal)
                Badge.HYDRATED -> s.waterGoalDays.coerceAtMost(1)
                Badge.PROGRAM -> s.programsDone.coerceAtMost(1)
            })
        }
    }
    /** Run of consecutive days ending today (or yesterday, so a streak isn't "lost" before today's fast ends). */
    fun currentStreak(days: Collection<Long>, today: Long): Int {
        val s = days.toHashSet(); var d = if (today in s) today else today - 1; var n = 0
        while (d in s) { n++; d-- }
        return n
    }
    /** Longest run of consecutive days present in [days] (epoch days). */
    fun bestStreak(days: Collection<Long>): Int {
        val s = days.toSortedSet(); var best = 0; var run = 0; var prev = Long.MIN_VALUE
        for (d in s) { run = if (d == prev + 1) run + 1 else 1; best = maxOf(best, run); prev = d }
        return best
    }
}
