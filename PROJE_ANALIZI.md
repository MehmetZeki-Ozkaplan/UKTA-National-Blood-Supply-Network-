# PROJE ANALİZİ RAPORU
## ŞİFA - Kan Bağışı Platformu

> Hazırlayan: Kapsamlı Otomatik Kod Analizi  
> Tarih: 2026-06-10  
> Amaç: Harran Üniversitesi Bilgisayar Mühendisliği Bitirme Projesi Raporu için Teknik Temel

---

## 1. GENEL BAKIŞ

### Projenin Amacı ve Ne İşe Yaradığı

**ŞİFA (sifa_donor)**, kan bağışçıları ile kan ihtiyacı olan hastaneleri bir araya getiren, mobil öncelikli bir sağlık platformudur. Uygulama; kan bağışçılarının profil oluşturmasına, acil kan taleplerini anlık olarak takip etmesine, yakınlarındaki hastaneleri harita üzerinde görmesine ve bağış geçmişlerini yönetmesine olanak tanır. Bunun yanı sıra kameradan elde edilen görüntü analizi ile anemi ön taraması yapabilen yapay zeka destekli bir sağlık değerlendirme modülü de içermektedir.

### Proje Türü

- **Tür:** Çapraz platform mobil uygulama (Android, iOS) — web ve masaüstü desteği de altyapıda mevcuttur.
- **Birincil Hedef:** Android ve iOS cihazlar
- **Uygulama Adı (başlık):** `ŞİFA - Kan Bağışı Platformu`

### Hedef Kullanıcı Kitlesi

| Kullanıcı Segmenti | Açıklama |
|---|---|
| Kan Bağışçıları | Bağış yapmak isteyen bireyler; profillerini yönetir, takvim oluşturur, acil taleplere yanıt verir |
| Hastaneler / Sağlık Personeli | Kan talebi oluşturur (Firestore üzerinden, admin paneli ayrıca yönetilir) |
| Genel Halk | Bağış hakkında bilgi almak, en yakın kan bankasını bulmak isteyen kişiler |

### Çözdüğü Problem

1. **Kan bağışçısı-ihtiyaç sahipleri arasındaki bilgi asimetrisi:** Hastanelerin acil kan ihtiyaçları bağışçılara anlık bildirim (FCM) yoluyla ulaştırılır.
2. **Bağışa uygunluk belirsizliği:** Kameradan yapılan konjonktiva/dudak/tırnak renk analizi ile bağış öncesi anemi ön taraması sunulur.
3. **Yakın hastane erişimi:** Overpass API (OpenStreetMap) ile kullanıcının bulunduğu konuma en yakın hastaneler listelenir.
4. **Bağışçı motivasyonu:** Rozet, seviye ve istatistik sistemi ile gamification uygulanır.

---

## 2. TEKNOLOJİ YIĞINI

### Programlama Dilleri ve Sürümleri

| Dil | Sürüm | Kullanım Yeri |
|---|---|---|
| Dart | ^3.7.0 (SDK kısıtı) | Tüm uygulama kodu |
| Flutter | 3.x (SDK) | UI çerçevesi |

### Frameworkler, Kütüphaneler ve Bağımlılıklar

#### Üretim Bağımlılıkları (`pubspec.yaml`)

**Firebase / Backend**

| Paket | Sürüm | Açıklama |
|---|---|---|
| `firebase_core` | ^4.1.0 | Firebase başlatma |
| `firebase_auth` | ^6.0.2 | Kimlik doğrulama |
| `cloud_firestore` | ^6.0.1 | NoSQL veritabanı |
| `firebase_storage` | ^13.0.1 | Dosya/fotoğraf depolama |
| `firebase_messaging` | ^16.0.1 | Push bildirim (FCM) |
| `firebase_crashlytics` | ^5.0.1 | Kilitlenme raporlama |
| `firebase_analytics` | ^12.0.1 | Kullanım analitik |
| `firebase_remote_config` | ^6.0.2 | Uzaktan yapılandırma |

**Durum Yönetimi (State Management)**

| Paket | Sürüm | Açıklama |
|---|---|---|
| `provider` | ^6.1.5+1 | Basit reaktif durum yönetimi |
| `bloc` | ^9.0.1 | BLoC pattern çekirdeği |
| `flutter_bloc` | ^9.1.1 | BLoC Flutter entegrasyonu |

**Konum ve Harita**

| Paket | Sürüm | Açıklama |
|---|---|---|
| `geolocator` | ^14.0.2 | GPS konumu alma |
| `geocoding` | ^2.1.1 | Koordinat ↔ adres dönüşümü |
| `google_maps_flutter` | ^2.5.0 | Google Maps görüntüleme |
| `flutter_map` | ^8.2.2 | OpenStreetMap/Leaflet haritası |
| `latlong2` | ^0.9.1 | Coğrafi koordinat tipi |
| `flutter_map_marker_cluster` | ^8.2.2 | Harita kümeleme |
| `flutter_polyline_points` | ^2.0.0 | Rota çizimi |
| `google_places_flutter` | ^2.1.1 | Yer arama otomatik tamamlama |

**Yapay Zeka / Makine Öğrenmesi**

| Paket | Sürüm | Açıklama |
|---|---|---|
| `tflite_flutter` | ^0.11.0 | TensorFlow Lite model çalıştırma |
| `google_generative_ai` | ^0.4.3 | Gemini API (Google GenAI) entegrasyonu |
| `image` | ^4.5.4 | Görüntü işleme (pixel analizi) |

