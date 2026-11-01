package com.snapfast.app.domain

import java.time.DayOfWeek
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZoneOffset
import kotlin.math.floor
import kotlin.math.sin

/**
 * Cultural / religious fasting observances besides Ramadan, computed fully on the device.
 *  - Lent (Western): Easter via the Gregorian computus; Ash Wednesday = Easter - 46 days.
 *    Orthodox Great Lent uses the Julian computus (Clean Monday = Orthodox Easter - 48 days).
 *  - Ekadashi: 11th lunar day (tithi) of each fortnight, taken at local sunrise (~06:00).
 *  - Navratri: nine nights from Shukla Pratipada of Chaitra (spring) and Ashvin (autumn, Sharad).
 * Lunar dates use a truncated astronomical model and can differ by a day from the local
 * panchang (sunrise time, region, tradition) - the UI always labels them "approximate".
 */
enum class Observance(val id: String) {
    NAVRATRI("navratri"), EKADASHI("ekadashi"), LENT("lent"), ORTHODOX_LENT("orthodox_lent");
    companion object { fun of(id: String) = entries.firstOrNull { it.id == id } }
}

data class ObservanceDay(val obs: Observance, val start: LocalDate, val end: LocalDate, val approximate: Boolean, val strictDay: Boolean = false)

object Observances {
    // ---------- Christian ----------
    fun westernEaster(y: Int): LocalDate {
        val a = y % 19; val b = y / 100; val c = y % 100; val d = b / 4; val e = b % 4
        val f = (b + 8) / 25; val g = (b - f + 1) / 3; val h = (19 * a + b - d - g + 15) % 30
        val i = c / 4; val k = c % 4; val l = (32 + 2 * e + 2 * i - h - k) % 7; val m = (a + 11 * h + 22 * l) / 451
        val month = (h + l - 7 * m + 114) / 31; val day = (h + l - 7 * m + 114) % 31 + 1
        return LocalDate.of(y, month, day)
    }
    /** Orthodox Easter (Julian computus) expressed as a Gregorian date (valid 1900-2099). */
    fun orthodoxEaster(y: Int): LocalDate {
        val a = y % 4; val b = y % 7; val c = y % 19; val d = (19 * c + 15) % 30; val e = (2 * a + 4 * b - d + 34) % 7
        val month = (d + e + 114) / 31; val day = (d + e + 114) % 31 + 1
        return LocalDate.of(y, month, day).plusDays(13)
    }
    fun lent(y: Int) = westernEaster(y).let { ObservanceDay(Observance.LENT, it.minusDays(46), it.minusDays(1), false) }
    fun orthodoxLent(y: Int) = orthodoxEaster(y).let { ObservanceDay(Observance.ORTHODOX_LENT, it.minusDays(48), it.minusDays(1), false) }

    // ---------- Lunar (tithi) ----------
    private fun norm(x: Double) = ((x % 360.0) + 360.0) % 360.0
    private fun rad(x: Double) = Math.toRadians(x)
    /** Julian day for a UTC date-time. */
    fun jd(t: LocalDateTime): Double = t.toEpochSecond(ZoneOffset.UTC) / 86400.0 + 2440587.5
    /** Apparent geocentric solar longitude (deg), ~0.01 deg. */
    fun sunLon(jd: Double): Double {
        val T = (jd - 2451545.0) / 36525.0
        val L0 = 280.46646 + 36000.76983 * T; val M = rad(357.52911 + 35999.05029 * T)
        val C = (1.914602 - 0.004817 * T) * sin(M) + (0.019993 - 0.000101 * T) * sin(2 * M) + 0.000289 * sin(3 * M)
        return norm(L0 + C)
    }
    /** Geocentric lunar longitude (deg) from the main periodic terms of Meeus ch. 47, ~0.05 deg. */
    fun moonLon(jd: Double): Double {
        val T = (jd - 2451545.0) / 36525.0
        val L = 218.3164477 + 481267.88123421 * T; val D = rad(297.8501921 + 445267.1114034 * T)
        val M = rad(357.5291092 + 35999.0502909 * T); val Mp = rad(134.9633964 + 477198.8675055 * T)
        val F = rad(93.2720950 + 483202.0175233 * T)
        val s = 6.288774 * sin(Mp) + 1.274027 * sin(2 * D - Mp) + 0.658314 * sin(2 * D) + 0.213618 * sin(2 * Mp) -
            0.185116 * sin(M) - 0.114332 * sin(2 * F) + 0.058793 * sin(2 * D - 2 * Mp) + 0.057066 * sin(2 * D - M - Mp) +
            0.053322 * sin(2 * D + Mp) + 0.045758 * sin(2 * D - M) - 0.040923 * sin(M - Mp) - 0.034720 * sin(D) -
            0.030383 * sin(M + Mp) + 0.015327 * sin(2 * D - 2 * F) - 0.012528 * sin(Mp + 2 * F) + 0.010980 * sin(Mp - 2 * F) +
            0.010675 * sin(4 * D - Mp) + 0.010034 * sin(3 * Mp) + 0.008548 * sin(4 * D - 2 * Mp) - 0.007888 * sin(2 * D + M - Mp) -
            0.006766 * sin(2 * D + M) - 0.005163 * sin(D - Mp) + 0.004987 * sin(D + M) + 0.004036 * sin(2 * D - M + Mp)
        return norm(L + s)
    }
    /** Tithi 1..30 (1-15 Shukla, 16-30 Krishna) at the given UTC instant. */
    fun tithi(jd: Double): Int = floor(norm(moonLon(jd) - sunLon(jd)) / 12.0).toInt() + 1
    /** Tithi prevailing at ~06:00 local time (a stand-in for sunrise) on [d]. */
    fun tithiAtSunrise(d: LocalDate, zone: ZoneId = ZoneId.systemDefault()): Int =
        tithi(jd(d.atTime(6, 0).atZone(zone).withZoneSameInstant(ZoneOffset.UTC).toLocalDateTime()))
    /** Lahiri ayanamsa (deg), linear approximation good to ~0.02 deg this century. */
    private fun ayanamsa(jd: Double) = 23.853 + (jd - 2451545.0) / 365.25 * 0.013969

