import java.util.Base64

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Flutter passes Dart defines to Gradle as comma-separated Base64 values.
val syntheticNotificationDefine = Base64.getEncoder()
    .encodeToString("SYNTHETIC_NOTIFICATION_CAPTURE=true".toByteArray(Charsets.UTF_8))
val syntheticNotificationCapture = providers.gradleProperty("dart-defines")
    .map { syntheticNotificationDefine in it.split(',') }
    .orElse(false)

android {
    namespace = "ir.smartfinance.smartfinance"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion
    testBuildType = providers.gradleProperty("smartfinanceDashboardTestBuildType")
        .orElse("debug")
        .get()

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures {
        buildConfig = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "ir.smartfinance.smartfinance"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        testInstrumentationRunner = "pl.leancode.patrol.PatrolJUnitRunner"
        // Never ask Android's test orchestrator to erase package data. T005 is
        // only supported on a freshly created disposable emulator/user profile.
        testInstrumentationRunnerArguments["clearPackageData"] = "false"
        buildConfigField("boolean", "SYNTHETIC_NOTIFICATION_CAPTURE", "false")
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        debug {
            buildConfigField(
                "boolean", "SYNTHETIC_NOTIFICATION_CAPTURE",
                syntheticNotificationCapture.get().toString(),
            )
        }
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

dependencies {
    implementation("androidx.work:work-runtime:2.10.1")
}

flutter {
    source = "../.."
}
