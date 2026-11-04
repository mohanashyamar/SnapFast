package com.snapfast.app.data

import android.content.Context
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch
import kotlinx.coroutines.runBlocking

data class Appearance(val palette: String = "sage", val gentle: Boolean = false, val cuisine: String = "", val matchPhone: Boolean = false)

private val Context.appearanceStore by preferencesDataStore(name = "appearance")

/** Theme palette, gentle mode and food-search cuisine, persisted with Jetpack DataStore. */
class AppearanceStore(private val ctx: Context, private val scope: CoroutineScope) {
    private val kPalette = stringPreferencesKey("palette")
    private val kGentle = booleanPreferencesKey("gentle")
    private val kCuisine = stringPreferencesKey("cuisine") // "" = auto from locale, "all" = no filter
    private val kMatch = booleanPreferencesKey("match_phone") // v1.1: Material You colours, off by default
    private val flow = ctx.appearanceStore.data.map { Appearance(it[kPalette] ?: "sage", it[kGentle] ?: false, it[kCuisine] ?: "", it[kMatch] ?: false) }
    // One small blocking read at startup avoids a flash of the default theme.
    val state: StateFlow<Appearance> = flow.stateIn(scope, SharingStarted.Eagerly, runBlocking { flow.first() })
    fun setPalette(id: String) = scope.launch { ctx.appearanceStore.edit { it[kPalette] = id } }
    fun setCuisine(id: String) = scope.launch { ctx.appearanceStore.edit { it[kCuisine] = id } }
    fun setMatchPhone(on: Boolean) = scope.launch { ctx.appearanceStore.edit { it[kMatch] = on } }
    fun setGentle(on: Boolean) = scope.launch { ctx.appearanceStore.edit { it[kGentle] = on } }
}
