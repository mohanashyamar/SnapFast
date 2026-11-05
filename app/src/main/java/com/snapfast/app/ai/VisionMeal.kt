package com.snapfast.app.ai

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import com.snapfast.app.domain.CuisineDb
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.net.HttpURLConnection
import java.net.URL
import kotlin.math.roundToInt

/** Settings values for the meal photo analyzer. Legacy on-device and cloud ids become Grok. */
object AnalyzerIds {
    const val GROK = "grok"
    const val GEMINI = "gemini"
    const val ON_DEVICE = "on_device"

    fun migrate(stored: String?): String = when (stored) {
        GEMINI -> GEMINI
        GROK -> GROK
        else -> GROK // null, on_device, cloud, cloud_stub, anything unknown
    }
}

/** Meal photos leave the phone until the user agrees. Debug on-device analysis does not. */
object VisionConsent {
    fun needed(analyzer: String, consented: Boolean): Boolean {
        if (consented) return false
        return analyzer != AnalyzerIds.ON_DEVICE
    }
}

/** English, faith-neutral instruction shared by the app prompt and the vision proxy. */
object VisionPrompts {
    val instruction: String = """
        You are SnapFast's meal estimator. Analyze ONLY whether the photo shows edible food
        intended to be eaten now (a meal, snack, drink, or packaged food).

        Rules:
        - If the image is NOT food (fabric, furniture, people, scenery, documents, empty table,
          pets, etc.), set is_food=false, items=[], confidence<=0.2, and a short reject_reason.
          Do NOT invent a dish or macros.
        - If food is unclear, too dark, or heavily occluded, set is_food=true only if you are
          reasonably sure; otherwise is_food=false or needs_user_review=true with empty or
          partial items. Never invent precise macros when unsure — use -1 for any macro you
          will not stand behind and set needs_user_review=true.
        - Names in plain English. Prefer common dish names. cuisine_hint is one of:
          gulf, us, uk, de, fr, es, br, mx, tr, id, in_n, in_s, jp, or an empty string.
        - Respect dietary context only if the user hint asks for it (for example vegetarian).
          Do not add religious symbols or faith branding in any field.
        - Max 4 items. Estimate grams from visible volume versus a typical plate or bowl.
        - Estimates are approximate wellness figures, not medical advice.
        - Reply with JSON matching the schema only.
    """.trimIndent()

    fun prompt(hint: String?, cuisine: String?): String = buildString {
        append(instruction)
        if (!cuisine.isNullOrBlank()) {
            append("\nThe user usually eats ")
            append(cuisine)
            append(" cuisine. Prefer its dish names when they are plausible.")
        }
        if (!hint.isNullOrBlank()) {
            append("\nUser hint: ")
            append(hint)
        }
    }
}

/**
 * Turns a vision JSON object into a [MealEstimate].
 * Never substitutes [FoodDb.default]. A non-food result has no items and no macros,
 * even if the model also returned a dish.
 */
object VisionMealParser {
    const val REVIEW_BELOW = 0.45f

