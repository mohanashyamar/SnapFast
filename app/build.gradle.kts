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
    compileSdk = 35
    defaultConfig {
        applicationId = "com.snapfast.app"
        minSdk = 26
        targetSdk = 35
        versionCode = 2
        versionName = "0.2.0"
        // Set to false (or override per build type) to use real Google Play Billing.
        buildConfigField("boolean", "MOCK_BILLING", "true")
        // Cloud nutrition analyzer (optional). Leave blank to use on-device only.
        buildConfigField("String", "NUTRITION_API_URL", "\"${secret("NUTRITION_API_URL")}\"")
        buildConfigField("String", "NUTRITION_API_KEY", "\"${secret("NUTRITION_API_KEY")}\"")
        // Optional purchase-verification backend (see /server). Blank = trust Play client result.
        buildConfigField("String", "VERIFY_URL", "\"${secret("VERIFY_URL")}\"")
        ksp { arg("room.schemaLocation", "$projectDir/schemas") }
    }
    buildTypes {
        debug { buildConfigField("boolean", "MOCK_BILLING", "true") }
        release {
            isMinifyEnabled = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            buildConfigField("boolean", "MOCK_BILLING", "false")
        }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }
    buildFeatures { compose = true; buildConfig = true }
}

dependencies {
    val composeBom = platform("androidx.compose:compose-bom:2024.10.01")
    implementation(composeBom)
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material:material-icons-extended")
    implementation("androidx.compose.ui:ui-tooling-preview")
    debugImplementation("androidx.compose.ui:ui-tooling")
    implementation("androidx.activity:activity-compose:1.9.3")
    implementation("androidx.core:core-ktx:1.13.1")
    implementation("androidx.lifecycle:lifecycle-viewmodel-compose:2.8.7")
    implementation("androidx.lifecycle:lifecycle-runtime-compose:2.8.7")
    implementation("androidx.navigation:navigation-compose:2.8.4")
    implementation("androidx.room:room-runtime:2.6.1")
    implementation("androidx.room:room-ktx:2.6.1")
    ksp("androidx.room:room-compiler:2.6.1")
    implementation("androidx.work:work-runtime-ktx:2.9.1")
    implementation("com.android.billingclient:billing-ktx:7.1.1")
    // On-device image labeling (bundled model, no network needed)
    implementation("com.google.mlkit:image-labeling:17.0.9")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-play-services:1.8.1")
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20240303") // real org.json for JVM tests
}
