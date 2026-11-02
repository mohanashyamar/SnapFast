package com.snapfast.app.domain

import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle
import java.util.Locale

/** v0.9.1 trust & safety rules. Pure functions so they can be unit-tested without Android. */
object Trust {
    const val TRIAL_DAYS = 7
    const val DAY_MS = 86_400_000L
    /** Trial-end reminder fires this long before the trial ends (T-48h). */
    const val REMINDER_LEAD_MS = 2 * DAY_MS

    fun trialEnd(startMs: Long, days: Int = TRIAL_DAYS) = startMs + days * DAY_MS
    fun reminderAt(trialEndMs: Long) = trialEndMs - REMINDER_LEAD_MS

    /** Delay until the reminder, 0 if the T-48h point already passed but the trial is still running, null if the trial is over. */
    fun reminderDelay(trialEndMs: Long, nowMs: Long): Long? = when {
        trialEndMs <= 0L || trialEndMs <= nowMs -> null
        reminderAt(trialEndMs) > nowMs -> reminderAt(trialEndMs) - nowMs
        else -> 0L
    }

    /** Google Play's documented subscriptions deep link (opens the subscription in the Play app). */
    fun manageUrl(pkg: String, sku: String?) =
        if (sku.isNullOrBlank()) "https://play.google.com/store/account/subscriptions"
        else "https://play.google.com/store/account/subscriptions?sku=$sku&package=$pkg"

    /** Localised trial end date, e.g. "8 Nov 2026". */
    fun dateLabel(ms: Long, locale: Locale = Locale.getDefault(), zone: ZoneId = ZoneId.systemDefault()): String =
        Instant.ofEpochMilli(ms).atZone(zone).toLocalDate().format(DateTimeFormatter.ofLocalizedDate(FormatStyle.MEDIUM).withLocale(locale))

    /** Up-front price facts shown before any purchase button. Price strings come pre-formatted from Play (any currency). */
    data class PriceFacts(val price: String, val yearly: Boolean, val hasTrial: Boolean, val trialEndMs: Long?)
    fun facts(price: String, yearly: Boolean, hasTrial: Boolean, nowMs: Long) =
        PriceFacts(price, yearly, hasTrial, if (hasTrial) trialEnd(nowMs) else null)

    /** Every purchase button must be preceded by a price; this is what tests assert. */
    fun isTransparent(f: PriceFacts) = f.price.isNotBlank() && f.price.any { it.isDigit() } && (!f.hasTrial || f.trialEndMs != null)
}

/** Eating-disorder safeguards. Cap and helplines MUST be confirmed by a clinician / native reviewer before launch. */
object EdSafeguard {
    /** PLACEHOLDER — the plan says a clinician sets this value. */
    const val CAP_HOURS = 14
    val ANSWERS = listOf("yes", "unsure", "no")
    fun isOn(answer: String) = answer == "yes" || answer == "unsure"
    fun cap(hours: Int, on: Boolean) = if (on && hours > CAP_HOURS) CAP_HOURS else hours
    fun allowed(fastHours: Int, on: Boolean) = !on || fastHours <= CAP_HOURS

    data class Helpline(val cc: String, val name: String, val phone: String?, val url: String)
    /** Sourced 1 Nov 2026 from each organisation's site (see docs/SAFETY.md). Verify before launch. */
    val HELPLINES = listOf(
        Helpline("US", "ANAD Helpline", "1-888-375-7767", "https://anad.org/get-support/eating-disorders-helpline/"),
        Helpline("CA", "NEDIC", "1-866-633-4220", "https://nedic.ca/"),
        Helpline("AU", "Butterfly Foundation", "1800 33 4673", "https://butterfly.org.au/get-support/helpline/"),
        Helpline("GB", "Beat", null, "https://www.beateatingdisorders.org.uk/"),
        Helpline("IE", "Bodywhys", null, "https://www.bodywhys.ie/"),
        Helpline("NZ", "EDANZ", null, "https://www.ed.org.nz/"),
    )
    fun helplinesFor(cc: String): List<Helpline> {
        val local = HELPLINES.filter { it.cc.equals(cc, ignoreCase = true) }
        return local.ifEmpty { emptyList() }
    }
}

/** What leaves the phone. Each row is shown only when it can actually happen. */
object Disclosure {
    enum class Item { GEMINI, CLOUD_NUTRITION, PLAY_BILLING, APP_CHECK, CRASH_LOGS }
    fun items(geminiKeySet: Boolean, cloudSet: Boolean, firebaseSet: Boolean): List<Pair<Item, Boolean>> = listOf(
        Item.GEMINI to geminiKeySet, Item.CLOUD_NUTRITION to cloudSet, Item.PLAY_BILLING to true,
        Item.APP_CHECK to firebaseSet, Item.CRASH_LOGS to false)
}

