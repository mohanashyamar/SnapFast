package com.snapfast.app.ai

import com.snapfast.app.L10n
import com.snapfast.app.R

import android.content.Context
import android.net.Uri
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.label.ImageLabeling
import com.google.mlkit.vision.label.defaults.ImageLabelerOptions
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.tasks.await
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import kotlin.math.roundToInt

/** Saved plate rows. Capped at [MAX] so a thali is not truncated to four foods. */
object MealItems {
    const val MAX = 8
    fun encode(items: List<MealItem>): String {
        val arr = org.json.JSONArray()
        items.forEach { it ->
            arr.put(org.json.JSONObject()
                .put("name", it.name).put("grams", it.grams).put("kcal", it.kcal)
                .put("p", it.p.toDouble()).put("c", it.c.toDouble()).put("f", it.f.toDouble())
                .put("known", it.macrosKnown))
        }
        return arr.toString()
    }
    fun decode(json: String): List<MealItem> {
        if (json.isBlank()) return emptyList()
        return runCatching {
            val arr = org.json.JSONArray(json)
            (0 until arr.length()).map { i ->
                val o = arr.getJSONObject(i)
                MealItem(
                    o.optString("name").ifBlank { "Food" }, o.optInt("grams"), o.optInt("kcal"),
                    o.optDouble("p").toFloat(), o.optDouble("c").toFloat(), o.optDouble("f").toFloat(),
                    o.optBoolean("known", true),
                )
            }
        }.getOrDefault(emptyList())
    }
}

/** One component of a plate, for ONE standard portion. [macrosKnown] is false when the model left numbers unset. */
data class MealItem(
    val name: String, val grams: Int, val kcal: Int, val p: Float, val c: Float, val f: Float,
    val macrosKnown: Boolean = true,
)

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
    val isFood: Boolean = true,
    val rejectReason: String? = null,
    val needsUserReview: Boolean = false,
    /** offline | quota | rate | unavailable | failed | timeout. Null when the model returned a decision. */
    val errorCode: String? = null,
) {
    val name: String get() = nameOverride ?: items.joinToString(" + ") { it.name }.ifBlank { L10n.f(R.string.meal_default, "Meal") }
    val calories: Int get() = (items.sumOf { it.kcal } * portion + addedFatG * 9f).roundToInt()
    val proteinG: Float get() = items.sumOf { it.p.toDouble() }.toFloat() * portion
    val carbsG: Float get() = items.sumOf { it.c.toDouble() }.toFloat() * portion
    val fatG: Float get() = items.sumOf { it.f.toDouble() }.toFloat() * portion + addedFatG
    val grams: Int get() = (items.sumOf { it.grams } * portion).roundToInt()
    val level: Confidence get() = Confidence.of(confidence)
    val status: MealVisionStatus get() = when (errorCode) {
        "offline" -> MealVisionStatus.OFFLINE
        "quota" -> MealVisionStatus.QUOTA
        "rate" -> MealVisionStatus.RATE
        "unavailable" -> MealVisionStatus.UNAVAILABLE
        "failed", "timeout" -> MealVisionStatus.FAILED
        else -> when {
            !isFood -> MealVisionStatus.REJECT
            needsUserReview || confidence < VisionMealParser.REVIEW_BELOW -> MealVisionStatus.REVIEW
            else -> MealVisionStatus.OK
        }
    }
    /** Journal add stays off for rejects, errors, and estimates whose macros were left blank. */
    val canLog: Boolean get() = (status == MealVisionStatus.OK || status == MealVisionStatus.REVIEW) &&
        items.isNotEmpty() && items.all { it.macrosKnown }

    /** Portion-adjusted items plus any extra oil the user explicitly added. This is what gets saved. */
    fun forLog(): List<MealItem> {
        val scaled = items.map { it ->
            val k = portion
            MealItem(
                it.name, (it.grams * k).roundToInt(), (it.kcal * k).roundToInt(),
                it.p * k, it.c * k, it.f * k, it.macrosKnown,
            )
        }
        if (addedFatG <= 0f) return scaled
        return scaled + MealItem("Added oil", 0, (addedFatG * 9f).roundToInt(), 0f, 0f, addedFatG, true)
    }

    /** Change one item's grams and scale its macros with it. */
    fun withGrams(index: Int, grams: Int): MealEstimate {
        if (index !in items.indices) return this
        val g = grams.coerceIn(1, 4000)
        val it = items[index]
        val next = if (it.grams <= 0) it.copy(grams = g) else {
            val k = g.toFloat() / it.grams
            it.copy(grams = g, kcal = (it.kcal * k).roundToInt(), p = it.p * k, c = it.c * k, f = it.f * k)
        }
        return copy(items = items.toMutableList().also { list -> list[index] = next })
    }

    /** Replace one item with a suggested food (user correction). */
    fun replaceItem(index: Int, food: Food) = copy(items = items.toMutableList().also {
        if (index in it.indices) it[index] = food.item() else it.add(food.item())
    }, confidence = 0.9f, nameOverride = null, isFood = true, needsUserReview = false, errorCode = null, rejectReason = null)
    fun addItem(food: Food) = copy(items = items + food.item(), nameOverride = null, isFood = true, needsUserReview = false, errorCode = null, rejectReason = null)
    fun removeItem(index: Int) = copy(items = items.filterIndexed { i, _ -> i != index })

    companion object {
        fun problem(code: String, source: String) = MealEstimate(
            items = emptyList(), confidence = 0f, labels = emptyList(), source = source,
            isFood = false, errorCode = code,
        )
    }
}

