package com.snapfast.app.data

import android.content.Context
import androidx.room.*
import androidx.room.migration.Migration
import androidx.sqlite.db.SupportSQLiteDatabase
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import java.time.LocalDate

@Entity(tableName = "meals")
data class MealEntity(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val timestamp: Long,
    val name: String,
    val calories: Int,
    val proteinG: Float,
    val carbsG: Float,
    val fatG: Float,
    val photoPath: String?,
    val withinWindow: Boolean,
    val source: String, // "mlkit", "heuristic", "cloud", "manual", "barcode", "search", "relog"
    /** JSON from [com.snapfast.app.ai.MealItems]. Empty on meals logged before v1.3. */
    @ColumnInfo(defaultValue = "''") val itemsJson: String = "",
)

/** One completed (or abandoned) manual fast. */
@Entity(tableName = "fasts")
data class FastEntity(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val startMs: Long,
    val endMs: Long,
    val targetHours: Int,
    val protocolId: String,
) {
    val hours: Float get() = (endMs - startMs) / 3_600_000f
    val completed: Boolean get() = hours >= targetHours
}

@Entity(tableName = "water")
data class WaterEntity(@PrimaryKey(autoGenerate = true) val id: Long = 0, val timestamp: Long, val ml: Int)

@Entity(tableName = "weights")
data class WeightEntity(@PrimaryKey(autoGenerate = true) val id: Long = 0, val timestamp: Long, val kg: Float, val source: String = "manual")

@Dao
interface BodyDao {
    @Query("SELECT * FROM water") suspend fun allWater(): List<WaterEntity>
    @Query("SELECT * FROM weights") suspend fun allWeights(): List<WeightEntity>
    @Query("SELECT * FROM water WHERE timestamp >= :from ORDER BY timestamp DESC") fun waterSince(from: Long): Flow<List<WaterEntity>>
    @Insert suspend fun insertWater(w: WaterEntity): Long
    @Delete suspend fun deleteWater(w: WaterEntity)
    @Query("SELECT * FROM weights ORDER BY timestamp DESC LIMIT 365") fun weights(): Flow<List<WeightEntity>>
    @Query("SELECT COUNT(*) FROM weights WHERE timestamp = :ts") suspend fun weightCountAt(ts: Long): Int
    @Insert suspend fun insertWeight(w: WeightEntity): Long
    @Delete suspend fun deleteWeight(w: WeightEntity)
    @Query("DELETE FROM water") suspend fun deleteAllWater()
    @Query("DELETE FROM weights") suspend fun deleteAllWeights()
}

@Dao
interface MealDao {
    @Query("SELECT * FROM meals ORDER BY timestamp") suspend fun all(): List<MealEntity>
    @Query("SELECT COUNT(*) FROM meals") fun count(): Flow<Int>
    @Query("SELECT COUNT(*) FROM meals WHERE timestamp = :t AND name = :n") suspend fun countAt(t: Long, n: String): Int
    @Query("SELECT * FROM meals WHERE timestamp >= :from ORDER BY timestamp DESC")
    fun mealsSince(from: Long): Flow<List<MealEntity>>
    @Insert suspend fun insert(meal: MealEntity): Long
    @Update suspend fun update(meal: MealEntity)
    @Query("SELECT * FROM meals WHERE id = :id") suspend fun byId(id: Long): MealEntity?
    @Delete suspend fun delete(meal: MealEntity)
    @Query("DELETE FROM meals") suspend fun deleteAll()
}

@Dao
interface FastDao {
    @Query("SELECT * FROM fasts ORDER BY startMs") suspend fun all(): List<FastEntity>
    @Query("SELECT COUNT(*) FROM fasts WHERE startMs = :t") suspend fun countAt(t: Long): Int
    @Query("SELECT * FROM fasts ORDER BY startMs DESC LIMIT 100") fun recent(): Flow<List<FastEntity>>
    @Insert suspend fun insert(f: FastEntity): Long
    @Delete suspend fun delete(f: FastEntity)
    @Query("DELETE FROM fasts") suspend fun deleteAll()
}

