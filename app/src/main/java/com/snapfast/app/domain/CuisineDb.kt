package com.snapfast.app.domain

import com.snapfast.app.ai.Food
import org.json.JSONArray
import java.util.Locale

/** One bundled regional dish (typical serving). Values come from USDA FNDDS/SR Legacy or UK CoFID; see docs/FOOD_DATA.md. */
data class Dish(
    val cuisine: String, val key: String, val names: Map<String, String>, val grams: Int, val kcal: Int,
    val p: Float, val c: Float, val f: Float, val source: String, val note: String,
    /** pork, beef, alcohol, treat (rich/fried/dessert; never auto-planned). */
    val tags: Set<String> = emptySet(),
    /** v0.9 regional dishes: ISO country and state/region from docs/data/regional_dishes_research.csv ("" for national dishes). */
    val country: String = "", val region: String = "",
) {
    companion object { const val LOCAL_DISH_NAMES = false }
    val approx: Boolean get() = note.contains("recipe") || note.contains("closest")
    fun name(lang: String = Locale.getDefault().language): String {
        // v0.8 decision: dish names are shown in English in every locale until a human translator
        // reviews the local-script names (kept in dishes.json, not displayed). Set to true after review.
        if (!LOCAL_DISH_NAMES) return names["en"] ?: key
        val l = if (lang == "id") "in" else lang
        return names[l] ?: names["en"] ?: key
    }
    fun toFood(lang: String = Locale.getDefault().language) =
        Food("dish:$cuisine:$key", 0, grams, kcal, p, c, f, emptyList(), label = name(lang) + Diet.note(this, lang), cuisine = cuisine, approx = approx)
}

object CuisineDb {
    val CUISINES = listOf("gulf", "us", "uk", "de", "fr", "es", "br", "mx", "tr", "id", "in_n", "in_s", "jp")
    @Volatile var dishes: List<Dish> = emptyList(); private set

    fun parse(json: String): List<Dish> {
        val a = JSONArray(json)
        return (0 until a.length()).map { i ->
            val o = a.getJSONObject(i); val n = o.getJSONObject("n")
            Dish(o.getString("c"), o.getString("k"), n.keys().asSequence().associateWith { n.getString(it) },
                o.getInt("g"), o.getInt("kcal"), o.getDouble("p").toFloat(), o.getDouble("cb").toFloat(),
                o.getDouble("f").toFloat(), o.getString("src"), o.optString("note"),
                o.optJSONArray("t")?.let { t -> (0 until t.length()).map { t.getString(it) }.toSet() } ?: emptySet(),
                o.optString("cc"), o.optString("rg"))
        }
    }
    fun load(json: String, regional: String? = null) { dishes = parse(json) + (regional?.let(::parse) ?: emptyList()) }
    /** v0.9 picked countries/regions (ids like "IN" or "IN/Kerala"); drives ranking. */
    @Volatile var regionPicks: Set<String> = emptySet()
    @Volatile var logFreq: Map<String, Int> = emptyMap()

    /** Default cuisine from the device region (then language). null = show all. */
    fun defaultFor(locale: Locale): String? {
        val lang = locale.language
        return when (locale.country.uppercase()) {
            "AE", "SA", "KW", "QA", "BH", "OM" -> "gulf"
            "US" -> "us"; "GB" -> "uk"; "DE", "AT", "CH" -> "de"; "FR", "BE" -> "fr"; "ES" -> "es"
            "BR" -> "br"; "MX" -> "mx"; "TR" -> "tr"; "ID" -> "id"; "JP" -> "jp"
            "IN" -> if (lang == "ta") "in_s" else "in_n"
            else -> when (lang) {
                "ar" -> "gulf"; "de" -> "de"; "fr" -> "fr"; "es" -> "es"; "pt" -> "br"; "tr" -> "tr"
                "in", "id" -> "id"; "hi" -> "in_n"; "ta" -> "in_s"; "ja" -> "jp"; "en" -> "us"
                else -> null
            }
        }
    }