**Ağ / HTTP**

| Paket | Sürüm | Açıklama |
|---|---|---|
| `dio` | ^5.4.0 | Gelişmiş HTTP istemcisi |
| `http` | ^1.5.0 | Temel HTTP istekleri |
| `connectivity_plus` | ^5.0.2 | Ağ bağlantı durumu |

**Yerel Depolama**

| Paket | Sürüm | Açıklama |
|---|---|---|
| `hive` | ^2.2.3 | Yerel NoSQL veritabanı (anahtar-değer) |
| `hive_flutter` | ^1.1.0 | Hive Flutter adaptörü |
| `shared_preferences` | ^2.5.3 | Basit yerel tercihler |

**UI Bileşenleri**

| Paket | Sürüm | Açıklama |
|---|---|---|
| `google_fonts` | ^6.1.0 | Google yazı tipleri |
| `flutter_svg` | ^2.0.9 | SVG ikon desteği |
| `cached_network_image` | ^3.3.0 | Ağ görüntüsü önbellekleme |
| `shimmer` | ^3.0.0 | Yükleme iskelet animasyonu |
| `lottie` | 3.3.1 | Lottie animasyon oynatıcı |
| `flutter_markdown` | ^0.6.18 | Markdown render |
| `calendar_date_picker2` | ^2.0.1 | Takvim bileşeni |
| `qr_flutter` | ^4.1.0 | QR kod oluşturma |
| `cupertino_icons` | ^1.0.8 | iOS stil ikonlar |

**Cihaz / Platform**

| Paket | Sürüm | Açıklama |
|---|---|---|
| `camera` | ^0.11.2 | Kamera erişimi |
| `image_picker` | ^1.0.4 | Galeri/kamera seçici |
| `file_picker` | ^10.3.3 | Dosya seçici |
| `local_auth` | ^2.1.7 | Biyometrik doğrulama (parmak izi, yüz) |
| `permission_handler` | ^12.0.1 | İzin yönetimi |
| `path_provider` | ^2.1.5 | Yerel dosya yolu |
| `path` | ^1.9.1 | Dosya yolu işlemleri |
| `url_launcher` | ^6.3.2 | Harici URL / telefon açma |
| `flutter_exit_app` | ^1.1.2 | Uygulamadan çıkış |
| `intl` | ^0.19.0 | Tarih/para biçimlendirme ve i18n |
| `crypto` | ^3.0.3 | Şifreleme (hash fonksiyonları) |
| `flutter_dotenv` | ^5.1.0 | .env dosyasından ortam değişkenleri |

#### Geliştirme Bağımlılıkları (`dev_dependencies`)

| Paket | Sürüm | Açıklama |
|---|---|---|
| `flutter_test` | SDK | Flutter test çerçevesi |
| `flutter_launcher_icons` | ^0.13.1 | Uygulama simgesi oluşturma |
| `flutter_lints` | ^5.0.0 | Kod kalitesi kuralları |

### Veritabanı / Veri Depolama Yöntemleri

| Katman | Teknoloji | Kullanım |
|---|---|---|
| Bulut veritabanı | **Cloud Firestore** (NoSQL, gerçek zamanlı) | Kullanıcı profilleri, kan talepleri, topluluk istatistikleri, bildirimler |
| Bulut dosya depolama | **Firebase Storage** | Kullanıcı profil fotoğrafları |
| Yerel anahtar-değer | **Hive** | Offline önbellekleme (doğrulanması gerekiyor — paket eklenmiş, kullanımı sınırlı) |
| Yerel tercihler | **SharedPreferences** | Biyometrik giriş durumu, dark mode tercihi, "beni hatırla" bilgileri |

### Kullanılan Harici Servisler / API'ler

| Servis | Kullanım Amacı |
|---|---|
| **Firebase (Google)** | Auth, Firestore, Storage, FCM, Analytics, Crashlytics, Remote Config |
| **Overpass API (OpenStreetMap)** | `https://overpass-api.de/api/interpreter` — yakındaki hastaneleri sorgulama |
| **Nominatim API (OpenStreetMap)** | `https://nominatim.openstreetmap.org` — yer adı/koordinat çözümleme |
| **Google Maps Platform** | Harita görüntüleme (google_maps_flutter) |
| **Google Generative AI (Gemini)** | Yapay zeka sağlık asistanı (chatbot) |
| **FCM (Firebase Cloud Messaging)** | `https://fcm.googleapis.com/fcm/send` — push bildirimleri |

### Geliştirme Araçları

- Flutter SDK (Dart tabanlı)
- Android Studio / VS Code (`.vscode/` ve `.idea/` her ikisi de mevcuttur)
- Firebase CLI (firebase_options.dart dosyası FlutterFire CLI ile oluşturulmuş)
- flutter_launcher_icons (uygulama simgesi oluşturma)

---

## 3. MİMARİ DOSYA VE YAPISI

### Klasör/Dosya Organizasyonu (Ağaç Görünümü)

