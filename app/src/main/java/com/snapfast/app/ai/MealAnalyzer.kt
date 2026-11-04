package com.snapfast.app.ai

import com.snapfast.app.L10n
import com.snapfast.app.R

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.util.Base64
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.label.ImageLabeling
import com.google.mlkit.vision.label.defaults.ImageLabelerOptions
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.tasks.await
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.net.HttpURLConnection
import java.net.URL
import kotlin.math.roundToInt

/** One component of a (possibly mixed) plate, for ONE standard portion. */
data class MealItem(val name: String, val grams: Int, val kcal: Int, val p: Float, val c: Float, val f: Float)

enum class Confidence { LOW, MEDIUM, HIGH;
    companion object { fun of(x: Float) = when { x >= 0.75f -> HIGH; x >= 0.45f -> MEDIUM; else -> LOW } }
}

data class MealEstimate(
    val items: List<MealItem>,
    val portion: Float = 1f,              // user-adjustable multiplier (0.25x – 3x)
    val confidence: Float,
    val labels: List<String>,
    val source: String,
    val suggestions: List<Food> = emptyList(),
    val nameOverride: String? = null,
    val addedFatG: Float = 0f,            // v1.1 hidden fat from the quick question (oil/ghee/butter/cream)
    val fatAnswered: Boolean = false,
) {
    val name: String get() = nameOverride ?: items.joinToString(" + ") { it.name }.ifBlank { L10n.f(R.string.meal_default, "Meal") }
    val calories: Int get() = (items.sumOf { it.kcal } * portion + addedFatG * 9f).roundToInt()
    val proteinG: Float get() = items.sumOf { it.p.toDouble() }.toFloat() * portion
    val carbsG: Float get() = items.sumOf { it.c.toDouble() }.toFloat() * portion
    val fatG: Float get() = items.sumOf { it.f.toDouble() }.toFloat() * portion + addedFatG
    val grams: Int get() = (items.sumOf { it.grams } * portion).roundToInt()
    val level: Confidence get() = Confidence.of(confidence)

    /** Replace one item with a suggested food (user correction). */
    fun replaceItem(index: Int, food: Food) = copy(items = items.toMutableList().also {
        if (index in it.indices) it[index] = food.item() else it.add(food.item())
    }, confidence = 0.9f, nameOverride = null)
    fun addItem(food: Food) = copy(items = items + food.item(), nameOverride = null)
    fun removeItem(index: Int) = copy(items = items.filterIndexed { i, _ -> i != index })
}

interface MealAnalyzer {
    suspend fun analyze(photo: Uri, hint: String? = null): MealEstimate
}

/** Typical single-serving values (approximate, for estimation only; not medical advice). */
data class Food(val id: String, @androidx.annotation.StringRes val nameRes: Int, val grams: Int, val kcal: Int, val p: Float, val c: Float, val f: Float, val keys: List<String>,
                val label: String? = null, val cuisine: String? = null, val approx: Boolean = false) {
    val name: String get() = label ?: L10n.f(nameRes, id)
    fun item() = MealItem(name, grams, kcal, p, c, f)
}

