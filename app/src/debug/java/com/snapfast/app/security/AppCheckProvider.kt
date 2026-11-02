package com.snapfast.app.security

import com.google.firebase.appcheck.AppCheckProviderFactory
import com.google.firebase.appcheck.debug.DebugAppCheckProviderFactory

/** Debug builds: debug token (printed to logcat once; register it in the Firebase console). */
internal object AppCheckProvider { fun factory(): AppCheckProviderFactory = DebugAppCheckProviderFactory.getInstance() }