enum class MealVisionStatus { OK, REVIEW, REJECT, OFFLINE, QUOTA, RATE, UNAVAILABLE, FAILED }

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
    /**
     * Historical placeholder. Meal photo parsers must not return this.
     * A photo that is not food is a reject with empty items, never invented macros.
     */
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
 * Debug-only label matcher. Not offered for meals in release.
 * Unmatched photos are rejected. This path does not invent a Mixed meal.
 * Barcode scanning uses [BarcodeReader], not this class.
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
        if (hintFoods.isEmpty() && labelFoods.isEmpty()) {
            return MealEstimate(
                items = emptyList(), confidence = 0.2f, labels = names, source = "on_device",
                suggestions = FoodDb.suggestionsFor(emptyList(), names),
                isFood = false, rejectReason = "no_match",
            )
        }
        val (foods, conf, src) = if (hintFoods.isNotEmpty()) {
            Triple(hintFoods.distinct().take(3), 0.75f, "heuristic")
        } else {
            val matched = l.filter { (n, _) -> labelFoods.any { f -> f.keys.any { n.lowercase().contains(it) } } }
            Triple(labelFoods.take(3), (matched.maxOfOrNull { it.second } ?: 0.5f) * 0.7f, "mlkit")
        }
        val items = foods.map { it.item() }
        return MealEstimate(items, 1f, conf, names, src, FoodDb.suggestionsFor(items.map { it.name }, names))
    }
}

/** Legacy JSON helper. Online results go through [VisionMealParser] and never invent a Mixed meal. */
object CloudNutritionAnalyzer {
    fun parse(json: String): MealEstimate = VisionMealParser.parse(json, null, "cloud")
}

/**
 * Optional Gemini alternate. A personal key calls Google directly and is stored only on the device.
 * With no key, the same SnapFast proxy is used with provider=gemini.
 * Failures stay visible. This class does not fall back to on-device labeling.
 */
class GeminiVisionAnalyzer(
    private val keyProvider: () -> String,
    private val model: String,
    private val cuisine: () -> String?,
    private val proxy: VisionProxyClient,
    private val online: () -> Boolean,
    private val jpeg: suspend (Uri) -> ByteArray,
) : MealAnalyzer {
    val directKey: Boolean get() = keyProvider().isNotBlank()
    val configured: Boolean get() = directKey || proxy.configured

    override suspend fun analyze(photo: Uri, hint: String?): MealEstimate {
        if (!online()) return MealEstimate.problem("offline", "gemini")
        if (directKey) return runCatching { direct(photo, hint) }.getOrElse { MealEstimate.problem(visionErrorCode(it), "gemini") }
        if (proxy.configured) return proxy.analyze("gemini", photo, hint)
        return MealEstimate.problem("unavailable", "gemini")
    }

    private suspend fun direct(photo: Uri, hint: String?): MealEstimate = withContext(Dispatchers.IO) {
        val bytes = jpeg(photo)
        val body = JSONObject()
            .put("contents", org.json.JSONArray().put(JSONObject().put("parts", org.json.JSONArray()
                .put(JSONObject().put("text", prompt(hint, cuisine())))
                .put(JSONObject().put("inline_data", JSONObject()
                    .put("mime_type", "image/jpeg")
                    .put("data", java.util.Base64.getEncoder().encodeToString(bytes)))))))
            .put("generationConfig", JSONObject().put("responseMimeType", "application/json").put("temperature", 0.2))
            .toString()
        val conn = (URL("https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent").openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"; doOutput = true; connectTimeout = 10_000; readTimeout = 30_000
            setRequestProperty("Content-Type", "application/json"); setRequestProperty("x-goog-api-key", keyProvider())
        }
        try {
            conn.outputStream.use { it.write(body.toByteArray()) }
            val code = conn.responseCode
            if (code !in 200..299) throw VisionHttpException(code)
            val text = JSONObject(conn.inputStream.bufferedReader().readText()).getJSONArray("candidates").getJSONObject(0)
                .getJSONObject("content").getJSONArray("parts").getJSONObject(0).getString("text")
            parse(text, cuisine())
        } finally { conn.disconnect() }
    }

    companion object {
        fun prompt(hint: String?, cuisine: String?) = VisionPrompts.prompt(hint, cuisine)

        /** Map Gemini items onto the regional DB (by name) and scale DB macros to the model's grams. */
        fun parse(json: String, cuisine: String?): MealEstimate = VisionMealParser.parse(json, cuisine, "gemini")
    }
}
