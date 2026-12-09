import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// v1.6: Firebase Remote Config. Download google-services.json from the
// Firebase console (Project settings > Your apps > Android app
// com.shiacompanion.shia_companion) into android/app/. Without it the app
// still builds and runs; the ad / donate switches then use their defaults.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

// v1.6 (Play): optional private upload key, read from android/key.properties
// (never in git). Loaded outside `android {}` so `java` is the package.
val keyProps = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { stream -> load(stream) }
}

android {
    namespace = "com.shiacompanion.shia_companion"
    // flutter_local_notifications 23 compiles against SDK 37.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Required by flutter_local_notifications (java.time on old Android).
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.shiacompanion.shia_companion"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // v1.6: AdMob App ID (AdMob > Apps > App settings). Pass the real one
        // with -PadmobAppId=ca-app-pub-xxx~yyy or ADMOB_APP_ID in
        // gradle.properties / CI; Google's sample ID is used otherwise
        // (test ads only).
        manifestPlaceholders["admobAppId"] =
            (project.findProperty("admobAppId") as String?)
                ?: System.getenv("ADMOB_APP_ID")
                ?: "ca-app-pub-3940256099942544~3347511713"
    }

    // Fixed sideload key so every CI build has the same signature and a new
    // APK installs as an update over the previous one. Not a Play Store key:
    // replace with a private upload key (kept out of git) before publishing.
    // v1.6 (Play): when android/key.properties exists (never in git) the
    // release build is signed with that private upload key, ready for the
    // Play Console; otherwise with the sideload key below.
    signingConfigs {
        if (keyProps.getProperty("storeFile") != null) {
            create("upload") {
                storeFile = rootProject.file(keyProps.getProperty("storeFile"))
                storePassword = keyProps.getProperty("storePassword")
                keyAlias = keyProps.getProperty("keyAlias")
                keyPassword = keyProps.getProperty("keyPassword")
            }
        }
        create("sideload") {
            storeFile = file("sideload.keystore")
            storeType = "pkcs12"
            storePassword = "android"
            keyAlias = "sideload"
            keyPassword = "android"
            enableV1Signing = true
            enableV2Signing = true
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("upload")
                ?: signingConfigs.getByName("sideload")
            // v1.3.1: R8 code shrinking and resource shrinking. Flutter
            // already turns both on for release builds; they are stated
            // here so a template change cannot silently drop them. Keep
            // rules: proguard-rules.pro (added by the Flutter plugin);
            // kept resources: res/raw/keep.xml.
            isMinifyEnabled = true
            isShrinkResources = true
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
