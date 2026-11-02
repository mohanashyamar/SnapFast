package com.snapfast.app.domain

import com.snapfast.app.data.Settings
import java.time.DayOfWeek
import java.time.LocalDate
import java.time.temporal.TemporalAdjusters

/**
 * v1.0 persona themes and gentle gamification (docs/MASTER_PLAN.md A3–A5).
 * Original artwork is drawn in code (ui/PersonaArt.kt); this file holds the rules only.
 */
enum class Persona(val id: String, val faith: Boolean = false) {
    PLANT("plant"),          // plant-based / vegan: seed → sprout → leaves → flower
    HERB("herb"),            // vegetarian: herb pot
    LOTUS("lotus"),          // Jain: abstract sun-arc over a pond line (no religious imagery)
    PATH("path"),            // keto / high-protein: mountain path with a summit flag
    LANTERN("lantern", true),// Ramadan: lantern glow + crescent (no mosque, Kaaba or script)
    DIYA("diya", true),      // Navratri / Ekadashi: diya flame + abstract geometric pattern
    OLIVE("olive", true),    // Lent: olive branch in a window of light (no crosses or icons)
    BUBBLES("bubbles"),      // health / weight: rising bubbles
    TIDE("tide"),            // cycle-aware: tide + shell
    SUNRISE("sunrise");      // beginner: sun rising over hills

    companion object {
        fun of(id: String) = entries.firstOrNull { it.id == id }
        /** Yom Kippur is intentionally not themed (plain timer only). */
    }
}

enum class Moment { IDLE, FAST_START, STAGE, GOAL, EARLY_END, PAUSED, REPAIRED, REST, SEASON }

object Personas {
    /** Auto-pick from quiz answers (A3). Faith comes first while its season is active, then diet, cycle, goal, experience. */
    fun autoPick(s: Settings, ramadanNow: Boolean, today: LocalDate = LocalDate.now()): Persona {
        val obs = s.observances
        return when {
            ramadanNow && s.ramadanMode != "off" -> Persona.LANTERN
            "navratri" in obs || "ekadashi" in obs -> Persona.DIYA
            "lent" in obs || "orthodox_lent" in obs -> Persona.OLIVE
            "jain" in s.foodPrefs -> Persona.LOTUS
            "vegan" in s.foodPrefs -> Persona.PLANT
            "vegetarian" in s.foodPrefs -> Persona.HERB
            s.cycleOn && !s.pregnantOrBf -> Persona.TIDE
            s.quizGoal == "lose" -> Persona.BUBBLES
            s.quizGoal == "energy" -> Persona.PATH
            s.quizExp == "new" || s.quizExp.isEmpty() -> Persona.SUNRISE
            else -> Persona.PLANT
        }
    }
    /** User override in Settings wins; "" = auto. */
    fun resolve(s: Settings, ramadanNow: Boolean): Persona = Persona.of(s.themeId) ?: autoPick(s, ramadanNow)

    /** 0 seed/unlit … 4 full. Progress never goes backwards visually within a fast. */
    fun stage(progress: Float): Int = when {
        progress >= 1f -> 4; progress >= 0.75f -> 3; progress >= 0.5f -> 2; progress >= 0.2f -> 1; else -> 0
    }
}

/** A collected item. type = persona id; seasonId = "" or a Seasons id. Items are never removed. */
data class CollectionItem(val day: Long, val type: String, val seasonId: String = "")

object Collections {
    fun encode(items: List<CollectionItem>) = items.joinToString(";") { "${it.day},${it.type},${it.seasonId}" }
    fun decode(s: String): List<CollectionItem> = s.split(';').mapNotNull { e ->
        val p = e.split(','); p.getOrNull(0)?.toLongOrNull()?.let { CollectionItem(it, p.getOrElse(1) { "plant" }, p.getOrElse(2) { "" }) }
    }
    /** Add at most one item per day. Never removes anything, so the count can only grow. */
    fun add(items: List<CollectionItem>, day: Long, type: String, seasonId: String = ""): List<CollectionItem> =
        if (items.any { it.day == day }) items else items + CollectionItem(day, type, seasonId)

