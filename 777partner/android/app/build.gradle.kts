plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.usdt777.partner_app_flutter"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.usdt777.partner_app_flutter"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            val rootJks = file("${project.rootDir}/../../release.jks")
            val altJks = file("/Users/skullgod/777ugi/release.jks")
            if (rootJks.exists()) {
                storeFile = rootJks
                storePassword = "777ugiSecurePass123"
                keyAlias = "777key"
                keyPassword = "777ugiSecurePass123"
            } else if (altJks.exists()) {
                storeFile = altJks
                storePassword = "777ugiSecurePass123"
                keyAlias = "777key"
                keyPassword = "777ugiSecurePass123"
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
            isMinifyEnabled = false
            isShrinkResources = false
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
