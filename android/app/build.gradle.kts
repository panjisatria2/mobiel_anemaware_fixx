plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")

    // 👇 1. TAMBAHKAN PLUGIN GOOGLE SERVICES DI SINI
    id("com.google.gms.google-services")
}

android {
    namespace = "com.example.anemaware"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.anemaware"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation("com.google.android.material:material:1.12.0")

    // 👇 2. TAMBAHKAN DEPENDENCIES FIREBASE DI BAWAH INI
    // Import Firebase BoM (Bill of Materials) agar versi otomatis cocok
    implementation(platform("com.google.firebase:firebase-bom:34.7.0"))

    // Tambahkan library Analytics (Opsional tapi direkomendasikan untuk tes koneksi)
    implementation("com.google.firebase:firebase-analytics")
}