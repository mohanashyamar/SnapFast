import java.util.Properties

val localProps = Properties().apply {
    val f = rootProject.file("local.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}
/** Reads a value from local.properties, then the environment; never hardcode secrets. */
fun secret(name: String): String = (localProps.getProperty(name) ?: System.getenv(name) ?: "").replace("\"", "")

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
    id("com.google.devtools.ksp")
}

android {
    namespace = "com.snapfast.app"
    compileSdk = 36
    defaultConfig {
        applicationId = "com.snapfast.app"
        minSdk = 26
        targetSdk = 36
        versionCode = 17
        versionName = "1.3.0"
        // Set to false (or override per build type) to use real Google Play Billing.
        buildConfigField("boolean", "MOCK_BILLING", "true")
        // SnapFast vision proxy (Grok). The xAI key stays on the server. NUTRITION_API_KEY is an optional dev proxy header, never an xAI key.
        buildConfigField("String", "NUTRITION_API_URL", "\"${secret("NUTRITION_API_URL")}\"")
        buildConfigField("String", "NUTRITION_API_KEY", "\"${secret("NUTRITION_API_KEY")}\"")
        buildConfigField("String", "GEMINI_API_KEY", "\"${secret("GEMINI_API_KEY")}\"")
        buildConfigField("String", "GEMINI_MODEL", "\"${secret("GEMINI_MODEL").ifBlank { "gemini-3.1-flash-lite" }}\"")
        // Optional purchase-verification backend (see /server). Blank = trust Play client result.
        buildConfigField("String", "VERIFY_URL", "\"${secret("VERIFY_URL")}\"")
        // v0.9.1 Firebase App Check + anonymous Auth (groundwork for future AI quotas). All blank = Firebase off.
        // Values come from the Firebase console (Project settings → Your apps); put them in local.properties, never in git.
        buildConfigField("String", "FIREBASE_APP_ID", "\"${secret("FIREBASE_APP_ID")}\"")
        buildConfigField("String", "FIREBASE_API_KEY", "\"${secret("FIREBASE_API_KEY")}\"")
        buildConfigField("String", "FIREBASE_PROJECT_ID", "\"${secret("FIREBASE_PROJECT_ID")}\"")
        // v1.1 Sign in with Google: OAuth "Web client" ID from Firebase Auth → Google provider. Blank = Google button hidden.
        // v1.1 Microsoft / Apple sign-in (Firebase OAuthProvider). Set "true" only after enabling them in Firebase Auth.
        buildConfigField("boolean", "AUTH_MICROSOFT", "${secret("AUTH_MICROSOFT") == "true"}")
        buildConfigField("boolean", "AUTH_APPLE", "${secret("AUTH_APPLE") == "true"}")
        buildConfigField("String", "GOOGLE_WEB_CLIENT_ID", "\"${secret("GOOGLE_WEB_CLIENT_ID")}\"")
        ksp { arg("room.schemaLocation", "$projectDir/schemas") }
    }
    // Release signing: create keystore.properties (git-ignored) with storeFile, storePassword,
    // keyAlias, keyPassword. Without it, release builds are unsigned. See README.
    val ksFile = rootProject.file("keystore.properties")
    signingConfigs {
        if (ksFile.exists()) create("release") {
            val k = Properties().apply { ksFile.inputStream().use { load(it) } }
            storeFile = rootProject.file(k.getProperty("storeFile"))
            storePassword = k.getProperty("storePassword")
            keyAlias = k.getProperty("keyAlias")
            keyPassword = k.getProperty("keyPassword")
        }
    }
    androidResources {
        localeFilters += listOf("en", "ar", "hi", "es", "pt-rBR", "fr", "de", "in", "ja", "tr", "ru", "zh-rCN", "ta")
    }
    buildTypes {
        debug { buildConfigField("boolean", "MOCK_BILLING", "true") }
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            buildConfigField("boolean", "MOCK_BILLING", "false")
            // Release never embeds a proxy dev header or a direct Gemini key. The xAI key is not a client field.
            // A blank NUTRITION_API_URL stays blank and the app reports analysis unavailable. It does not invent a meal.
            buildConfigField("String", "NUTRITION_API_KEY", "\"\"")
            buildConfigField("String", "GEMINI_API_KEY", "\"\"")
            signingConfigs.findByName("release")?.let { signingConfig = it }
        }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }
    testOptions { unitTests { isIncludeAndroidResources = true; all { it.systemProperty("roborazzi.test.record", "true"); it.maxHeapSize = "2g" } } }
    buildFeatures { compose = true; buildConfig = true }
}

