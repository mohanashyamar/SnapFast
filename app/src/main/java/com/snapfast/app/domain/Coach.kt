package com.snapfast.app.domain

/** Verdict for "does this break my fast?". */
enum class Verdict { NO, MINIMAL, YES }

data class FastCheck(val key: String, val verdict: Verdict, val kcal: Int)

/**
 * Rule-based check for time-restricted eating. In Ramadan mode every food or drink (including water) breaks the
 * fast — that is a religious rule, not a calorie rule. Values are typical; this is not medical advice.
 */
object FastBreak {
    val items = listOf(
        FastCheck("water", Verdict.NO, 0), FastCheck("sparkling_water", Verdict.NO, 0),
        FastCheck("black_coffee", Verdict.NO, 2), FastCheck("plain_tea", Verdict.NO, 2), FastCheck("herbal_tea", Verdict.NO, 2),
        FastCheck("electrolytes", Verdict.NO, 0), FastCheck("medication", Verdict.NO, 0),
        FastCheck("coffee_splash_milk", Verdict.MINIMAL, 10), FastCheck("sugar_free_gum", Verdict.MINIMAL, 5),
        FastCheck("diet_soda", Verdict.MINIMAL, 1), FastCheck("lemon_water", Verdict.MINIMAL, 3),
        FastCheck("apple_cider_vinegar", Verdict.MINIMAL, 3),
        FastCheck("coffee_sugar", Verdict.YES, 20), FastCheck("latte", Verdict.YES, 130), FastCheck("karak", Verdict.YES, 120),
        FastCheck("juice", Verdict.YES, 110), FastCheck("milk", Verdict.YES, 120), FastCheck("bone_broth", Verdict.YES, 40),
        FastCheck("protein_shake", Verdict.YES, 150), FastCheck("bcaa", Verdict.YES, 20), FastCheck("honey", Verdict.YES, 60),
        FastCheck("dates", Verdict.YES, 66), FastCheck("soda", Verdict.YES, 140), FastCheck("smoothie", Verdict.YES, 200),
    )
    fun byKcal(kcal: Int) = when { kcal <= 5 -> Verdict.NO; kcal <= 15 -> Verdict.MINIMAL; else -> Verdict.YES }
    fun check(item: FastCheck, ramadan: Boolean): Verdict =
        if (ramadan && item.key != "medication") Verdict.YES else item.verdict
    fun checkKcal(kcal: Int, ramadan: Boolean) = if (ramadan) Verdict.YES else byKcal(kcal)
}

enum class Tip { OUTSIDE_WINDOW, PROTEIN_GOOD, PROTEIN_LOW, BIG_AFTER_LONG_FAST, OVER_TARGET, FIBER_VEG, IFTAR_DATES_WATER, SUHOOR_SLOW, HYDRATE_RAMADAN, FAST_DONE, FAST_SHORT, FAST_LONG_CHECK }

data class MealCtx(val kcal: Int, val proteinG: Float, val carbsG: Float, val inWindow: Boolean, val hoursFasted: Double,
                   val dayKcal: Int, val target: Int, val name: String = "", val ramadan: Boolean = false, val iftarMeal: Boolean = false, val suhoorMeal: Boolean = false)

/** "Fits my fast" coach: deterministic, on-device, max 2 tips, gentle wording lives in strings. */
object Coach {
    fun afterMeal(m: MealCtx): List<Tip> {
        val t = mutableListOf<Tip>()
        if (m.ramadan) {
            if (m.iftarMeal) t += Tip.IFTAR_DATES_WATER
            if (m.suhoorMeal) t += Tip.SUHOOR_SLOW
            t += Tip.HYDRATE_RAMADAN
        } else if (!m.inWindow) t += Tip.OUTSIDE_WINDOW
        if (m.hoursFasted >= 16 && m.kcal >= 900) t += Tip.BIG_AFTER_LONG_FAST
        if (m.dayKcal > m.target * 1.1) t += Tip.OVER_TARGET
        val pShare = if (m.kcal > 0) m.proteinG * 4 / m.kcal else 0f
        if (m.kcal >= 250 && pShare >= 0.25f) t += Tip.PROTEIN_GOOD
        else if (m.kcal >= 250 && pShare < 0.12f) t += Tip.PROTEIN_LOW
        if (t.size < 2 && m.kcal >= 300) t += Tip.FIBER_VEG
        return t.distinct().take(2)
    }
    fun afterFast(hours: Double, targetHours: Int): Tip = when {
        hours >= 24 -> Tip.FAST_LONG_CHECK
        hours >= targetHours -> Tip.FAST_DONE
        else -> Tip.FAST_SHORT
    }
}

/** Break-fast suggestions from the regional dish DB: lighter, protein-forward, Ramadan staples first. */
object BreakFast {
    fun suggest(cuisine: String?, ramadan: Boolean, n: Int = 5): List<Dish> {
        val pool = Regions.rank(CuisineDb.dishes.filter { (cuisine == null || it.cuisine == cuisine || Regions.score(it, CuisineDb.regionPicks) == 2) && Diet.allowed(it) && "treat" !in it.tags }, CuisineDb.regionPicks)
        // "vrat" tags are kept in the data but not auto-suggested: vrat rules differ by family and tradition (v0.9 note).
        val ram = if (ramadan) (Ramadan.foodKeys.mapNotNull { k -> CuisineDb.dishes.firstOrNull { it.key == k } } + pool.filter { "iftar" in it.tags }).filter { Diet.allowed(it) } else emptyList()
        val light = pool.filter { it.kcal in 60..450 && it.key !in Ramadan.foodKeys }
            .sortedByDescending { (it.p * 4 + 1) / (it.kcal + 50) }
        return (ram.take(3) + light).distinctBy { it.key }.take(n)
    }
}

enum class CyclePhase { MENSTRUAL, FOLLICULAR, OVULATION, LUTEAL }

/** Opt-in cycle awareness: gentle suggestions only. Off entirely during pregnancy/breastfeeding. */
object Cycle {
    fun phase(dayOfCycle: Int, length: Int = 28): CyclePhase {
        val d = ((dayOfCycle - 1).mod(length)) + 1
        val ov = length - 14
        return when { d <= 5 -> CyclePhase.MENSTRUAL; d < ov - 1 -> CyclePhase.FOLLICULAR; d <= ov + 1 -> CyclePhase.OVULATION; else -> CyclePhase.LUTEAL }
    }
    /** Average cycle length from logged period starts (needs 2+ starts; ignores implausible gaps). */
    fun averageLength(starts: List<Long>): Int? {
        val gaps = starts.sorted().zipWithNext { a, b -> (b - a).toInt() }.filter { it in 18..45 }
        return if (gaps.isEmpty()) null else Math.round(gaps.average()).toInt()
    }
    /** Estimated next period start (epoch day) - an estimate only, never used for contraception or medical decisions. */
    fun nextStart(last: Long, length: Int, today: Long): Long? {
        if (last <= 0) return null
        var n = last + length; while (n < today) n += length
        return n
    }
    /** Suggested max fasting hours for the phase (gentler during menstruation and late luteal). */
    fun suggestedMaxFast(p: CyclePhase, planHours: Int) = when (p) {
        CyclePhase.MENSTRUAL, CyclePhase.LUTEAL -> minOf(planHours, 13)
        else -> planHours
    }
}
