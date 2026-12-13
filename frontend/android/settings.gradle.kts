pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

// No Kotlin plugin here: AGP 9 compiles the app's Kotlin itself
// (android.builtInKotlin in gradle.properties). Flutter refuses an AGP or a
// Gradle older than its minimum, so a Flutter upgrade can mean raising these
// two; its own template (packages/flutter_tools/templates/app/android.tmpl in
// the SDK) has versions it is known to build with.
plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.3.1" apply false
}

include(":app")
