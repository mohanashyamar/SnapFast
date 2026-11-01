package com.snapfast.app.domain

import java.util.Locale

/**
 * v0.9 personalization. Everything here runs on the device and is plain rules, so every
 * suggestion can say why it was made ("Why am I seeing this?").
 */

// ---------- Food preferences & exclusions ----------
object FoodPrefs {
    /** Dietary / faith choices. "halal" = halal-preferred: no pork or alcohol, meat dishes get a "choose halal meat" note. */
    val DIETS = listOf("vegetarian", "vegan", "jain", "halal", "no_pork", "no_beef", "no_alcohol", "no_egg")
    val ALLERGIES = listOf("nuts", "gluten", "dairy", "egg", "seafood", "soy", "sesame")
    /** Dish tags that are shown as "contains …" labels. */
    val LABEL_TAGS = listOf("pork", "beef", "alcohol", "meat", "seafood", "egg", "dairy", "gluten", "nuts", "soy", "sesame")

    /** The user's own selection, mirrored from Settings by the app. Empty + !custom = locale defaults (see [Diet]). */
    @Volatile var selected: Set<String> = emptySet()
    @Volatile var custom: Boolean = false

    /** Reasons (tag ids) why [d] conflicts with [sel]; empty = allowed. Unknown status counts as a conflict for strict diets. */
    fun conflicts(d: Dish, sel: Set<String> = selected): List<String> {
        val t = d.tags; val out = linkedSetOf<String>()
        if ("vegetarian" in sel || "vegan" in sel || "jain" in sel) {
            listOf("meat", "seafood", "pork", "beef").filter { it in t }.forEach { out += it }
            if ("veg" !in t) out += "meat"
        }
        if ("vegan" in sel) { listOf("dairy", "egg").filter { it in t }.forEach { out += it }; if ("vegan" !in t) out += "dairy" }
        if ("jain" in sel && "jain" !in t) out += "jain"
        if ("halal" in sel || "no_pork" in sel) if ("pork" in t) out += "pork"
        if ("halal" in sel || "no_alcohol" in sel) if ("alcohol" in t) out += "alcohol"
        if ("no_beef" in sel && "beef" in t) out += "beef"
        if ("no_egg" in sel && "egg" in t) out += "egg"
        ALLERGIES.filter { it in sel && it in t }.forEach { out += it }
        return out.toList()
    }
    fun allowed(d: Dish, sel: Set<String> = selected) = conflicts(d, sel).isEmpty()

    /** Labels to show next to a dish in search: every sensitive tag it carries that the user cares about. */
    fun labels(d: Dish, sel: Set<String> = selected): List<String> {
        if (sel.isEmpty()) return emptyList()
        val c = conflicts(d, sel).filter { it in LABEL_TAGS }
        val halalMeat = if ("halal" in sel && "meat" in d.tags && "pork" !in d.tags) listOf("halal_meat") else emptyList()
        return c + halalMeat
    }

    /** Sensible starting selection from the device locale (the user can change it; we never assume faith). */
    fun suggestedFor(locale: Locale): Set<String> = Diet.avoid(locale, ignoreUser = true).mapNotNull {
        when (it) { "pork" -> "no_pork"; "beef" -> "no_beef"; "alcohol" -> "no_alcohol"; else -> null }
    }.toSet()
}

// ---------- Regions / states ----------
data class RegionPick(val country: String, val region: String = "") {
    val id get() = if (region.isEmpty()) country else "$country/$region"
    companion object { fun parse(id: String) = id.split('/', limit = 2).let { RegionPick(it[0], it.getOrElse(1) { "" }) } }
}

object Regions {
    /** Country (ISO) → regions present in the sourced dish list. */
    fun catalog(dishes: List<Dish> = CuisineDb.dishes): Map<String, List<String>> =
        dishes.filter { it.country.isNotEmpty() }.groupBy { it.country }
            .mapValues { (_, v) -> v.map { it.region }.filter { it.isNotEmpty() }.distinct() }
            .toSortedMap()

    /** Cuisine id used by the bundled national dishes for a country. */
    fun cuisineOf(cc: String): String? = when (cc) {
        "AE", "SA", "KW", "QA", "BH", "OM" -> "gulf"; "US" -> "us"; "GB" -> "uk"; "DE" -> "de"; "FR" -> "fr"; "ES" -> "es"
        "BR" -> "br"; "MX" -> "mx"; "TR" -> "tr"; "ID" -> "id"; "JP" -> "jp"; "IN" -> null; else -> null
    }