    /** Ekadashi dates in [from, to]: days whose sunrise tithi is 11 or 26 (if a tithi is skipped, the day it would fall on). */
    fun ekadashis(from: LocalDate, to: LocalDate, zone: ZoneId = ZoneId.systemDefault()): List<LocalDate> {
        val out = ArrayList<LocalDate>(); var d = from.minusDays(1); var prev = tithiAtSunrise(d, zone)
        while (!d.isAfter(to)) {
            d = d.plusDays(1); val t = tithiAtSunrise(d, zone)
            val hit = t == 11 || t == 26 || (prev == 10 && t == 12) || (prev == 25 && t == 27)
            if (hit && !d.isBefore(from) && !d.isAfter(to)) out += d
            prev = t
        }
        return out
    }
    /** Start of Navratri: first sunrise in Shukla paksha after the new moon whose sidereal sun is in [signStart, signStart+30). */
    private fun navratriStart(y: Int, approxMonth: Int, signStart: Double, zone: ZoneId): LocalDate? {
        var d = LocalDate.of(y, approxMonth, 1).minusDays(20)
        val end = d.plusDays(75); var prev = tithiAtSunrise(d, zone)
        while (d.isBefore(end)) {
            d = d.plusDays(1); val t = tithiAtSunrise(d, zone)
            if (prev >= 28 && t in 1..3) { // first sunrise after a new moon
                val j = jd(d.atStartOfDay()); val sid = norm(sunLon(j) - ayanamsa(j))
                if (norm(sid - signStart) < 30.0 + 1.5) return d
            }
            prev = t
        }
        return null
    }
    fun navratris(y: Int, zone: ZoneId = ZoneId.systemDefault()): List<ObservanceDay> = listOfNotNull(
        navratriStart(y, 3, 330.0, zone), navratriStart(y, 9, 150.0, zone)
    ).map { ObservanceDay(Observance.NAVRATRI, it, it.plusDays(8), true) }

    /** The observance day/period covering [today] for the enabled set, or the next one within [lookAheadDays]. */
    fun current(enabled: Set<String>, today: LocalDate = LocalDate.now(), zone: ZoneId = ZoneId.systemDefault()): ObservanceDay? =
        upcoming(enabled, today, 0, zone).firstOrNull()
    fun upcoming(enabled: Set<String>, today: LocalDate = LocalDate.now(), lookAheadDays: Long = 14, zone: ZoneId = ZoneId.systemDefault()): List<ObservanceDay> {
        val out = ArrayList<ObservanceDay>(); val last = today.plusDays(lookAheadDays)
        val y = today.year
        if (Observance.LENT.id in enabled) for (yy in y..y + 1) lent(yy).let { l ->
            if (!l.end.isBefore(today) && !l.start.isAfter(last)) {
                val strict = today == l.start || today == l.end.minusDays(1) // Ash Wednesday, Good Friday
                out += l.copy(strictDay = strict || (today in l.start..l.end && today.dayOfWeek == DayOfWeek.FRIDAY))
            } }
        if (Observance.ORTHODOX_LENT.id in enabled) for (yy in y..y + 1) orthodoxLent(yy).let { l ->
            if (!l.end.isBefore(today) && !l.start.isAfter(last)) out += l.copy(strictDay = today.dayOfWeek == DayOfWeek.WEDNESDAY || today.dayOfWeek == DayOfWeek.FRIDAY) }
        if (Observance.NAVRATRI.id in enabled) for (yy in y..y + 1) navratris(yy, zone).forEach { n ->
            if (!n.end.isBefore(today) && !n.start.isAfter(last)) out += n }
        if (Observance.EKADASHI.id in enabled) ekadashis(today, last, zone).forEach { out += ObservanceDay(Observance.EKADASHI, it, it, true, true) }
        return out.sortedBy { maxOf(it.start, today) }
    }
}
