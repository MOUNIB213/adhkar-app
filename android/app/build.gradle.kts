import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing (store-ready): if android/key.properties exists
// (written by CI from GitHub secrets KEYSTORE_BASE64 / KEYSTORE_PASSWORD /
// KEY_ALIAS / KEY_PASSWORD, or created locally — never committed), the
// release build is signed with the real upload keystore. Without it the
// build falls back to debug signing so CI/local builds never break.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
val hasReleaseKeystore = keystorePropertiesFile.exists() &&
    keystoreProperties.getProperty("storeFile") != null

android {
    namespace = "com.mounibdev.adhkar"
    // flutter_local_notifications 23 requires compileSdk >= 37
    // (Flutter's default is still 36) — see plugin README "Android Setup".
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Required by flutter_local_notifications (core library desugaring
        // for scheduled notifications on older Android versions).
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.mounibdev.adhkar"
        // Required alongside desugaring (flutter_local_notifications setup).
        multiDexEnabled = true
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
    }

    // Release lint disabled: AGP lint crashes on google_sign_in_android
    // (known issue from Qismi CI). Dart is covered by flutter analyze.
    lint {
        checkReleaseBuilds = false
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // Adhan sounds in res/raw are reached from the native
            // service; resource shrinking must never strip them
            // (v5.0.1: "raw resource missing: adhan_andrewler" on
            // device). Direct R.raw.* references + res/raw/keep.xml
            // also guard them.
            isShrinkResources = false
            isMinifyEnabled = false
            // Real upload keystore when key.properties is present
            // (CI secrets), debug keys otherwise so builds never break.
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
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