    private fun norm(s: String) = s.lowercase().replace(Regex("[^\\p{L}\\p{N} ]"), " ")

    /** Search every localized name. Blank query with a cuisine browses that cuisine. */
    fun search(q: String, cuisine: String?): List<Dish> {
        val pool = if (cuisine == null) dishes else dishes.filter { it.cuisine == cuisine }
        val picked = if (cuisine != null && regionPicks.isNotEmpty()) pool + dishes.filter { it.cuisine != cuisine && Regions.score(it, regionPicks) == 2 } else pool
        if (q.isBlank()) return if (cuisine == null) emptyList() else Regions.rank(picked, regionPicks, logFreq)
        val t = norm(q).trim()
        return Regions.rank(picked.filter { d -> d.names.values.any { norm(it).contains(t) } || d.key.contains(t) }, regionPicks, logFreq)
    }

    private val generic = setOf("food", "dish", "cuisine", "meal", "tableware", "plate", "ingredient", "recipe", "produce", "baked goods", "fast food")
    /** Map ML Kit image labels onto dishes of the chosen cuisine by English-name words. */
    fun matchLabels(labels: List<String>, cuisine: String?): List<Dish> {
        val ls = labels.map { it.lowercase().trim() }.filter { it.length >= 3 && it !in generic }
        if (ls.isEmpty()) return emptyList()
        val pool = if (cuisine == null) dishes else dishes.filter { it.cuisine == cuisine }
        return pool.filter { d -> val w = norm(d.names["en"] ?: "").split(" ").toSet(); ls.any { l -> l in w || (l.contains(' ') && norm(d.names["en"] ?: "").contains(l)) } }
    }

    /**
     * Dish whose name is the same string as [name], ignoring case, punctuation, and a parenthetical.
     * A partial word overlap must not replace the model's macros. When several cuisines share the
     * name, the user's cuisine wins; otherwise only a single hit is used.
     */
    fun exactMatch(name: String, cuisine: String?): Dish? {
        val n = canonical(name)
        if (n.length < 3) return null
        val hits = dishes.filter { d -> d.names.values.any { canonical(it) == n } }
        if (hits.isEmpty()) return null
        return hits.firstOrNull { it.cuisine == cuisine } ?: hits.singleOrNull()
    }

    private fun canonical(s: String) = norm(s.substringBefore("(")).replace(Regex("\\s+"), " ").trim()

    /** Best dish for a free-text name (e.g. from cloud vision): exact/contained name, then word overlap ≥ 60 %. */
    fun bestMatch(name: String, cuisine: String?): Dish? {
        val n = norm(name).trim(); if (n.isEmpty()) return null
        val nw = n.split(" ").filter { it.length > 2 }.toSet()
        fun score(d: Dish): Double = d.names.values.maxOf { v ->
            val x = norm(v).trim(); val base = x.substringBefore("  ").split(" ").filter { it.length > 2 }.toSet()
            when {
                x == n || norm(v.substringBefore("(")).trim() == n -> 3.0
                nw.isNotEmpty() && base.isNotEmpty() -> (nw intersect base).size.toDouble() / maxOf(nw.size, minOf(base.size, 3))
                else -> 0.0
            }
        } + if (d.cuisine == cuisine) 0.05 else 0.0
        return dishes.maxByOrNull(::score)?.takeIf { score(it) >= 0.6 }
    }
}

/** Cultural/religious food sensitivities by locale. We never claim a dish is halal (we cannot certify it);
 *  instead pork/alcohol dishes are left out of suggestions and plans and labeled in search for Muslim-majority
 *  locales, and beef/pork are left out of suggestions for India (hi/ta, IN). Users can still log anything. */
