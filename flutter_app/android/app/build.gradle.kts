plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePath = System.getenv("SNAPFAST_KEYSTORE")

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
                storePassword = System.getenv("SNAPFAST_STORE_PASSWORD")
                keyAlias = System.getenv("SNAPFAST_KEY_ALIAS")
                keyPassword = System.getenv("SNAPFAST_KEY_PASSWORD")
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
            signingConfig = if (!keystorePath.isNullOrBlank()) {
                signingConfigs.getByName("release")
            } else {
                // Staging may ship with the debug key. Prod must not.
                signingConfigs.getByName("debug")
            }
        }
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