@Database(entities = [MealEntity::class, FastEntity::class, WaterEntity::class, WeightEntity::class], version = 4, exportSchema = true)
abstract class SnapFastDb : RoomDatabase() {
    abstract fun mealDao(): MealDao
    abstract fun fastDao(): FastDao
    abstract fun bodyDao(): BodyDao
    companion object {
        val MIGRATION_1_2 = object : Migration(1, 2) {
            override fun migrate(db: SupportSQLiteDatabase) {
                db.execSQL("CREATE TABLE IF NOT EXISTS `fasts` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `startMs` INTEGER NOT NULL, `endMs` INTEGER NOT NULL, `targetHours` INTEGER NOT NULL, `protocolId` TEXT NOT NULL)")
            }
        }
        val MIGRATION_2_3 = object : Migration(2, 3) {
            override fun migrate(db: SupportSQLiteDatabase) {
                db.execSQL("CREATE TABLE IF NOT EXISTS `water` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `timestamp` INTEGER NOT NULL, `ml` INTEGER NOT NULL)")
                db.execSQL("CREATE TABLE IF NOT EXISTS `weights` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `timestamp` INTEGER NOT NULL, `kg` REAL NOT NULL, `source` TEXT NOT NULL)")
            }
        }
        const val MIGRATION_3_4_SQL = "ALTER TABLE `meals` ADD COLUMN `itemsJson` TEXT NOT NULL DEFAULT ''"
        val MIGRATION_3_4 = object : Migration(3, 4) {
            override fun migrate(db: SupportSQLiteDatabase) {
                db.execSQL(MIGRATION_3_4_SQL)
            }
        }
        fun create(ctx: Context) = Room.databaseBuilder(ctx, SnapFastDb::class.java, "snapfast.db")
            .addMigrations(MIGRATION_1_2, MIGRATION_2_3, MIGRATION_3_4).build()
    }
}

enum class Sex { MALE, FEMALE }
enum class Goal(val kcalDelta: Int, val proteinPerKg: Float) { LOSE(-500, 2.0f), MAINTAIN(0, 1.6f), GAIN(300, 1.8f) }
enum class Activity(val factor: Float) { SEDENTARY(1.2f), LIGHT(1.375f), MODERATE(1.55f), ACTIVE(1.725f), VERY_ACTIVE(1.9f) }

data class Profile(
    val weightKg: Float = 70f, val heightCm: Float = 170f, val age: Int = 30,
    val sex: Sex = Sex.MALE, val goal: Goal = Goal.MAINTAIN, val activity: Activity = Activity.LIGHT,
)