object FoodDb {
    val foods = listOf(
        Food("Salad", R.string.food_salad, 150, 120, 3f, 10f, 8f, listOf("salad", "vegetable", "leaf", "lettuce", "produce")),
        Food("Pizza (2 slices)", R.string.food_pizza, 220, 570, 24f, 70f, 21f, listOf("pizza")),
        Food("Burger", R.string.food_burger, 220, 540, 28f, 40f, 29f, listOf("burger", "hamburger")),
        Food("Sandwich", R.string.food_sandwich, 180, 400, 18f, 45f, 15f, listOf("sandwich", "wrap")),
        Food("Pasta", R.string.food_pasta, 250, 400, 14f, 75f, 6f, listOf("pasta", "noodle", "spaghetti")),
        Food("Rice", R.string.food_rice, 180, 230, 4f, 50f, 0.5f, listOf("rice")),
        Food("Curry", R.string.food_curry, 200, 300, 15f, 15f, 18f, listOf("curry", "stew")),
        Food("Grilled chicken", R.string.food_grilled_chicken, 150, 250, 45f, 0f, 7f, listOf("chicken", "poultry", "meat")),
        Food("Steak", R.string.food_steak, 200, 500, 50f, 0f, 32f, listOf("steak", "beef")),
        Food("Fish", R.string.food_fish, 150, 280, 35f, 0f, 14f, listOf("fish", "seafood", "salmon")),
        Food("Sushi (8 pcs)", R.string.food_sushi, 240, 350, 14f, 60f, 6f, listOf("sushi")),
        Food("Eggs (2)", R.string.food_eggs, 100, 155, 13f, 1f, 11f, listOf("egg")),
        Food("Toast / bread", R.string.food_bread, 60, 160, 6f, 28f, 2f, listOf("bread", "toast", "baked")),
        Food("Fries", R.string.food_fries, 120, 380, 4f, 48f, 19f, listOf("fries", "french fries", "potato")),
        Food("Fruit", R.string.food_fruit, 150, 90, 1f, 23f, 0.3f, listOf("fruit", "banana", "apple", "berry", "orange")),
        Food("Dessert", R.string.food_dessert, 120, 420, 5f, 55f, 20f, listOf("cake", "dessert", "cookie", "ice cream", "chocolate")),
        Food("Soup", R.string.food_soup, 300, 200, 9f, 22f, 8f, listOf("soup")),
        Food("Smoothie / juice", R.string.food_smoothie, 350, 220, 5f, 45f, 3f, listOf("drink", "juice", "smoothie")),
        Food("Coffee with milk", R.string.food_coffee, 250, 70, 4f, 6f, 3f, listOf("coffee", "cup", "latte")),
        Food("Hummus & pita", R.string.food_hummus, 150, 350, 11f, 45f, 15f, listOf("hummus", "pita")),
        Food("Yogurt", R.string.food_yogurt, 170, 150, 15f, 10f, 5f, listOf("yogurt", "dairy")),
    )
    val default = Food("Mixed meal", R.string.food_mixed, 350, 500, 25f, 55f, 18f, emptyList())
    private val popular = listOf("Grilled chicken", "Rice", "Salad", "Pasta", "Eggs (2)", "Sandwich")

    fun matchAll(terms: List<String>): List<Food> {
        val t = terms.map { it.lowercase() }
        return foods.filter { f -> f.keys.any { k -> t.any { it.contains(k) } } }
    }
    fun match(terms: List<String>) = matchAll(terms).firstOrNull()
    fun search(q: String): List<Food> = if (q.isBlank()) emptyList() else
        foods.filter { it.name.contains(q, true) || it.keys.any { k -> k.contains(q.lowercase()) || q.lowercase().contains(k) } }
    fun byName(n: String) = foods.firstOrNull { it.id == n }

    /** Cuisine used to bias suggestions toward regional dishes (set from settings / device locale). */
    @Volatile var cuisine: String? = null
    fun suggestionsFor(current: List<String>, labels: List<String>): List<Food> {
        val regional = com.snapfast.app.domain.CuisineDb.matchLabels(labels, cuisine).take(3).map { it.toFood() }
        val fromLabels = regional + matchAll(labels)
        val pop = popular.mapNotNull(::byName)
        return (fromLabels + pop).distinct().filter { it.name !in current && it.id !in current }.take(5)
    }
}

/**
 * On-device analyzer: ML Kit image labeling (bundled model, runs offline) mapped onto [FoodDb].
 * Mixed plates: every matching category (max 3) becomes an item. Values are rough estimates.
 */
class OnDeviceMealAnalyzer(private val ctx: Context) : MealAnalyzer {
    private suspend fun labels(photo: Uri): List<Pair<String, Float>> = runCatching {
        val labeler = ImageLabeling.getClient(ImageLabelerOptions.DEFAULT_OPTIONS)
        try {
            labeler.process(InputImage.fromFilePath(ctx, photo)).await()
                .filter { it.confidence > 0.5f }.map { it.text to it.confidence }
        } finally { labeler.close() }
    }.getOrDefault(emptyList())

    override suspend fun analyze(photo: Uri, hint: String?): MealEstimate {
        val l = labels(photo)
        val names = l.map { it.first }
        val hintFoods = hint?.takeIf { it.isNotBlank() }?.split(",", "+", " and ")?.flatMap { FoodDb.matchAll(listOf(it.trim())).take(1) }.orEmpty()
        val labelFoods = FoodDb.matchAll(names)
        val (foods, conf, src) = when {
            hintFoods.isNotEmpty() -> Triple(hintFoods.distinct().take(3), 0.75f, "heuristic")
            labelFoods.isNotEmpty() -> {
                val matched = l.filter { (n, _) -> labelFoods.any { f -> f.keys.any { n.lowercase().contains(it) } } }
                Triple(labelFoods.take(3), (matched.maxOfOrNull { it.second } ?: 0.5f) * 0.7f, "mlkit")
            }
            else -> Triple(listOf(FoodDb.default), 0.2f, "heuristic")
        }
        val items = foods.map { it.item() }
        return MealEstimate(items, 1f, conf, names, src, FoodDb.suggestionsFor(items.map { it.name }, names))
    }
}