```
sifa_donor/
├── android/              → Android platform kodu ve yapılandırması
├── ios/                  → iOS platform kodu ve yapılandırması
├── linux/                → Linux masaüstü platform kodu
├── macos/                → macOS masaüstü platform kodu
├── windows/              → Windows masaüstü platform kodu
├── web/                  → Web platform yapılandırması
├── test/                 → Test dosyaları
├── lib/                  → ANA KOD DİZİNİ
│   ├── main.dart         → Uygulama giriş noktası, Firebase başlatma
│   ├── firebase_options.dart → Platform bazlı Firebase yapılandırması
│   ├── assets/           → Statik kaynaklar
│   │   ├── images/
│   │   │   └── logo.png
│   │   ├── policies/
│   │   │   ├── kvkk.md
│   │   │   ├── privacy.md
│   │   │   └── terms.md
│   │   ├── model_anemia.tflite       → TFLite anemi tespit modeli (v1)
│   │   └── anemia_konjuktiva_model.tflite → TFLite konjonktiva modeli (v2)
│   ├── core/             → Uygulama genelinde sabit ve yardımcı araçlar
│   │   ├── constants/
│   │   │   ├── app_colors.dart       → Renk sabitleri
│   │   │   ├── app_dimens.dart       → Boyut/boşluk sabitleri
│   │   │   └── app_text_styles.dart  → Metin stili sabitleri
│   │   ├── theme/
│   │   │   └── app_theme.dart        → Uygulama teması (light/dark)
│   │   └── utils/
│   │       ├── formatters.dart       → Veri biçimlendirme yardımcıları
│   │       └── validators.dart       → Form doğrulama fonksiyonları
│   ├── data/             → Veri katmanı (Model + Servis çiftleri)
│   │   ├── models/       → Firestore'a bağlı veri modelleri
│   │   │   ├── blood_bank_model.dart
│   │   │   ├── blood_request_model.dart
│   │   │   ├── community_stats_model.dart
│   │   │   ├── donation_center_model.dart
│   │   │   ├── donor_profile_model.dart
│   │   │   ├── emergency_call_model.dart
│   │   │   ├── hospital_location_model.dart
│   │   │   └── hospital_model.dart
│   │   └── services/     → Veri erişim servisleri
│   │       ├── anemia_check_service.dart → Görüntü analizi ile anemi taraması
│   │       ├── blood_map_service.dart    → Kan haritası servisi
│   │       ├── fcm_http_service.dart     → FCM push bildirim gönderme
│   │       ├── firebase_service.dart     → Firebase Auth/Firestore soyutlama
│   │       ├── location_service.dart     → GPS konum servisi
│   │       └── map_service.dart          → Overpass API hastane arama
│   ├── models/           → Ek model sınıfları (doğrulanması gerekiyor: data/models ile örtüşme var)
│   │   ├── hospital.dart
│   │   └── hospital_location.dart
│   ├── presentation/     → Yeniden kullanılabilir UI bileşenleri
│   │   └── widgets/
│   │       └── common/
│   │           └── custom_button.dart
│   ├── screens/          → Ekran (sayfa) sınıfları
│   │   ├── splash_screen.dart
│   │   ├── welcome_screen.dart
│   │   ├── login_screen.dart
│   │   ├── register_screen.dart
│   │   ├── verification_code_screen.dart
│   │   ├── forgot_password_screen.dart
│   │   ├── new_password_screen.dart
│   │   ├── home_screen.dart
│   │   ├── blood_request_screen.dart
│   │   ├── calendar_screen.dart
│   │   ├── settings_screen.dart
│   │   ├── profile_screen.dart
│   │   ├── anemia_result_screens.dart
│   │   ├── donation_history_screnn.dart  (not: yazım hatası — "screen" yerine "screnn")
│   │   ├── profile/
│   │   │   ├── donation_history_screen.dart
│   │   │   ├── donation_state_screen.dart
│   │   │   ├── edit_profile_screen.dart
│   │   │   ├── emergency_contacts_screen.dart
│   │   │   ├── privacy_settings_screen.dart
│   │   │   └── qr_code_screen.dart
│   │   └── providers/
│   │       └── settings_provider.dart    → Provider ile ayarlar durumu
│   ├── services/         → Servis katmanı kopyaları (data/services ile aynı içerik — refaktör gerekiyor)
│   │   ├── anemia_check_service.dart
│   │   ├── blood_map_service.dart
│   │   ├── fcm_http_service.dart
│   │   ├── firebase_service.dart
│   │   ├── location_service.dart
│   │   └── map_service.dart
│   └── wigets/           (not: yazım hatası — "widgets" yerine "wigets")
│       └── camera_capture_widget.dart    → Kamera yakalama bileşeni
├── pubspec.yaml          → Bağımlılık ve proje yapılandırması
├── pubspec.lock          → Sabitlenmiş bağımlılık sürümleri
└── .env (doğrulanması gerekiyor) → Ortam değişkenleri (flutter_dotenv kullanılıyor)
```

### Mimari Desen

Proje, tam anlamıyla tek bir mimariye uymamakla birlikte **Katmanlı Mimari (Layered Architecture)** ile **Özellik Tabanlı Organizasyon (Feature-based)** yaklaşımının hibrit kullanımını yansıtmaktadır:

```
┌─────────────────────────────────────────┐
│         SUNUM KATMANI (Screens/Widgets)  │  ← screens/, presentation/, wigets/
├─────────────────────────────────────────┤
│         DURUM YÖNETİMİ (State)          │  ← Provider, BLoC (screens/providers/)
├─────────────────────────────────────────┤
│         SERVİS KATMANI (Services)        │  ← data/services/, services/
├─────────────────────────────────────────┤
│         VERİ KATMANI (Data/Models)       │  ← data/models/, models/
├─────────────────────────────────────────┤
│         ALTYAPI (Infrastructure)         │  ← Firebase, HTTP, Hive, GPS
└─────────────────────────────────────────┘
```