    fun parse(json: String, cuisine: String?, source: String): MealEstimate {
        val o = JSONObject(extractJson(json))
        if (o.has("error") && !o.has("is_food") && !o.has("items")) {
            val code = when (o.optString("error")) {
                "quota" -> "quota"
                "offline" -> "offline"
                "unauthorized", "unavailable" -> "unavailable"
                else -> "failed"
            }
            return MealEstimate.problem(code, source)
        }
        val arr = o.optJSONArray("items")
        val isFood = if (o.has("is_food")) o.optBoolean("is_food") else arr != null && arr.length() > 0
        var confidence = o.optDouble("confidence", if (isFood) 0.6 else 0.0).toFloat().coerceIn(0f, 1f)
        val reject = if (!o.has("reject_reason") || o.isNull("reject_reason")) null
            else o.optString("reject_reason").trim().takeIf { it.isNotEmpty() }
        val indexes = (0 until (arr?.length() ?: 0)).filter { i -> !isSilentFallback(arr!!.getJSONObject(i)) }.take(4)
        if (isFood && (arr?.length() ?: 0) > 0 && indexes.isEmpty()) {
            return MealEstimate(
                items = emptyList(),
                confidence = confidence.coerceAtMost(0.2f),
                labels = emptyList(),
                source = source,
                isFood = false,
                rejectReason = reject ?: "not food",
                needsUserReview = false,
            )
        }
        if (!isFood) {
            return MealEstimate(
                items = emptyList(),
                confidence = confidence.coerceAtMost(0.2f),
                labels = emptyList(),
                source = source,
                isFood = false,
                rejectReason = reject,
                needsUserReview = false,
            )
        }
        var dbHits = 0
        var anyUnknown = false
        val items = indexes.map { i ->
            val it = arr!!.getJSONObject(i)
            val name = it.optString("name").ifBlank { "Food" }
            val grams = positiveInt(it, "grams")
            val dish = CuisineDb.bestMatch(name, cuisine)
            if (dish != null && grams > 0) {
                dbHits++
                val k = grams.toFloat() / dish.grams
                MealItem(dish.name(), grams, (dish.kcal * k).roundToInt(), dish.p * k, dish.c * k, dish.f * k, macrosKnown = true)
            } else {
                val known = macroKnown(it, "calories") && macroKnown(it, "protein_g") && macroKnown(it, "carbs_g") && macroKnown(it, "fat_g")
                if (!known) anyUnknown = true
                MealItem(
                    name, grams,
                    if (known) it.optDouble("calories").roundToInt() else 0,
                    if (known) it.optDouble("protein_g").toFloat() else 0f,
                    if (known) it.optDouble("carbs_g").toFloat() else 0f,
                    if (known) it.optDouble("fat_g").toFloat() else 0f,
                    macrosKnown = known,
                )
            }
        }
        val review = o.optBoolean("needs_user_review", false) || confidence < REVIEW_BELOW || anyUnknown || items.isEmpty()
        if (review && confidence >= REVIEW_BELOW && (anyUnknown || items.isEmpty())) confidence = confidence.coerceAtMost(0.44f)
        return MealEstimate(
            items = items,
            confidence = confidence,
            labels = items.map { it.name },
            source = if (dbHits > 0) "$source+db" else source,
            suggestions = FoodDb.suggestionsFor(items.map { it.name }, items.map { it.name }),
            isFood = true,
            rejectReason = null,
            needsUserReview = review,
        )
    }

    /** Old silent fallback: Mixed meal, 350 g, 500 kcal, P25 / C55 / F18. */
    private fun isSilentFallback(it: JSONObject): Boolean {
        if (!it.optString("name").trim().equals("Mixed meal", ignoreCase = true)) return false
        return positiveInt(it, "grams") == 350
            && kotlin.math.abs(it.optDouble("calories", -1.0) - 500.0) < 0.05
            && kotlin.math.abs(it.optDouble("protein_g", -1.0) - 25.0) < 0.05
            && kotlin.math.abs(it.optDouble("carbs_g", -1.0) - 55.0) < 0.05
            && kotlin.math.abs(it.optDouble("fat_g", -1.0) - 18.0) < 0.05
    }

    private fun positiveInt(o: JSONObject, key: String): Int {
        if (!o.has(key) || o.isNull(key)) return 0
        val n = o.optDouble(key, 0.0)
        return if (n > 0) n.roundToInt() else 0
    }

    /** Missing, null, or negative means the model refused to invent a number. */
    private fun macroKnown(o: JSONObject, key: String): Boolean {
        if (!o.has(key) || o.isNull(key)) return false
        return o.optDouble(key, -1.0) >= 0
    }

    fun extractJson(raw: String): String {
        val trimmed = raw.trim()
        val fence = Regex("```(?:json)?\\s*([\\s\\S]*?)```").find(trimmed)
        val body = (fence?.groupValues?.get(1) ?: trimmed).trim()
        val start = body.indexOf('{')
        val end = body.lastIndexOf('}')
        require(start >= 0 && end > start) { "no json" }
        return body.substring(start, end + 1)
    }
}

