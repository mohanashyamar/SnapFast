package com.snapfast.app

import com.snapfast.app.data.Settings
import com.snapfast.app.domain.*
import org.junit.Assert.*
import org.junit.Test
import java.io.File
import java.time.ZoneOffset
import java.util.Locale

class V091Test {
    private val day = Trust.DAY_MS

    @Test fun priceShownInThreeCurrencies() {
        // Play test SKUs return pre-formatted prices; the facts must carry them unchanged with a trial end date.
        val now = 1_793_000_000_000L
        listOf("US$29.99", "€27,99", "₹799.00").forEach { p ->
            val f = Trust.facts(p, yearly = true, hasTrial = true, nowMs = now)
            assertTrue(p, Trust.isTransparent(f)); assertEquals(p, f.price); assertEquals(now + 7 * day, f.trialEndMs)
        }
        assertFalse(Trust.isTransparent(Trust.facts("", true, false, now)))
    }

    @Test fun trialEndDateIsLocalised() {
        val ms = java.time.LocalDate.of(2026, 11, 8).atStartOfDay(ZoneOffset.UTC).toInstant().toEpochMilli()
        assertEquals("Nov 8, 2026", Trust.dateLabel(ms, Locale.US, ZoneOffset.UTC))
    }

    @Test fun reminderFiresAtTMinus48h() {
        val start = 1_793_000_000_000L
        val end = Trust.trialEnd(start)
        assertEquals(end - 2 * day, Trust.reminderAt(end))
        assertEquals(5 * day, Trust.reminderDelay(end, start))                 // test clock at purchase → 5 days
        assertEquals(0L, Trust.reminderDelay(end, end - day))                  // inside the last 48 h → fire now
        assertNull(Trust.reminderDelay(end, end + 1))                          // trial over → nothing
        assertNull(Trust.reminderDelay(0L, start))                             // no trial → nothing
    }

    @Test fun manageLinkOpensPlaySubscriptions() {
        assertEquals("https://play.google.com/store/account/subscriptions?sku=snapfast_premium&package=com.snapfast.app",
            Trust.manageUrl("com.snapfast.app", "snapfast_premium"))
        assertEquals("https://play.google.com/store/account/subscriptions", Trust.manageUrl("com.snapfast.app", null))
    }

    @Test fun edFlagCapsFastsAndIsOptional() {
        assertTrue(EdSafeguard.isOn("yes")); assertTrue(EdSafeguard.isOn("unsure"))
        assertFalse(EdSafeguard.isOn("no")); assertFalse(EdSafeguard.isOn(""))
        val omad = Settings(protocolId = "OMAD", edAnswer = "yes")
        assertEquals(EdSafeguard.CAP_HOURS, FastingEngine.fastHours(omad))
        assertEquals(EdSafeguard.CAP_HOURS, FastingEngine.manualTargetHours(omad))
        assertEquals(23, FastingEngine.fastHours(omad.copy(edAnswer = "no")))
        assertTrue(Settings(edAnswer = "unsure").edSafeguard)
        assertFalse(EdSafeguard.allowed(16, true)); assertTrue(EdSafeguard.allowed(14, true)); assertTrue(EdSafeguard.allowed(23, false))
    }

    @Test fun helplinesHaveSourcesAndFallback() {
        EdSafeguard.HELPLINES.forEach { assertTrue(it.url.startsWith("https://")) }
        assertEquals("ANAD Helpline", EdSafeguard.helplinesFor("us").first().name)
        assertTrue(EdSafeguard.helplinesFor("AE").isEmpty()) // UI shows the doctor / emergency fallback
    }

    @Test fun privacyListNamesEveryProcessor() {
        val items = Disclosure.items(geminiKeySet = false, cloudSet = false, firebaseSet = false).toMap()
        assertEquals(Disclosure.Item.entries.toSet(), items.keys)
        assertFalse(items[Disclosure.Item.GEMINI]!!); assertTrue(items[Disclosure.Item.PLAY_BILLING]!!); assertFalse(items[Disclosure.Item.CRASH_LOGS]!!)
        assertTrue(Disclosure.items(true, false, true).toMap()[Disclosure.Item.GEMINI]!!)
    }

    /** Grep test: no "over limit" style calorie warning strings exist in any language. */
    @Test fun noOverLimitWarningStrings() {
        val res = listOf(File("src/main/res"), File("app/src/main/res")).first { it.exists() }
        val banned = Regex("(?i)over (your|the)? ?limit|too many calories|calorie limit|exceeded your|cheat meal|you failed")
        res.listFiles()!!.filter { it.name.startsWith("values") }.mapNotNull { File(it, "strings.xml").takeIf(File::exists) }.forEach { f ->
            assertNull(f.path, banned.find(f.readText()))
        }
    }

    /** All 13 locales carry every v0.9.1 key. */
    @Test fun v091StringsInAllLocales() {
        val res = listOf(File("src/main/res"), File("app/src/main/res")).first { it.exists() }
        val keys = Regex("<string name=\"([a-z_0-9]+)\"").findAll(File(res, "values/strings.xml").readText().substringAfter("<!-- v0.9.1 -->")).map { it.groupValues[1] }.toList()
        assertEquals(33, keys.size)
        listOf("ar", "hi", "es", "pt-rBR", "fr", "de", "in", "ja", "tr", "ru", "zh-rCN", "ta").forEach { l ->
            val t = File(res, "values-$l/strings.xml").readText()
            keys.forEach { k -> assertTrue("$l:$k", t.contains("name=\"$k\"")) }
        }
    }
}