/**
 * Pluggable cloud nutrition analyzer. Endpoint/key come from BuildConfig (populated from
 * local.properties or env at build time); nothing is hardcoded. Falls back to on-device on any error.
 *
 * Request:  POST {url}  Authorization: Bearer {key}
 *           {"image_base64": "<jpeg>", "hint": "optional text"}
 * Response: {"confidence": 0.0-1.0, "items": [{"name": "...", "grams": 150, "calories": 250,
 *            "protein_g": 30, "carbs_g": 10, "fat_g": 8}]}
 */
class CloudNutritionAnalyzer(
    private val ctx: Context,
    private val url: String,
    private val apiKey: String,
    private val fallback: MealAnalyzer,
) : MealAnalyzer {
    val configured get() = url.startsWith("https://")

    override suspend fun analyze(photo: Uri, hint: String?): MealEstimate {
        if (!configured) return fallback.analyze(photo, hint).copy(source = "on_device (cloud not configured)")
        return runCatching { call(photo, hint) }.getOrElse {
            fallback.analyze(photo, hint).copy(source = "on_device (cloud failed: ${it.javaClass.simpleName})")
        }
    }

    private suspend fun call(photo: Uri, hint: String?): MealEstimate = withContext(Dispatchers.IO) {
        val bytes = ctx.contentResolver.openInputStream(photo)!!.use { BitmapFactory.decodeStream(it) }.let { bmp ->
            val scale = 1024f / maxOf(bmp.width, bmp.height)
            val scaled = if (scale < 1f) Bitmap.createScaledBitmap(bmp, (bmp.width * scale).toInt(), (bmp.height * scale).toInt(), true) else bmp
            ByteArrayOutputStream().also { scaled.compress(Bitmap.CompressFormat.JPEG, 80, it) }.toByteArray()
        }
        val body = JSONObject().put("image_base64", Base64.encodeToString(bytes, Base64.NO_WRAP)).put("hint", hint ?: "").toString()
        val conn = (URL(url).openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"; doOutput = true; connectTimeout = 10_000; readTimeout = 20_000
            setRequestProperty("Content-Type", "application/json")
            if (apiKey.isNotBlank()) setRequestProperty("Authorization", "Bearer $apiKey")
        }
        try {
            conn.outputStream.use { it.write(body.toByteArray()) }
            check(conn.responseCode in 200..299) { "HTTP ${conn.responseCode}" }
            parse(conn.inputStream.bufferedReader().readText())
        } finally { conn.disconnect() }
    }

    companion object {
        fun parse(json: String): MealEstimate {
            val o = JSONObject(json)
            val arr = o.getJSONArray("items")
            val items = (0 until arr.length()).map { i ->
                val it = arr.getJSONObject(i)
                MealItem(it.getString("name"), it.optInt("grams", 0), it.getInt("calories"),
                    it.optDouble("protein_g", 0.0).toFloat(), it.optDouble("carbs_g", 0.0).toFloat(), it.optDouble("fat_g", 0.0).toFloat())
            }
            require(items.isNotEmpty()) { "no items" }
            return MealEstimate(items, 1f, o.optDouble("confidence", 0.6).toFloat(), emptyList(), "cloud",
                FoodDb.suggestionsFor(items.map { it.name }, items.map { it.name }))
        }
    }
}

/**
 * Cloud vision via the Gemini API (generateContent, JSON response). The key is never committed: it comes from
 * local.properties / env (GEMINI_API_KEY) at build time or is pasted by the user in Settings (stored on-device only).
 * Gemini names the dishes and estimates grams; macros come from the bundled regional dish DB when a dish matches
 * (scaled by grams), otherwise from Gemini's own estimate (flagged). Any error falls back to on-device ML Kit.
 */