> **Not:** `lib/services/` ve `lib/data/services/` aynı dosyaları barındırmaktadır. Bu, refaktör edilmemiş bir yapısal artıktır.

### Ana Modüller / Bileşenler ve Aralarındaki İlişkiler

```
FirebaseService ──────► FirebaseAuth + Firestore
FCMHttpService ───────► Firebase Firestore + FCM REST API
LocationService ──────► Geolocator (GPS)
MapService ───────────► Overpass API + Nominatim
AnemiaCheckService ───► Camera/Image paketi (pixel analizi) + TFLite modeli

HomeScreen ───────────► LocationService + MapService + FirebaseAuth + Firestore
BloodRequestScreen ───► MapService + FCMHttpService + Firestore
RegisterScreen ───────► AnemiaCheckService + FirebaseAuth + Firestore + FirebaseStorage
LoginScreen ──────────► FirebaseAuth + SharedPreferences
ProfileScreen ────────► Firestore + FirebaseStorage
SettingsScreen ───────► FirebaseService + SharedPreferences
CalendarScreen ───────► Firestore (randevular)
QrCodeScreen ─────────► qr_flutter (bağışçı ID'den QR üretme)
```

### Veri Akışı (Kullanıcı İsteği Baştan Sona)

**Senaryo: Acil Kan Talebi Yanıtlama**

```
1. Kullanıcı FCM bildirimi alır (FCMHttpService → FCM → cihaz)
2. Bildirime tıklar → HomeScreen açılır
3. HomeScreen._loadUrgentRequests() çağrılır
4. Firestore 'blood_requests' koleksiyonuna sorgu gönderilir
   (isActive=true, urgencyLevel='critical', status in ['active', 'partially_fulfilled'])
5. BloodRequest nesneleri oluşturulur
6. LocationService.calculateDistance() ile mesafe hesaplanır
7. _isBloodTypeCompatible() ile kan grubu uyumluluğu kontrol edilir
8. setState() → UI güncellenir → acil kart gösterilir
9. Kullanıcı "Hayat Kurtar" butonuna tıklar → BloodRequestScreen açılır
10. BloodRequestScreen formunu doldurur ve gönderir
11. Firestore 'blood_requests/{id}/respondedDonors' güncellenir
12. FCMHttpService.sendBloodRequestNotifications() hastaneye bildirim gönderir
```

**Senaryo: Kayıt ve Anemi Taraması**

```
1. RegisterScreen açılır → Kullanıcı form bilgilerini girer (TC, şifre, kan grubu, sağlık bilgileri)
2. _wantsHealthCheck=true ise kamera açılır
3. Konjonktiva (göz altı), dudak ve tırnak fotoğrafları çekilir
4. AnemiaCheckService.performCompleteAnalysis() çağrılır
5. Üç görüntü paralel analiz edilir (Future.wait)
6. Pixel bazlı HSV/renk analizi ile hemoglobin tahmini yapılır
7. AnemiaCheckResult.isDonorEligible belirlenir
8. AnemiaResultScreen → sonuç kullanıcıya gösterilir
9. Onay → Firebase Auth ile kullanıcı oluşturulur
10. Kullanıcı profili Firestore 'users' koleksiyonuna yazılır
```

---

## 4. ÖZELLİKLER VE İŞLEVLER

### Uygulamanın Sunduğu Tüm Özellikler

| No | Özellik | Açıklama |
|---|---|---|
| 1 | **Kullanıcı Kaydı ve Girişi** | TC kimlik numarası + şifre ile kayıt; Firebase Auth tabanlı giriş; "beni hatırla" özelliği |
| 2 | **Anemi Ön Taraması** | Kamera ile konjonktiva (göz altı), dudak mukozası ve tırnak yatağı görüntülerinin renk analizi; hemoglobin tahmini |
| 3 | **TFLite Anemi Modeli** | İki adet .tflite dosyası (model_anemia.tflite, anemia_konjuktiva_model.tflite) — makine öğrenmesi tabanlı tespit |
| 4 | **Ana Sayfa Dashboard** | Bağışçı profil kartı, topluluk istatistikleri (gerçek zamanlı), acil kan talepleri, yakındaki hastaneler |
| 5 | **Acil Kan Talepleri** | Firestore'dan kritik taleplerin çekilmesi, kan grubu uyumluluğu renk kodlaması, hastaneyi arama/yol tarifi |
| 6 | **Yakındaki Hastane Haritası** | Overpass API ile 5km (bulunamazsa 10km) yarıçapta hastane arama; mesafeye göre sıralama; Google Maps yol tarifi |
| 7 | **Kan Talebi Oluşturma** | flutter_map üzerinde interaktif harita, hastane seçimi, kan grubu ve aciliyet seviyesi belirleme |
| 8 | **Bağışçı Profili** | İsim, kan grubu, bağış geçmişi, sonraki bağış tarihi, kurtarılan hayat sayısı |
| 9 | **Gamification Sistemi** | Rozet (badge) kazanma (İlk Bağış, Düzenli Bağışçı, 5 Bağış, Kahraman); donor seviyesi (Yeni→Efsane) |
| 10 | **Bağış Takvimi** | Bağış randevusu oluşturma ve takvim görünümü (calendar_date_picker2) |
| 11 | **Bağış Geçmişi** | Geçmiş bağışların listelenmesi ve detayları |
| 12 | **Bağış Durumu Takibi** | 56 günlük bekleme süresi takibi, "HAZIR" veya "X gün kaldı" durumu |
| 13 | **QR Kod Bağışçı Kimliği** | Bağışçı UID'sinden QR kod üretme (kan bankasında hızlı doğrulama için) |
| 14 | **Push Bildirimler** | FCM ile acil kan talebi bildirimi; uyumlu kan grubuna sahip bağışçılara gönderim |
| 15 | **Kan Grubu Uyumluluk Rehberi** | 8 kan grubu için verici/alıcı uyumluluğu tablosu ve görsel |
| 16 | **Biyometrik Giriş** | local_auth paketiyle parmak izi / yüz tanıma desteği |
| 17 | **Gizlilik ve Ayarlar** | Bildirim ayarları, konum ayarları, 2FA, dark mode, veri yedekleme/geri yükleme |
| 18 | **Acil İletişim Kişileri** | Acil durumda aranacak kişilerin yönetimi |
| 19 | **AI Sağlık Asistanı** | Google Gemini API (google_generative_ai) ile sağlık soruları chatbot'u |
| 20 | **KVKK / Gizlilik Politikası** | Markdown dosyalarından render edilen yasal metinler |
| 21 | **Geri Bildirim ve Hata Raporlama** | Kullanıcıdan puanlama ve açıklama alarak Firestore'a gönderme |
| 22 | **Şifre Değiştirme / Sıfırlama** | Firebase Auth ile şifre değiştirme ve "şifremi unuttum" akışı |

