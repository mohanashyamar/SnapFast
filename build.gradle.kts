plugins {
    id("com.android.application") version "8.9.1" apply false
    id("org.jetbrains.kotlin.android") version "2.0.21" apply false
    id("org.jetbrains.kotlin.plugin.compose") version "2.0.21" apply false
    id("com.google.devtools.ksp") version "2.0.21-1.0.27" apply false
    // Upload-only. assembleStaging does not need Firebase credentials. See docs/STAGING_AND_DISTRIBUTION.md.
    id("com.google.firebase.appdistribution") version "5.3.1" apply false
}