data class VisionHttp(val code: Int, val body: String)

fun interface VisionTransport {
    fun post(url: String, headers: Map<String, String>, body: String, connectMs: Int, readMs: Int): VisionHttp
}

class VisionHttpException(val code: Int) : Exception("HTTP $code")

fun visionErrorCode(t: Throwable): String = when (t) {
    is VisionHttpException -> when (t.code) {
        429 -> "quota"
        401, 403, 503 -> "unavailable"
        else -> "failed"
    }
    is java.net.SocketTimeoutException, is java.io.InterruptedIOException -> "timeout"
    is java.net.UnknownHostException, is java.net.ConnectException -> "offline"
    else -> "failed"
}

class HttpVisionTransport : VisionTransport {
    override fun post(url: String, headers: Map<String, String>, body: String, connectMs: Int, readMs: Int): VisionHttp {
        val conn = (URL(url).openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"
            doOutput = true
            connectTimeout = connectMs
            readTimeout = readMs
            headers.forEach { (k, v) -> setRequestProperty(k, v) }
        }
        try {
            conn.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }
            val code = conn.responseCode
            val stream = if (code in 200..299) conn.inputStream else conn.errorStream
            val text = stream?.bufferedReader()?.use { it.readText() }.orEmpty()
            return VisionHttp(code, text)
        } finally {
            conn.disconnect()
        }
    }
}

/**
 * Client for the SnapFast vision proxy. The xAI key stays on the server.
 * [proxyKey] is an optional dev header for a local worker, never an xAI key.
 */
class VisionProxyClient(
    val url: String,
    private val proxyKey: String,
    private val extraHeaders: suspend () -> Map<String, String>,
    private val transport: VisionTransport,
    private val online: () -> Boolean,
    private val jpeg: suspend (Uri) -> ByteArray,
    private val cuisine: () -> String?,
) {
    val configured: Boolean get() = url.startsWith("https://")

    suspend fun analyze(provider: String, photo: Uri, hint: String?): MealEstimate {
        if (!online()) return MealEstimate.problem("offline", provider)
        if (!configured) return MealEstimate.problem("unavailable", provider)
        val bytes = runCatching { withContext(Dispatchers.IO) { jpeg(photo) } }.getOrElse {
            return MealEstimate.problem(visionErrorCode(it), provider)
        }
        return analyzeJpeg(provider, bytes, hint)
    }

    suspend fun analyzeJpeg(provider: String, jpegBytes: ByteArray, hint: String?): MealEstimate {
        if (!online()) return MealEstimate.problem("offline", provider)
        if (!configured) return MealEstimate.problem("unavailable", provider)
        return runCatching { post(provider, jpegBytes, hint) }.getOrElse {
            MealEstimate.problem(visionErrorCode(it), provider)
        }
    }

    private suspend fun post(provider: String, jpegBytes: ByteArray, hint: String?): MealEstimate = withContext(Dispatchers.IO) {
        val body = JSONObject()
            .put("provider", provider)
            .put("image_base64", java.util.Base64.getEncoder().encodeToString(jpegBytes))
            .put("mime_type", "image/jpeg")
            .put("hint", hint ?: "")
            .put("cuisine", cuisine() ?: JSONObject.NULL)
            .toString()
        val headers = buildMap {
            put("Content-Type", "application/json")
            put("Accept", "application/json")
            putAll(extraHeaders())
            if (proxyKey.isNotBlank()) put("X-SnapFast-Key", proxyKey)
        }
        val res = transport.post(url, headers, body, 10_000, 30_000)
        when (res.code) {
            429 -> {
                val kind = runCatching { JSONObject(res.body).optString("error") }.getOrDefault("")
                MealEstimate.problem(if (kind == "rate_limited") "rate" else "quota", provider)
            }
            in 200..299 -> VisionMealParser.parse(res.body, cuisine(), provider)
            else -> throw VisionHttpException(res.code)
        }
    }
}

