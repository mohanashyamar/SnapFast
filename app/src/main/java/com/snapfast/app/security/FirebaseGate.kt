package com.snapfast.app.security

import android.content.Context
import com.google.firebase.FirebaseApp
import com.google.firebase.FirebaseOptions
import com.google.firebase.appcheck.FirebaseAppCheck
import com.google.firebase.auth.FirebaseAuth
import com.snapfast.app.BuildConfig
import kotlinx.coroutines.tasks.await

/**
 * v0.9.1 groundwork for future AI quotas: Firebase App Check (Play Integrity on release,
 * debug provider on debug builds) plus anonymous sign-in. Does nothing until the three
 * FIREBASE_* values are set in local.properties. Meal vision sends these headers to the SnapFast proxy.
 */
object FirebaseGate {
    val configured: Boolean get() = listOf(BuildConfig.FIREBASE_APP_ID, BuildConfig.FIREBASE_API_KEY, BuildConfig.FIREBASE_PROJECT_ID).all { it.isNotBlank() }
    private var app: FirebaseApp? = null

    fun init(ctx: Context) {
        if (!configured || app != null) return
        runCatching {
            val opts = FirebaseOptions.Builder().setApplicationId(BuildConfig.FIREBASE_APP_ID)
                .setApiKey(BuildConfig.FIREBASE_API_KEY).setProjectId(BuildConfig.FIREBASE_PROJECT_ID).build()
            val fa = FirebaseApp.initializeApp(ctx, opts)
            FirebaseAppCheck.getInstance(fa).installAppCheckProviderFactory(AppCheckProvider.factory())
            app = fa
        }
    }

    /** Anonymous uid used later as the server-side quota key. Signs in on first use. */
    suspend fun anonymousUid(): String? {
        val fa = app ?: return null
        return runCatching {
            val auth = FirebaseAuth.getInstance(fa)
            (auth.currentUser ?: auth.signInAnonymously().await().user)?.uid
        }.getOrNull()
    }

    /** Headers every future AI request must carry; the backend rejects calls without a valid App Check token. */
    suspend fun requestHeaders(): Map<String, String> {
        val fa = app ?: return emptyMap()
        return runCatching {
            val ac = FirebaseAppCheck.getInstance(fa).getAppCheckToken(false).await().token
            val id = FirebaseAuth.getInstance(fa).let { it.currentUser ?: it.signInAnonymously().await().user }?.getIdToken(false)?.await()?.token
            buildMap { put("X-Firebase-AppCheck", ac); id?.let { put("Authorization", "Bearer $it") } }
        }.getOrDefault(emptyMap())
    }
}
