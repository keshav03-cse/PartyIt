// FILE: C:/Users/HP/Desktop/Flutter Projects/partyit/android/settings.gradle.kts

pluginManagement {
    val flutterSdkPath = run {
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

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "8.7.0" apply false // Use your actual AGP version
    id("org.jetbrains.kotlin.android") version "1.9.0" apply false // Use your actual Kotlin version

    id("com.google.gms.google-services") version "4.4.2" apply false
}

include(":app")

//plugins {
//    // These versions define what your sub-projects (like :app) can use.
//    // The Flutter plugin is loaded by the evaluate() script below.
//    id("com.android.application") version "8.4.1" apply false // Use a stable version
//    id("org.jetbrains.kotlin.android") version "1.9.23" apply false // Use a stable version
//    id("com.google.gms.google-services") version "4.4.1" apply false // Use a stable version
//}
//
//dependencyResolutionManagement {
//    repositoriesMode.set(RepositoriesMode.PREFER_SETTINGS)
//    repositories {
//        google()
//        mavenCentral()
//    }
//}
//
//rootProject.name = "partyit_android"
//include(":app")

// This correctly includes your Flutter module into the native Android build
//setBinding(android.databinding.tool.Binding(kotlin.collections.mapOf("flutter" to File(settingsDir.parentFile, "../"))))
//evaluate(File(
//    settingsDir.parentFile,
//    "../.android/include_flutter.groovy"
//))