/** Default meal analyzer: POST a resized JPEG to the SnapFast proxy with provider=grok. */
class GrokVisionAnalyzer(private val proxy: VisionProxyClient) : MealAnalyzer {
    val configured: Boolean get() = proxy.configured
    override suspend fun analyze(photo: Uri, hint: String?): MealEstimate = proxy.analyze(AnalyzerIds.GROK, photo, hint)
    /** JPEG bytes already resized. Used by tests so they do not need a device photo. */
    suspend fun analyzeBytes(jpegBytes: ByteArray, hint: String?): MealEstimate = proxy.analyzeJpeg(AnalyzerIds.GROK, jpegBytes, hint)
}

object VisionFailover {
    val codes = setOf("failed", "timeout")
    fun should(errorCode: String?, geminiDirect: Boolean) = errorCode in codes && geminiDirect
}

/**
 * Grok by default. Gemini only when the user picks it.
 * A direct Gemini key is used once if Grok times out or the proxy returns a server error.
 * There is no on-device Mixed-meal fallback.
 */
suspend fun routeMeal(
    mode: String,
    allowOnDevice: Boolean,
    geminiDirect: Boolean,
    grok: suspend () -> MealEstimate,
    gemini: suspend () -> MealEstimate,
    onDevice: suspend () -> MealEstimate,
): MealEstimate {
    if (allowOnDevice && mode == AnalyzerIds.ON_DEVICE) return onDevice()
    if (mode == AnalyzerIds.GEMINI) return gemini()
    val first = grok()
    if (VisionFailover.should(first.errorCode, geminiDirect)) {
        val second = gemini()
        if (second.errorCode == null) {
            val src = second.source
            return second.copy(source = if (src.endsWith("+failover")) src else "$src+failover")
        }
    }
    return first
}

class RoutingMealAnalyzer(
    private val mode: () -> String,
    private val grok: MealAnalyzer,
    private val gemini: MealAnalyzer,
    private val geminiDirect: () -> Boolean,
    private val onDevice: MealAnalyzer,
    private val allowOnDevice: Boolean,
) : MealAnalyzer {
    override suspend fun analyze(photo: Uri, hint: String?): MealEstimate = routeMeal(
        mode(), allowOnDevice, geminiDirect(),
        grok = { grok.analyze(photo, hint) },
        gemini = { gemini.analyze(photo, hint) },
        onDevice = { onDevice.analyze(photo, hint) },
    )
}

object DeviceNetwork {
    fun isOnline(ctx: Context): Boolean {
        val cm = ctx.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val net = cm.activeNetwork ?: return false
        val caps = cm.getNetworkCapabilities(net) ?: return false
        return caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
    }
}

/** Resize a meal photo, re-encode as JPEG (this drops EXIF, including location), and keep the short edge readable. */
object MealJpeg {
    fun scaledSize(w: Int, h: Int, maxEdge: Int = 1024, minShort: Int = 512): Pair<Int, Int> {
        if (w <= 0 || h <= 0) return 1 to 1
        val long = maxOf(w, h).toFloat()
        val short = minOf(w, h).toFloat()
        var scale = if (long > maxEdge) maxEdge / long else 1f
        if (short >= minShort && short * scale < minShort) scale = minShort / short
        return (w * scale).toInt().coerceAtLeast(1) to (h * scale).toInt().coerceAtLeast(1)
    }

    fun encode(ctx: Context, photo: Uri, maxEdge: Int = 1024, quality: Int = 80): ByteArray {
        val bmp = ctx.contentResolver.openInputStream(photo)!!.use { BitmapFactory.decodeStream(it) }
            ?: error("unreadable photo")
        val (nw, nh) = scaledSize(bmp.width, bmp.height, maxEdge)
        val scaled = if (nw != bmp.width || nh != bmp.height) Bitmap.createScaledBitmap(bmp, nw, nh, true) else bmp
        return ByteArrayOutputStream().also { scaled.compress(Bitmap.CompressFormat.JPEG, quality, it) }.toByteArray()
    }
}
