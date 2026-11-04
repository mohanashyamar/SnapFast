package com.snapfast.app.security

import android.content.Context
import androidx.credentials.CredentialManager
import androidx.credentials.GetCredentialRequest
import com.google.android.libraries.identity.googleid.GetGoogleIdOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import com.google.firebase.FirebaseApp
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.auth.GoogleAuthProvider
import com.google.firebase.firestore.Blob
import com.google.firebase.firestore.FirebaseFirestore
import com.snapfast.app.BuildConfig
import kotlinx.coroutines.tasks.await

/**
 * v1.1 optional account: Sign in with Google (Credential Manager) or email + password, via Firebase Auth.
 * The app works fully signed out. Cloud backup is end-to-end encrypted on the phone with the user's
 * backup passphrase (same AES-GCM format as the file backup) before upload, so the server only sees
 * ciphertext. Stored at users/{uid}/backup/meta and users/{uid}/chunks/{i}; see /firestore.rules.
 */
object Account {
    val available: Boolean get() = FirebaseGate.configured
    val googleAvailable: Boolean get() = available && BuildConfig.GOOGLE_WEB_CLIENT_ID.isNotBlank()
    private fun app(ctx: Context): FirebaseApp? { FirebaseGate.init(ctx); return FirebaseApp.getApps(ctx).firstOrNull() }
    private fun auth(ctx: Context) = app(ctx)?.let { FirebaseAuth.getInstance(it) }
    private fun db(ctx: Context) = app(ctx)?.let { FirebaseFirestore.getInstance(it) }

    /** Signed-in (non-anonymous) e-mail, or null. */
    fun email(ctx: Context): String? = auth(ctx)?.currentUser?.takeIf { !it.isAnonymous }?.let { it.email ?: "" }

    suspend fun signInGoogle(activityCtx: Context) {
        val a = auth(activityCtx) ?: error("not configured")
        val opt = GetGoogleIdOption.Builder().setServerClientId(BuildConfig.GOOGLE_WEB_CLIENT_ID).setFilterByAuthorizedAccounts(false).build()
        val res = CredentialManager.create(activityCtx).getCredential(activityCtx, GetCredentialRequest.Builder().addCredentialOption(opt).build())
        val token = GoogleIdTokenCredential.createFrom(res.credential.data).idToken
        a.signInWithCredential(GoogleAuthProvider.getCredential(token, null)).await()
    }

    val microsoftAvailable: Boolean get() = available && BuildConfig.AUTH_MICROSOFT
    val appleAvailable: Boolean get() = available && BuildConfig.AUTH_APPLE
    /** Microsoft ("microsoft.com") or Apple ("apple.com") through Firebase's browser OAuth flow. */
    suspend fun signInProvider(activity: android.app.Activity, providerId: String) {
        val a = auth(activity) ?: error("not configured")
        val b = com.google.firebase.auth.OAuthProvider.newBuilder(providerId)
        if (providerId == "apple.com") b.setScopes(listOf("email")) else b.addCustomParameter("prompt", "select_account")
        val pending = a.pendingAuthResult
        if (pending != null) pending.await() else a.startActivityForSignInWithProvider(activity, b.build()).await()
    }

    /** Signs in, or creates the account if the e-mail is new. */
    suspend fun signInEmail(ctx: Context, email: String, password: String) {
        val a = auth(ctx) ?: error("not configured")
        runCatching { a.signInWithEmailAndPassword(email.trim(), password).await() }
            .recoverCatching { a.createUserWithEmailAndPassword(email.trim(), password).await() }.getOrThrow()
    }
    suspend fun resetPassword(ctx: Context, email: String) { auth(ctx)?.sendPasswordResetEmail(email.trim())?.await() }
    suspend fun signOut(ctx: Context) {
        auth(ctx)?.signOut()
        runCatching { CredentialManager.create(ctx).clearCredentialState(androidx.credentials.ClearCredentialStateRequest()) }
    }

    private const val CHUNK = 600_000
    private fun uid(ctx: Context) = auth(ctx)?.currentUser?.takeIf { !it.isAnonymous }?.uid ?: error("signed out")

    /** Upload already-encrypted bytes, replacing the previous copy. */
    suspend fun upload(ctx: Context, encrypted: ByteArray) {
        val d = db(ctx) ?: error("not configured"); val u = d.collection("users").document(uid(ctx))
        val parts = encrypted.toList().chunked(CHUNK).map { it.toByteArray() }
        parts.forEachIndexed { i, p -> u.collection("chunks").document("$i").set(mapOf("d" to Blob.fromBytes(p))).await() }
        u.collection("backup").document("meta").set(mapOf("parts" to parts.size, "updatedAt" to System.currentTimeMillis(), "v" to 1)).await()
        // Remove leftovers from a larger earlier backup.
        u.collection("chunks").get().await().documents.filter { (it.id.toIntOrNull() ?: 0) >= parts.size }.forEach { it.reference.delete().await() }
    }

    suspend fun download(ctx: Context): ByteArray? {
        val d = db(ctx) ?: error("not configured"); val u = d.collection("users").document(uid(ctx))
        val n = (u.collection("backup").document("meta").get().await().getLong("parts") ?: return null).toInt()
        return (0 until n).map { u.collection("chunks").document("$it").get().await().getBlob("d")!!.toBytes() }.reduce { a, b -> a + b }
    }

    /** Deletes all cloud data, then the account itself. May need a fresh sign-in (Firebase rule). */
    suspend fun deleteAccount(ctx: Context) {
        val d = db(ctx) ?: error("not configured"); val user = auth(ctx)?.currentUser ?: error("signed out")
        val u = d.collection("users").document(user.uid)
        u.collection("chunks").get().await().documents.forEach { it.reference.delete().await() }
        u.collection("backup").get().await().documents.forEach { it.reference.delete().await() }
        u.delete().await()
        user.delete().await()
    }
}
