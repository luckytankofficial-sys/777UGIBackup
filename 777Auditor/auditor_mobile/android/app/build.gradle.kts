plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.crypto777.auditor.auditor_mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.crypto777.auditor.auditor_mobile"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = 35
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            val rootJks = file("${project.rootDir}/../../../release.jks")
            val altJks = file("/Users/skullgod/777ugi/release.jks")
            val targetFile = if (rootJks.exists()) rootJks else if (altJks.exists()) altJks else null
            if (targetFile != null) {
                storeFile = targetFile
                storePassword = "777ugiSecurePass123"
                keyAlias = "777key"
                keyPassword = "777ugiSecurePass123"
                enableV1Signing = true
                enableV2Signing = true
                enableV3Signing = true
            }
        }
    }

    buildTypes {
        release {
            val releaseSign = signingConfigs.findByName("release")
            if (releaseSign?.storeFile != null && releaseSign.storeFile!!.exists()) {
                signingConfig = releaseSign
            } else {
                signingConfig = signingConfigs.getByName("debug")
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
