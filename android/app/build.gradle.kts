plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android") // kotlin-android yerine bu öneriliyor
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
}

android {
    namespace = "com.example.sifa_donor"
    compileSdk = 36
    ndkVersion = "27.0.12077973"

    defaultConfig {
        applicationId = "com.example.sifa_donor"
        minSdk = 23
        targetSdk = 36
        versionCode = 1
        versionName = "1.0"
        multiDexEnabled = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = "11"
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Firebase BoM - tüm Firebase sürümlerini otomatik yönetir
    implementation(platform("com.google.firebase:firebase-bom:34.3.0"))

    // Firebase bağımlılıkları
    implementation("com.google.firebase:firebase-auth")
    implementation("com.google.firebase:firebase-firestore")
    implementation("com.google.firebase:firebase-storage")
    implementation("com.google.firebase:firebase-messaging")
    implementation("com.google.firebase:firebase-crashlytics")
    implementation("com.google.firebase:firebase-analytics")

    // MultiDex desteği
    implementation("androidx.multidex:multidex:2.0.1")

    // Google Play services
    implementation("com.google.android.gms:play-services-location:21.0.1")
    implementation("com.google.android.gms:play-services-maps:18.2.0")

    // Kotlin stdlib
    implementation("org.jetbrains.kotlin:kotlin-stdlib")

        // TensorFlow Lite kütüphaneleri
    implementation 'org.tensorflow:tensorflow-lite-task-vision:0.4.4' // Görüntü işleme görevleri için
    implementation 'org.tensorflow:tensorflow-lite-task-task:0.4.4'  // Temel TFLite görevleri
    implementation 'org.tensorflow:tensorflow-lite-task-base:0.4.4'  // Temel TFLite bileşenleri

    // Görüntü yükleme ve işleme için TensorFlow Lite Support kütüphanesi
    // Bu, Bitmap'i modelin beklediği Tensor'a dönüştürmeyi kolaylaştırır.
    implementation 'org.tensorflow:tensorflow-lite-support:0.4.4' 

    // Kotlin Extensions ve Coroutines (Asenkron işlemler için)
    implementation 'androidx.lifecycle:lifecycle-runtime-ktx:2.6.2'

    // CameraX
    def camerax_version = "1.3.1" // En son kararlı sürümü kontrol edin
    implementation "androidx.camera:camera-core:${camerax_version}"
    implementation "androidx.camera:camera-camera2:${camerax_version}"
    implementation "androidx.camera:camera-lifecycle:${camerax_version}"
    implementation "androidx.camera:camera-view:${camerax_version}"

    // Core library desugaring
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.3")
}
