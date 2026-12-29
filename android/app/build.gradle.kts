plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.ella.debout_bubu"
    compileSdk = flutter.compileSdkVersion
    // Le NDK (plus de 2 Go) retire les symboles de débogage : sans lui, l'APK pèse 295 Mo.
    // Il est utilisé sur GitHub, et évité sur l'ordinateur pour économiser la place.
    if (System.getenv("CI") != null) ndkVersion = flutter.ndkVersion
    else externalNativeBuild { cmake { path = null } }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.ella.debout_bubu"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // La clé de signature doit rester la même : sans ça, Android refuse d'installer une mise à jour.
    val cle = System.getenv("BUBU_CLE").orEmpty()
    if (cle.isNotEmpty()) signingConfigs.create("bubu") {
        storeFile = file(cle); keyAlias = "bubu"
        storePassword = System.getenv("BUBU_MOT_DE_PASSE"); keyPassword = storePassword
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (cle.isNotEmpty()) "bubu" else "debug")
        }
    }
}

flutter {
    source = "../.."
}
