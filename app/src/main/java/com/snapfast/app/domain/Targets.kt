package com.snapfast.app.domain

import com.snapfast.app.data.Profile
import com.snapfast.app.data.Sex
import kotlin.math.roundToInt

data class Targets(val bmr: Int, val tdee: Int, val calories: Int, val proteinG: Int, val carbsG: Int, val fatG: Int)

/** Mifflin-St Jeor BMR × activity factor, adjusted for goal. General guidance only, not medical advice. */
object TargetCalculator {
    fun bmr(p: Profile): Float =
        10f * p.weightKg + 6.25f * p.heightCm - 5f * p.age + if (p.sex == Sex.MALE) 5f else -161f

    fun compute(p: Profile): Targets {
        val bmr = bmr(p)
        val tdee = bmr * p.activity.factor
        val floor = if (p.sex == Sex.MALE) 1500 else 1200   // conservative minimum
        val kcal = (tdee + p.goal.kcalDelta).roundToInt().coerceAtLeast(floor)
        val protein = (p.weightKg * p.goal.proteinPerKg).roundToInt()
        val fat = (kcal * 0.25f / 9f).roundToInt()
        val carbs = ((kcal - protein * 4 - fat * 9) / 4f).roundToInt().coerceAtLeast(50)
        return Targets(bmr.roundToInt(), tdee.roundToInt(), kcal, protein, carbs, fat)
    }
}
