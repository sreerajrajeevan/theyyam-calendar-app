import java.io.FileInputStream
import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing. The keystore NEVER lives in git. It is read from
// (1) android/key.properties (local builds, git-ignored) or
// (2) environment variables set by CI from repository secrets:
//     TC_KEYSTORE_PATH, TC_KEYSTORE_PASSWORD, TC_KEY_ALIAS, TC_KEY_PASSWORD.
// Preview APKs use the debug key. Play builds require an upload key.
val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) FileInputStream(file).use { load(it) }
}

fun signingValue(property: String, env: String): String? =
    (keyProperties.getProperty(property) ?: System.getenv(env))?.takeIf { it.isNotBlank() }

val playRelease = System.getenv("TC_PLAY_RELEASE") == "true"
val releaseStoreFile = signingValue("storeFile", "TC_KEYSTORE_PATH")
val hasReleaseKey = releaseStoreFile != null && file(releaseStoreFile).isFile
val dartDefines = providers.gradleProperty("dart-defines").orNull.orEmpty()
    .split(',')
    .filter { it.isNotEmpty() }
    .map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
val playDartBuild = "TC_PLAY_BUILD=true" in dartDefines

require(playRelease == playDartBuild) {
    "Set TC_PLAY_RELEASE=true and --dart-define=TC_PLAY_BUILD=true together for a Play build."
}

if (playRelease) {
    require(
        hasReleaseKey &&
            signingValue("storePassword", "TC_KEYSTORE_PASSWORD") != null &&
            signingValue("keyAlias", "TC_KEY_ALIAS") != null &&
            signingValue("keyPassword", "TC_KEY_PASSWORD") != null
    ) {
        "A Play release requires the registered upload keystore and its signing credentials."
    }
}

android {
    namespace = "in.theyyamcalendar.app"
    compileSdk = maxOf(36, flutter.compileSdkVersion)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications needs core library desugaring.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = if (playRelease) {
            "appinventor.ai_theyyamwiki.theyyam_calendar"
        } else {
            "in.theyyamcalendar.app"
        }
        minSdk = flutter.minSdkVersion
        targetSdk = maxOf(36, flutter.targetSdkVersion)
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (playRelease) {
            create("release") {
                storeFile = file(releaseStoreFile!!)
                storePassword = signingValue("storePassword", "TC_KEYSTORE_PASSWORD")
                keyAlias = signingValue("keyAlias", "TC_KEY_ALIAS")
                keyPassword = signingValue("keyPassword", "TC_KEY_PASSWORD")
            }
        }
    }

    lint {
        checkReleaseBuilds = false
    }

    buildTypes {
        release {
            signingConfig = if (playRelease) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            // R8: drops unused Java/Kotlin code and resources (smaller app, same features).
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

dependencies {
    implementation("com.google.android.play:app-update:2.1.0")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