/** Small key/value settings, stored locally only. */
data class Settings(
    val protocolId: String = "16:8",
    val customFastHours: Int = 14,
    val eatingStartMinute: Int = 12 * 60,
    val calorieTarget: Int = 2000,
    val proteinTarget: Int = 120,
    val carbsTarget: Int = 200,
    val fatTarget: Int = 65,
    val lowDays: Set<Int> = setOf(1, 4),
    val lowDayCalories: Int = 500,
    val remindersOn: Boolean = false,
    val premium: Boolean = false,
    val mockBilling: Boolean = true,
    val analyzer: String = com.snapfast.app.ai.AnalyzerIds.GROK, // grok | gemini | on_device (debug only)
    val onboarded: Boolean = false,
    val profile: Profile = Profile(),
    val activeFastStart: Long = 0L,           // >0 while a manual fast is running
    val waterTargetMl: Int = 2500,
    val theme: String = "system",             // system | light | dark
    val ongoingNotification: Boolean = false,
    val healthSync: Boolean = false,
    val ramadanMode: String = "auto",        // auto (Hijri calendar) | on | off
    val cityId: String = "",                  // "" = from device time zone
    val cycleOn: Boolean = false,
    val lastPeriodDay: Long = 0L,             // epoch day, 0 = unknown
    val cycleLength: Int = 28,
    val pregnantOrBf: Boolean = false,        // turns fasting targets off
    val geminiKey: String = "",               // user-supplied, stored only on this device
    val programId: String = "",               // guided program, "" = none
    val programStart: Long = 0L,              // epoch day the program started
    val programsDone: Int = 0,
    val observances: Set<String> = emptySet(),   // navratri | ekadashi | lent | orthodox_lent (Ramadan has its own mode)
    val periodStarts: List<Long> = emptyList(),  // epoch days of logged period starts (on-device only), newest last
    val arAddress: String = "m",                  // Arabic form of address: m | f
    // v0.9 personalization (all on-device)
    val foodPrefs: Set<String> = emptySet(),     // FoodPrefs.DIETS + ALLERGIES ids
    val foodPrefsSet: Boolean = false,           // true once the user chose (else locale defaults apply)
    val regions: Set<String> = emptySet(),       // "IN", "IN/Kerala", …
    val customFoods: String = "[]",              // JSON, see CustomFoods
    val quizDone: Boolean = false,
    val medConds: Set<String> = emptySet(),   // self-reported conditions (HealthCheck.CONDITIONS); on-device only
    val medAck: Boolean = false,              // consult-your-doctor note acknowledged
    val quizGoal: String = "", val quizMain: String = "", val quizExp: String = "", val quizWake: Int = 420,
    val adaptSnoozeDay: Long = 0L,               // epoch day an adaptive suggestion was dismissed
    // v0.9.1 trust & safety
    val edAnswer: String = "",                   // "" unanswered | yes | unsure | no (optional question)
    val trialEndMs: Long = 0L,                   // 0 = no trial running
    val trialReminderOn: Boolean = true,         // opt-out
    // v1.0 themes and gentle gamification (on-device only)
    val themeId: String = "",                    // "" = auto from quiz, else Persona id
    val calmVisuals: Boolean = false,            // ambient loops off, still art
    val collection: String = "",                 // Collections.encode, never shrinks
    val collectionMigrated: Boolean = false,
    val repairWeek: Long = 0L, val repairsUsed: Int = 0,
    val repairedDays: Set<Long> = emptySet(),
    val restDays: Set<Long> = emptySet(),        // user-marked sick/travel days
    val seenSeasons: Set<String> = emptySet(),
    val showOldStreak: Boolean = false,
    val visionConsent: Boolean = false,       // user agreed that a meal photo goes to Grok via SnapFast
) {
    val edSafeguard: Boolean get() = com.snapfast.app.domain.EdSafeguard.isOn(edAnswer)
}

class SettingsStore(ctx: Context) {
    private val sp = ctx.getSharedPreferences("snapfast", Context.MODE_PRIVATE)
    private val _state = MutableStateFlow(load())
    val state: StateFlow<Settings> = _state

