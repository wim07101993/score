import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing. The keystore is deliberately not in the repository: CI
// writes key.properties (and the store it points at) from secrets just before
// building. When that file is absent there is nothing to sign with, so the
// build falls back to the debug key — which keeps `flutter run --release` and
// a fresh clone working, at the cost of an artifact the Play Store will not
// take and an installed app that cannot be upgraded from a signed one.
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
val keystoreProperties = Properties().apply {
    if (hasReleaseKeystore) {
        keystorePropertiesFile.inputStream().use { load(it) }
    }
}

android {
    namespace = "app.wvl.score"
    // Said here rather than taken from Flutter's default: one of the plugins is
    // built against a newer platform than that default, and Gradle refuses to
    // build an app against an older one than its own dependencies.
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "app.wvl.score"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Where the identity provider sends the user back to: the scheme
        // `nativeRedirectUri` is written with in assets/config.json, and the
        // same one registered with the provider. `package:oidc` receives it on
        // an activity of its own; without this the sign-in opens, succeeds, and
        // never comes back.
        manifestPlaceholders["oidcRedirectScheme"] = "app.wvl.score"
        // The name under the icon; a debug build says it is one (buildTypes).
        manifestPlaceholders["appLabel"] = "score"
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        // A debug build is an app of its own, installed next to the real one
        // rather than over it: the application id is what Android keeps an
        // app's data under, and a debug run talks to a server on this machine
        // while the installed app talks to production. Sign-in still comes
        // back on the same scheme (oidcRedirectScheme, above), so with both
        // installed Android asks which of the two to open it with.
        debug {
            applicationIdSuffix = ".debug"
            manifestPlaceholders["appLabel"] = "score (debug)"
        }
        release {
            signingConfig = signingConfigs.getByName(
                if (hasReleaseKeystore) "release" else "debug"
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
