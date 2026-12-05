import java.util.Properties

// Release signing comes from android/key.properties (gitignored). Without it
// the release build falls back to the debug key so local runs still work, but
// such a build must never be uploaded to Play.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

// Google's public sample AdMob app id: fine for dev, never for Play.
val sampleAdmobAppId = "ca-app-pub-3940256099942544~3347511713"
val admobAppId = (project.findProperty("admobAppId") as String?) ?: sampleAdmobAppId

// scripts/build_release.sh sets storeBuild=true. A build for the store must
// carry the real AdMob app id and the upload key, or it fails here instead of
// shipping an app that serves no ads or is signed with the debug key.
if ((project.findProperty("storeBuild") as String?) == "true") {
    if (admobAppId == sampleAdmobAppId || !admobAppId.startsWith("ca-app-pub-")) {
        throw GradleException("Store build needs a real admobAppId (ADMOB_APP_ID in config/prod.json).")
    }
    if (keystoreProperties.isEmpty) {
        throw GradleException("Store build needs android/key.properties (upload key).")
    }
    if (!file("google-services.json").exists()) {
        throw GradleException("Store build needs android/app/google-services.json (bash scripts/secrets.sh restore).")
    }
}

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// google-services.json is gitignored (restored from secrets/secrets.tar.gpg).
// Without it, debug builds still work: Dart code reads lib/firebase_options.dart.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

android {
    namespace = "com.chowdhuryelab.tint_tangle"
    // 37: flutter_local_notifications and androidx.core 1.19 compile against it.
    // targetSdk (runtime behaviour) stays 36.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications schedules with java.time on API 24+.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.chowdhuryelab.tint_tangle"
        // Android 7.0+ (SRS 2.3). Play requires target API 36 from 2026-08-31.
        minSdk = 24
        targetSdk = 36
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // AdMob app id for the manifest. Defaults to the public Google SAMPLE id
        // so dev builds never use a real account. build_release.sh passes the
        // real one from config/prod.json (--android-project-arg).
        manifestPlaceholders["admobAppId"] = admobAppId
    }

    signingConfigs {
        if (!keystoreProperties.isEmpty) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                // Relative paths resolve from android/, next to key.properties.
                storeFile = rootProject.file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keystoreProperties.isEmpty) {
                signingConfigs.getByName("debug")
            } else {
                signingConfigs.getByName("release")
            }
            // R8 strips Room's generated WorkDatabase_Impl (WorkManager, via the
            // ads SDK), and the release build crashes on start. Keep rules in file.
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
