# DEĞİŞİKLİK GÜNLÜĞÜ

## 2026-06-10

### 1. `lib/screens/anemia_result_screens.dart` — Satır 2
**Değişiklik:** Import yolu düzeltildi.
```dart
// ÖNCE
import '../services/anemia_check_service.dart';

// SONRA
import '../data/services/anemia_check_service.dart';
```
**Neden:** `AnemiaCheckResult` sınıfı iki farklı konumda tanımlıydı (`lib/services/` ve `lib/data/services/`). `register_screen.dart` `data/services` versiyonundan ürettiği `AnemiaCheckResult` nesnesini `AnemiaResultScreen`'e geçiriyordu; ancak `AnemiaResultScreen` farklı konumdaki (`services/`) versiyonu beklediğinden Dart bu iki tipi uyumsuz sayıyordu. Import `data/services` ile aynı hizaya getirilince tip uyuşmazlığı giderildi.

---

### 2. `test/widget_test.dart` — Satır 16
**Değişiklik:** Sınıf adı düzeltildi.
```dart
// ÖNCE
await tester.pumpWidget(const MyApp());

// SONRA
await tester.pumpWidget(const SifaApp());
```
**Neden:** Flutter'ın varsayılan proje şablonu `MyApp` adını kullanır. `main.dart`'taki uygulama sınıfı `SifaApp` olarak yeniden adlandırılmış ancak test dosyası güncellenmemiş; bu da derleme hatasına yol açıyordu.

---

---

### 3. `android/app/src/main/AndroidManifest.xml`
**Değişiklik:** Google Maps API key meta-data etiketi eklendi.
```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="AIzaSyBOXQqWvAwUH1kdo_PeiqHtktvLRJbAlTk" />
```
**Neden:** `google_maps_flutter` paketi Maps API key olmadan haritayı render edemez.

---

### 4. `android/app/build.gradle.kts` — Satır 67-83
**Değişiklik:** Groovy DSL sözdizimi Kotlin DSL'e dönüştürüldü.
```kotlin
// ÖNCE (Groovy — .kts dosyasında geçersiz)
implementation 'org.tensorflow:tensorflow-lite-task-vision:0.4.4'
def camerax_version = "1.3.1"

// SONRA (Kotlin DSL)
implementation("org.tensorflow:tensorflow-lite-task-vision:0.4.4")
val camerax_version = "1.3.1"
```
**Neden:** `.kts` uzantılı dosyalar Kotlin DSL gerektirir; Groovy sözdizimi derleme hatasına yol açıyordu.

---

### 5. `android/app/build.gradle.kts` — Satır 68
**Değişiklik:** Var olmayan Maven bağımlılığı kaldırıldı.
```kotlin
// KALDIRILDI
implementation("org.tensorflow:tensorflow-lite-task-task:0.4.4")
```
**Neden:** `tensorflow-lite-task-task` adında bir Maven paketi mevcut değil; Gradle bu paketi hiçbir kaynakta bulamadığından derleme başarısız oluyordu.

---

## Sonuç
- Dart analizi: **0 error**, 19 warning, 602 info
- Android derlemesi: **✅ BAŞARILI** (`app-debug.apk` — 151 MB)
- Emülatör kurulumu: **✅ BAŞARILI** (Pixel 6 API 33, Android 16)
- Uygulama başlatma: **✅ ÇALIŞIYOR** (PID: 5311)