    /** One-time migration from the v0.8 streak: every past fast day (≥12 h) becomes a collected item. */
    fun migrate(existing: List<CollectionItem>, fastDays: Collection<Long>, type: String): List<CollectionItem> =
        fastDays.distinct().sorted().fold(existing) { acc, d -> add(acc, d, type) }
}

object Weekly {
    const val FREE_REPAIRS_PER_WEEK = 1 // estimate to test (A5). Never sold.
    fun weekStart(d: LocalDate): Long = d.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY)).toEpochDay()

    /** Days this week that count: a fast, a rest day or a repaired day. */
    fun fastsThisWeek(fastDays: Set<Long>, restDays: Set<Long>, repaired: Set<Long>, today: LocalDate): Int {
        val ws = weekStart(today); val t = today.toEpochDay()
        return (ws..t).count { it in fastDays || it in restDays || it in repaired }
    }
    /** Paused (never "broken"): yesterday had no fast and wasn't a rest or repaired day, while the user has fasted before. */
    fun paused(fastDays: Set<Long>, restDays: Set<Long>, repaired: Set<Long>, today: LocalDate): Boolean {
        val y = today.toEpochDay() - 1
        return fastDays.isNotEmpty() && today.toEpochDay() !in fastDays && y !in fastDays && y !in restDays && y !in repaired
    }
    fun repairsLeft(repairWeek: Long, repairsUsed: Int, today: LocalDate): Int =
        if (repairWeek == weekStart(today)) (FREE_REPAIRS_PER_WEEK - repairsUsed).coerceAtLeast(0) else FREE_REPAIRS_PER_WEEK
}

object RestDays {
    /** Cycle rest days: the menstrual phase (days 1–5) of each logged or predicted cycle. Plus user-marked sick/travel days. */
    fun cycleRest(s: Settings, day: Long): Boolean {
        if (!s.cycleOn || s.pregnantOrBf || s.lastPeriodDay <= 0L) return false
        val starts = (s.periodStarts + s.lastPeriodDay).distinct().filter { it <= day }
        val last = starts.maxOrNull() ?: return false
        return Cycle.phase((day - last).toInt() + 1, s.cycleLength) == CyclePhase.MENSTRUAL
    }
    fun all(s: Settings, from: Long, to: Long): Set<Long> = (from..to).filter { it in s.restDays || cycleRest(s, it) }.toSet()
}

/** Seasonal sets are earned only by using the app during the season. No countdowns. */
object Seasons {
    data class Season(val id: String, val faith: Boolean)
    val RAMADAN_NIGHTS = Season("ramadan_nights", true)
    val FESTIVAL_LIGHTS = Season("festival_lights", true)   // Navratri period (abstract lights, no deity imagery)
    val SPRING = Season("spring", false)
    val AUTUMN = Season("autumn", false)
    fun current(d: LocalDate, ramadanNow: Boolean, observances: Set<String>): Season? = when {
        ramadanNow -> RAMADAN_NIGHTS
        "navratri" in observances && Observances.navratris(d.year).any { d in it.start..it.end } -> FESTIVAL_LIGHTS
        d.monthValue in 3..5 -> SPRING
        d.monthValue in 9..11 -> AUTUMN
        else -> null
    }
    fun all() = listOf(RAMADAN_NIGHTS, FESTIVAL_LIGHTS, SPRING, AUTUMN)
}

/** Haptics map (A4). Values are android.view.HapticFeedbackConstants; the view respects the system haptics setting. */
object HapticsMap {
    const val CONFIRM = 16; const val REJECT = 17; const val TOGGLE_ON = 21; const val SEGMENT_TICK = 26
    const val FALLBACK = 1 // VIRTUAL_KEY
    fun forMoment(m: Moment): Int? = when (m) {
        Moment.FAST_START, Moment.GOAL, Moment.REPAIRED, Moment.SEASON -> CONFIRM
        Moment.STAGE, Moment.EARLY_END, Moment.PAUSED, Moment.REST, Moment.IDLE -> null // no buzz during a fast
    }
    /** Pick a constant supported on this SDK. */
    fun supported(c: Int, sdk: Int): Int = when (c) {
        CONFIRM, REJECT -> if (sdk >= 30) c else FALLBACK
        TOGGLE_ON, SEGMENT_TICK -> if (sdk >= 34) c else FALLBACK
        else -> c
    }
}
