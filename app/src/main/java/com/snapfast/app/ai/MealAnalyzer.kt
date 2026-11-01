package com.snapfast.app.ai

import android.content.Context
import android.net.Uri
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.label.ImageLabeling
import com.google.mlkit.vision.label.defaults.ImageLabelerOptions
import kotlinx.coroutines.tasks.await

data class MealEstimate(
    val name: String,
    val calories: Int,
    val proteinG: Float,
    val carbsG: Float,
    val fatG: Float,
    val confidence: Float,
    val labels: List<String>,
    val source: String,
)

/** Pluggable AI estimator. Swap implementations without touching the UI. */
interface MealAnalyzer {
    suspend fun analyze(photo: Uri, hint: String? = null): MealEstimate
}

/** Typical per-serving values (approximate, for estimation only; not medical advice). */
data class Food(val name: String, val kcal: Int, val p: Float, val c: Float, val f: Float, val keys: List<String>)

object FoodDb {
    val foods = listOf(
        Food("Salad bowl", 180, 5f, 15f, 11f, listOf("salad", "vegetable", "leaf", "lettuce")),
        Food("Pizza (2 slices)", 570, 24f, 70f, 21f, listOf("pizza")),
        Food("Burger", 540, 28f, 40f, 29f, listOf("burger", "hamburger", "sandwich")),
        Food("Pasta plate", 480, 16f, 80f, 10f, listOf("pasta", "noodle", "spaghetti")),
        Food("Rice & curry", 620, 22f, 85f, 20f, listOf("rice", "curry")),
        Food("Grilled chicken plate", 450, 45f, 25f, 18f, listOf("chicken", "meat", "poultry")),
        Food("Steak plate", 650, 50f, 20f, 40f, listOf("steak", "beef")),
        Food("Fish & vegetables", 400, 38f, 20f, 18f, listOf("fish", "seafood", "sushi")),
        Food("Eggs & toast", 380, 20f, 30f, 19f, listOf("egg", "breakfast", "toast", "bread")),
        Food("Fruit bowl", 150, 2f, 38f, 0.5f, listOf("fruit", "banana", "apple", "berry", "orange")),
        Food("Dessert", 420, 5f, 55f, 20f, listOf("cake", "dessert", "cookie", "ice cream", "chocolate", "baked goods")),
        Food("Soup bowl", 220, 10f, 25f, 8f, listOf("soup")),
        Food("Smoothie / drink", 250, 6f, 45f, 4f, listOf("drink", "juice", "smoothie", "cup", "coffee")),
    )
    val default = Food("Mixed meal", 500, 25f, 55f, 18f, emptyList())

    fun match(terms: List<String>): Food? {
        val t = terms.map { it.lowercase() }
        return foods.firstOrNull { f -> f.keys.any { k -> t.any { it.contains(k) } } }
    }
}

private fun Food.toEstimate(conf: Float, labels: List<String>, source: String) =
    MealEstimate(name, kcal, p, c, f, conf, labels, source)

/**
 * On-device analyzer: ML Kit image labeling (bundled model, runs offline), mapped onto [FoodDb].
 * Falls back to the user's text hint, then a generic "mixed meal" default. Values are rough
 * estimates; the user can edit them before saving.
 */
class OnDeviceMealAnalyzer(private val ctx: Context) : MealAnalyzer {
    override suspend fun analyze(photo: Uri, hint: String?): MealEstimate {
        val labels = runCatching {
            val labeler = ImageLabeling.getClient(ImageLabelerOptions.DEFAULT_OPTIONS)
            try {
                labeler.process(InputImage.fromFilePath(ctx, photo)).await()
                    .filter { it.confidence > 0.5f }.map { it.text }
            } finally { labeler.close() }
        }.getOrDefault(emptyList())
        hint?.takeIf { it.isNotBlank() }?.let { h -> FoodDb.match(listOf(h))?.let { return it.toEstimate(0.7f, labels, "heuristic") } }
        FoodDb.match(labels)?.let { return it.toEstimate(0.5f, labels, "mlkit") }
        return FoodDb.default.toEstimate(0.2f, labels, "heuristic")
    }
}

/**
 * Stub for a cloud vision/nutrition API. Not wired to any service: replace the body with an
 * HTTPS call (and add the INTERNET permission + data-safety disclosure) when you pick a provider.
 */
class CloudMealAnalyzerStub(private val fallback: MealAnalyzer) : MealAnalyzer {
    override suspend fun analyze(photo: Uri, hint: String?): MealEstimate =
        fallback.analyze(photo, hint).copy(source = "cloud_stub")
}
