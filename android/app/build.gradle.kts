import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    // Firebase Cloud Messaging (processes google-services.json)
    id("com.google.gms.google-services")
}

// Release signing is loaded from android/key.properties when present (git-ignored,
// created by the client with their upload keystore). Until then, release builds
// fall back to the debug key so `flutter run --release` still works.
val keystorePropertiesFile = rootProject.file("key.properties")
val hasKeystore = keystorePropertiesFile.exists()
val keystoreProperties = Properties().apply {
    if (hasKeystore) load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.valleyrush.customer"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.valleyrush.customer"
        minSdk = maxOf(flutter.minSdkVersion, 21)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasKeystore) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = (keystoreProperties["storeFile"] as String?)?.let { file(it) }
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasKeystore) signingConfigs.getByName("release")
                            else signingConfigs.getByName("debug")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

val isCi = System.getenv("CI")?.equals("true", ignoreCase = true) == true
val requireReleaseSigning =
    (project.findProperty("requireReleaseSigning")?.toString()?.equals("true", ignoreCase = true) == true) || isCi

fun assertValidReleaseSigning() {
    if (!hasKeystore) {
        throw GradleException(
            "Missing android/key.properties for release signing. Refusing to fall back to debug signing."
        )
    }
    val requiredKeys = listOf("keyAlias", "keyPassword", "storeFile", "storePassword")
    for (k in requiredKeys) {
        val v = keystoreProperties.getProperty(k)
        if (v.isNullOrBlank()) {
            throw GradleException("Missing '$k' in android/key.properties.")
        }
    }
    val resolvedStore = file(keystoreProperties.getProperty("storeFile"))
    if (!resolvedStore.exists()) {
        throw GradleException("Release keystore file not found at: ${resolvedStore.path}")
    }
}

if (requireReleaseSigning) {
    assertValidReleaseSigning()
}

gradle.taskGraph.whenReady {
    val buildingBundle = allTasks.any { it.name.contains("bundleRelease", ignoreCase = true) }
    if (buildingBundle) {
        assertValidReleaseSigning()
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
