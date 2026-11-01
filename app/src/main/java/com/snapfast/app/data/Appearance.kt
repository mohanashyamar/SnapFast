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

data class Appearance(val palette: String = "sage", val gentle: Boolean = false)

private val Context.appearanceStore by preferencesDataStore(name = "appearance")

/** Theme palette + gentle mode, persisted with Jetpack DataStore. */
class AppearanceStore(private val ctx: Context, private val scope: CoroutineScope) {
    private val kPalette = stringPreferencesKey("palette")
    private val kGentle = booleanPreferencesKey("gentle")
    private val flow = ctx.appearanceStore.data.map { Appearance(it[kPalette] ?: "sage", it[kGentle] ?: false) }
    // One small blocking read at startup avoids a flash of the default theme.
    val state: StateFlow<Appearance> = flow.stateIn(scope, SharingStarted.Eagerly, runBlocking { flow.first() })
    fun setPalette(id: String) = scope.launch { ctx.appearanceStore.edit { it[kPalette] = id } }
    fun setGentle(on: Boolean) = scope.launch { ctx.appearanceStore.edit { it[kGentle] = on } }
}
