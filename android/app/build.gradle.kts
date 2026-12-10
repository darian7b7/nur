import java.util.Properties

// The upload key lives outside the project (~/keys); key.properties says where. Never commit either.
val keyProperties = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}
val hasUploadKey = keyProperties.getProperty("storeFile")?.let { file(it).exists() } == true

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.darian.nur"
    compileSdk = 37 // permission_handler needs it
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Required by flutter_local_notifications for scheduled notifications.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.darian.nur"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 26 // Health Connect
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("upload") {
            keyAlias = keyProperties.getProperty("keyAlias")
            keyPassword = keyProperties.getProperty("keyPassword")
            storeFile = keyProperties.getProperty("storeFile")?.let { file(it) }
            storePassword = keyProperties.getProperty("storePassword")
        }
    }

    // Two apps that can sit side by side on one phone: the real Nūr, and Nūr Dev to try changes
    // against it. `flutter build apk` builds prod (default-flavor in pubspec.yaml);
    // `flutter build apk --flavor dev` builds Nūr Dev.
    flavorDimensions += "app"
    productFlavors {
        create("prod") {
            dimension = "app"
            manifestPlaceholders["appLabel"] = "Nūr"
            // Signed with the upload key; Google Play re-signs with the app signing key it keeps.
            // Without the key (another computer), fall back to debug so builds still work locally.
            signingConfig = if (hasUploadKey) signingConfigs.getByName("upload") else signingConfigs.getByName("debug")
        }
        create("dev") {
            dimension = "app"
            applicationId = "dev.darian.nur"
            versionNameSuffix = "-dev"
            manifestPlaceholders["appLabel"] = "Nūr Dev"
            // Only ever installed by hand next to the real app: the debug key is enough.
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    buildTypes {
        release {
            // Signing is set per flavor above.
            signingConfig = null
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
