import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The signing key lives outside the repo, which is public. scripts/make_key.sh
// makes it. SERIOUS_KEYS can point to another folder, for trying things out.
val keyFolder = File(System.getenv("SERIOUS_KEYS") ?: "E:/Dev/keys")
val keyFile = File(keyFolder, "serious_podcasts.jks")
val keySettings = Properties().apply {
    val file = File(keyFolder, "serious_podcasts.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val hasKey = keyFile.exists() && keySettings.containsKey("password")

android {
    namespace = "io.github.jrak1204.serious_podcasts"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Never change this: Android would treat the app as a different one, without your data.
        applicationId = "io.github.jrak1204.serious_podcasts"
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
        manifestPlaceholders["appName"] = "Serious Podcasts"
    }

    signingConfigs {
        if (hasKey) {
            create("release") {
                storeFile = keyFile
                storePassword = keySettings.getProperty("password")
                keyAlias = "serious_podcasts"
                keyPassword = keySettings.getProperty("password")
            }
        }
    }

    buildTypes {
        debug {
            // A separate app, so testing never touches the real one's data.
            applicationIdSuffix = ".dev"
            manifestPlaceholders["appName"] = "Serious Dev"
        }
        release {
            // Without the key the build is unsigned and can't be installed. Never
            // the debug key: an app signed with that couldn't be updated later.
            signingConfig = signingConfigs.findByName("release")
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
