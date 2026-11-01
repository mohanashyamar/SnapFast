package com.snapfast.app.domain

import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId
import java.time.ZonedDateTime
import java.time.chrono.HijrahDate
import java.time.temporal.ChronoField
import kotlin.math.*

/** Fajr twilight angles of common calculation methods (Isha not needed for suhoor/iftar). */
enum class CalcMethod(val fajrAngle: Double) {
    UMM_AL_QURA(18.5), GULF(18.2), MWL(18.0), ISNA(15.0), EGYPT(19.5), KARACHI(18.0), KEMENAG(20.0), DIYANET(18.0)
}

data class City(val id: String, val lat: Double, val lng: Double, val zone: String, val method: CalcMethod)

object Cities {
    val all = listOf(
        City("Dubai", 25.2048, 55.2708, "Asia/Dubai", CalcMethod.GULF),
        City("Abu Dhabi", 24.4539, 54.3773, "Asia/Dubai", CalcMethod.GULF),
        City("Riyadh", 24.7136, 46.6753, "Asia/Riyadh", CalcMethod.UMM_AL_QURA),
        City("Jeddah", 21.4858, 39.1925, "Asia/Riyadh", CalcMethod.UMM_AL_QURA),
        City("Doha", 25.2854, 51.5310, "Asia/Qatar", CalcMethod.GULF),
        City("Kuwait City", 29.3759, 47.9774, "Asia/Kuwait", CalcMethod.GULF),
        City("Manama", 26.2285, 50.5860, "Asia/Bahrain", CalcMethod.GULF),
        City("Muscat", 23.5880, 58.3829, "Asia/Muscat", CalcMethod.GULF),
        City("Cairo", 30.0444, 31.2357, "Africa/Cairo", CalcMethod.EGYPT),
        City("Istanbul", 41.0082, 28.9784, "Europe/Istanbul", CalcMethod.DIYANET),
        City("Jakarta", -6.2088, 106.8456, "Asia/Jakarta", CalcMethod.KEMENAG),
        City("Karachi", 24.8607, 67.0011, "Asia/Karachi", CalcMethod.KARACHI),
        City("Mumbai", 19.0760, 72.8777, "Asia/Kolkata", CalcMethod.KARACHI),
        City("Chennai", 13.0827, 80.2707, "Asia/Kolkata", CalcMethod.KARACHI),
        City("London", 51.5074, -0.1278, "Europe/London", CalcMethod.MWL),
        City("Berlin", 52.5200, 13.4050, "Europe/Berlin", CalcMethod.MWL),
        City("Paris", 48.8566, 2.3522, "Europe/Paris", CalcMethod.MWL),
        City("Madrid", 40.4168, -3.7038, "Europe/Madrid", CalcMethod.MWL),
        City("New York", 40.7128, -74.0060, "America/New_York", CalcMethod.ISNA),
        City("Toronto", 43.6532, -79.3832, "America/Toronto", CalcMethod.ISNA),
        City("São Paulo", -23.5505, -46.6333, "America/Sao_Paulo", CalcMethod.MWL),
        City("Mexico City", 19.4326, -99.1332, "America/Mexico_City", CalcMethod.ISNA),
        City("Tokyo", 35.6762, 139.6503, "Asia/Tokyo", CalcMethod.MWL),
    )
    fun byId(id: String) = all.firstOrNull { it.id == id } ?: all.first()
    fun defaultFor(zone: ZoneId): City = all.firstOrNull { it.zone == zone.id } ?: all.first()
}

/**
 * On-device sun-position calculation (the standard PrayTimes/NOAA approach): Fajr from the method's twilight
 * angle, Maghrib at sunset (0.833° below horizon). Accuracy is typically within 1–2 minutes of official timetables;
 * users should follow their local mosque / authority.
 */
object PrayerCalc {
    private fun dsin(d: Double) = sin(Math.toRadians(d)); private fun dcos(d: Double) = cos(Math.toRadians(d))
    private fun fix(a: Double, b: Double) = (a - b * floor(a / b)).let { if (it < 0) it + b else it }