    private fun load() = Settings(
        protocolId = sp.getString("protocol", "16:8")!!,
        customFastHours = sp.getInt("customFast", 14),
        eatingStartMinute = sp.getInt("eatStart", 720),
        calorieTarget = sp.getInt("kcal", 2000),
        proteinTarget = sp.getInt("p", 120),
        carbsTarget = sp.getInt("c", 200),
        fatTarget = sp.getInt("f", 65),
        lowDays = sp.getStringSet("lowDays", setOf("1", "4"))!!.map { it.toInt() }.toSet(),
        lowDayCalories = sp.getInt("lowKcal", 500),
        remindersOn = sp.getBoolean("reminders", false),
        premium = sp.getBoolean("premium", false),
        mockBilling = sp.getBoolean("mockBilling", true),
        analyzer = com.snapfast.app.ai.AnalyzerIds.migrate(sp.getString("analyzer", null)),
        onboarded = sp.getBoolean("onboarded", false),
        profile = Profile(
            weightKg = sp.getFloat("wKg", 70f), heightCm = sp.getFloat("hCm", 170f), age = sp.getInt("age", 30),
            sex = runCatching { Sex.valueOf(sp.getString("sex", "MALE")!!) }.getOrDefault(Sex.MALE),
            goal = runCatching { Goal.valueOf(sp.getString("goal", "MAINTAIN")!!) }.getOrDefault(Goal.MAINTAIN),
            activity = runCatching { Activity.valueOf(sp.getString("act", "LIGHT")!!) }.getOrDefault(Activity.LIGHT),
        ),
        activeFastStart = sp.getLong("fastStart", 0L),
        waterTargetMl = sp.getInt("waterTarget", 2500),
        theme = sp.getString("theme", "system")!!,
        ongoingNotification = sp.getBoolean("ongoing", false),
        healthSync = sp.getBoolean("health", false),
        ramadanMode = sp.getString("ramadan", "auto")!!, cityId = sp.getString("city", "")!!,
        cycleOn = sp.getBoolean("cycleOn", false), lastPeriodDay = sp.getLong("lastPeriod", 0L),
        cycleLength = sp.getInt("cycleLen", 28), pregnantOrBf = sp.getBoolean("pregBf", false),
        geminiKey = sp.getString("geminiKey", "")!!,
        programId = sp.getString("program", "")!!, programStart = sp.getLong("programStart", 0L), programsDone = sp.getInt("programsDone", 0),
        observances = sp.getStringSet("observances", emptySet())!!.toSet(),
        periodStarts = sp.getString("periodStarts", "")!!.split(',').mapNotNull { it.toLongOrNull() },
        arAddress = sp.getString("arAddress", "m")!!,
        foodPrefs = sp.getStringSet("foodPrefs", emptySet())!!.toSet(), foodPrefsSet = sp.getBoolean("foodPrefsSet", false),
        regions = sp.getStringSet("regions", emptySet())!!.toSet(), customFoods = sp.getString("customFoods", "[]")!!,
        quizDone = sp.getBoolean("quizDone", false), medConds = sp.getStringSet("medConds", emptySet())!!.toSet(), medAck = sp.getBoolean("medAck", false), quizGoal = sp.getString("quizGoal", "")!!, quizMain = sp.getString("quizMain", "")!!,
        quizExp = sp.getString("quizExp", "")!!, quizWake = sp.getInt("quizWake", 420), adaptSnoozeDay = sp.getLong("adaptSnooze", 0L),
        edAnswer = sp.getString("edAnswer", "")!!, trialEndMs = sp.getLong("trialEnd", 0L), trialReminderOn = sp.getBoolean("trialReminder", true),
        themeId = sp.getString("themeId", "")!!, calmVisuals = sp.getBoolean("calm", false), collection = sp.getString("collection", "")!!,
        collectionMigrated = sp.getBoolean("collMigrated", false), repairWeek = sp.getLong("repairWeek", 0L), repairsUsed = sp.getInt("repairsUsed", 0),
        repairedDays = sp.getStringSet("repaired", emptySet())!!.mapNotNull { it.toLongOrNull() }.toSet(),
        restDays = sp.getStringSet("restDays", emptySet())!!.mapNotNull { it.toLongOrNull() }.toSet(),
        seenSeasons = sp.getStringSet("seenSeasons", emptySet())!!.toSet(), showOldStreak = sp.getBoolean("oldStreak", false),
        visionConsent = sp.getBoolean("visionConsent", false),
    )