object Diet {
    private val muslimRegions = setOf("AE", "SA", "KW", "QA", "BH", "OM", "EG", "JO", "MA", "DZ", "TN", "IQ", "LY", "SD", "YE", "PS", "LB", "SY", "ID", "MY", "BN", "TR", "PK", "BD", "AZ", "KZ", "UZ", "SN", "ML", "NE", "MV")
    fun avoid(locale: Locale = Locale.getDefault(), ignoreUser: Boolean = false): Set<String> {
        if (!ignoreUser && FoodPrefs.custom) return FoodPrefs.selected.mapNotNull { when (it) {
            "no_pork", "halal" -> "pork"; "no_beef" -> "beef"; "no_alcohol" -> "alcohol"; else -> null } }.toSet() +
            (if ("halal" in FoodPrefs.selected) setOf("alcohol") else emptySet())
        val c = locale.country.uppercase(); val l = locale.language
        val out = mutableSetOf("alcohol")
        if (c in muslimRegions || l in setOf("ar", "in", "id", "tr", "ms", "ur", "fa")) out += "pork"
        if (c == "IN" || l in setOf("hi", "ta")) { out += "beef"; out += "pork" }
        return out
    }
    fun allowed(d: Dish, locale: Locale = Locale.getDefault()) = d.tags.none { it in avoid(locale) } && (!FoodPrefs.custom || FoodPrefs.allowed(d))
    private val porkNote = mapOf("en" to "contains pork", "ar" to "يحتوي على لحم خنزير", "in" to "mengandung babi", "tr" to "domuz eti içerir",
        "hi" to "इसमें पोर्क है", "ta" to "பன்றி இறைச்சி உள்ளது")
    private val alcoholNote = mapOf("en" to "contains alcohol", "ar" to "يحتوي على كحول", "in" to "mengandung alkohol", "tr" to "alkol içerir",
        "hi" to "इसमें शराब है", "ta" to "மது உள்ளது")
    private val beefNote = mapOf("en" to "contains beef", "hi" to "इसमें बीफ़ है", "ta" to "மாட்டிறைச்சி உள்ளது")
    /** " · contains pork" etc. for the locales where it matters; empty otherwise. */
    fun note(d: Dish, lang: String, locale: Locale = Locale.getDefault()): String {
        if (FoodPrefs.custom) {
            val ls = FoodPrefs.labels(d); if (ls.isEmpty()) return ""
            return " (" + ls.joinToString(", ") { com.snapfast.app.L10n.f(tagLabel(it), it) } + ")"
        }
        val l = if (lang == "id") "in" else lang
        val a = avoid(locale) - (if (locale.language in setOf("ar", "in", "id", "tr", "hi", "ta") || locale.country.uppercase() in muslimRegions || locale.country.uppercase() == "IN") emptySet() else setOf("alcohol"))
        val parts = listOfNotNull(
            if ("pork" in d.tags && "pork" in a) porkNote[l] ?: porkNote["en"] else null,
            if ("beef" in d.tags && "beef" in a) beefNote[l] ?: beefNote["en"] else null,
            if ("alcohol" in d.tags && "alcohol" in a) alcoholNote[l] ?: alcoholNote["en"] else null)
        return if (parts.isEmpty()) "" else " (" + parts.joinToString(", ") + ")"
    }
}

/** "contains …" label strings for dish tags. */
fun tagLabel(tag: String): Int = when (tag) {
    "pork" -> com.snapfast.app.R.string.fp_c_pork; "beef" -> com.snapfast.app.R.string.fp_c_beef; "alcohol" -> com.snapfast.app.R.string.fp_c_alcohol
    "meat" -> com.snapfast.app.R.string.fp_c_meat; "seafood" -> com.snapfast.app.R.string.fp_c_seafood; "egg" -> com.snapfast.app.R.string.fp_c_egg
    "dairy" -> com.snapfast.app.R.string.fp_c_dairy; "gluten" -> com.snapfast.app.R.string.fp_c_gluten; "nuts" -> com.snapfast.app.R.string.fp_c_nuts
    "soy" -> com.snapfast.app.R.string.fp_c_soy; "sesame" -> com.snapfast.app.R.string.fp_c_sesame; "jain" -> com.snapfast.app.R.string.fp_c_jain
    else -> com.snapfast.app.R.string.fp_c_halal_meat
}
