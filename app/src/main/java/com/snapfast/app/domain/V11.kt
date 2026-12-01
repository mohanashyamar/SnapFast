package com.snapfast.app.domain

import kotlin.math.roundToInt

/** v1.1 photo-calorie helpers (docs/UI_POLISH_PLAN.md §5). Pure Kotlin so they are unit-tested. */

enum class PhotoIssue { BLUR, DARK, GLARE }

object PhotoQuality {
    const val DARK_MEAN = 55.0        // mean luminance 0..255
    const val GLARE_SHARE = 0.08      // share of blown-out pixels
    const val BLUR_VARIANCE = 60.0    // Laplacian variance below this = blurry (estimate, tune on devices)

    /** [lum] = row-major luminance 0..255 of a small (e.g. 128 px) copy of the photo. */
    fun assess(lum: IntArray, w: Int, h: Int): Set<PhotoIssue> {
        if (w < 3 || h < 3 || lum.size < w * h) return emptySet()
        val out = mutableSetOf<PhotoIssue>()
        val mean = lum.average()
        if (mean < DARK_MEAN) out += PhotoIssue.DARK
        if (lum.count { it >= 250 }.toDouble() / lum.size > GLARE_SHARE) out += PhotoIssue.GLARE
        var sum = 0.0; var sq = 0.0; var n = 0
        for (y in 1 until h - 1) for (x in 1 until w - 1) {
            val i = y * w + x
            val l = (4 * lum[i] - lum[i - 1] - lum[i + 1] - lum[i - w] - lum[i + w]).toDouble()
            sum += l; sq += l * l; n++
        }
        val v = sq / n - (sum / n) * (sum / n)
        if (v < BLUR_VARIANCE && PhotoIssue.DARK !in out) out += PhotoIssue.BLUR
        return out
    }

    /** Hold the photo on the phone until the user retakes or chooses to analyze anyway. */
    fun holdUpload(issues: Set<PhotoIssue>): Boolean = issues.isNotEmpty()
}

/** Added cooking fat ("hidden fat") priors per regional dish. Values PENDING DIETITIAN REVIEW (estimates). */
object FatPriors {
    const val PENDING_REVIEW = true
    enum class Level(val typicalG: Float) { LOW(2f), TYPICAL(7f), HIGH(14f) }
    private val high = listOf("paratha", "biryani", "haleem", "nihari", "korma", "dal makhani", "butter", "samosa", "pakora", "bhaji", "puri", "poori",
        "halwa", "jalebi", "sheer khurma", "ghee", "kebab", "bhatura", "fried", "malai", "mughlai", "luqaimat", "kunafa", "baklava", "mandi", "kabsa")
    private val low = listOf("idli", "salad", "fruit", "dates", "soup", "dosa plain", "steamed", "boiled", "grilled", "oats", "yogurt", "curd", "lentil soup")
    private val creamy = listOf("korma", "makhani", "butter chicken", "kheer", "sheer khurma", "malai", "shake", "lassi", "custard", "payasam", "tea", "coffee", "pasta")
    fun prior(name: String): Level { val n = name.lowercase(); return when { high.any { it in n } -> Level.HIGH; low.any { it in n } -> Level.LOW; else -> Level.TYPICAL } }
    /** Ask about cream only for curries, desserts and drinks where it matters. */
    fun asksCream(name: String) = name.lowercase().let { n -> creamy.any { it in n } }
}

/** One-tap answers to "Cooked with oil, ghee or butter?". */
enum class FatAnswer(val factor: Float) { NONE(0f), LITTLE(0.5f), USUAL(1f), LOT(1.8f) }

object AddedFat {
    const val CREAM_G = 8f
    /** Used until the user taps an oil answer. Never [FatAnswer.USUAL]. */
    val BEFORE_CHOICE = FatAnswer.NONE
    fun grams(prior: FatPriors.Level, answer: FatAnswer, cream: Boolean, portion: Float): Float =
        (prior.typicalG * answer.factor + (if (cream) CREAM_G else 0f)) * portion.coerceIn(0.25f, 3f)
}

/** One-tap portion chips (no grams unless Advanced is opened). */
enum class PortionChip(val factor: Float) { SMALL(0.7f), USUAL(1f), LARGE(1.4f), DOUBLE(2f) }

/** Calories shown as a range with an "estimate" label. */
data class CalorieRange(val low: Int, val high: Int, val mid: Int)
object CalorieRanges {
    /** Spread grows with low photo confidence and with unknown added fat. Rounded to 10. */
    fun of(kcal: Int, confidence: Float, fatAnswered: Boolean): CalorieRange {
        val spread = 0.12f + (1f - confidence.coerceIn(0f, 1f)) * 0.2f + (if (fatAnswered) 0f else 0.08f)
        fun r10(x: Float) = ((x / 10f).roundToInt() * 10).coerceAtLeast(0)
        return CalorieRange(r10(kcal * (1 - spread)), r10(kcal * (1 + spread)), r10(kcal.toFloat()))
    }
}