### Farklı Kullanıcı Rolleri ve Yetkileri

Uygulamada tanımlı iki ana rol bulunmakla birlikte rol tabanlı yetkilendirme sistemi henüz tam uygulanmamış görünmektedir:

| Rol | Yetkiler |
|---|---|
| **Bağışçı (Donor)** | Profil yönetimi, kan talepleri görme/yanıtlama, takvim, QR kimlik, anemi taraması, bildirim ayarları |
| **Admin / Hastane** | Kan talebi oluşturma (Firestore üzerinden doğrudan veya ayrı admin arayüzü aracılığıyla — bu uygulamada doğrudan ekran yok) |

> **Not:** `isVerified` alanı kan taleplerinde mevcuttur, bu doğrulanmış hastane talebi konseptine işaret eder.

### Önemli İş Mantığı Açıklamaları

1. **56 Günlük Bekleme Kuralı:** Kan bağışçısı son bağışından sonra 56 gün (8 hafta) beklemek zorundadır. `nextEligibleDate` Firestore'dan okunur ve `DateTime.now()` ile karşılaştırılır.

2. **Kan Grubu Uyumluluğu:** `_isBloodTypeCompatible()` fonksiyonu, evrensel bağışçı (0 Rh-) ve diğer uyumluluk kurallarını uygular. Uyumlu taleplerde kırmızı kenarlı kart gösterilir.

3. **Hemoglobin Tahmini:** Konjonktiva, dudak ve tırnak görsellerinden çıkarılan renk skorları şu formülle hemoglobine dönüştürülür:
   `Hgb = 8.0 + (ortalama_skor / 100.0) × 8.0`  (8-16 g/dL arası)
   Bu lineer bir yaklaşımdır; gerçek bir kalibrasyon çalışmasına dayandırılması gerektiği serviste belirtilmiştir.

4. **Gamification Rozet Mantığı:** `totalDonations` sayısına göre otomatik rozet atanır (1=İlk Bağış, 3=Düzenli Bağışçı, 5=5 Bağış, 10=Kahraman).

---

## 5. VERİ MODELİ

### Firestore Koleksiyonları ve Alanları

#### `users/{uid}`

```
users/
  └── {uid}/
        ├── name: String                          — Ad soyad
        ├── email: String                         — E-posta
        ├── phone: String                         — Telefon
        ├── bloodGroup: String                    — Kan grubu (örn. "A Rh+", "0 Rh-")
        ├── isAvailable: Boolean                  — Bağış yapabilir mi
        ├── city: String                          — Şehir (FCM'de filtre için)
        ├── fcmToken: String                      — Push bildirim token'ı
        ├── donationHistory: {
        │     totalDonations: Number
        │     livesSaved: Number
        │     lastDonationDate: Timestamp
        │     nextEligibleDate: Timestamp
        │   }
        ├── gamification: {
        │     badges: Array<String>               — Kazanılan rozetler
        │   }
        └── settings: {
              notificationsEnabled: Boolean
              emergencyNotifications: Boolean
              donationReminders: Boolean
              nearbyRequestNotifications: Boolean
              appointmentReminders: Boolean
              locationEnabled: Boolean
              autoLocationUpdate: Boolean
              twoFactorAuth: Boolean
              biometricLogin: Boolean
              loginNotifications: Boolean
              darkMode: Boolean
              lastUpdated: Timestamp
            }
```

#### `blood_requests/{requestId}`

```
blood_requests/
  └── {requestId}/
        ├── bloodGroup: String                    — İstenen kan grubu
        ├── hospitalName: String
        ├── hospitalId: String
        ├── urgencyLevel: String                  — "critical" | "urgent" | "normal"
        ├── contactNumber: String
        ├── contactPerson: String
        ├── createdAt: Timestamp
        ├── updatedAt: Timestamp
        ├── unitsNeeded: Number
        ├── unitsCollected: Number
        ├── unitsRemaining: Number
        ├── location: GeoPoint                    — Coğrafi koordinat
        ├── address: String
        ├── city: String
        ├── district: String
        ├── status: String                        — "active" | "partially_fulfilled" | "fulfilled" | "closed"
        ├── isActive: Boolean
        ├── isVerified: Boolean
        ├── departmentName: String
        ├── waitingPatients: Number
        └── respondedDonors: Array<{uid, name, bloodGroup, respondedAt}>
```

