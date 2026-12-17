plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePath = System.getenv("SNAPFAST_KEYSTORE") ?: project.findProperty("SNAPFAST_KEYSTORE") as String?
val stagingKeystorePath = System.getenv("SNAPFAST_STAGING_KEYSTORE") ?: project.findProperty("SNAPFAST_STAGING_KEYSTORE") as String?

fun envOrProperty(env: String, property: String): String? =
    System.getenv(env) ?: project.findProperty(property) as String?

android {
    namespace = "com.snapfast.app"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        resValues = true
    }

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "env"
    productFlavors {
        create("staging") {
            dimension = "env"
            applicationId = "com.snapfast.app.staging"
            versionNameSuffix = "-staging"
            resValue("string", "app_name", "SnapFast Staging")
        }
        create("prod") {
            dimension = "env"
            applicationId = "com.snapfast.app"
            resValue("string", "app_name", "SnapFast")
        }
    }

    signingConfigs {
        if (!keystorePath.isNullOrBlank()) {
            create("release") {
                storeFile = file(keystorePath)
                storePassword = envOrProperty("SNAPFAST_STORE_PASSWORD", "SNAPFAST_STORE_PASSWORD")
                keyAlias = envOrProperty("SNAPFAST_KEY_ALIAS", "SNAPFAST_KEY_ALIAS")
                keyPassword = envOrProperty("SNAPFAST_KEY_PASSWORD", "SNAPFAST_KEY_PASSWORD")
            }
        }
        if (!stagingKeystorePath.isNullOrBlank()) {
            create("staging") {
                storeFile = file(stagingKeystorePath)
                storePassword = envOrProperty("SNAPFAST_STAGING_STORE_PASSWORD", "SNAPFAST_STAGING_STORE_PASSWORD")
                keyAlias = envOrProperty("SNAPFAST_STAGING_KEY_ALIAS", "SNAPFAST_STAGING_KEY_ALIAS")
                keyPassword = envOrProperty("SNAPFAST_STAGING_KEY_PASSWORD", "SNAPFAST_STAGING_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            // Staging uses its own keystore when one is configured. Otherwise the debug key,
            // so a local or CI staging build still runs. Prod release refuses the debug key below.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

android.applicationVariants.configureEach {
    if (buildType.name != "release") return@configureEach
    if (flavorName == "staging" && !stagingKeystorePath.isNullOrBlank()) {
        signingConfig = signingConfigs.getByName("staging")
    }
    if (flavorName == "prod" && !keystorePath.isNullOrBlank()) {
        signingConfig = signingConfigs.getByName("release")
    }
}

gradle.taskGraph.whenReady {
    val prodRelease = allTasks.any { task ->
        val name = task.name
        name.contains("Prod") && name.contains("Release")
    }
    if (prodRelease && keystorePath.isNullOrBlank()) {
        throw GradleException("A prod release needs SNAPFAST_KEYSTORE. Refusing to sign it with the debug key.")
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("com.google.android.gms:play-services-wearable:18.2.0")
}