    private fun sun(jd: Double): Pair<Double, Double> {
        val d = jd - 2451545.0
        val g = fix(357.529 + 0.98560028 * d, 360.0); val q = fix(280.459 + 0.98564736 * d, 360.0)
        val l = fix(q + 1.915 * dsin(g) + 0.020 * dsin(2 * g), 360.0)
        val e = 23.439 - 0.00000036 * d
        val ra = fix(Math.toDegrees(atan2(dcos(e) * dsin(l), dcos(l))) / 15.0, 24.0)
        val eqt = q / 15.0 - ra
        val decl = Math.toDegrees(asin(dsin(e) * dsin(l)))
        return decl to eqt
    }
    private fun julian(date: LocalDate): Double {
        var y = date.year; var m = date.monthValue; val d = date.dayOfMonth
        if (m <= 2) { y -= 1; m += 12 }
        val a = floor(y / 100.0); val b = 2 - a + floor(a / 4.0)
        return floor(365.25 * (y + 4716)) + floor(30.6001 * (m + 1)) + d + b - 1524.5
    }
    /** Hours (UTC) of the sun reaching [angle] degrees below horizon; ccw = morning. */
    private fun angleTimeUtc(date: LocalDate, lat: Double, lng: Double, angle: Double, morning: Boolean): Double {
        val jd0 = julian(date) - lng / (15 * 24.0)
        var t = if (morning) 5.0 else 18.0
        repeat(3) {
            val (decl, eqt) = sun(jd0 + t / 24.0)
            val noon = fix(12 - eqt, 24.0)
            val cosT = (-dsin(angle) - dsin(decl) * dsin(lat)) / (dcos(decl) * dcos(lat))
            val tt = Math.toDegrees(acos(cosT.coerceIn(-1.0, 1.0))) / 15.0
            t = noon + if (morning) -tt else tt
        }
        return t - lng / 15.0
    }
    private fun at(date: LocalDate, utcHours: Double, zone: ZoneId): ZonedDateTime {
        val secs = (utcHours * 3600).roundToLong()
        return date.atStartOfDay(ZoneId.of("UTC")).plusSeconds(secs).withZoneSameInstant(zone)
    }
    fun fajr(date: LocalDate, c: City): ZonedDateTime =
        at(date, angleTimeUtc(date, c.lat, c.lng, c.method.fajrAngle, true), ZoneId.of(c.zone))
    fun maghrib(date: LocalDate, c: City): ZonedDateTime =
        at(date, angleTimeUtc(date, c.lat, c.lng, 0.833, false), ZoneId.of(c.zone)).plusMinutes(if (c.method == CalcMethod.DIYANET) 7 else 1)
}

data class RamadanDay(val suhoorEnds: ZonedDateTime, val iftar: ZonedDateTime, val hijriDay: Int?, val isRamadan: Boolean) {
    val imsak: ZonedDateTime get() = suhoorEnds.minusMinutes(10)
}

object Ramadan {
    /** Umm al-Qura based Hijri month via java.time; local moon-sighting may shift it by a day. */
    fun hijri(date: LocalDate): Pair<Int, Int> = HijrahDate.from(date).let { it.get(ChronoField.MONTH_OF_YEAR) to it.get(ChronoField.DAY_OF_MONTH) }
    fun isRamadan(date: LocalDate) = runCatching { hijri(date).first == 9 }.getOrDefault(false)

    fun day(date: LocalDate, c: City): RamadanDay {
        val h = runCatching { hijri(date) }.getOrNull()
        return RamadanDay(PrayerCalc.fajr(date, c), PrayerCalc.maghrib(date, c), h?.second, h?.first == 9)
    }
    /** The next relevant moment: during the day → iftar today; after iftar → suhoor end tomorrow. */
    fun next(now: ZonedDateTime, c: City): Pair<String, ZonedDateTime> {
        val d = now.withZoneSameInstant(ZoneId.of(c.zone)).toLocalDate()
        val today = day(d, c)
        return when {
            now.isBefore(today.suhoorEnds) -> "suhoor" to today.suhoorEnds
            now.isBefore(today.iftar) -> "iftar" to today.iftar
            else -> "suhoor" to day(d.plusDays(1), c).suhoorEnds
        }
    }
    val foodKeys = listOf("dates", "dates3", "laban", "lentilsoup", "harees", "thareed", "fattoush", "samboosa", "qatayef", "luqaimat")
}

