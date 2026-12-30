plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.citymate.citymate"
    // Pinned rather than following flutter.compileSdkVersion, which still
    // resolves to 36: flutter_secure_storage 11 compiles against 37, and
    // Gradle refuses to build when a library targets a platform newer than
    // the app's. Requires `platforms;android-37.0` to be installed.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    // Java 21 rather than the 17 Flutter scaffolds: maplibre_gl compiles its own
    // Android sources at JVM 21, and Kotlin refuses to link classes built for a
    // newer target into a 17-target app ("Inconsistent JVM-target compatibility").
    // Every published maplibre_gl back to 0.24.1 pins 21, so there is no older
    // version to retreat to. Requires JDK 21, which the bundled Studio JBR is.
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_21
        targetCompatibility = JavaVersion.VERSION_21
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.citymate.citymate"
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

// Replaces the `android { kotlinOptions { jvmTarget = "..." } }` block that
// Flutter scaffolds. That String-typed form is deprecated on Kotlin 2.2 and
// a hard error from 2.3 on; this is the DSL that replaced it — same result,
// type-safe, and it works on both, so the project is not pinned to the old
// spelling the next time Kotlin moves.
kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_21
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation("com.android.billingclient:billing:8.3.0")
}