class GeminiVisionAnalyzer(
    private val ctx: Context,
    private val keyProvider: () -> String,
    private val model: String,
    private val fallback: MealAnalyzer,
    private val cuisine: () -> String?,
) : MealAnalyzer {
    val configured get() = keyProvider().isNotBlank()

    override suspend fun analyze(photo: Uri, hint: String?): MealEstimate {
        if (!configured) return fallback.analyze(photo, hint).copy(source = "on_device (Gemini key not set)")
        return runCatching { call(photo, hint) }.getOrElse {
            fallback.analyze(photo, hint).copy(source = "on_device (Gemini failed: ${it.javaClass.simpleName})")
        }
    }

    private suspend fun call(photo: Uri, hint: String?): MealEstimate = withContext(Dispatchers.IO) {
        val bytes = ctx.contentResolver.openInputStream(photo)!!.use { BitmapFactory.decodeStream(it) }.let { bmp ->
            val scale = 1024f / maxOf(bmp.width, bmp.height)
            val scaled = if (scale < 1f) Bitmap.createScaledBitmap(bmp, (bmp.width * scale).toInt(), (bmp.height * scale).toInt(), true) else bmp
            ByteArrayOutputStream().also { scaled.compress(Bitmap.CompressFormat.JPEG, 80, it) }.toByteArray()
        }
        val body = JSONObject()
            .put("contents", org.json.JSONArray().put(JSONObject().put("parts", org.json.JSONArray()
                .put(JSONObject().put("text", prompt(hint, cuisine())))
                .put(JSONObject().put("inline_data", JSONObject().put("mime_type", "image/jpeg").put("data", Base64.encodeToString(bytes, Base64.NO_WRAP)))))))
            .put("generationConfig", JSONObject().put("responseMimeType", "application/json").put("temperature", 0.2))
            .toString()
        val conn = (URL("https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent").openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"; doOutput = true; connectTimeout = 10_000; readTimeout = 30_000
            setRequestProperty("Content-Type", "application/json"); setRequestProperty("x-goog-api-key", keyProvider())
        }
        try {
            conn.outputStream.use { it.write(body.toByteArray()) }
            check(conn.responseCode in 200..299) { "HTTP ${conn.responseCode}" }
            val text = JSONObject(conn.inputStream.bufferedReader().readText()).getJSONArray("candidates").getJSONObject(0)
                .getJSONObject("content").getJSONArray("parts").getJSONObject(0).getString("text")
            parse(text, cuisine())
        } finally { conn.disconnect() }
    }

    companion object {
        fun prompt(hint: String?, cuisine: String?) = """
            You are a nutrition assistant. Identify each distinct food on the plate in the photo.
            ${cuisine?.let { "The user usually eats $it cuisine (codes: gulf, us, uk, de, fr, es, br, mx, tr, id, in_n, in_s, jp); prefer its dish names when plausible." } ?: ""}
            ${hint?.takeIf { it.isNotBlank() }?.let { "User hint: $it" } ?: ""}
            Reply ONLY with JSON: {"confidence":0-1,"items":[{"name":"English dish name","grams":number,"calories":number,"protein_g":number,"carbs_g":number,"fat_g":number}]}
            Estimate grams from plate size and visible volume. Max 4 items.
        """.trimIndent()

        /** Map Gemini items onto the regional DB (by name) and scale DB macros to Gemini's grams. */
        fun parse(json: String, cuisine: String?): MealEstimate {
            val o = JSONObject(json)
            val arr = o.getJSONArray("items")
            var dbHits = 0
            val items = (0 until arr.length()).map { i ->
                val it = arr.getJSONObject(i)
                val name = it.getString("name"); val g = it.optInt("grams", 0)
                val dish = com.snapfast.app.domain.CuisineDb.bestMatch(name, cuisine)
                if (dish != null && g > 0) {
                    dbHits++
                    val k = g.toFloat() / dish.grams
                    MealItem(dish.name(), g, (dish.kcal * k).roundToInt(), dish.p * k, dish.c * k, dish.f * k)
                } else MealItem(name, g, it.getInt("calories"), it.optDouble("protein_g", 0.0).toFloat(),
                    it.optDouble("carbs_g", 0.0).toFloat(), it.optDouble("fat_g", 0.0).toFloat())
            }
            require(items.isNotEmpty()) { "no items" }
            return MealEstimate(items, 1f, o.optDouble("confidence", 0.6).toFloat().coerceIn(0f, 0.9f), items.map { it.name },
                if (dbHits > 0) "gemini+db" else "gemini", FoodDb.suggestionsFor(items.map { it.name }, items.map { it.name }))
        }
    }
}
