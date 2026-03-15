plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.partyit"
    compileSdk = 36 // Recommended stable version
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    defaultConfig {
        applicationId = "com.example.partyit"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
    // Corrected block using standard Gradle copy
    applicationVariants.all {
        val variant = this
        variant.assembleProvider.configure {
            doLast {
                copy {
                    from("C:/Users/HP/Desktop/FlutterProjects/partyit/build/app/outputs/flutter-apk/app-debug.apk")
                    into("C:/Users/HP/Desktop/FlutterProjects/partyit/build/app/outputs/apk")
                }
            }
        }
    }



}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}


flutter {
    source = "../.."
}

// Apply Google Services at the bottom if using Firebase
apply(plugin = "com.google.gms.google-services")
