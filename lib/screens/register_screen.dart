import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sifa_donor/screens/anemia_result_screens.dart';
import 'login_screen.dart';
import 'package:sifa_donor/data/services/anemia_check_service.dart';
import 'anemia_result_screens.dart';

// Firebase imports
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

// Kamera tipi enum'ı
enum CameraType {
  face, // Yüz için ön kamera + daire rehber
  hand, // El için arka kamera + el şablonu
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Kan bağışı formu için yeni controller'lar
  final _tcController = TextEditingController();
  final _birthDateController = TextEditingController();
  final _addressController = TextEditingController();
  final _emergencyContactController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _isPasswordObscured = true;
  bool _isConfirmPasswordObscured = true;
  bool _isLoading = false;
  bool _isAnalyzing = false;
  bool _agreedToTerms = false;
  bool _wantsHealthCheck = true;

  String? _nameError;
  String? _phoneError;
  String? _passwordError;
  String? _confirmPasswordError;
  String? _tcError;
  String? _birthDateError;
  String? _addressError;
  String? _weightError;
  String? _heightError;

  String? _selectedBloodGroup;
  String? _selectedGender;
  DateTime? _selectedBirthDate;

  // Kan bağışına özgü değişkenler
  bool _hasChronicDisease = false;
  bool _takesRegularMedicine = false;
  bool _hasAllergy = false;
  bool _hasPreviousDonation = false;
  bool _isPregnant = false;
  bool _hasRecentSurgery = false;
  bool _hasRecentTravel = false;
  String? _lastDonationDate;
  List<String> _selectedChronicDiseases = [];
  List<String> _selectedMedicines = [];
  List<String> _selectedAllergies = [];
  String? _additionalNotes;

  // Health check sonuçları
  AnemiaCheckResult? _healthCheckResult;
  List<File> _healthCheckImages = [];

  final List<String> _bloodGroups = [
    'A Rh+',
    'A Rh-',
    'B Rh+',
    'B Rh-',
    'AB Rh+',
    'AB Rh-',
    '0 Rh+',
    '0 Rh-',
  ];

  final List<String> _commonDiseases = [
    'Diyabet',
    'Hipertansiyon',
    'Kalp hastalığı',
    'Astım',
    'Epilepsi',
    'Böbrek hastalığı',
    'Karaciğer hastalığı',
    'Tiroid hastalığı',
    'Diğer',
  ];

  final List<String> _commonMedicines = [
    'Aspirin',
    'Antibiyotik',
    'Antidepresan',
    'Kan basıncı ilacı',
    'Diyabet ilacı',
    'Tiroid ilacı',
    'Ağrı kesici',
    'Vitamin',
    'Diğer',
  ];

  final List<String> _commonAllergies = [
    'İlaç alerjisi',
    'Gıda alerjisi',
    'Polen alerjisi',
    'Hayvan alerjisi',
    'Toz alerjisi',
    'Diğer',
  ];

  final AnemiaCheckService _anemiaService = AnemiaCheckService();

  // Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startAnimations();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.3, 1.0, curve: Curves.easeOutBack),
      ),
    );
  }

  void _startAnimations() {
    _animationController.forward();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _tcController.dispose();
    _birthDateController.dispose();
    _addressController.dispose();
    _emergencyContactController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  // Firebase ile görsel yükleme
  Future<List<String>> _uploadHealthCheckImages(String userId) async {
    List<String> imageUrls = [];

    try {
      for (int i = 0; i < _healthCheckImages.length; i++) {
        final File image = _healthCheckImages[i];
        final String fileName =
            'health_check_${DateTime.now().millisecondsSinceEpoch}_$i.jpg';

        // YENİ: Kullanıcı ID'sine özel klasör yapısı
        final Reference ref = _storage
            .ref()
            .child('users')
            .child(userId)
            .child('health_checks')
            .child(fileName);

        final UploadTask uploadTask = ref.putFile(image);
        final TaskSnapshot snapshot = await uploadTask;
        final String downloadUrl = await snapshot.ref.getDownloadURL();

        imageUrls.add(downloadUrl);
      }
    } catch (e) {
      print('Görsel yükleme hatası: $e');
      // Hata durumunda boş liste döndür, kayıt işlemini engelleme
    }

    return imageUrls;
  }

  // 🔥 YENİ: Şehir çıkarma fonksiyonu (geliştirilmiş)
  String _extractCityFromAddress(String address) {
    if (address.isEmpty) return '';

    // Türkiye şehirlerini kontrol et (basit yaklaşım)
    List<String> turkishCities = [
      'Adana',
      'Adıyaman',
      'Afyonkarahisar',
      'Ağrı',
      'Aksaray',
      'Amasya',
      'Ankara',
      'Antalya',
      'Ardahan',
      'Artvin',
      'Aydın',
      'Balıkesir',
      'Bartın',
      'Batman',
      'Bayburt',
      'Bilecik',
      'Bingöl',
      'Bitlis',
      'Bolu',
      'Burdur',
      'Bursa',
      'Çanakkale',
      'Çankırı',
      'Çorum',
      'Denizli',
      'Diyarbakır',
      'Düzce',
      'Edirne',
      'Elazığ',
      'Erzincan',
      'Erzurum',
      'Eskişehir',
      'Gaziantep',
      'Giresun',
      'Gümüşhane',
      'Hakkâri',
      'Hatay',
      'Iğdır',
      'Isparta',
      'İstanbul',
      'İzmir',
      'Kahramanmaraş',
      'Karabük',
      'Karaman',
      'Kars',
      'Kastamonu',
      'Kayseri',
      'Kırıkkale',
      'Kırklareli',
      'Kırşehir',
      'Kilis',
      'Kocaeli',
      'Konya',
      'Kütahya',
      'Malatya',
      'Manisa',
      'Mardin',
      'Mersin',
      'Muğla',
      'Muş',
      'Nevşehir',
      'Niğde',
      'Ordu',
      'Osmaniye',
      'Rize',
      'Sakarya',
      'Samsun',
      'Siirt',
      'Sinop',
      'Sivas',
      'Şanlıurfa',
      'Şırnak',
      'Tekirdağ',
      'Tokat',
      'Trabzon',
      'Tunceli',
      'Uşak',
      'Van',
      'Yalova',
      'Yozgat',
      'Zonguldak',
    ];

    String addressUpper = address.toUpperCase();
    for (String city in turkishCities) {
      if (addressUpper.contains(city.toUpperCase())) {
        return city;
      }
    }

    // Bulunamazsa virgülden sonraki son kısmı al
    List<String> parts = address.split(',');
    return parts.isNotEmpty ? parts.last.trim() : '';
  }

  // 🔥 YENİ: Sonraki uygun bağış tarihi hesaplama
  DateTime? _calculateNextEligibleDate() {
    if (!_hasPreviousDonation || _lastDonationDate == null) {
      return null; // Hiç bağış yapmamışsa null
    }

    // Son bağış tarihine göre hesaplama yap
    DateTime now = DateTime.now();
    switch (_lastDonationDate) {
      case '1 aydan az':
        return now.add(const Duration(days: 56)); // 8 hafta sonra
      case '1-3 ay önce':
        return now.add(const Duration(days: 30)); // 1 ay sonra
      case '3-6 ay önce':
        return now; // Şimdi bağış yapabilir
      case '6 aydan fazla':
      case '1 yıldan fazla':
        return now; // Şimdi bağış yapabilir
      default:
        return null;
    }
  }

  // 🔥 YENİ SCHEMA: Firestore'a kullanıcı kaydetme
  Future<void> _saveUserToFirestore(User user) async {
    try {
      // Sağlık kontrol görsellerini yükle
      List<String> healthCheckImageUrls = [];
      if (_healthCheckImages.isNotEmpty) {
        healthCheckImageUrls = await _uploadHealthCheckImages(user.uid);
      }

      // Şehir bilgisini çıkar
      String city = _extractCityFromAddress(_addressController.text.trim());

      // Sonraki uygun bağış tarihi
      DateTime? nextEligibleDate = _calculateNextEligibleDate();

      // 🔥 YENİ KOLEKSIYON YAPISI: users
      Map<String, dynamic> userData = {
        // === KİMLİK BİLGİLERİ ===
        'uid': user.uid,
        'email': user.email, // TC@sifa.com formatı
        'tcNumber': _tcController.text.trim(),
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim().replaceAll(
          RegExp(r'[^\d+]'),
          '',
        ), // Sadece rakam ve +
        'birthDate':
            _selectedBirthDate != null
                ? Timestamp.fromDate(_selectedBirthDate!)
                : null,
        'gender': _selectedGender, // "male" | "female"
        'bloodGroup': _selectedBloodGroup, // "A Rh+", "B Rh-", vb.
        'weight': double.tryParse(_weightController.text.trim()) ?? 0,
        'height': double.tryParse(_heightController.text.trim()) ?? 0,
        'address': _addressController.text.trim(),
        'city': city, // Otomatik çıkarılan şehir
        'emergencyContact': _emergencyContactController.text.trim(),

        // === SAĞLIK BİLGİLERİ (healthInfo object) ===
        'healthInfo': {
          'hasChronicDisease': _hasChronicDisease,
          'chronicDiseases': _selectedChronicDiseases,
          'takesRegularMedicine': _takesRegularMedicine,
          'medicines': _selectedMedicines,
          'hasAllergy': _hasAllergy,
          'allergies': _selectedAllergies,
          'isPregnant': _isPregnant,
          'hasRecentSurgery': _hasRecentSurgery,
          'hasRecentTravel': _hasRecentTravel,
          'additionalNotes': _additionalNotes ?? '',
        },

        // === BAĞIŞ GEÇMİŞİ (donationHistory object) ===
        'donationHistory': {
          'totalDonations': 0,
          'lastDonationDate': null,
          'nextEligibleDate':
              nextEligibleDate != null
                  ? Timestamp.fromDate(nextEligibleDate)
                  : null,
          'hasPreviousDonation': _hasPreviousDonation,
          'livesSaved': 0, // totalDonations * 3 olacak
        },

        // === SAĞLIK KONTROL SONUÇLARI (AI) (healthCheck object) ===
        'healthCheck': {
          'performed': _wantsHealthCheck && _healthCheckResult != null,
          'date':
              _wantsHealthCheck && _healthCheckResult != null
                  ? FieldValue.serverTimestamp()
                  : null,
          'imageUrls': healthCheckImageUrls,
          'result':
              _healthCheckResult != null
                  ? {
                    'isDonorEligible': _healthCheckResult!.isDonorEligible,
                    'anemiaRisk': 'unknown', // AnemiaCheckResult'tan gelecek
                    'confidence': 0.0, // AnemiaCheckResult'tan gelecek
                    'recommendations': [], // AnemiaCheckResult'tan gelecek
                  }
                  : null,
        },

        // === HESAP DURUMU ===
        'accountStatus':
            'pending_verification', // "pending_verification" | "verified" | "active" | "suspended"
        'isActive': true,
        'isAvailable': true, // Bağış için müsait mi?
        // === GAMİFİCATION ===
        'gamification': {'level': 1, 'xp': 0, 'achievements': [], 'badges': []},

        // === SİSTEM BİLGİLERİ ===
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'lastLoginAt': FieldValue.serverTimestamp(),

        // === PREFERENCES ===
        'preferences': {
          'notifications': true,
          'emailAlerts': true,
          'darkMode': false,
          'language': 'tr',
        },
      };

      // 🔥 Kullanıcı verisini Firestore'a kaydet
      await _firestore.collection('users').doc(user.uid).set(userData);

      print('✅ Kullanıcı başarıyla Firestore\'a kaydedildi: ${user.uid}');
      print('📧 Email: ${user.email}');
      print('🩸 Kan Grubu: $_selectedBloodGroup');
      print('📍 Şehir: $city');
    } catch (e) {
      print('❌ Firestore kayıt hatası: $e');
      rethrow;
    }
  }

  // Firebase Authentication ile kayıt
  Future<void> _registerWithFirebase() async {
    try {
      setState(() {
        _isLoading = true;
      });

      // Email oluştur (TC numarası + domain)
      String email = '${_tcController.text.trim()}@sifa.com';
      String password = _passwordController.text.trim();

      // 🔥 Firebase Auth ile kullanıcı oluştur
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      User? user = userCredential.user;
      if (user != null) {
        // Display name'i ayarla
        await user.updateDisplayName(_nameController.text.trim());

        // 🔥 Kullanıcıyı Firestore'a kaydet
        await _saveUserToFirestore(user);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Hesabınız başarıyla oluşturuldu! ŞİFA ailesine hoş geldiniz.',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.green.shade600,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              margin: const EdgeInsets.all(16),
              duration: const Duration(seconds: 4),
            ),
          );

          // ⏰ Başarılı kayıttan sonra login ekranına yönlendir
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) {
              Navigator.pushReplacement(
                context,
                PageRouteBuilder(
                  pageBuilder:
                      (context, animation, secondaryAnimation) =>
                          const LoginScreen(),
                  transitionsBuilder: (
                    context,
                    animation,
                    secondaryAnimation,
                    child,
                  ) {
                    return FadeTransition(opacity: animation, child: child);
                  },
                  transitionDuration: const Duration(milliseconds: 500),
                ),
              );
            }
          });
        }
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Kayıt sırasında bir hata oluştu';

      switch (e.code) {
        case 'weak-password':
          errorMessage =
              'Parola çok zayıf. Lütfen daha güçlü bir parola seçin.';
          break;
        case 'email-already-in-use':
          errorMessage = 'Bu TC kimlik numarası ile zaten bir hesap mevcut.';
          break;
        case 'invalid-email':
          errorMessage = 'Geçersiz email formatı.';
          break;
        case 'operation-not-allowed':
          errorMessage = 'Bu işlem şu anda mümkün değil.';
          break;
        case 'network-request-failed':
          errorMessage = 'İnternet bağlantınızı kontrol edin.';
          break;
        default:
          errorMessage = 'Kayıt sırasında bir hata oluştu: ${e.message}';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Beklenmeyen hata: $e'),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Validation methods (aynı kalıyor)
  String? _validateName(String? value) {
    if (value == null || value.isEmpty) {
      return 'İsim soyisim gerekli';
    }
    if (value.trim().split(' ').length < 2) {
      return 'Lütfen isim ve soyisim girin';
    }
    if (value.length < 3) {
      return 'En az 3 karakter giriniz';
    }
    return null;
  }

  String? _validateTC(String? value) {
    if (value == null || value.isEmpty) {
      return 'TC Kimlik No gerekli';
    }
    if (value.length != 11) {
      return 'TC Kimlik No 11 haneli olmalı';
    }
    if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
      return 'TC Kimlik No sadece rakam içermeli';
    }
    return null;
  }

  String? _validateBirthDate(String? value) {
    if (value == null || value.isEmpty) {
      return 'Doğum tarihi gerekli';
    }
    if (_selectedBirthDate == null) {
      return 'Geçerli bir doğum tarihi seçin';
    }

    final age = DateTime.now().difference(_selectedBirthDate!).inDays ~/ 365;
    if (age < 18) {
      return 'Kan bağışı için en az 18 yaşında olmalısınız';
    }
    if (age > 65) {
      return 'Kan bağışı için 65 yaşından küçük olmalısınız';
    }
    return null;
  }

  String? _validateAddress(String? value) {
    if (value == null || value.isEmpty) {
      return 'Adres bilgisi gerekli';
    }
    if (value.length < 10) {
      return 'Lütfen detaylı adres bilgisi girin';
    }
    return null;
  }

  String? _validateWeight(String? value) {
    if (value == null || value.isEmpty) {
      return 'Kilo bilgisi gerekli';
    }
    final weight = double.tryParse(value);
    if (weight == null) {
      return 'Geçerli bir kilo değeri girin';
    }
    if (weight < 50) {
      return 'Kan bağışı için en az 50 kg olmalısınız';
    }
    if (weight > 200) {
      return 'Lütfen geçerli bir kilo değeri girin';
    }
    return null;
  }

  String? _validateHeight(String? value) {
    if (value == null || value.isEmpty) {
      return 'Boy bilgisi gerekli';
    }
    final height = double.tryParse(value);
    if (height == null) {
      return 'Geçerli bir boy değeri girin';
    }
    if (height < 140) {
      return 'Lütfen geçerli bir boy değeri girin';
    }
    if (height > 250) {
      return 'Lütfen geçerli bir boy değeri girin';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return 'Telefon numarası gerekli';
    }

    String cleanPhone = value.replaceAll(RegExp(r'[^\d]'), '');

    if (cleanPhone.startsWith('90')) {
      cleanPhone = cleanPhone.substring(2);
    }

    if (cleanPhone.startsWith('0')) {
      cleanPhone = cleanPhone.substring(1);
    }

    if (cleanPhone.length != 10) {
      return 'Telefon numarası 10 haneli olmalı';
    }

    if (!cleanPhone.startsWith('5')) {
      return 'Geçerli bir cep telefonu numarası girin';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Parola gerekli';
    }
    if (value.length < 6) {
      return 'Parola en az 6 karakter olmalı';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Parola onayı gerekli';
    }

    if (value != _passwordController.text) {
      return 'Parolalar eşleşmiyor';
    }

    return null;
  }

  String _formatPhone(String value) {
    String cleanPhone = value.replaceAll(RegExp(r'[^\d]'), '');

    if (cleanPhone.isEmpty) return '';

    if (!cleanPhone.startsWith('90') && cleanPhone.length <= 10) {
      if (cleanPhone.startsWith('0')) {
        cleanPhone = '90${cleanPhone.substring(1)}';
      } else {
        cleanPhone = '90$cleanPhone';
      }
    }

    if (cleanPhone.length >= 12) {
      return '+${cleanPhone.substring(0, 2)} ${cleanPhone.substring(2, 5)} ${cleanPhone.substring(5, 8)} ${cleanPhone.substring(8, 10)} ${cleanPhone.substring(10, 12)}';
    } else if (cleanPhone.length >= 10) {
      return '+${cleanPhone.substring(0, 2)} ${cleanPhone.substring(2, 5)} ${cleanPhone.substring(5, 8)} ${cleanPhone.substring(8, 10)} ${cleanPhone.substring(10)}';
    } else if (cleanPhone.length >= 8) {
      return '+${cleanPhone.substring(0, 2)} ${cleanPhone.substring(2, 5)} ${cleanPhone.substring(5, 8)} ${cleanPhone.substring(8)}';
    } else if (cleanPhone.length >= 5) {
      return '+${cleanPhone.substring(0, 2)} ${cleanPhone.substring(2, 5)} ${cleanPhone.substring(5)}';
    } else if (cleanPhone.length >= 2) {
      return '+${cleanPhone.substring(0, 2)} ${cleanPhone.substring(2)}';
    } else {
      return '+$cleanPhone';
    }
  }

  Future<void> _selectBirthDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 25)),
      firstDate: DateTime.now().subtract(const Duration(days: 365 * 80)),
      lastDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Colors.red.shade600,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedBirthDate) {
      setState(() {
        _selectedBirthDate = picked;
        _birthDateController.text =
            "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
        _birthDateError = _validateBirthDate(_birthDateController.text);
      });
    }
  }

  Future<void> _startAnemiaCheck() async {
    if (!_validateFormBeforeHealthCheck()) return;

    try {
      setState(() {
        _isAnalyzing = true;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('1/3 - Konjonktiva kontrolü başlatılıyor...'),
            backgroundColor: Colors.blue.shade600,
            duration: const Duration(seconds: 2),
          ),
        );
      }

      final conjunctivaImage = await showCameraCaptureDialog(
        context: context,
        title: 'Konjonktiva Kontrolü (1/3)',
        instruction:
            'Yüzünüzü yeşil çerçeveye hizalayın ve alt göz kapağınızı hafifçe aşağı çekerek fotoğraf çekin.',
        icon: Icons.visibility,
        cameraType: CameraType.face,
      );

      if (conjunctivaImage == null) {
        setState(() {
          _isAnalyzing = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Konjonktiva kontrolü iptal edildi'),
              backgroundColor: Colors.orange.shade600,
            ),
          );
        }
        return;
      }

      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('2/3 - Dudak mukozası kontrolüne geçiliyor...'),
            backgroundColor: Colors.blue.shade600,
            duration: const Duration(seconds: 2),
          ),
        );
      }

      final lipImage = await showCameraCaptureDialog(
        context: context,
        title: 'Dudak Mukozası Kontrolü (2/3)',
        instruction:
            'Alt dudağınızı hafifçe aşağıya çekerek iç kısmını görünür hale getirin ve fotoğraf çekin.',
        icon: Icons.face,
        cameraType: CameraType.face,
      );

      if (lipImage == null) {
        setState(() {
          _isAnalyzing = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Dudak mukozası kontrolü iptal edildi'),
              backgroundColor: Colors.orange.shade600,
            ),
          );
        }
        return;
      }

      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('3/3 - Tırnak kontrolüne geçiliyor...'),
            backgroundColor: Colors.blue.shade600,
            duration: const Duration(seconds: 2),
          ),
        );
      }

      final nailImage = await showCameraCaptureDialog(
        context: context,
        title: 'AnemoCheck - Tırnak Kontrolü (3/3)',
        instruction:
            'Parmağınızı el şablonuna hizalayın ve tırnak yatağınızın net görüneceği şekilde fotoğraf çekin.',
        icon: Icons.fingerprint,
        cameraType: CameraType.hand,
      );

      if (nailImage == null) {
        setState(() {
          _isAnalyzing = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Tırnak kontrolü iptal edildi'),
              backgroundColor: Colors.orange.shade600,
            ),
          );
        }
        return;
      }

      if (mounted) {
        _showAnalysisProgress();
      }

      // Sağlık kontrol görsellerini sakla
      _healthCheckImages = [conjunctivaImage, lipImage, nailImage];

      final result = await _anemiaService.performCompleteAnalysis(
        conjunctivaImage: conjunctivaImage,
        lipImage: lipImage,
        nailImage: nailImage,
        gender: _selectedGender ?? 'male',
      );

      // Sonucu sakla
      _healthCheckResult = result;

      if (mounted && Navigator.canPop(context)) {
        Navigator.of(context).pop();
      }

      if (mounted) {
        await _showHealthCheckResult(result);
      }
    } catch (e) {
      if (mounted && Navigator.canPop(context)) {
        Navigator.of(context).pop();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Analiz başarısız: $e'),
            backgroundColor: Colors.red.shade600,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }

  Future<void> _showHealthCheckResult(AnemiaCheckResult result) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(
                  result.isDonorEligible ? Icons.check_circle : Icons.warning,
                  color:
                      result.isDonorEligible
                          ? Colors.green
                          : Colors.red.shade600,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    result.isDonorEligible
                        ? 'Sağlık Kontrolü Başarılı'
                        : 'Sağlık Kontrolü Uyarısı',
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color:
                        result.isDonorEligible
                            ? Colors.green.shade50
                            : Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color:
                          result.isDonorEligible
                              ? Colors.green.shade200
                              : Colors.orange.shade200,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        result.isDonorEligible
                            ? Icons.check_circle
                            : Icons.info,
                        color:
                            result.isDonorEligible
                                ? Colors.green.shade600
                                : Colors.orange.shade600,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          result.isDonorEligible
                              ? 'Kan vermeye uygun görünüyorsunuz'
                              : 'Kan vermeden önce sağlık kontrolü yaptırmanız önerilir',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color:
                                result.isDonorEligible
                                    ? Colors.green.shade700
                                    : Colors.orange.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  result.isDonorEligible
                      ? 'Sağlık değerleriniz normal aralıkta görünmektedir.'
                      : 'Analiz sonuçlarınız dikkat gerektiriyor.',
                  style: const TextStyle(fontSize: 14),
                ),
                if (!result.isDonorEligible) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Text(
                      'Kayıt işleminizi tamamlayabilirsiniz, ancak kan bağışı yapmadan önce mutlaka sağlık kontrolü yaptırın.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.red.shade800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              if (!result.isDonorEligible)
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (context) => AnemiaResultScreen(result: result),
                      ),
                    );
                  },
                  child: const Text('Detaylı Sonuç'),
                ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _proceedWithRegistration();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade600,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Kayıt İşlemine Devam Et'),
              ),
            ],
          ),
    );
  }

  void _showAnalysisProgress() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Colors.red.shade600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Görüntüler analiz ediliyor...',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Bu işlem birkaç saniye sürebilir',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  bool _validateFormBeforeHealthCheck() {
    setState(() {
      _nameError = _validateName(_nameController.text);
      _phoneError = _validatePhone(_phoneController.text);
      _passwordError = _validatePassword(_passwordController.text);
      _confirmPasswordError = _validateConfirmPassword(
        _confirmPasswordController.text,
      );
      _tcError = _validateTC(_tcController.text);
      _birthDateError = _validateBirthDate(_birthDateController.text);
      _addressError = _validateAddress(_addressController.text);
      _weightError = _validateWeight(_weightController.text);
      _heightError = _validateHeight(_heightController.text);
    });

    if (_nameError != null ||
        _phoneError != null ||
        _passwordError != null ||
        _confirmPasswordError != null ||
        _tcError != null ||
        _birthDateError != null ||
        _addressError != null ||
        _weightError != null ||
        _heightError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Lütfen önce form alanlarını doğru şekilde doldurun',
          ),
          backgroundColor: Colors.red.shade600,
        ),
      );
      return false;
    }

    if (_selectedBloodGroup == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Lütfen kan grubunuzu seçin'),
          backgroundColor: Colors.red.shade600,
        ),
      );
      return false;
    }

    if (_selectedGender == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Lütfen cinsiyetinizi seçin'),
          backgroundColor: Colors.red.shade600,
        ),
      );
      return false;
    }

    return true;
  }

  Future<void> _proceedWithRegistration() async {
    // Firebase ile kayıt işlemini başlat
    await _registerWithFirebase();
  }

  Future<void> _register() async {
    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Lütfen kullanım koşullarını kabul edin'),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      return;
    }

    if (_wantsHealthCheck) {
      await _startAnemiaCheck();
    } else {
      if (_validateFormBeforeHealthCheck()) {
        await _proceedWithRegistration();
      }
    }
  }

  void _showSecurityTerms() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.security, color: Colors.red.shade600, size: 24),
                const SizedBox(width: 8),
                Text(
                  'Güvenlik Koşulları',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.red.shade600,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: MediaQuery.of(context).size.width * 0.9,
              height: MediaQuery.of(context).size.height * 0.6,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Text(
                        'Kan Bağışı Güvenlik Koşulları ve Uygunluk Kriterleri',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildSecuritySection('Yaş ve Fiziksel Koşullar', [
                      '• 18-65 yaş aralığında olmalısınız',
                      '• Minimum 50 kg ağırlığında olmalısınız',
                      '• Genel sağlık durumunuz iyi olmalı',
                      '• Vital bulgularınız normal aralıklarda olmalı',
                    ]),
                    _buildSecuritySection('Bağış Aralıkları', [
                      '• Son 56 gün (8 hafta) içinde tam kan bağışı yapmamış olmalısınız',
                      '• Son 2 hafta içinde aşı olmamış olmalısınız',
                      '• Son 48 saat içinde aspirin kullanmamış olmalısınız',
                    ]),
                    _buildSecuritySection('Sağlık Durumu', [
                      '• Aktif enfeksiyon bulgusu olmamalı',
                      '• Ateş, grip, soğuk algınlığı belirtisi olmamalı',
                      '• Kronik hastalıklarınız kontrol altında olmalı',
                      '• Hemoglobin değeriniz yeterli seviyede olmalı',
                    ]),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.shade600,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Anladım',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
    );
  }

  void _showPrivacyPolicy() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.privacy_tip, color: Colors.red.shade600, size: 24),
                const SizedBox(width: 8),
                Text(
                  'Gizlilik Politikası',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.red.shade600,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: MediaQuery.of(context).size.width * 0.9,
              height: MediaQuery.of(context).size.height * 0.6,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Text(
                        'Kişisel Verilerin Korunması ve İşlenmesi Politikası',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildPrivacySection('Toplanan Veriler', [
                      '• Kimlik bilgileri (ad, soyad, TC kimlik no)',
                      '• İletişim bilgileri (telefon, adres, e-posta)',
                      '• Sağlık bilgileri (kan grubu, sağlık durumu)',
                      '• Bağış geçmişi ve tarihçesi',
                      '• Yapay zeka analiz sonuçları (opsiyonel)',
                    ]),
                    _buildPrivacySection('Veri Güvenliği', [
                      '• 256-bit SSL şifreleme teknolojisi',
                      '• Güvenli sunucu altyapısı',
                      '• Erişim kontrolü ve yetkilendirme',
                      '• Düzenli güvenlik denetimleri',
                      '• Yedekleme ve kurtarma sistemleri',
                    ]),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.shade600,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Anladım',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
    );
  }

  Widget _buildSecuritySection(String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade800,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children:
                items
                    .map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          item,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade700,
                            height: 1.4,
                          ),
                        ),
                      ),
                    )
                    .toList(),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildPrivacySection(String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade800,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children:
                items
                    .map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          item,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade700,
                            height: 1.4,
                          ),
                        ),
                      ),
                    )
                    .toList(),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  void _showHealthWarning(String title, String message) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Row(
              children: [
                Icon(
                  Icons.warning_amber,
                  color: Colors.orange.shade600,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.orange.shade600,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
            content: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Text(
                message,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.orange.shade800,
                  height: 1.4,
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade600,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Anladım',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
    );
  }

  void _showCriticalMedicineWarning(String medicine) {
    String specificMessage = '';
    switch (medicine) {
      case 'Antibiyotik':
        specificMessage =
            'Antibiyotik kullanımı bitişinden sonra en az 7 gün beklemeniz gerekir.';
        break;
      case 'Antidepresan':
        specificMessage =
            'Antidepresan kullanımı kan bağışını etkileyebilir. Doktor onayı gereklidir.';
        break;
      case 'Kan basıncı ilacı':
        specificMessage =
            'Kan basıncı ilaçları genellikle kan bağışına engel olmaz, ancak doktor kontrolü önerilir.';
        break;
      case 'Diyabet ilacı':
        specificMessage =
            'Diyabet kontrol altında ise bağış yapılabilir, ancak mutlaka doktor onayı alın.';
        break;
      case 'Tiroid ilacı':
        specificMessage =
            'Tiroid fonksiyonları normal seviyede ise bağış yapılabilir.';
        break;
    }

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.medication, color: Colors.red.shade600, size: 24),
                const SizedBox(width: 8),
                Text(
                  '$medicine Uyarısı',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.red.shade600,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            content: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Text(
                '$specificMessage\n\nKan bağışı yapmadan önce mutlaka doktorunuza danışmanız önerilir.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.red.shade800,
                  height: 1.4,
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.shade600,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Anladım',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: Colors.grey.shade700),
          onPressed: () => Navigator.pop(context),
        ),
        title: Image.asset(
          'lib/assets/images/logo.png',
          height: 75,
          fit: BoxFit.contain,
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kan Bağışçısı Ol',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Hayat kurtaran bağış ağımıza katılın. Lütfen tüm bilgileri eksiksiz doldurun.',
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.grey.shade600,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                SlideTransition(
                  position: _slideAnimation,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // KİŞİSEL BİLGİLER BÖLÜMÜ
                      _buildSectionHeader('Kişisel Bilgiler', Icons.person),

                      TextFormField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        onChanged: (value) {
                          setState(() {
                            _nameError = _validateName(value);
                          });
                        },
                        decoration: _buildInputDecoration(
                          labelText: 'İsim Soyisim',
                          hintText: 'Adınızı ve soyadınızı girin',
                          prefixIcon: Icons.person_rounded,
                          errorText: _nameError,
                        ),
                        validator: _validateName,
                      ),

                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _tcController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(11),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _tcError = _validateTC(value);
                          });
                        },
                        decoration: _buildInputDecoration(
                          labelText: 'TC Kimlik Numarası',
                          hintText: 'TC Kimlik numaranızı girin',
                          prefixIcon: Icons.credit_card,
                          errorText: _tcError,
                        ),
                        validator: _validateTC,
                      ),

                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _birthDateController,
                        readOnly: true,
                        onTap: _selectBirthDate,
                        decoration: _buildInputDecoration(
                          labelText: 'Doğum Tarihi',
                          hintText: 'Doğum tarihinizi seçin',
                          prefixIcon: Icons.calendar_today,
                          errorText: _birthDateError,
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.calendar_month),
                            onPressed: _selectBirthDate,
                          ),
                        ),
                        validator: _validateBirthDate,
                      ),

                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(16),
                                color: Colors.grey.shade50,
                              ),
                              child: DropdownButtonFormField<String>(
                                value: _selectedGender,
                                decoration: const InputDecoration(
                                  labelText: 'Cinsiyet',
                                  prefixIcon: Icon(
                                    Icons.person_outline,
                                    color: Colors.red,
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 18,
                                  ),
                                ),
                                hint: const Text('Cinsiyet'),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'male',
                                    child: Text('Erkek'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'female',
                                    child: Text('Kadın'),
                                  ),
                                ],
                                onChanged: (String? newValue) {
                                  setState(() {
                                    _selectedGender = newValue;
                                  });
                                },
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(16),
                                color: Colors.grey.shade50,
                              ),
                              child: DropdownButtonFormField<String>(
                                value: _selectedBloodGroup,
                                decoration: const InputDecoration(
                                  labelText: 'Kan Grubu',
                                  prefixIcon: Icon(
                                    Icons.bloodtype_rounded,
                                    color: Colors.red,
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 18,
                                  ),
                                ),
                                hint: const Text('Kan grubu'),
                                items:
                                    _bloodGroups.map((String bloodGroup) {
                                      return DropdownMenuItem<String>(
                                        value: bloodGroup,
                                        child: Text(bloodGroup),
                                      );
                                    }).toList(),
                                onChanged: (String? newValue) {
                                  setState(() {
                                    _selectedBloodGroup = newValue;
                                  });
                                },
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _weightController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.]'),
                                ),
                              ],
                              onChanged: (value) {
                                setState(() {
                                  _weightError = _validateWeight(value);
                                });
                              },
                              decoration: _buildInputDecoration(
                                labelText: 'Kilo (kg)',
                                hintText: '70',
                                prefixIcon: Icons.monitor_weight,
                                errorText: _weightError,
                              ),
                              validator: _validateWeight,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _heightController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.]'),
                                ),
                              ],
                              onChanged: (value) {
                                setState(() {
                                  _heightError = _validateHeight(value);
                                });
                              },
                              decoration: _buildInputDecoration(
                                labelText: 'Boy (cm)',
                                hintText: '175',
                                prefixIcon: Icons.height,
                                errorText: _heightError,
                              ),
                              validator: _validateHeight,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // İLETİŞİM BİLGİLERİ BÖLÜMÜ
                      _buildSectionHeader(
                        'İletişim Bilgileri',
                        Icons.contact_phone,
                      ),

                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(18),
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[\d\s\+\-\(\)]'),
                          ),
                        ],
                        onChanged: (value) {
                          String formatted = _formatPhone(value);
                          if (formatted != value) {
                            _phoneController.value = TextEditingValue(
                              text: formatted,
                              selection: TextSelection.collapsed(
                                offset: formatted.length,
                              ),
                            );
                          }
                          setState(() {
                            _phoneError = _validatePhone(value);
                          });
                        },
                        decoration: _buildInputDecoration(
                          labelText: 'Telefon Numarası',
                          hintText: '+90 5XX XXX XX XX',
                          prefixIcon: Icons.phone_rounded,
                          errorText: _phoneError,
                        ),
                        validator: _validatePhone,
                      ),

                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _emergencyContactController,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(18),
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[\d\s\+\-\(\)]'),
                          ),
                        ],
                        decoration: _buildInputDecoration(
                          labelText: 'Acil Durum Kişisi',
                          hintText: 'Acil durumda aranacak numara',
                          prefixIcon: Icons.emergency,
                        ),
                      ),

                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _addressController,
                        maxLines: 3,
                        onChanged: (value) {
                          setState(() {
                            _addressError = _validateAddress(value);
                          });
                        },
                        decoration: _buildInputDecoration(
                          labelText: 'Adres',
                          hintText: 'Detaylı adres bilginizi girin',
                          prefixIcon: Icons.location_on,
                          errorText: _addressError,
                        ),
                        validator: _validateAddress,
                      ),

                      const SizedBox(height: 24),

                      // SAĞLIK BİLGİLERİ BÖLÜMÜ
                      _buildSectionHeader(
                        'Sağlık Bilgileri',
                        Icons.health_and_safety,
                      ),

                      _buildHealthQuestionCard(
                        'Kronik hastalığınız var mı?',
                        _hasChronicDisease,
                        (value) {
                          setState(() {
                            _hasChronicDisease = value!;
                            if (value) {
                              _showHealthWarning(
                                'Kronik Hastalık Uyarısı',
                                'Kronik hastalığınız varsa kan bağışı yapmadan önce mutlaka doktorunuza danışın. Bazı kronik hastalıklar kan bağışını engelleyebilir veya özel izin gerektirebilir.',
                              );
                            }
                          });
                        },
                        child:
                            _hasChronicDisease ? _buildDiseaseSelector() : null,
                      ),

                      const SizedBox(height: 12),

                      _buildHealthQuestionCard(
                        'Düzenli ilaç kullanıyor musunuz?',
                        _takesRegularMedicine,
                        (value) {
                          setState(() {
                            _takesRegularMedicine = value!;
                            if (value) {
                              _showHealthWarning(
                                'İlaç Kullanımı Uyarısı',
                                'Düzenli ilaç kullanımınız kan bağışını etkileyebilir. Özellikle kan sulandırıcı ilaçlar, antibiyotikler ve bazı antidepresanlar bağışı geçici olarak engelleyebilir. Lütfen doktorunuza danışın.',
                              );
                            }
                          });
                        },
                        child:
                            _takesRegularMedicine
                                ? _buildMedicineSelector()
                                : null,
                      ),

                      const SizedBox(height: 12),

                      _buildHealthQuestionCard(
                        'Herhangi bir alerjiniz var mı?',
                        _hasAllergy,
                        (value) => setState(() => _hasAllergy = value!),
                        child: _hasAllergy ? _buildAllergySelector() : null,
                      ),

                      const SizedBox(height: 12),

                      if (_selectedGender == 'female') ...[
                        _buildHealthQuestionCard(
                          'Şu anda hamile misiniz?',
                          _isPregnant,
                          (value) => setState(() => _isPregnant = value!),
                        ),
                        const SizedBox(height: 12),
                      ],

                      _buildHealthQuestionCard(
                        'Son 6 ay içinde ameliyat geçirdiniz mi?',
                        _hasRecentSurgery,
                        (value) {
                          setState(() {
                            _hasRecentSurgery = value!;
                            if (value) {
                              _showHealthWarning(
                                'Ameliyat Sonrası Uyarısı',
                                'Son 6 ay içinde geçirilen ameliyatlar kan bağışını engelleyebilir. Bu süre ameliyatın büyüklüğüne göre değişkenlik gösterir. Kan bağışı yapmadan önce mutlaka doktor onayı alın.',
                              );
                            }
                          });
                        },
                      ),

                      const SizedBox(height: 12),

                      _buildHealthQuestionCard(
                        'Son 1 yıl içinde yurtdışı seyahati yaptınız mı?',
                        _hasRecentTravel,
                        (value) => setState(() => _hasRecentTravel = value!),
                      ),

                      const SizedBox(height: 12),

                      _buildHealthQuestionCard(
                        'Daha önce kan bağışı yaptınız mı?',
                        _hasPreviousDonation,
                        (value) =>
                            setState(() => _hasPreviousDonation = value!),
                        child:
                            _hasPreviousDonation
                                ? _buildLastDonationSelector()
                                : null,
                      ),

                      const SizedBox(height: 16),

                      TextFormField(
                        maxLines: 3,
                        onChanged: (value) => _additionalNotes = value,
                        decoration: _buildInputDecoration(
                          labelText: 'Ek Notlar (Opsiyonel)',
                          hintText: 'Belirtmek istediğiniz ek sağlık bilgileri',
                          prefixIcon: Icons.note_add,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // GÜVENLİK BÖLÜMÜ
                      _buildSectionHeader('Güvenlik', Icons.security),

                      TextFormField(
                        controller: _passwordController,
                        obscureText: _isPasswordObscured,
                        onChanged: (value) {
                          setState(() {
                            _passwordError = _validatePassword(value);
                            if (_confirmPasswordController.text.isNotEmpty) {
                              _confirmPasswordError = _validateConfirmPassword(
                                _confirmPasswordController.text,
                              );
                            }
                          });
                        },
                        decoration: _buildInputDecoration(
                          labelText: 'Parola',
                          hintText: 'Güvenli bir parola oluşturun',
                          prefixIcon: Icons.lock_rounded,
                          errorText: _passwordError,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isPasswordObscured
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              color: Colors.grey.shade600,
                            ),
                            onPressed: () {
                              setState(() {
                                _isPasswordObscured = !_isPasswordObscured;
                              });
                            },
                          ),
                        ),
                        validator: _validatePassword,
                      ),

                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _confirmPasswordController,
                        obscureText: _isConfirmPasswordObscured,
                        onChanged: (value) {
                          setState(() {
                            _confirmPasswordError = _validateConfirmPassword(
                              value,
                            );
                          });
                        },
                        decoration: _buildInputDecoration(
                          labelText: 'Parola Onayı',
                          hintText: 'Parolayı tekrar girin',
                          prefixIcon: Icons.lock_outline_rounded,
                          errorText: _confirmPasswordError,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isConfirmPasswordObscured
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              color: Colors.grey.shade600,
                            ),
                            onPressed: () {
                              setState(() {
                                _isConfirmPasswordObscured =
                                    !_isConfirmPasswordObscured;
                              });
                            },
                          ),
                        ),
                        validator: _validateConfirmPassword,
                      ),

                      const SizedBox(height: 24),

                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.red.shade50, Colors.pink.shade50],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Transform.scale(
                                  scale: 1.1,
                                  child: Checkbox(
                                    value: _wantsHealthCheck,
                                    onChanged: (value) {
                                      setState(() {
                                        _wantsHealthCheck = value ?? true;
                                      });
                                    },
                                    activeColor: Colors.red.shade600,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _wantsHealthCheck = !_wantsHealthCheck;
                                      });
                                    },
                                    child: Text(
                                      'Kayıt sırasında yapay zeka destekli sağlık kontrolü yapmak istiyorum',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.red.shade700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (_wantsHealthCheck) ...[
                              const SizedBox(height: 8),
                              Text(
                                '• Konjuctiva (Göz Kapağı) kontrolü\n• Palm (Avuç içi) taraması\n• Fingernail (Tırnak Yatağı) taraması',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      Row(
                        children: [
                          Transform.scale(
                            scale: 1.1,
                            child: Checkbox(
                              value: _agreedToTerms,
                              onChanged: (value) {
                                setState(() {
                                  _agreedToTerms = value ?? false;
                                });
                              },
                              activeColor: Colors.red.shade600,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _agreedToTerms = !_agreedToTerms;
                                });
                              },
                              child: RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey.shade700,
                                  ),
                                  children: [
                                    const TextSpan(text: 'Kan bağışı '),
                                    WidgetSpan(
                                      child: GestureDetector(
                                        onTap: _showSecurityTerms,
                                        child: Text(
                                          'güvenlik koşullarını',
                                          style: TextStyle(
                                            color: Colors.red.shade600,
                                            fontWeight: FontWeight.w600,
                                            decoration:
                                                TextDecoration.underline,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const TextSpan(text: ' ve '),
                                    WidgetSpan(
                                      child: GestureDetector(
                                        onTap: _showPrivacyPolicy,
                                        child: Text(
                                          'gizlilik politikasını',
                                          style: TextStyle(
                                            color: Colors.red.shade600,
                                            fontWeight: FontWeight.w600,
                                            decoration:
                                                TextDecoration.underline,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const TextSpan(
                                      text: ' okudum ve kabul ediyorum.',
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 32),

                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed:
                              (_isLoading || _isAnalyzing) ? null : _register,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.shade600,
                            foregroundColor: Colors.white,
                            elevation: 4,
                            shadowColor: Colors.red.withOpacity(0.3),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            disabledBackgroundColor: Colors.grey.shade400,
                          ),
                          child:
                              (_isLoading || _isAnalyzing)
                                  ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                  : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        _wantsHealthCheck
                                            ? Icons.health_and_safety
                                            : Icons.favorite_rounded,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _wantsHealthCheck
                                            ? (_isAnalyzing
                                                ? 'Analiz Ediliyor...'
                                                : 'Sağlık Kontrolü ile Kayıt Ol')
                                            : 'Kan Bağışçısı Kaydı Oluştur',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      Center(
                        child: TextButton(
                          onPressed: () {
                            Navigator.pushReplacement(
                              context,
                              PageRouteBuilder(
                                pageBuilder:
                                    (context, animation, secondaryAnimation) =>
                                        const LoginScreen(),
                                transitionsBuilder: (
                                  context,
                                  animation,
                                  secondaryAnimation,
                                  child,
                                ) {
                                  return SlideTransition(
                                    position: Tween<Offset>(
                                      begin: const Offset(-1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOut,
                                      ),
                                    ),
                                    child: child,
                                  );
                                },
                                transitionDuration: const Duration(
                                  milliseconds: 400,
                                ),
                              ),
                            );
                          },
                          child: RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                              children: [
                                const TextSpan(
                                  text: 'Zaten hesabınız var mı? ',
                                ),
                                TextSpan(
                                  text: 'Giriş Yapın',
                                  style: TextStyle(
                                    color: Colors.red.shade600,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.red.shade600,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade800,
            ),
          ),
          Expanded(
            child: Container(
              height: 1,
              margin: const EdgeInsets.only(left: 12),
              color: Colors.grey.shade300,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthQuestionCard(
    String question,
    bool value,
    ValueChanged<bool?> onChanged, {
    Widget? child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  question,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Row(
                children: [
                  Radio<bool>(
                    value: true,
                    groupValue: value,
                    onChanged: onChanged,
                    activeColor: Colors.red.shade600,
                  ),
                  const Text('Evet', style: TextStyle(fontSize: 13)),
                  Radio<bool>(
                    value: false,
                    groupValue: value,
                    onChanged: onChanged,
                    activeColor: Colors.red.shade600,
                  ),
                  const Text('Hayır', style: TextStyle(fontSize: 13)),
                ],
              ),
            ],
          ),
          if (child != null) ...[const SizedBox(height: 12), child],
        ],
      ),
    );
  }

  Widget _buildDiseaseSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Hangi kronik hastalıklarınız var? (Birden fazla seçebilirsiniz)',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children:
              _commonDiseases.map((disease) {
                final isSelected = _selectedChronicDiseases.contains(disease);
                return FilterChip(
                  label: Text(
                    disease,
                    style: TextStyle(
                      fontSize: 12,
                      color: isSelected ? Colors.white : Colors.grey.shade700,
                    ),
                  ),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedChronicDiseases.add(disease);
                      } else {
                        _selectedChronicDiseases.remove(disease);
                      }
                    });
                  },
                  selectedColor: Colors.red.shade600,
                  checkmarkColor: Colors.white,
                );
              }).toList(),
        ),
      ],
    );
  }

  Widget _buildMedicineSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Hangi ilaçları düzenli kullanıyorsunuz? (Birden fazla seçebilirsiniz)',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children:
              _commonMedicines.map((medicine) {
                final isSelected = _selectedMedicines.contains(medicine);
                return FilterChip(
                  label: Text(
                    medicine,
                    style: TextStyle(
                      fontSize: 12,
                      color: isSelected ? Colors.white : Colors.grey.shade700,
                    ),
                  ),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedMedicines.add(medicine);
                        // Kritik ilaçlar için özel uyarı
                        if (medicine == 'Antibiyotik' ||
                            medicine == 'Antidepresan' ||
                            medicine == 'Kan basıncı ilacı' ||
                            medicine == 'Diyabet ilacı' ||
                            medicine == 'Tiroid ilacı') {
                          _showCriticalMedicineWarning(medicine);
                        }
                      } else {
                        _selectedMedicines.remove(medicine);
                      }
                    });
                  },
                  selectedColor: Colors.red.shade600,
                  checkmarkColor: Colors.white,
                );
              }).toList(),
        ),
      ],
    );
  }

  Widget _buildAllergySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Hangi tür alerjileriniz var? (Birden fazla seçebilirsiniz)',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children:
              _commonAllergies.map((allergy) {
                final isSelected = _selectedAllergies.contains(allergy);
                return FilterChip(
                  label: Text(
                    allergy,
                    style: TextStyle(
                      fontSize: 12,
                      color: isSelected ? Colors.white : Colors.grey.shade700,
                    ),
                  ),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedAllergies.add(allergy);
                      } else {
                        _selectedAllergies.remove(allergy);
                      }
                    });
                  },
                  selectedColor: Colors.red.shade600,
                  checkmarkColor: Colors.white,
                );
              }).toList(),
        ),
      ],
    );
  }

  Widget _buildLastDonationSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Son kan bağışınız ne zaman?',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children:
              [
                '1 aydan az',
                '1-3 ay önce',
                '3-6 ay önce',
                '6 aydan fazla',
                '1 yıldan fazla',
              ].map((period) {
                final isSelected = _lastDonationDate == period;
                return FilterChip(
                  label: Text(
                    period,
                    style: TextStyle(
                      fontSize: 12,
                      color: isSelected ? Colors.white : Colors.grey.shade700,
                    ),
                  ),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      _lastDonationDate = selected ? period : null;
                    });
                  },
                  selectedColor: Colors.red.shade600,
                  checkmarkColor: Colors.white,
                );
              }).toList(),
        ),
      ],
    );
  }

  InputDecoration _buildInputDecoration({
    required String labelText,
    required String hintText,
    required IconData prefixIcon,
    String? errorText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      prefixIcon: Icon(
        prefixIcon,
        color: errorText == null ? Colors.red.shade600 : Colors.red.shade700,
      ),
      suffixIcon: suffixIcon,
      errorText: errorText,
      errorMaxLines: 2,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: errorText == null ? Colors.grey.shade300 : Colors.red.shade400,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: errorText == null ? Colors.red.shade600 : Colors.red.shade700,
          width: 2,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.red.shade700, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.red.shade700, width: 2),
      ),
      filled: true,
      fillColor: errorText == null ? Colors.grey.shade50 : Colors.red.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    );
  }
}

