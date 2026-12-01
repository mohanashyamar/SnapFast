package com.snapfast.app.ai

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.net.ConnectivityManager
import androidx.exifinterface.media.ExifInterface
import android.net.NetworkCapabilities
import android.net.Uri
import com.snapfast.app.domain.CuisineDb
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.io.ByteArrayInputStream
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
        - Up to 8 items. List each distinct food you can see. A thali, mezze, or mixed plate
          must not be collapsed into one item. If more than 8 foods are visible, keep the 8 largest.
        - Estimate grams from visible volume. When a plate, bowl, spoon, fork, or hand is visible,
          use it as a scale. A typical dinner plate is about 25 cm across. Use -1 for any weight
          or macro you will not stand behind.
        - Drinks: treat millilitres as grams (1 ml = 1 g) and name the drink. A sauce, oil, or ghee
          that is visibly separate is its own item. Do not add oil the photo does not show.
        - Packaged food: when a nutrition facts label is readable, copy calories, protein,
          carbohydrate, and fat from that label for the printed serving, and set grams to that
          serving. Do not replace printed numbers with a visual guess.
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
        val indexes = (0 until (arr?.length() ?: 0)).filter { i -> !isSilentFallback(arr!!.getJSONObject(i)) }.take(MealItems.MAX)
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
            val dish = CuisineDb.exactMatch(name, cuisine)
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
        try {
            postOnce(provider, headers, body)
        } catch (t: Throwable) {
            if (!VisionRetry.retryable(t)) throw t
            postOnce(provider, headers, body)
        }
    }

    private fun postOnce(provider: String, headers: Map<String, String>, body: String): MealEstimate {
        val res = transport.post(url, headers, body, 10_000, 30_000)
        return when (res.code) {
            429 -> {
                val kind = runCatching { JSONObject(res.body).optString("error") }.getOrDefault("")
                MealEstimate.problem(if (kind == "rate_limited") "rate" else "quota", provider)
            }
            in 200..299 -> VisionMealParser.parse(res.body, cuisine(), provider)
            else -> throw VisionHttpException(res.code)
        }
    }
}

/** One extra attempt for a dropped connection or a 5xx. A reject, a 4xx, and quota are not retried. */
object VisionRetry {
    const val ATTEMPTS = 2
    fun retryable(t: Throwable): Boolean = when (t) {
        is VisionHttpException -> t.code in 500..599
        is java.net.SocketTimeoutException, is java.io.InterruptedIOException -> true
        else -> false
    }
}

/** A food result with items spends a free scan. A reject or a transport failure does not. */
object ScanAccounting {
    fun countsTowardQuota(est: MealEstimate): Boolean =
        est.errorCode == null && est.isFood && est.items.isNotEmpty()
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

/**
 * Orient a meal photo from EXIF, cap the long edge, and re-encode as JPEG.
 * Re-encoding drops EXIF, including location. The long edge never grows past [MAX_EDGE],
 * and the file stays under [MAX_JPEG_BYTES] so base64 fits the Worker limit.
 */
object MealJpeg {
    const val MAX_EDGE = 1024
    /** Worker rejects base64 above 1_500_000 characters (~1.1 MB of JPEG). */
    const val MAX_JPEG_BYTES = 900_000

    /** ExifInterface orientations 5–8 swap width and height. */
    fun swapsAxes(orientation: Int): Boolean = orientation == 5 || orientation == 6 || orientation == 7 || orientation == 8

    fun uprightSize(w: Int, h: Int, orientation: Int): Pair<Int, Int> =
        if (swapsAxes(orientation)) h to w else w to h

    fun scaledSize(w: Int, h: Int, maxEdge: Int = MAX_EDGE): Pair<Int, Int> {
        if (w <= 0 || h <= 0) return 1 to 1
        val long = maxOf(w, h).toFloat()
        val scale = if (long > maxEdge) maxEdge / long else 1f
        return (w * scale).roundToInt().coerceAtLeast(1) to (h * scale).roundToInt().coerceAtLeast(1)
    }