#### `community_stats/global`

```
community_stats/
  └── global/
        ├── today: {
        │     donations: Number
        │     livesSaved: Number
        │     activeRequests: Number
        │     lastDonorName: String
        │   }
        ├── thisWeek: { donations: Number }
        ├── thisMonth: { donations: Number }
        └── allTime: { totalUsers: Number }
```

#### `notifications/{notificationId}`

```
notifications/
  └── {id}/
        ├── recipientUid: String
        ├── recipientType: "user"
        ├── type: "urgent_request" | ...
        ├── title: String
        ├── body: String
        ├── priority: "critical" | "high" | "normal"
        ├── actionType: "navigate"
        ├── actionData: { screen: String, params: Object }
        ├── relatedEntityType: "blood_request"
        ├── relatedEntityId: String
        └── createdAt: Timestamp
```

#### `feedback/{feedbackId}`

```
feedback/
  └── {id}/
        ├── userId: String
        ├── rating: Number (1-5)
        ├── feedback: String
        ├── timestamp: Timestamp
        └── deviceInfo: { platform, appVersion }
```

#### `bug_reports/{reportId}`

```
bug_reports/
  └── {id}/
        ├── userId: String
        ├── title: String
        ├── description: String
        ├── priority: String
        ├── status: "Açık"
        ├── timestamp: Timestamp
        └── deviceInfo: { platform, appVersion }
```

### Varlıklar Arası İlişkiler

```
User (users/{uid})
  │
  ├── 1:N ──► BloodRequest (blood_requests) — kullanıcı taleplere yanıt verir
  │                                           (respondedDonors dizisinde uid bulunur)
  ├── 1:N ──► Notification (notifications)  — recipientUid ile bağlı
  ├── 1:1 ──► Settings (users/{uid}/settings) — iç içe (embedded)
  └── 1:1 ──► DonationHistory (users/{uid}/donationHistory) — iç içe (embedded)

BloodRequest (blood_requests/{id})
  └── 1:1 ──► CommunityStats (community_stats/global) — stats güncellenir (doğrulanması gerekiyor)

Hospital (Overpass API — dış veri)
  └── Firestore'da hospital koleksiyonu yoktur; gerçek zamanlı Overpass sorgusuyla çekilir.
```

---

## 6. ÖNEMLİ KOD PARÇALARI

### Kritik Fonksiyon / Sınıf / Modüller

---

#### 1. `AnemiaCheckService.performCompleteAnalysis()`
**Dosya:** `lib/data/services/anemia_check_service.dart` (satır 119-168)

Üç farklı vücut bölgesinin (konjonktiva, dudak, tırnak) kamera görüntüsünden alınan renk verilerini paralel analiz ederek hemoglobin düzeyi tahmini yapar ve bağışa uygunluk kararı döndürür. `Future.wait()` kullanarak üç analizi eş zamanlı çalıştırır. Projenin en özgün teknik katkısını oluşturmaktadır.

```dart
// lib/data/services/anemia_check_service.dart:119
Future<AnemiaCheckResult> performCompleteAnalysis({
  required File conjunctivaImage,
  required File lipImage,
  required File nailImage,
  required String gender,
}) async {
  final results = await Future.wait([
    analyzeConjunctiva(conjunctivaImage),
    analyzeLipMucosa(lipImage),
    analyzeNailBed(nailImage),
  ]);
  // Hemoglobin tahmini: Hgb = 8.0 + (avgScore/100) * 8.0
  ...
}
```

---

#### 2. `AnemiaCheckService._analyzeImageColors()`
**Dosya:** `lib/data/services/anemia_check_service.dart` (satır 171-212)

Görüntüdeki her pikselin R/G/B kanallarını okuyarak ortalama renk değerlerini ve HSV dönüşümünü hesaplar. Kırmızılık (redness), pembélik (pinkness), solgunluk (paleness) ve dolaşım skoru (circulation) üretir. Bu skorlar hemoglobin tahminine girdi sağlar.

---

#### 3. `MapService.searchNearbyHospitals()`
**Dosya:** `lib/data/services/map_service.dart` (satır 50+)

Overpass API'ye Overpass QL sorgusu göndererek belirtilen koordinat ve yarıçap içindeki hastaneleri listeler. Yedek mekanizma olarak 5km'de sonuç çıkmazsa 10km'ye genişler. Gerçek zamanlı OpenStreetMap verisini kullanır.

```dart
// lib/services/map_service.dart:63
final query = '''
  [out:json][timeout:25];
  (
    node["amenity"="hospital"](around:$radius,$latitude,$longitude);
    way["amenity"="hospital"](around:$radius,$latitude,$longitude);
    relation["amenity"="hospital"](around:$radius,$latitude,$longitude);
  );
  out body center $limit;
''';
```

---

#### 4. `FCMHttpService.sendBloodRequestNotifications()`
**Dosya:** `lib/data/services/fcm_http_service.dart` (satır 20+)

