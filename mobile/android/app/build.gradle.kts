import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release imzo kaliti: android/key.properties (git'ga tushmaydi, .gitignore'da)
//   storePassword=...
//   keyPassword=...
//   keyAlias=upload
//   storeFile=/to'liq/yo'l/upload-keystore.jks
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "uz.kidstv.kids_tv"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "uz.kidstv.kids_tv"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Faqat haqiqiy telefon protsessorlari (ARM). x86_64 — faqat emulyator uchun,
            // release'da kerak emas: AAB/APK hajmi ~1/3 ga kamayadi.
            ndk {
                abiFilters.clear()
                abiFilters += listOf("armeabi-v7a", "arm64-v8a")
            }
            // key.properties bo'lsa — haqiqiy release kalit (Google Play uchun).
            // Bo'lmasa — debug kalit (faqat lokal sinov; Play Store bunday faylni QABUL QILMAYDI).
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                logger.warn("OGOHLANTIRISH: android/key.properties yo'q — release DEBUG kalit bilan imzolanmoqda!")
                signingConfigs.getByName("debug")
            }
        }
    }
}

flutter {
    source = "../.."
}