    /** Default pick from the device region. */
    fun defaultFor(locale: Locale): Set<String> = locale.country.uppercase().takeIf { it.length == 2 && it in catalog().keys }?.let { setOf(it) } ?: emptySet()

    /** 2 = picked state/region, 1 = picked country (or its national cuisine), 0 = elsewhere. */
    fun score(d: Dish, picks: Set<String>): Int {
        if (picks.isEmpty()) return 0
        val ps = picks.map(RegionPick::parse)
        if (d.country.isNotEmpty() && ps.any { it.country == d.country && it.region.isNotEmpty() && it.region == d.region }) return 2
        if (d.country.isNotEmpty() && ps.any { it.country == d.country }) return 1
        if (ps.any { p -> cuisineOf(p.country)?.let { it == d.cuisine } == true || (p.country == "IN" && d.cuisine.startsWith("in_")) }) return 1
        return 0
    }

    /** Stable sort: region > country > rest, then by how often the user logged it (learned on-device). */
    fun rank(list: List<Dish>, picks: Set<String>, freq: Map<String, Int> = emptyMap()): List<Dish> =
        list.withIndex().sortedWith(compareByDescending<IndexedValue<Dish>> { score(it.value, picks) }
            .thenByDescending { freq[it.value.name("en").lowercase()] ?: 0 }.thenBy { it.index }).map { it.value }
}

// ---------- Onboarding quiz → plan ----------
data class QuizAnswers(
    val goal: String = "habit",          // lose | habit | energy | faith
    val wakeMinute: Int = 7 * 60,
    val mainMeal: String = "lunch",      // breakfast | lunch | dinner
    val experience: String = "new",      // new | some | regular
    val faith: Set<String> = emptySet(), // ramadan | navratri | ekadashi | lent | orthodox_lent
    val cycle: Boolean = false,
    val food: Set<String> = emptySet(),  // FoodPrefs.DIETS + ALLERGIES
    val regions: Set<String> = emptySet(),
)

enum class Why { EXPERIENCE_NEW, EXPERIENCE_SOME, EXPERIENCE_REGULAR, WINDOW_BREAKFAST, WINDOW_LUNCH, WINDOW_DINNER,
    RAMADAN_TIMES, OBSERVANCES, CYCLE, FOOD, REGION, ADAPT_SHORTER, ADAPT_LONGER, ADAPT_KEEP }

data class QuizPlan(val protocolId: String, val eatingStartMinute: Int, val windowHours: Int, val why: List<Why>)

object QuizPlanner {
    fun plan(a: QuizAnswers): QuizPlan {
        val (proto, fast) = when (a.experience) { "regular" -> "16:8" to 16; "some" -> "14:10" to 14; else -> "12:12" to 12 }
        val window = 24 - fast
        val start = when (a.mainMeal) {
            "breakfast" -> a.wakeMinute + 60                  // open soon after waking
            "dinner" -> 20 * 60 + 30 - window * 60            // close after an evening meal at ~20:00
            else -> maxOf(a.wakeMinute + 3 * 60, 11 * 60)      // first meal around late morning
        }.let { (it / 30) * 30 }.mod(1440)
        val why = buildList {
            add(when (a.experience) { "regular" -> Why.EXPERIENCE_REGULAR; "some" -> Why.EXPERIENCE_SOME; else -> Why.EXPERIENCE_NEW })
            add(when (a.mainMeal) { "breakfast" -> Why.WINDOW_BREAKFAST; "dinner" -> Why.WINDOW_DINNER; else -> Why.WINDOW_LUNCH })
            if ("ramadan" in a.faith) add(Why.RAMADAN_TIMES)
            if ((a.faith - "ramadan").isNotEmpty()) add(Why.OBSERVANCES)
            if (a.cycle) add(Why.CYCLE)
            if (a.food.isNotEmpty()) add(Why.FOOD)
            if (a.regions.isNotEmpty()) add(Why.REGION)
        }
        return QuizPlan(proto, start, window, why)
    }
}

// ---------- Adaptive rules (on-device, explainable) ----------
data class FastResult(val targetHours: Int, val hours: Float)
data class Adaptation(val toProtocol: String?, val why: Why)

