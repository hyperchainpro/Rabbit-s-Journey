import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing is configured through android/key.properties, which is
// git-ignored. Without it the release build falls back to debug signing so
// `flutter build appbundle` still works locally.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    namespace = "com.rabbitsjourney.game"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.rabbitsjourney.game"
        // shared_preferences and adaptive icons both need API 23+.
        minSdk = maxOf(flutter.minSdkVersion, 23)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // A release signed with the public debug key would let anyone
            // forge updates for com.rabbitsjourney.game. Keep the convenient
            // fallback for local smoke builds, but require an explicit
            // opt-in so a store build can never be produced by accident.
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

// Fail any *Release* build that would be debug-signed unless the caller opts
// in with -PallowDebugSigning=true (or ALLOW_DEBUG_SIGNING=true).
tasks.matching { it.name.contains("Release") }.configureEach {
    doFirst {
        val optedIn = (project.findProperty("allowDebugSigning") as String?) == "true" ||
            System.getenv("ALLOW_DEBUG_SIGNING") == "true"
        if (!hasReleaseKeystore && !optedIn) {
            throw GradleException(
                "android/key.properties is missing. Copy key.properties.example, " +
                    "add your keystore values, and rebuild. For a local test build only, " +
                    "pass -PallowDebugSigning=true.",
            )
        }
        if (!hasReleaseKeystore) {
            logger.warn(
                "WARNING: release build signed with the DEBUG key. " +
                    "Never upload this artifact to a store.",
            )
        }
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
