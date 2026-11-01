package com.snapfast.app.health

import android.content.Context
import androidx.health.connect.client.HealthConnectClient
import androidx.health.connect.client.PermissionController
import androidx.health.connect.client.permission.HealthPermission
import androidx.health.connect.client.records.NutritionRecord
import androidx.health.connect.client.records.StepsRecord
import androidx.health.connect.client.records.WeightRecord
import androidx.health.connect.client.records.metadata.Metadata
import androidx.health.connect.client.request.AggregateRequest
import androidx.health.connect.client.request.ReadRecordsRequest
import androidx.health.connect.client.time.TimeRangeFilter
import androidx.health.connect.client.units.Energy
import androidx.health.connect.client.units.Mass
import com.snapfast.app.data.MealEntity
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.ZoneOffset

/**
 * Optional Health Connect sync:
 *  - writes logged meals as NutritionRecord (calories + macros) and manual weights as WeightRecord
 *  - reads today's steps and recent weights (imported into the local weight log)
 */
class HealthSync(private val ctx: Context) {
    val permissions = setOf(
        HealthPermission.getReadPermission(StepsRecord::class),
        HealthPermission.getReadPermission(WeightRecord::class),
        HealthPermission.getWritePermission(WeightRecord::class),
        HealthPermission.getWritePermission(NutritionRecord::class),
    )

    fun availability(): Int = HealthConnectClient.getSdkStatus(ctx)
    val available get() = availability() == HealthConnectClient.SDK_AVAILABLE
    private val client by lazy { HealthConnectClient.getOrCreate(ctx) }

    fun permissionContract() = PermissionController.createRequestPermissionResultContract()

    suspend fun hasAll(): Boolean = available && client.permissionController.getGrantedPermissions().containsAll(permissions)

    private fun offset(i: Instant): ZoneOffset = ZoneId.systemDefault().rules.getOffset(i)

    suspend fun writeMeal(m: MealEntity) {
        val start = Instant.ofEpochMilli(m.timestamp)
        val end = start.plusSeconds(60)
        client.insertRecords(listOf(NutritionRecord(
            startTime = start, startZoneOffset = offset(start), endTime = end, endZoneOffset = offset(end),
            name = m.name, energy = Energy.kilocalories(m.calories.toDouble()),
            protein = Mass.grams(m.proteinG.toDouble()), totalCarbohydrate = Mass.grams(m.carbsG.toDouble()),
            totalFat = Mass.grams(m.fatG.toDouble()), metadata = Metadata.manualEntry())))
    }

    suspend fun writeWeight(kg: Float, at: Instant) {
        client.insertRecords(listOf(WeightRecord(at, offset(at), Mass.kilograms(kg.toDouble()), Metadata.manualEntry())))
    }

    suspend fun stepsToday(): Long {
        val start = LocalDate.now().atStartOfDay(ZoneId.systemDefault()).toInstant()
        val r = client.aggregate(AggregateRequest(setOf(StepsRecord.COUNT_TOTAL), TimeRangeFilter.between(start, Instant.now())))
        return r[StepsRecord.COUNT_TOTAL] ?: 0L
    }

    /** Weights from other apps in the last 90 days (excluding ones this app wrote). */
    suspend fun recentWeights(): List<Pair<Instant, Float>> {
        val res = client.readRecords(ReadRecordsRequest(WeightRecord::class,
            TimeRangeFilter.after(Instant.now().minusSeconds(90L * 86_400))))
        return res.records.filter { it.metadata.dataOrigin.packageName != ctx.packageName }
            .map { it.time to it.weight.inKilograms.toFloat() }
    }
}
