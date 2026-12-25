import groovy.json.JsonSlurper

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "mymovo.mypp"
    // flutter_local_notifications needs 37 to compile; targetSdk stays the
    // Flutter default.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications uses java.time on older Android.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // Frozen: the Play listing and the user's data belong to this ID.
        applicationId = "mymovo.mypp"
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

    // Legacy plugins/with-android-play-compliance.js: the upload key comes
    // from the gitignored .credentials/android/signing.json (keystore path
    // relative to that file). Without it the release build is left unsigned
    // rather than signed with a key Play would reject.
    signingConfigs {
        val signingFile = rootProject.file("../.credentials/android/signing.json")
        if (signingFile.exists()) {
            @Suppress("UNCHECKED_CAST")
            val data = JsonSlurper().parse(signingFile) as Map<String, Any?>
            val keystore = File(signingFile.parentFile, data["keystore"] as String)
            if (keystore.exists()) {
                create("release") {
                    storeFile = keystore
                    storePassword = data["storePassword"] as String
                    keyAlias = data["alias"] as String
                    keyPassword = data["keyPassword"] as String
                }
            }
        }
    }

    // Lint's release pass crashes inside image_picker_android and
    // webview_flutter_android ("a bug in lint or one of the libraries");
    // `flutter analyze` and the tests are the gate instead.
    lint {
        checkReleaseBuilds = false
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
            // R8 and resource shrinking, as legacy's Gradle properties.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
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
