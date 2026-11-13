import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The release keystore lives outside the repository (default: ~/.paidcheck-signing, or the folder in the
// PAIDCHECK_SIGNING_DIR environment variable) as key.properties plus the .jks it points to. Without it the
// release build falls back to the debug key, so it cannot be mistaken for a shippable APK (see DECISIONS.md D15).
val signingProps = Properties().apply {
    val dir = System.getenv("PAIDCHECK_SIGNING_DIR") ?: "${System.getProperty("user.home")}/.paidcheck-signing"
    val f = File(dir, "key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}

android {
    namespace = "com.paidcheck.app"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.paidcheck.app"
        minSdk = 26
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (signingProps.isNotEmpty()) {
            create("release") {
                storeFile = File(signingProps.getProperty("storeFile"))
                storePassword = signingProps.getProperty("storePassword")
                keyAlias = signingProps.getProperty("keyAlias")
                keyPassword = signingProps.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
            // R8 off: with it on, ML Kit text recognition failed to start in the release build (NullPointerException in the
            // recognizer's constructor) and no receipt was read. See DECISIONS.md D15.
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
    }
}

dependencies {
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20240303")
}

flutter {
    source = "../.."
}
