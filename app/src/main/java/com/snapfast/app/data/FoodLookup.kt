package com.snapfast.app.data

import com.snapfast.app.ai.MealItem
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import kotlin.math.roundToInt

/** A packaged product with nutrients per 100 g. */
data class Product(
    val code: String, val name: String, val brand: String?,
    val kcal100: Float, val p100: Float, val c100: Float, val f100: Float,
    val servingG: Float?,
) {
    fun item(grams: Float = servingG ?: 100f) = MealItem(
        listOfNotNull(name, brand?.let { "($it)" }).joinToString(" "), grams.roundToInt(),
        (kcal100 * grams / 100f).roundToInt(), p100 * grams / 100f, c100 * grams / 100f, f100 * grams / 100f)
}

/**
 * Open Food Facts client (https://world.openfoodfacts.org, open data under ODbL).
 * Only the barcode or search text is sent. Data is crowd-sourced and may be incomplete.
 */
object OpenFoodFacts {
    private const val UA = "SnapFast/1.3 (Android; https://github.com/mohanashyamar/SnapFast)"
    private const val FIELDS = "code,product_name,brands,nutriments,serving_quantity"

    suspend fun byBarcode(code: String): Product? = withContext(Dispatchers.IO) {
        require(code.all(Char::isDigit) && code.length in 6..14) { "Invalid barcode" }
        val o = JSONObject(get("https://world.openfoodfacts.org/api/v2/product/$code.json?fields=$FIELDS"))
        if (o.optInt("status") != 1) null else parse(o.getJSONObject("product"), code)
    }

    suspend fun search(q: String): List<Product> = withContext(Dispatchers.IO) {
        val url = "https://world.openfoodfacts.org/cgi/search.pl?search_simple=1&action=process&json=1&page_size=15" +
            "&fields=$FIELDS&search_terms=" + URLEncoder.encode(q, "UTF-8")
        val arr = JSONObject(get(url)).optJSONArray("products") ?: return@withContext emptyList()
        (0 until arr.length()).mapNotNull { parse(arr.getJSONObject(it), null) }
    }

    fun parse(p: JSONObject, code: String?): Product? {
        val n = p.optJSONObject("nutriments") ?: return null
        val name = p.optString("product_name").takeIf { it.isNotBlank() } ?: return null
        val kcal = n.optDouble("energy-kcal_100g", Double.NaN).let {
            if (it.isNaN()) n.optDouble("energy_100g", Double.NaN) / 4.184 else it
        }
        if (kcal.isNaN()) return null
        return Product(code ?: p.optString("code"), name, p.optString("brands").split(",").firstOrNull()?.trim()?.ifBlank { null },
            kcal.toFloat(), n.optDouble("proteins_100g", 0.0).toFloat(), n.optDouble("carbohydrates_100g", 0.0).toFloat(),
            n.optDouble("fat_100g", 0.0).toFloat(), p.optDouble("serving_quantity", Double.NaN).takeIf { !it.isNaN() && it > 0 }?.toFloat())
    }

    private fun get(url: String): String {
        val c = (URL(url).openConnection() as HttpURLConnection).apply {
            connectTimeout = 10_000; readTimeout = 15_000; setRequestProperty("User-Agent", UA)
        }
        try { check(c.responseCode in 200..299) { "HTTP ${c.responseCode}" }; return c.inputStream.bufferedReader().readText() }
        finally { c.disconnect() }
    }
}
