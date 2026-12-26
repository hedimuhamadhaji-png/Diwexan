import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Set inside android{} once the signing values are read; read by the
// release guard at the bottom of this file.
var releaseKeystoreConfigured = false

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
    // 'Signing'). The keystore itself is never committed. A release
    // build FAILS without the permanent keystore (see the guard below)
    // so a missing/rotated secret can never silently publish a
    // debug-signed APK; only an explicit local opt-in
    // (ALLOW_DEBUG_RELEASE_SIGNING=true or -PallowDebugReleaseSigning)
    // allows a debug-signed TEST build, and CI never sets it.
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
    releaseKeystoreConfigured = hasReleaseKeystore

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
                // Debug key is only reachable with the explicit opt-in
                // below; otherwise the release guard fails the build.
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

// Release signing guard (fail closed): if any release task is in the
// graph and the permanent keystore is not fully configured (any of
// KEYSTORE_PATH / KEYSTORE_PASSWORD / KEY_ALIAS / KEY_PASSWORD missing,
// or the keystore file absent), fail BEFORE building instead of
// publishing a debug-signed APK. Debug builds are unaffected. Local
// test-only release builds may opt in explicitly with
// ALLOW_DEBUG_RELEASE_SIGNING=true (never set this in CI).
val allowDebugReleaseSigning =
    System.getenv("ALLOW_DEBUG_RELEASE_SIGNING") == "true" ||
        providers.gradleProperty("allowDebugReleaseSigning").orNull == "true"
gradle.taskGraph.whenReady {
    val releaseRequested = allTasks.any { task ->
        task.name.contains("Release") &&
            !task.name.contains("UnitTest") &&
            !task.name.contains("AndroidTest")
    }
    if (releaseRequested && !releaseKeystoreConfigured && !allowDebugReleaseSigning) {
        throw GradleException(
            "Release build refused: permanent signing keystore is not " +
                "configured (KEYSTORE_PATH, KEYSTORE_PASSWORD, KEY_ALIAS " +
                "and KEY_PASSWORD must all be set and the keystore file " +
                "must exist — see README 'Signing'). Refusing to produce " +
                "a debug-signed release APK. For a local TEST-ONLY build, " +
                "set ALLOW_DEBUG_RELEASE_SIGNING=true."
        )
    }
}