Yeni bir kan talebi oluşturulduğunda uyumlu kan grubuna sahip, o şehirde yaşayan ve müsait olan bağışçılara push bildirim gönderir. Firestore'da `users` koleksiyonunu filtreler, FCM token'larını toplar ve Firestore `notifications` koleksiyonunu Batch yazma ile günceller.

---

#### 5. `HomeScreen._isBloodTypeCompatible()`
**Dosya:** `lib/screens/home_screen.dart` (satır 588-607)

Türk Kızılay standartlarına dayalı kan grubu uyumluluk kurallarını uygular. O Rh- evrensel bağışçı, diğer gruplar için Rh faktörü ve grup tipi kontrol edilir. Acil talep kartlarında uyumlu talepler kırmızı ile öne çıkarılır.

---

#### 6. `DonorProfileModel.donorLevel` (getter)
**Dosya:** `lib/data/models/donor_profile_model.dart` (satır 119-127)

Bağışçı seviyesini toplam bağış sayısına göre döndürür (Yeni, Başlangıç, Tecrübeli, İleri Seviye, Uzman, Efsane). Gamification sisteminin temelini oluşturur.

---

#### 7. `FirebaseService` (Singleton)
**Dosya:** `lib/services/firebase_service.dart`

Singleton deseninde tasarlanmış merkezi Firebase soyutlama sınıfıdır. Kullanıcı ayarlarını Firestore ve SharedPreferences'ta çift katmanlı olarak yönetir (Firestore önceliklidir). Veri yedekleme/geri yükleme, bildirim tercihleri, 2FA yönetimi ve gerçek zamanlı akış (stream) yöntemleri içerir.

---

#### 8. `RegisterScreen` (Anemi Entegrasyonu)
**Dosya:** `lib/screens/register_screen.dart`

Kayıt sırasında kullanıcı kameradan konjonktiva ve el fotoğrafı çeker. Anemi tarama sonucu bağışa uygunluk kararı olarak kayıt akışına entegre edilir. `CameraType` enum ile ön/arka kamera ve çerçeve rehberi seçimi yapılır.

---

#### 9. `BloodRequestModel.fromFirestore()` / `toFirestore()`
**Dosya:** `lib/data/models/blood_request_model.dart` (satır 51-107)

Firestore `DocumentSnapshot`'ını Dart nesnesine dönüştürür; `GeoPoint` koordinat dönüşümü, `Timestamp`→`DateTime` dönüşümü ve isteğe bağlı (nullable) alanları güvenle işler. `toFirestore()` ile senkronize yazma sağlar.

---

#### 10. `HomeScreen._loadNearbyHospitals()`
**Dosya:** `lib/screens/home_screen.dart` (satır 281-419)

Kullanıcı konumunu alır, Overpass API'den hastane listesi çeker, `calculateDistance()` ile her hastaneye olan mesafeyi hesaplar ve mesafeye göre sıralar. Konum izni reddedildiyse kullanıcıyı uygulama ayarlarına yönlendirir.

---

## 7. KURULUM VE ÇALIŞTIRMA

### Ön Koşullar

1. Flutter SDK (^3.7.0 Dart SDK ile uyumlu)
2. Android Studio veya Xcode (hedef platforma göre)
3. Firebase projesi oluşturulmuş ve `firebase_options.dart` yapılandırılmış olmalı

### Adım Adım Kurulum

```bash
# 1. Depoyu klonla veya proje klasörüne git
cd "C:\Users\Odin\3D Objects\Downloads\Desktop\sifa_donor"

# 2. Bağımlılıkları yükle
flutter pub get

# 3. (Varsa) .env dosyasını oluştur
# Proje flutter_dotenv kullandığından API anahtarları bu dosyada olabilir
# Gerekli anahtarlar: GOOGLE_GENERATIVE_AI_API_KEY (doğrulanması gerekiyor)

# 4. Firebase yapılandırması
# firebase_options.dart dosyası zaten mevcut.
# Kendi Firebase projeniz için: flutterfire configure

# 5. Android için çalıştır
flutter run -d android

# 6. iOS için çalıştır (macOS'ta)
cd ios && pod install && cd ..
flutter run -d ios

# 7. Uygulama simgelerini oluştur (isteğe bağlı)
flutter pub run flutter_launcher_icons
```

### FCM Server Key Yapılandırması

`lib/data/services/fcm_http_service.dart` içinde:
```dart
static const String _fcmServerKey = 'YOUR_FCM_SERVER_KEY_HERE';
```
Bu değerin Firebase Console > Project Settings > Cloud Messaging'den alınarak güvenli bir şekilde (örn. `.env` veya Remote Config üzerinden) yapılandırılması gerekir.

### Google Maps API Key

Android için `android/app/src/main/AndroidManifest.xml` dosyasına Google Maps API anahtarı eklenmelidir.

### Build

```bash
# Android APK
flutter build apk --release

# Android App Bundle (Google Play için)
flutter build appbundle --release

# iOS (macOS'ta)
flutter build ios --release
```

---

## 8. RAPOR İÇİN BÖLÜM ÖNERİLERİ

### (1) Giriş

- Dünyada ve Türkiye'de kan bağışı ihtiyacı ve mevcut eksiklikler (Kızılay istatistikleri)
- Mobil sağlık uygulamalarının (mHealth) tıp sektöründeki artan rolü
- Kan bağışçısı-ihtiyaç sahibi arasındaki bilgi asimetrisinin neden çözülmesi gerektiği
- Projenin amacı: Bağışçıları mobilize etmek, anemi ön taraması ile bağış kalitesini artırmak, acil taleplere hızlı yanıt vermek
- Uygulamanın hedef kitlesi ve kapsamı
- Projenin temel katkısı: Kamera tabanlı non-invaziv anemi taraması + gerçek zamanlı eşleştirme