/** City names in non-Latin-script UI languages (fallback: the English id). */
object CityNames {
    private val ar = mapOf("Dubai" to "دبي", "Abu Dhabi" to "أبوظبي", "Riyadh" to "الرياض", "Jeddah" to "جدة", "Doha" to "الدوحة",
        "Kuwait City" to "مدينة الكويت", "Manama" to "المنامة", "Muscat" to "مسقط", "Cairo" to "القاهرة", "Istanbul" to "إسطنبول",
        "Jakarta" to "جاكرتا", "Karachi" to "كراتشي", "Mumbai" to "مومباي", "Chennai" to "تشيناي", "London" to "لندن", "Berlin" to "برلين",
        "Paris" to "باريس", "Madrid" to "مدريد", "New York" to "نيويورك", "Toronto" to "تورونتو", "São Paulo" to "ساو باولو",
        "Mexico City" to "مكسيكو سيتي", "Tokyo" to "طوكيو")
    private val ru = mapOf("Dubai" to "Дубай", "Abu Dhabi" to "Абу-Даби", "Riyadh" to "Эр-Рияд", "Jeddah" to "Джидда", "Doha" to "Доха",
        "Kuwait City" to "Эль-Кувейт", "Manama" to "Манама", "Muscat" to "Маскат", "Cairo" to "Каир", "Istanbul" to "Стамбул",
        "Jakarta" to "Джакарта", "Karachi" to "Карачи", "Mumbai" to "Мумбаи", "Chennai" to "Ченнаи", "London" to "Лондон", "Berlin" to "Берлин",
        "Paris" to "Париж", "Madrid" to "Мадрид", "New York" to "Нью-Йорк", "Toronto" to "Торонто", "São Paulo" to "Сан-Паулу",
        "Mexico City" to "Мехико", "Tokyo" to "Токио")
    private val ja = mapOf("Dubai" to "ドバイ", "Abu Dhabi" to "アブダビ", "Riyadh" to "リヤド", "Jeddah" to "ジッダ", "Doha" to "ドーハ",
        "Kuwait City" to "クウェート市", "Manama" to "マナーマ", "Muscat" to "マスカット", "Cairo" to "カイロ", "Istanbul" to "イスタンブール",
        "Jakarta" to "ジャカルタ", "Karachi" to "カラチ", "Mumbai" to "ムンバイ", "Chennai" to "チェンナイ", "London" to "ロンドン", "Berlin" to "ベルリン",
        "Paris" to "パリ", "Madrid" to "マドリード", "New York" to "ニューヨーク", "Toronto" to "トロント", "São Paulo" to "サンパウロ",
        "Mexico City" to "メキシコシティ", "Tokyo" to "東京")
    private val zh = mapOf("Dubai" to "迪拜", "Abu Dhabi" to "阿布扎比", "Riyadh" to "利雅得", "Jeddah" to "吉达", "Doha" to "多哈",
        "Kuwait City" to "科威特城", "Manama" to "麦纳麦", "Muscat" to "马斯喀特", "Cairo" to "开罗", "Istanbul" to "伊斯坦布尔",
        "Jakarta" to "雅加达", "Karachi" to "卡拉奇", "Mumbai" to "孟买", "Chennai" to "金奈", "London" to "伦敦", "Berlin" to "柏林",
        "Paris" to "巴黎", "Madrid" to "马德里", "New York" to "纽约", "Toronto" to "多伦多", "São Paulo" to "圣保罗",
        "Mexico City" to "墨西哥城", "Tokyo" to "东京")
    private val hi = mapOf("Dubai" to "दुबई", "Abu Dhabi" to "अबू धाबी", "Riyadh" to "रियाद", "Jeddah" to "जेद्दा", "Doha" to "दोहा",
        "Kuwait City" to "कुवैत सिटी", "Manama" to "मनामा", "Muscat" to "मस्कट", "Cairo" to "काहिरा", "Istanbul" to "इस्तांबुल",
        "Jakarta" to "जकार्ता", "Karachi" to "कराची", "Mumbai" to "मुंबई", "Chennai" to "चेन्नई", "London" to "लंदन", "Berlin" to "बर्लिन",
        "Paris" to "पेरिस", "Madrid" to "मैड्रिड", "New York" to "न्यूयॉर्क", "Toronto" to "टोरंटो", "São Paulo" to "साओ पाउलो",
        "Mexico City" to "मेक्सिको सिटी", "Tokyo" to "टोक्यो")
    private val ta = mapOf("Dubai" to "துபாய்", "Abu Dhabi" to "அபுதாபி", "Riyadh" to "ரியாத்", "Jeddah" to "ஜெத்தா", "Doha" to "தோஹா",
        "Kuwait City" to "குவைத் நகரம்", "Manama" to "மனாமா", "Muscat" to "மஸ்கட்", "Cairo" to "கெய்ரோ", "Istanbul" to "இஸ்தான்புல்",
        "Jakarta" to "ஜகார்த்தா", "Karachi" to "கராச்சி", "Mumbai" to "மும்பை", "Chennai" to "சென்னை", "London" to "லண்டன்", "Berlin" to "பெர்லின்",
        "Paris" to "பாரிஸ்", "Madrid" to "மாட்ரிட்", "New York" to "நியூயார்க்", "Toronto" to "டொராண்டோ", "São Paulo" to "சாவோ பாலோ",
        "Mexico City" to "மெக்சிகோ நகரம்", "Tokyo" to "டோக்கியோ")
    fun label(id: String, lang: String = java.util.Locale.getDefault().language): String =
        when (lang) { "ar" -> ar; "ru" -> ru; "ja" -> ja; "zh" -> zh; "hi" -> hi; "ta" -> ta; else -> emptyMap() }[id] ?: id
}