// Kamera widget'ı - Aynı kalıyor
class CameraCaptureWidget extends StatefulWidget {
  final String title;
  final String instruction;
  final IconData icon;
  final CameraType cameraType;
  final Function(File) onImageCaptured;

  const CameraCaptureWidget({
    super.key,
    required this.title,
    required this.instruction,
    required this.icon,
    required this.cameraType,
    required this.onImageCaptured,
  });

  @override
  State<CameraCaptureWidget> createState() => _CameraCaptureWidgetState();
}

class _CameraCaptureWidgetState extends State<CameraCaptureWidget> {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;
  File? _capturedImage;
  bool _isInitializing = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      setState(() {
        _isInitializing = true;
        _errorMessage = null;
      });

      _cameras = await availableCameras();

      if (_cameras == null || _cameras!.isEmpty) {
        setState(() {
          _errorMessage = 'Bu cihazda kamera bulunamadı';
          _isInitializing = false;
        });
        return;
      }

      CameraDescription selectedCamera;
      if (widget.cameraType == CameraType.hand) {
        selectedCamera = _cameras!.firstWhere(
          (camera) => camera.lensDirection == CameraLensDirection.back,
          orElse: () => _cameras!.first,
        );
      } else {
        selectedCamera = _cameras!.firstWhere(
          (camera) => camera.lensDirection == CameraLensDirection.front,
          orElse: () => _cameras!.first,
        );
      }

