package com.snapfast.app.data

import android.content.Context
import androidx.room.*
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
    val source: String, // "mlkit", "heuristic", "cloud", "manual"
)

@Dao
interface MealDao {
    @Query("SELECT * FROM meals WHERE timestamp >= :from ORDER BY timestamp DESC")
    fun mealsSince(from: Long): Flow<List<MealEntity>>

    @Insert suspend fun insert(meal: MealEntity): Long
    @Delete suspend fun delete(meal: MealEntity)
    @Query("DELETE FROM meals") suspend fun deleteAll()
}

@Database(entities = [MealEntity::class], version = 1, exportSchema = false)
abstract class SnapFastDb : RoomDatabase() {
    abstract fun mealDao(): MealDao
    companion object {
        fun create(ctx: Context) = Room.databaseBuilder(ctx, SnapFastDb::class.java, "snapfast.db").build()
    }
}

/** Small key/value settings, stored locally only. */
data class Settings(
    val protocolId: String = "16:8",
    val customFastHours: Int = 14,
    val eatingStartMinute: Int = 12 * 60,     // eating window opens at 12:00
    val calorieTarget: Int = 2000,
    val proteinTarget: Int = 120,
    val carbsTarget: Int = 200,
    val fatTarget: Int = 65,
    val lowDays: Set<Int> = setOf(1, 4),       // 5:2 low-calorie days (ISO 1=Mon)
    val lowDayCalories: Int = 500,
    val remindersOn: Boolean = false,
    val premium: Boolean = false,
    val mockBilling: Boolean = true,
    val analyzer: String = "on_device",       // on_device | cloud_stub
)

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
        analyzer = sp.getString("analyzer", "on_device")!!,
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
            .putString("analyzer", s.analyzer).apply()
        _state.value = s
    }

    /** Free-tier scan counter, reset per calendar day. */
    fun scansToday(): Int =
        if (sp.getString("scanDay", "") == LocalDate.now().toString()) sp.getInt("scanCount", 0) else 0

    fun incrementScans() {
        sp.edit().putString("scanDay", LocalDate.now().toString()).putInt("scanCount", scansToday() + 1).apply()
    }
}