    fun encode(ctx: Context, photo: Uri, maxEdge: Int = MAX_EDGE, quality: Int = 80, maxBytes: Int = MAX_JPEG_BYTES): ByteArray {
        val raw = ctx.contentResolver.openInputStream(photo)?.use { it.readBytes() } ?: error("unreadable photo")
        val orientation = runCatching {
            ExifInterface(ByteArrayInputStream(raw)).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)
        }.getOrDefault(ExifInterface.ORIENTATION_NORMAL)
        return encodeBytes(raw, orientation, maxEdge, quality, maxBytes)
    }

    /** Preview and quality checks use the same orientation as the upload. */
    fun decodePreview(path: String, maxEdge: Int = MAX_EDGE): Bitmap? = runCatching {
        val orientation = ExifInterface(path).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)
        val raw = java.io.File(path).readBytes()
        bitmapFrom(raw, orientation, maxEdge)
    }.getOrNull()

    internal fun encodeBytes(raw: ByteArray, orientation: Int, maxEdge: Int = MAX_EDGE, quality: Int = 80, maxBytes: Int = MAX_JPEG_BYTES): ByteArray {
        val upright = bitmapFrom(raw, orientation, maxEdge) ?: error("unreadable photo")
        var edge = maxEdge
        var q = quality
        var current = scaleTo(upright, edge)
        var out = compress(current, q)
        while (out.size > maxBytes && q > 45) {
            q -= 10
            out = compress(current, q)
        }
        while (out.size > maxBytes && edge > 480) {
            edge = (edge * 0.75f).toInt()
            current = scaleTo(upright, edge)
            out = compress(current, q.coerceAtLeast(45))
        }
        return out
    }

    private fun bitmapFrom(raw: ByteArray, orientation: Int, maxEdge: Int): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(raw, 0, raw.size, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
        val (uw, uh) = uprightSize(bounds.outWidth, bounds.outHeight, orientation)
        val opts = BitmapFactory.Options().apply { inSampleSize = sampleSize(maxOf(uw, uh), maxEdge) }
        val decoded = BitmapFactory.decodeByteArray(raw, 0, raw.size, opts) ?: return null
        return applyOrientation(decoded, orientation)
    }

    private fun scaleTo(src: Bitmap, maxEdge: Int): Bitmap {
        val (nw, nh) = scaledSize(src.width, src.height, maxEdge)
        return if (nw != src.width || nh != src.height) Bitmap.createScaledBitmap(src, nw, nh, true) else src
    }

    private fun sampleSize(longEdge: Int, maxEdge: Int): Int {
        var sample = 1
        var edge = longEdge.coerceAtLeast(1)
        while (edge / 2 >= maxEdge && sample < 16) {
            sample *= 2
            edge /= 2
        }
        return sample
    }

    private fun compress(bmp: Bitmap, quality: Int): ByteArray =
        ByteArrayOutputStream().also { bmp.compress(Bitmap.CompressFormat.JPEG, quality.coerceIn(40, 100), it) }.toByteArray()

    private fun applyOrientation(src: Bitmap, orientation: Int): Bitmap {
        val m = Matrix()
        when (orientation) {
            ExifInterface.ORIENTATION_ROTATE_90 -> m.postRotate(90f)
            ExifInterface.ORIENTATION_ROTATE_180 -> m.postRotate(180f)
            ExifInterface.ORIENTATION_ROTATE_270 -> m.postRotate(270f)
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> m.preScale(-1f, 1f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> m.preScale(1f, -1f)
            ExifInterface.ORIENTATION_TRANSPOSE -> { m.postRotate(90f); m.preScale(-1f, 1f) }
            ExifInterface.ORIENTATION_TRANSVERSE -> { m.postRotate(270f); m.preScale(-1f, 1f) }
            else -> return src
        }
        return Bitmap.createBitmap(src, 0, 0, src.width, src.height, m, true)
    }
}
