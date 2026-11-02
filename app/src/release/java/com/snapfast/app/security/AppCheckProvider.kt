package com.snapfast.app.security

import com.google.firebase.appcheck.AppCheckProviderFactory
import com.google.firebase.appcheck.playintegrity.PlayIntegrityAppCheckProviderFactory

/** Release builds: Play Integrity attestation. */
internal object AppCheckProvider { fun factory(): AppCheckProviderFactory = PlayIntegrityAppCheckProviderFactory.getInstance() }