### (2) Benzer Çalışmalar

- **Blood Donor (Uygulama):** Kan talebi-bağışçı eşleştirme uygulamaları (Türkiye ve dünya örnekleri)
- **AnemoCheck / HemaApp:** Konjonktiva fotoğrafından hemoglobin tahminini konu alan akademik çalışmalar
- **Kan Takip (Kızılay):** Kurumsal kan bağışı takip sistemleri
- **TFLite ile tıbbi görüntü analizi:** Mobil cihazda makine öğrenmesi ile sağlık taraması makaleleri
- **Firebase + Flutter ile sağlık uygulamaları:** Mimari karşılaştırma
- Bu projenin benzerlerinden farkı: Tüm sürecin tek uygulamada (anemi taraması + harita + acil talep + gamification) entegre edilmesi

### (3) Önerilen Yöntem

- Sistemin genel mimarisinin diyagramı (kullanıcı ↔ mobil uygulama ↔ Firebase ↔ harici API'ler)
- Flutter ve Dart dili seçiminin gerekçesi (çapraz platform, tek kod tabanı)
- Firebase'in BaaS olarak tercih edilme gerekçesi (gerçek zamanlı, ölçeklenebilir, auth entegrasyonu)
- Anemi tespit yöntemi: Görüntü renk analizi + TFLite modeli (non-invaziv, ucuz, hızlı)
- Kan grubu uyumluluk algoritması tasarımı
- Push bildirim mimarisi (FCM sunucu HTTP API)
- Overpass API ile açık kaynak harita çözümü kullanımının gerekçesi
- Gamification ile kullanıcı motivasyonu yaklaşımı

### (4) Kullanılan Teknolojiler

- **Flutter 3.x / Dart ^3.7.0:** Çapraz platform mobil geliştirme çerçevesi
- **Firebase Suite:** Cloud Firestore (NoSQL gerçek zamanlı veritabanı), Authentication, Storage, Cloud Messaging (FCM), Crashlytics, Analytics, Remote Config
- **TensorFlow Lite (tflite_flutter ^0.11.0):** Mobil cihazda çalışan anemi tespit modeli
- **Google Generative AI / Gemini (^0.4.3):** Sağlık asistanı chatbot
- **OpenStreetMap / Overpass API:** Açık kaynak harita verisi ile hastane arama
- **Provider + BLoC:** Durum yönetimi mimarileri
- **Hive + SharedPreferences:** Çevrimdışı yerel veri depolama
- **Geolocator + Geocoding:** GPS tabanlı konum servisleri
- **google_maps_flutter + flutter_map:** Çift harita altyapısı
- **camera paketi:** Gerçek zamanlı kamera erişimi (anemi taraması için)
- **qr_flutter:** QR kod bağışçı kimliği

### (5) Bulgular

- **Anemi Tespit Algoritması Sonuçları:** Üç bölgeden (konjonktiva, dudak, tırnak) elde edilen renk skorlarının hemoglobin tahminiyle ilişkisi; geliştirilen lineer modelin formülü ve sınırları
- Kan grubu uyumluluk algoritmasının kod düzeyinde gösterimi (`_isBloodTypeCompatible()`)
- Firestore veri modelinin şeması ve ilişkileri (koleksiyon diyagramı)
- FCM bildirim akışının uçtan uca diyagramı
- Overpass API ile gerçek zamanlı hastane sorgusunun performansı
- Ekran görüntüleri: Giriş, ana sayfa, acil talep kartı, anemi tarama akışı, harita görünümü, QR kimlik
- TFLite modellerinin uygulamaya entegrasyonu (.tflite dosyaları ve tflite_flutter kullanımı)

### (6) Sonuç ve Öneriler

- Projenin hedeflerine ulaşma durumu: Kan bağışçısı-ihtiyaç eşleştirmesi, anemi ön taraması, gamification
- Anemi taramasının kısıtları: Lineer renk modeli klinik doğrulama gerektirmektedir; aydınlatma koşulları ve cilt tonu değişkenliği model doğruluğunu etkileyebilir
- Geliştirme önerileri:
  - Makine öğrenmesi modelini klinik verilerle eğitmek ve kalibre etmek
  - Gerçek hastane entegrasyonu (şu an hastaneler sabit değil, Overpass API ile çekiliyor)
  - Rol tabanlı yetkilendirme sistemi (hastane yönetici paneli)
  - `lib/services/` ile `lib/data/services/` kod tekrarının giderilmesi
  - Offline önbellekleme için Hive'ın etkin kullanıma alınması
  - FCM Server Key güvenliği (ortam değişkenine taşıma)
  - Kapsamlı test altyapısı (unit test, widget test, integration test)
- Sosyal etki değerlendirmesi: Zamanında bildirilen her acil talep hayat kurtarma potansiyeli taşır
- Gelecek çalışmalar: Wearable entegrasyonu, kan tahlil sonuçlarının otomatik içe aktarımı, çok dilli destek

---

*Bu analiz, projenin kaynak kodlarının doğrudan incelenmesine dayanmaktadır. "Doğrulanması gerekiyor" notlarıyla işaretlenmiş maddeler çalışma zamanı davranışına veya yapılandırma dosyalarına dayandığından çalıştırarak teyit edilmelidir.*