object Adaptive {
    private val ladder = listOf("12:12", "14:10", "16:8")
    /** Looks at the last fasts (newest last). Suggests one gentle step at most; never past 16:8, never longer while
     *  pregnant/breastfeeding or in the menstrual/luteal phase when cycle-aware mode is on. */
    fun suggest(protocolId: String, recent: List<FastResult>, pausedForHealth: Boolean, gentleCyclePhase: Boolean): Adaptation? {
        val i = ladder.indexOf(protocolId); if (i < 0) return null
        val last3 = recent.takeLast(3); val last5 = recent.takeLast(5)
        if (last3.size == 3 && last3.all { it.hours < it.targetHours * 0.85f } && i > 0) return Adaptation(ladder[i - 1], Why.ADAPT_SHORTER)
        if (pausedForHealth || gentleCyclePhase) return null
        if (last5.size == 5 && last5.all { it.hours >= it.targetHours } && i < ladder.lastIndex) return Adaptation(ladder[i + 1], Why.ADAPT_LONGER)
        return null
    }
}

// ---------- Custom foods ----------
data class CustomFood(val id: String, val name: String, val grams: Int, val kcal: Int, val p: Float, val c: Float, val f: Float,
                      val fav: Boolean = false, val photo: String = "", val tags: Set<String> = emptySet())

object CustomFoods {
    fun toJson(list: List<CustomFood>): String = org.json.JSONArray(list.map { c ->
        org.json.JSONObject().put("id", c.id).put("n", c.name).put("g", c.grams).put("k", c.kcal).put("p", c.p.toDouble())
            .put("c", c.c.toDouble()).put("f", c.f.toDouble()).put("fav", c.fav).put("ph", c.photo).put("t", org.json.JSONArray(c.tags.toList()))
    }).toString()
    fun fromJson(s: String): List<CustomFood> = runCatching {
        val a = org.json.JSONArray(s)
        (0 until a.length()).map { i -> val o = a.getJSONObject(i)
            CustomFood(o.getString("id"), o.getString("n"), o.optInt("g", 100), o.optInt("k"), o.optDouble("p", 0.0).toFloat(),
                o.optDouble("c", 0.0).toFloat(), o.optDouble("f", 0.0).toFloat(), o.optBoolean("fav"), o.optString("ph"),
                o.optJSONArray("t")?.let { t -> (0 until t.length()).map { t.getString(it) }.toSet() } ?: emptySet())
        }
    }.getOrDefault(emptyList())
    fun valid(name: String, grams: Int, kcal: Int) = name.isNotBlank() && name.length <= 80 && grams in 1..2000 && kcal in 0..5000
    /** Favourites first, then most logged, then newest. */
    fun ordered(list: List<CustomFood>, freq: Map<String, Int>) =
        list.withIndex().sortedWith(compareByDescending<IndexedValue<CustomFood>> { it.value.fav }
            .thenByDescending { freq[it.value.name.lowercase()] ?: 0 }.thenByDescending { it.index }).map { it.value }
    /** Quick-add: the names logged most often in [names] (newest first), at least twice. */
    fun frequent(names: List<String>, n: Int = 6): List<String> =
        names.groupingBy { it.lowercase().trim() }.eachCount().filter { it.value >= 2 }.entries
            .sortedByDescending { it.value }.take(n).map { it.key }
}

// ---------- Consult-your-doctor check (no risk score, never blocks, no medical advice) ----------
object HealthCheck {
    val CONDITIONS = listOf("diabetes", "pregnant", "heart", "kidney", "low_bp", "eating_disorder", "medications", "under18")
    /** Show the gentle consult-your-doctor note? True if any condition applies. Never used to block anything. */
    fun shouldWarn(conds: Set<String>) = conds.any { it in CONDITIONS }
    /** Long fasts get a persistent note: OMAD or custom/target fasts of 20 h or more, and any running fast past 24 h. */
    fun isLongFast(hours: Int) = hours >= 20
}

// ---------- Pricing structure (config only; real prices are set in Play Console) ----------
/** Regional price tiers for the yearly plan, used for the Play Console import sheet and docs. Ramadan features are never gated. */
object Pricing {
    data class Tier(val id: String, val yearlyUsd: Double, val countries: List<String>)
    val TIERS = listOf(
        Tier("tier_a", 29.99, listOf("US", "AE", "SA", "KW", "QA", "BH", "OM", "GB", "DE", "FR", "ES", "JP")),
        Tier("tier_b", 19.99, listOf("BR", "MX", "MY", "RU", "CN")),
        Tier("tier_c", 11.99, listOf("TR", "EG", "PK")),
        Tier("tier_d", 9.99, listOf("IN", "ID")),
    )
    fun tierFor(cc: String) = TIERS.firstOrNull { cc.uppercase() in it.countries } ?: TIERS[0]
    /** Features that stay free for everyone, always. */
    val ALWAYS_FREE = setOf("ramadan_mode", "suhoor_iftar_times", "ramadan_food_ideas", "ramadan_reminders", "observances", "cycle_aware", "food_prefs", "custom_foods_basic")
}
