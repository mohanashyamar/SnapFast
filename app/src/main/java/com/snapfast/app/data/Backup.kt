package com.snapfast.app.data

import org.json.JSONArray
import org.json.JSONObject
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec
import javax.crypto.spec.SecretKeySpec

data class BackupData(
    val meals: List<MealEntity>, val fasts: List<FastEntity>, val water: List<WaterEntity>, val weights: List<WeightEntity>,
    val prefs: Map<String, Any?> = emptyMap(),
)

/**
 * Local backup. JSON payload, optionally encrypted with a password:
 * AES-256-GCM, key from PBKDF2-HMAC-SHA256 (210,000 iterations, 16-byte salt), 12-byte IV.
 * File = "SNAPFAST1" magic + salt + iv + ciphertext. Photos (including custom-food photos) and API keys are never included; custom foods themselves are.
 */
object Backup {
    private const val MAGIC = "SNAPFAST1"
    private const val ITER = 210_000
    const val VERSION = 1
    /** Settings keys that are safe to back up (no secrets). */
    val PREF_KEYS = listOf("protocol", "customFast", "eatStart", "kcal", "p", "c", "f", "lowKcal", "lowDays", "waterTarget", "theme",
        "ramadan", "city", "cycleOn", "lastPeriod", "cycleLen", "pregBf", "wKg", "hCm", "age", "sex", "goal", "act", "program", "programStart", "programsDone", "observances", "periodStarts", "arAddress",
        "foodPrefs", "foodPrefsSet", "regions", "customFoods", "quizDone", "quizGoal", "quizMain", "quizExp", "quizWake", "medConds", "medAck", "edAnswer", "trialReminder",
        "themeId", "calm", "collection", "collMigrated", "restDays", "seenSeasons", "oldStreak")

    fun toJson(d: BackupData): String = JSONObject().apply {
        put("app", "SnapFast"); put("version", VERSION); put("exportedAt", System.currentTimeMillis())
        put("meals", JSONArray(d.meals.map { JSONObject().put("t", it.timestamp).put("name", it.name).put("kcal", it.calories)
            .put("p", it.proteinG.toDouble()).put("c", it.carbsG.toDouble()).put("f", it.fatG.toDouble()).put("inWindow", it.withinWindow).put("src", it.source)
            .put("items", it.itemsJson) }))
        put("fasts", JSONArray(d.fasts.map { JSONObject().put("start", it.startMs).put("end", it.endMs).put("target", it.targetHours).put("protocol", it.protocolId) }))
        put("water", JSONArray(d.water.map { JSONObject().put("t", it.timestamp).put("ml", it.ml) }))
        put("weights", JSONArray(d.weights.map { JSONObject().put("t", it.timestamp).put("kg", it.kg.toDouble()).put("src", it.source) }))
        put("prefs", JSONObject(d.prefs.filterKeys { it in PREF_KEYS }.mapValues { (_, v) -> if (v is Set<*>) JSONArray(v.toList()) else v }))
    }.toString()

    fun fromJson(s: String): BackupData {
        val o = JSONObject(s)
        require(o.optString("app") == "SnapFast") { "not a SnapFast backup" }
        fun arr(k: String) = o.optJSONArray(k) ?: JSONArray()
        fun <T> JSONArray.map(f: (JSONObject) -> T) = (0 until length()).map { f(getJSONObject(it)) }
        val prefs = o.optJSONObject("prefs")?.let { p -> p.keys().asSequence().filter { it in PREF_KEYS }.associateWith { p.get(it) } } ?: emptyMap()
        return BackupData(
            arr("meals").map { MealEntity(timestamp = it.getLong("t"), name = it.getString("name"), calories = it.getInt("kcal"),
                proteinG = it.getDouble("p").toFloat(), carbsG = it.getDouble("c").toFloat(), fatG = it.getDouble("f").toFloat(),
                photoPath = null, withinWindow = it.optBoolean("inWindow", true), source = it.optString("src", "restore"),
                itemsJson = it.optString("items", "")) },
            arr("fasts").map { FastEntity(startMs = it.getLong("start"), endMs = it.getLong("end"), targetHours = it.getInt("target"), protocolId = it.optString("protocol", "16:8")) },
            arr("water").map { WaterEntity(timestamp = it.getLong("t"), ml = it.getInt("ml")) },
            arr("weights").map { WeightEntity(timestamp = it.getLong("t"), kg = it.getDouble("kg").toFloat(), source = it.optString("src", "manual")) },
            prefs,
        )
    }

    private fun key(pw: CharArray, salt: ByteArray) = SecretKeySpec(
        SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(PBEKeySpec(pw, salt, ITER, 256)).encoded, "AES")

    fun encrypt(plain: String, pw: CharArray): ByteArray {
        val rnd = SecureRandom(); val salt = ByteArray(16).also(rnd::nextBytes); val iv = ByteArray(12).also(rnd::nextBytes)
        val c = Cipher.getInstance("AES/GCM/NoPadding").apply { init(Cipher.ENCRYPT_MODE, key(pw, salt), GCMParameterSpec(128, iv)) }
        return MAGIC.toByteArray() + salt + iv + c.doFinal(plain.toByteArray(Charsets.UTF_8))
    }

    fun isEncrypted(b: ByteArray) = b.size > MAGIC.length && String(b, 0, MAGIC.length) == MAGIC

    /** Throws on a wrong password or a damaged file (GCM tag check). */
    fun decrypt(b: ByteArray, pw: CharArray): String {
        require(isEncrypted(b)) { "not an encrypted SnapFast backup" }
        val m = MAGIC.length; val salt = b.copyOfRange(m, m + 16); val iv = b.copyOfRange(m + 16, m + 28)
        val c = Cipher.getInstance("AES/GCM/NoPadding").apply { init(Cipher.DECRYPT_MODE, key(pw, salt), GCMParameterSpec(128, iv)) }
        return String(c.doFinal(b.copyOfRange(m + 28, b.size)), Charsets.UTF_8)
    }

    private fun csv(s: String) = if (s.any { it == ',' || it == '"' || it == '\n' }) "\"" + s.replace("\"", "\"\"") + "\"" else s
    private fun iso(ms: Long) = java.time.Instant.ofEpochMilli(ms).atZone(java.time.ZoneId.systemDefault()).toLocalDateTime().toString()
    fun mealsCsv(m: List<MealEntity>) = "time,name,kcal,protein_g,carbs_g,fat_g,in_window,source\n" +
        m.joinToString("") { "${iso(it.timestamp)},${csv(it.name)},${it.calories},${it.proteinG},${it.carbsG},${it.fatG},${it.withinWindow},${it.source}\n" }
    fun fastsCsv(f: List<FastEntity>) = "start,end,hours,target_h,protocol\n" +
        f.joinToString("") { "${iso(it.startMs)},${iso(it.endMs)},${"%.2f".format(java.util.Locale.US, it.hours)},${it.targetHours},${csv(it.protocolId)}\n" }
}