      _controller = CameraController(
        selectedCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _controller!.initialize();

      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
          _isInitializing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Kamera hatası: ${e.toString()}';
          _isInitializing = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      return;
    }

    try {
      final directory = await getTemporaryDirectory();
      final fileName =
          'anemia_check_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final imagePath = path.join(directory.path, fileName);

      final XFile picture = await _controller!.takePicture();
      final File imageFile = File(picture.path);
      final File savedImage = await imageFile.copy(imagePath);

      if (await savedImage.exists()) {
        setState(() {
          _capturedImage = savedImage;
        });
        widget.onImageCaptured(savedImage);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Fotoğraf çekilemedi: $e')));
      }
    }
  }

  void _retakePicture() {
    setState(() {
      _capturedImage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 600),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.red.shade600,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Icon(widget.icon, color: Colors.white, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: Colors.blue.shade700,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.instruction,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 250,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: _buildCameraView(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildActionButtons(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraView() {
    if (_capturedImage != null) {
      return Image.file(_capturedImage!, fit: BoxFit.cover);
    }

    if (_errorMessage != null) {
      return Container(
        color: Colors.grey.shade100,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade400),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                _errorMessage!,
                style: TextStyle(color: Colors.red.shade600, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      );
    }

    if (_isInitializing) {
      return Container(
        color: Colors.grey.shade100,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.red.shade600),
            ),
            const SizedBox(height: 12),
            const Text('Kamera başlatılıyor...'),
          ],
        ),
      );
    }

    if (_isCameraInitialized && _controller != null) {
      return Stack(
        children: [
          Positioned.fill(child: CameraPreview(_controller!)),
          if (widget.cameraType == CameraType.face)
            _buildFaceGuide()
          else
            _buildHandGuide(),
          Positioned(
            top: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                widget.cameraType == CameraType.hand
                    ? 'Arka Kamera'
                    : 'Ön Kamera',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
        ],
      );
    }

    return Container(
      color: Colors.grey.shade100,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.camera_alt, size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 8),
          const Text('Kamera kullanılamıyor'),
        ],
      ),
    );
  }

  Widget _buildFaceGuide() {
    return Positioned.fill(
      child: Center(
        child: Container(
          width: 180,
          height: 200,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.green, width: 3),
            color: Colors.green.withOpacity(0.1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.face, color: Colors.green.withOpacity(0.7), size: 40),
              const SizedBox(height: 8),
              Text(
                'Yüzünüzü\nhizalayın',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.green.shade700,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHandGuide() {
    return Positioned.fill(
      child: Center(
        child: Container(
          width: 160,
          height: 220,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(80),
            border: Border.all(color: Colors.blue, width: 3),
            color: Colors.blue.withOpacity(0.05),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.front_hand,
                color: Colors.blue.withOpacity(0.7),
                size: 60,
              ),
              const SizedBox(height: 12),
              Text(
                'Parmağınızı\nhizalayın',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.blue.shade700,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    if (_capturedImage == null) {
      return Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed:
                  (_isCameraInitialized && !_isInitializing)
                      ? _takePicture
                      : null,
              icon: const Icon(Icons.camera_alt),
              label: const Text('Fotoğraf Çek'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context, null);
              },
              icon: const Icon(Icons.close),
              label: const Text('İptal'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.grey.shade600,
                side: BorderSide(color: Colors.grey.shade400),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      );
    } else {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _retakePicture,
              icon: const Icon(Icons.refresh),
              label: const Text('Tekrar Çek'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red.shade600,
                side: BorderSide(color: Colors.red.shade600),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () {
                if (_capturedImage != null) {
                  Navigator.pop(context, _capturedImage);
                }
              },
              icon: const Icon(Icons.check),
              label: const Text('Tamam'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      );
    }
  }
}

Future<File?> showCameraCaptureDialog({
  required BuildContext context,
  required String title,
  required String instruction,
  required IconData icon,
  required CameraType cameraType,
}) async {
  File? capturedFile;

  final result = await showDialog<File?>(
    context: context,
    barrierDismissible: false,
    builder:
        (dialogContext) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: CameraCaptureWidget(
            title: title,
            instruction: instruction,
            icon: icon,
            cameraType: cameraType,
            onImageCaptured: (file) {
              capturedFile = file;
            },
          ),
        ),
  );

  return capturedFile;
}
