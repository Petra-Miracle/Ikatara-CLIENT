import java.util.Base64

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Nilai --dart-define (dikirim Flutter ke Gradle dalam base64). Dipakai untuk
// App ID & client token Facebook di AndroidManifest; keduanya bukan secret.
val dartDefines: Map<String, String> = (project.findProperty("dart-defines") as String?)
    ?.split(",")
    ?.mapNotNull { entry ->
        val pair = String(Base64.getDecoder().decode(entry)).split("=", limit = 2)
        if (pair.size == 2) pair[0] to pair[1] else null
    }
    ?.toMap()
    ?: emptyMap()

android {
    namespace = "com.ikatara.ikatara"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    // resValue di bawah (App ID Facebook) butuh fitur ini (mati bawaan di AGP 9).
    buildFeatures {
        resValues = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.ikatara.ikatara"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Kosong = tombol Facebook disembunyikan (AppConfig.facebookAppId).
        resValue("string", "facebook_app_id", dartDefines["FACEBOOK_APP_ID"] ?: "")
        resValue("string", "facebook_client_token", dartDefines["FACEBOOK_CLIENT_TOKEN"] ?: "")
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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