    fun update(f: (Settings) -> Settings) {
        val s = f(_state.value)
        sp.edit()
            .putString("protocol", s.protocolId).putInt("customFast", s.customFastHours)
            .putInt("eatStart", s.eatingStartMinute).putInt("kcal", s.calorieTarget)
            .putInt("p", s.proteinTarget).putInt("c", s.carbsTarget).putInt("f", s.fatTarget)
            .putStringSet("lowDays", s.lowDays.map { it.toString() }.toSet())
            .putInt("lowKcal", s.lowDayCalories).putBoolean("reminders", s.remindersOn)
            .putBoolean("premium", s.premium).putBoolean("mockBilling", s.mockBilling)
            .putString("analyzer", s.analyzer).putBoolean("onboarded", s.onboarded)
            .putFloat("wKg", s.profile.weightKg).putFloat("hCm", s.profile.heightCm).putInt("age", s.profile.age)
            .putString("sex", s.profile.sex.name).putString("goal", s.profile.goal.name).putString("act", s.profile.activity.name)
            .putLong("fastStart", s.activeFastStart)
            .putInt("waterTarget", s.waterTargetMl).putString("theme", s.theme)
            .putBoolean("ongoing", s.ongoingNotification).putBoolean("health", s.healthSync)
            .putString("ramadan", s.ramadanMode).putString("city", s.cityId).putBoolean("cycleOn", s.cycleOn)
            .putLong("lastPeriod", s.lastPeriodDay).putInt("cycleLen", s.cycleLength).putBoolean("pregBf", s.pregnantOrBf)
            .putString("geminiKey", s.geminiKey).putString("program", s.programId).putLong("programStart", s.programStart).putInt("programsDone", s.programsDone)
            .putStringSet("observances", s.observances).putString("periodStarts", s.periodStarts.takeLast(12).joinToString(","))
            .putString("arAddress", s.arAddress)
            .putStringSet("foodPrefs", s.foodPrefs).putBoolean("foodPrefsSet", s.foodPrefsSet).putStringSet("regions", s.regions)
            .putString("customFoods", s.customFoods).putBoolean("quizDone", s.quizDone).putStringSet("medConds", s.medConds).putBoolean("medAck", s.medAck).putString("quizGoal", s.quizGoal)
            .putString("quizMain", s.quizMain).putString("quizExp", s.quizExp).putInt("quizWake", s.quizWake).putLong("adaptSnooze", s.adaptSnoozeDay)
            .putString("edAnswer", s.edAnswer).putLong("trialEnd", s.trialEndMs).putBoolean("trialReminder", s.trialReminderOn)
            .putString("themeId", s.themeId).putBoolean("calm", s.calmVisuals).putString("collection", s.collection).putBoolean("collMigrated", s.collectionMigrated)
            .putLong("repairWeek", s.repairWeek).putInt("repairsUsed", s.repairsUsed).putStringSet("repaired", s.repairedDays.map { it.toString() }.toSet())
            .putStringSet("restDays", s.restDays.map { it.toString() }.toSet()).putStringSet("seenSeasons", s.seenSeasons).putBoolean("oldStreak", s.showOldStreak)
            .putBoolean("visionConsent", s.visionConsent)
            .apply()
        _state.value = s
    }

    /** Backup: raw values of the non-secret keys. */
    fun exportPrefs(): Map<String, Any?> = sp.all.filterKeys { it in Backup.PREF_KEYS }
    fun importPrefs(m: Map<String, Any?>) {
        val e = sp.edit()
        m.filterKeys { it in Backup.PREF_KEYS }.forEach { (k, v) -> when (v) {
            is Boolean -> e.putBoolean(k, v); is String -> e.putString(k, v)
            is org.json.JSONArray -> e.putStringSet(k, (0 until v.length()).map { v.get(it).toString() }.toSet())
            is Collection<*> -> e.putStringSet(k, v.map { it.toString() }.toSet())
            is Number -> if (k in FLOAT_KEYS) e.putFloat(k, v.toFloat()) else if (k in LONG_KEYS) e.putLong(k, v.toLong()) else e.putInt(k, v.toInt())
        } }
        e.apply(); _state.value = load()
    }
    private val LONG_KEYS = setOf("lastPeriod", "programStart", "adaptSnooze", "trialEnd", "repairWeek")
    private val FLOAT_KEYS = setOf("wKg", "hCm")

    fun scansToday(): Int =
        if (sp.getString("scanDay", "") == LocalDate.now().toString()) sp.getInt("scanCount", 0) else 0

    fun incrementScans() {
        sp.edit().putString("scanDay", LocalDate.now().toString()).putInt("scanCount", scansToday() + 1).apply()
    }
}
