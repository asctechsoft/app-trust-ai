plugins {
    id("com.android.application")
    // Firebase (dsp_base). Reads app/google-services.json (git-ignored).
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// App ID AdMob mẫu của Google. TrustMap chưa có quảng cáo, nhưng google_mobile_ads
// (đi kèm dsp_base) cần meta-data này nếu không app sẽ crash khi mở.
val sampleAdmobAppId = "ca-app-pub-3940256099942544~3347511713"

android {
    namespace = "com.asc.trustai"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.asc.trustai"
        minSdk = maxOf(flutter.minSdkVersion, 24)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["admobAppId"] = sampleAdmobAppId
    }

    // Tên flavor được Dart đọc qua AscBuildFlavor. Cùng applicationId để dùng chung
    // một google-services.json.
    flavorDimensions += "environment"
    productFlavors {
        create("alpha") { dimension = "environment"; versionNameSuffix = "-alpha" }
        create("dev") { dimension = "environment"; versionNameSuffix = "-dev" }
        create("product") { dimension = "environment" }
        create("claude") { dimension = "environment"; versionNameSuffix = "-claude" }
    }

    buildTypes {
        release {
            // Chưa có keystore phát hành: ký bằng khóa debug để cài thử được.
            signingConfig = signingConfigs.getByName("debug")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

flutter {
    source = "../.."
}
