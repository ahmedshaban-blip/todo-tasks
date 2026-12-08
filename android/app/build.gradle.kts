import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing. `android/key.properties` is written by whoever builds the
// release: the GitHub Actions workflow writes it from repository secrets, and
// a person building on their own machine writes it once by hand (see the
// "Android" section of README.md). Without it the release APK falls back to
// the debug key, which installs and runs but cannot be updated by a
// differently-signed build, so the fallback is a convenience for `flutter run
// --release`, not the way the app is meant to ship.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    namespace = "com.ahmedshaban.todotasks"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.ahmedshaban.todotasks"
        // flutter_secure_storage 11 (the sign-in token store) needs API 24, and
        // Flutter 3.50 already asks for 24, so this is 24 on any current SDK.
        // maxOf keeps a future Flutter default from being lowered by this line.
        minSdk = maxOf(flutter.minSdkVersion, 24)
        // 36 is the current target: it is what the Play Store asks for and what
        // the phone's own permission and edge-to-edge rules are written against.
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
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
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                // `flutter run --release` on a machine with no keystore. The
                // workflow says which key an APK carries, and the artifact is
                // named for it, so a debug-signed build cannot be mistaken for
                // a release one.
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
