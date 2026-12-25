import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.hedihaji.diwexan"
    compileSdk = flutter.compileSdkVersion

    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.hedihaji.diwexan"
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

    // Release signing: ONE permanent keystore, supplied either by
    // android/key.properties (local, gitignored) or by environment
    // variables decoded from GitHub Secrets in CI (KEYSTORE_PATH,
    // KEYSTORE_PASSWORD, KEY_ALIAS, KEY_PASSWORD — see README
    // 'Signing'). The keystore itself is never committed. Without it
    // the release build falls back to the debug key so test APKs still
    // build; a debug-signed APK must never be the public release.
    val keyProperties = Properties()
    val keyPropertiesFile = rootProject.file("key.properties")
    if (keyPropertiesFile.exists()) {
        FileInputStream(keyPropertiesFile).use { keyProperties.load(it) }
    }
    fun signingValue(property: String, env: String): String? =
        keyProperties.getProperty(property) ?: System.getenv(env)
    val releaseStoreFile = signingValue("storeFile", "KEYSTORE_PATH")
    val releaseStorePassword = signingValue("storePassword", "KEYSTORE_PASSWORD")
    val releaseKeyAlias = signingValue("keyAlias", "KEY_ALIAS")
    val releaseKeyPassword = signingValue("keyPassword", "KEY_PASSWORD")
    val hasReleaseKeystore = listOf(
        releaseStoreFile, releaseStorePassword, releaseKeyAlias, releaseKeyPassword
    ).all { !it.isNullOrBlank() } && file(releaseStoreFile!!).exists()

    signingConfigs {
        create("release") {
            if (hasReleaseKeystore) {
                storeFile = file(releaseStoreFile!!)
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                // TEST ONLY fallback: no permanent keystore configured.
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
