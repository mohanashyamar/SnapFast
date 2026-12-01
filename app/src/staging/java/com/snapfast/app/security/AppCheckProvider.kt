package com.snapfast.app.security

import com.google.firebase.appcheck.AppCheckProviderFactory
import com.google.firebase.appcheck.debug.DebugAppCheckProviderFactory

/**
 * Staging APKs are sideloaded through App Distribution, so Play Integrity does not apply.
 * The debug secret is printed to logcat once. Register it on the snapfast-staging app before enforcing App Check.
 */
internal object AppCheckProvider { fun factory(): AppCheckProviderFactory = DebugAppCheckProviderFactory.getInstance() }