dependencies {
    val composeBom = platform("androidx.compose:compose-bom:2024.10.01")
    implementation(composeBom)
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material3:material3-window-size-class")
    implementation("androidx.compose.material:material-icons-extended")
    implementation("androidx.compose.ui:ui-tooling-preview")
    debugImplementation("androidx.compose.ui:ui-tooling")
    implementation("androidx.activity:activity-compose:1.9.3")
    implementation("androidx.core:core-ktx:1.13.1")
    implementation("androidx.exifinterface:exifinterface:1.3.7")
    implementation("androidx.lifecycle:lifecycle-viewmodel-compose:2.8.7")
    implementation("androidx.lifecycle:lifecycle-runtime-compose:2.8.7")
    implementation("androidx.navigation:navigation-compose:2.8.4")
    implementation("androidx.datastore:datastore-preferences:1.1.1")
    implementation("androidx.room:room-runtime:2.6.1")
    implementation("androidx.room:room-ktx:2.6.1")
    ksp("androidx.room:room-compiler:2.6.1")
    implementation("androidx.work:work-runtime-ktx:2.9.1")
    implementation("com.android.billingclient:billing-ktx:7.1.1")
    // On-device image labeling (bundled model, no network needed)
    implementation("com.google.mlkit:image-labeling:17.0.9")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-play-services:1.8.1")
    implementation("com.google.mlkit:barcode-scanning:17.3.0")          // bundled, on-device
    implementation("androidx.glance:glance-appwidget:1.1.1")
    implementation("androidx.glance:glance-material3:1.1.1")
    implementation("androidx.health.connect:connect-client:1.1.0")
    implementation("com.google.android.gms:play-services-wearable:18.2.0") // phone -> watch fasting state
    // v0.9.1: App Check (Play Integrity) + anonymous Auth. Configured at runtime only when keys are present.
    implementation(platform("com.google.firebase:firebase-bom:33.7.0"))
    implementation("com.google.firebase:firebase-appcheck-playintegrity")
    implementation("com.google.firebase:firebase-auth")
    implementation("com.google.firebase:firebase-firestore") // v1.1 encrypted cloud backup (signed-in users only)
    implementation("androidx.credentials:credentials:1.3.0")
    implementation("androidx.credentials:credentials-play-services-auth:1.3.0")
    implementation("com.google.android.libraries.identity.googleid:googleid:1.1.1")
    debugImplementation("com.google.firebase:firebase-appcheck-debug")
    testImplementation("junit:junit:4.13.2")
    // JVM screenshot tests (no emulator): Robolectric native graphics + Roborazzi
    testImplementation("org.robolectric:robolectric:4.14.1")
    testImplementation("io.github.takahirom.roborazzi:roborazzi:1.40.1")
    testImplementation("io.github.takahirom.roborazzi:roborazzi-compose:1.40.1")
    testImplementation(composeBom)
    testImplementation("androidx.compose.ui:ui-test-junit4")
    testImplementation("androidx.test:core:1.6.1")
    testImplementation("androidx.work:work-testing:2.9.1")
    debugImplementation("androidx.compose.ui:ui-test-manifest")
    testImplementation("org.json:json:20240303") // real org.json for JVM tests
}
