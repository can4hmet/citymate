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

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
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
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
