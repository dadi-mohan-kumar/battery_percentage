import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Notion secrets live in android/local.properties (git-ignored):
//   NOTION_TOKEN=ntn_...
//   NOTION_DATABASE_ID=...
// They are handed to Dart as dart-defines, read in lib/notion_service.dart with
// String.fromEnvironment. A --dart-define on the command line still wins.
val localProperties = Properties().apply {
    val file = rootProject.file("local.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val notionDefines = listOf("NOTION_TOKEN", "NOTION_DATABASE_ID")
    .mapNotNull { key -> localProperties.getProperty(key)?.trim()?.let { "$key=$it" } }
    .map { Base64.getEncoder().encodeToString(it.toByteArray()) }
if (notionDefines.isNotEmpty()) {
    val cliDefines = findProperty("dart-defines")?.toString()
        ?.split(",")?.filter { it.isNotBlank() } ?: emptyList()
    extra["dart-defines"] = (notionDefines + cliDefines).joinToString(",")
}

android {
    namespace = "com.example.battery_per"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.battery_per"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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
