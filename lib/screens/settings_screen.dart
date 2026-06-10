import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'profile_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with TickerProviderStateMixin {
  // Animation Controllers
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _scaleController;
  late AnimationController _bounceController;

  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _bounceAnimation;

  // 🔥 YENİ: Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // User data
  User? _currentUser;
  Map<String, dynamic>? _userData;
  String _appVersion = '1.0.0';
  bool _isLoading = true;

  // 🔥 YENİ: Settings State - users koleksiyonundaki preferences alanından
  bool _notificationsEnabled = true;
  bool _emailAlerts = true;
  bool _darkMode = false;
  String _language = 'tr';

  // 🔥 YENİ: Ek bildirim ayarları
  bool _emergencyNotifications = true;
  bool _donationReminders = true;
  bool _nearbyRequestNotifications = true;
  bool _appointmentReminders = true;

  // Konum ayarları
  bool _locationEnabled = true;
  bool _autoLocationUpdate = true;

  // Hesap güvenliği
  bool _twoFactorAuth = false;
  bool _biometricLogin = false;
  bool _loginNotifications = true;

  // 🔥 YENİ: Hesap durumu bilgileri
  String _accountStatus = 'active';
  bool _isActive = true;
  bool _isAvailable = true;

  @override
  void initState() {
    super.initState();
    _currentUser = _auth.currentUser;
    _initializeAnimations();
    _loadUserDataAndSettings();
    _startAnimations();
  }

  void _initializeAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.elasticOut),
    );

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.bounceOut),
    );

    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _bounceAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.easeInOut),
    );
  }

  void _startAnimations() {
    _fadeController.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _slideController.forward();
    });
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _scaleController.forward();
    });
  }

  // 🔥 YENİ: Firestore'dan kullanıcı verilerini ve ayarları yükle
  Future<void> _loadUserDataAndSettings() async {
    try {
      if (_currentUser == null) {
        print('❌ Kullanıcı oturum açmamış');
        setState(() {
          _isLoading = false;
        });
        return;
      }

      print('📥 Kullanıcı verileri yükleniyor: ${_currentUser!.uid}');

      // users koleksiyonundan kullanıcı verilerini al
      final userDoc =
          await _firestore.collection('users').doc(_currentUser!.uid).get();

      if (!userDoc.exists) {
        print('❌ Kullanıcı belgesi bulunamadı');
        setState(() {
          _isLoading = false;
        });
        return;
      }

      final data = userDoc.data() as Map<String, dynamic>;
      final preferences = data['preferences'] as Map<String, dynamic>? ?? {};

      setState(() {
        _userData = data;

        // 🔥 preferences alanından ayarları al
        _notificationsEnabled = preferences['notifications'] ?? true;
        _emailAlerts = preferences['emailAlerts'] ?? true;
        _darkMode = preferences['darkMode'] ?? false;
        _language = preferences['language'] ?? 'tr';

        // Hesap durumu bilgileri
        _accountStatus = data['accountStatus'] ?? 'active';
        _isActive = data['isActive'] ?? true;
        _isAvailable = data['isAvailable'] ?? true;

        // Ek ayarlar (varsayılan değerlerle)
        _emergencyNotifications = true;
        _donationReminders = true;
        _nearbyRequestNotifications = true;
        _appointmentReminders = true;
        _locationEnabled = true;
        _autoLocationUpdate = true;
        _twoFactorAuth = false;
        _biometricLogin = false;
        _loginNotifications = true;

        _isLoading = false;
      });

      print('✅ Ayarlar başarıyla yüklendi');
    } catch (e) {
      print('❌ Ayarlar yüklenirken hata: $e');
      _showErrorSnackBar('Ayarlar yüklenirken bir hata oluştu: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  // 🔥 YENİ: Tek ayar güncelleme - Firestore users/preferences
  Future<void> _updateSingleSetting(String key, dynamic value) async {
    try {
      if (_currentUser == null) {
        throw Exception('Kullanıcı oturum açmamış');
      }

      print('📝 Ayar güncelleniyor: $key = $value');

      // preferences altındaki ayarları güncelle
      if ([
        'notifications',
        'emailAlerts',
        'darkMode',
        'language',
      ].contains(key)) {
        await _firestore.collection('users').doc(_currentUser!.uid).update({
          'preferences.$key': value,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        // Diğer ayarlar için (şimdilik local state'te saklıyoruz)
        // İleride ayrı bir settings koleksiyonu veya alt collection oluşturabilirsiniz
        print('⚠️ Ayar "$key" henüz Firestore\'da saklanmıyor');
      }

      print('✅ Ayar güncellendi: $key');
    } catch (e) {
      print('❌ Ayar güncellenirken hata: $e');
      _showErrorSnackBar('Ayar güncellenirken hata: $e');
    }
  }

  // 🔥 YENİ: Kullanıcı durumunu güncelle
  Future<void> _updateUserStatus(String key, dynamic value) async {
    try {
      if (_currentUser == null) {
        throw Exception('Kullanıcı oturum açmamış');
      }

      print('📝 Kullanıcı durumu güncelleniyor: $key = $value');

      await _firestore.collection('users').doc(_currentUser!.uid).update({
        key: value,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      print('✅ Kullanıcı durumu güncellendi');
    } catch (e) {
      print('❌ Durum güncellenirken hata: $e');
      _showErrorSnackBar('Durum güncellenirken hata: $e');
    }
  }

  // 🔥 YENİ: Kullanıcı verilerini senkronize et
  Future<void> _syncUserData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      print('🔄 Veriler senkronize ediliyor...');

      await _loadUserDataAndSettings();

      _showSuccessSnackBar('Veriler başarıyla senkronize edildi');
      print('✅ Senkronizasyon tamamlandı');
    } catch (e) {
      print('❌ Senkronizasyon hatası: $e');
      _showErrorSnackBar('Senkronizasyon hatası: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // 🔥 YENİ: Şifre değiştirme
  Future<void> _changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    try {
      if (_currentUser == null) {
        throw Exception('Kullanıcı oturum açmamış');
      }

      print('🔐 Şifre değiştiriliyor...');

      // Önce mevcut şifreyle yeniden kimlik doğrulama yap
      final credential = EmailAuthProvider.credential(
        email: _currentUser!.email!,
        password: currentPassword,
      );

      await _currentUser!.reauthenticateWithCredential(credential);

      // Şifreyi güncelle
      await _currentUser!.updatePassword(newPassword);

      // 🔥 YENİ: system_logs koleksiyonuna log ekle
      await _firestore.collection('system_logs').add({
        'logId': null,
        'eventType': 'user_action',
        'severity': 'info',
        'userId': _currentUser!.uid,
        'userType': 'user',
        'userEmail': _currentUser!.email,
        'action': 'password_changed',
        'entityType': 'user',
        'entityId': _currentUser!.uid,
        'details': {
          'ipAddress': 'N/A',
          'userAgent': 'Mobile App',
          'platform': 'Flutter',
        },
        'timestamp': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 90)),
        ),
      });

      print('✅ Şifre başarıyla değiştirildi');
    } catch (e) {
      print('❌ Şifre değiştirme hatası: $e');

      if (e.toString().contains('wrong-password')) {
        throw Exception('Mevcut şifre yanlış');
      } else if (e.toString().contains('weak-password')) {
        throw Exception('Yeni şifre çok zayıf');
      } else {
        throw Exception('Şifre değiştirilemedi: ${e.toString()}');
      }
    }
  }

  // 🔥 YENİ: Geri bildirim gönder
  Future<void> _submitFeedback({
    required int rating,
    required String feedback,
    required String platform,
    required String appVersion,
  }) async {
    try {
      if (_currentUser == null) {
        throw Exception('Kullanıcı oturum açmamış');
      }

      print('📨 Geri bildirim gönderiliyor...');

      // Geri bildirimleri saklamak için bir koleksiyon oluşturabiliriz
      await _firestore.collection('feedback').add({
        'userId': _currentUser!.uid,
        'userEmail': _currentUser!.email,
        'userName': _userData?['name'] ?? 'Bilinmiyor',
        'rating': rating,
        'feedback': feedback,
        'platform': platform,
        'appVersion': appVersion,
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'pending',
      });

      print('✅ Geri bildirim gönderildi');
    } catch (e) {
      print('❌ Geri bildirim gönderme hatası: $e');
      throw Exception('Geri bildirim gönderilemedi: ${e.toString()}');
    }
  }

  // 🔥 YENİ: Hata raporu gönder
  Future<void> _submitBugReport({
    required String title,
    required String description,
    required String priority,
    required String platform,
    required String appVersion,
  }) async {
    try {
      if (_currentUser == null) {
        throw Exception('Kullanıcı oturum açmamış');
      }

      print('🐛 Hata raporu gönderiliyor...');

      await _firestore.collection('bug_reports').add({
        'userId': _currentUser!.uid,
        'userEmail': _currentUser!.email,
        'userName': _userData?['name'] ?? 'Bilinmiyor',
        'title': title,
        'description': description,
        'priority': priority,
        'platform': platform,
        'appVersion': appVersion,
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'open',
        'assignedTo': null,
      });

      print('✅ Hata raporu gönderildi');
    } catch (e) {
      print('❌ Hata raporu gönderme hatası: $e');
      throw Exception('Hata raporu gönderilemedi: ${e.toString()}');
    }
  }

  // 🔥 YENİ: Çıkış yap
  Future<void> _signOut() async {
    try {
      print('👋 Çıkış yapılıyor...');

      // 🔥 system_logs'a çıkış kaydı ekle
      await _firestore.collection('system_logs').add({
        'logId': null,
        'eventType': 'user_action',
        'severity': 'info',
        'userId': _currentUser?.uid,
        'userType': 'user',
        'userEmail': _currentUser?.email,
        'action': 'user_logout',
        'entityType': 'user',
        'entityId': _currentUser?.uid,
        'details': {
          'ipAddress': 'N/A',
          'userAgent': 'Mobile App',
          'platform': 'Flutter',
        },
        'timestamp': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 90)),
        ),
      });

      await _auth.signOut();
      print('✅ Çıkış başarılı');
    } catch (e) {
      print('❌ Çıkış hatası: $e');
      throw Exception('Çıkış yapılamadı: ${e.toString()}');
    }
  }

  // Yardımcı metodlar
  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _scaleController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          backgroundColor: Colors.red.shade600,
          elevation: 0,
          title: const Text(
            'Ayarlar',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.red.shade600,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Ayarlar',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync, color: Colors.white),
            onPressed: _syncUserData,
            tooltip: 'Verileri Senkronize Et',
          ),
          IconButton(
            icon: const Icon(Icons.person, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                PageRouteBuilder(
                  pageBuilder:
                      (context, animation, secondaryAnimation) =>
                          const ProfileScreen(),
                  transitionsBuilder: (
                    context,
                    animation,
                    secondaryAnimation,
                    child,
                  ) {
                    return SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(1.0, 0.0),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    );
                  },
                  transitionDuration: const Duration(milliseconds: 300),
                ),
              );
            },
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Kullanıcı bilgi kartı
                if (_currentUser != null)
                  ScaleTransition(
                    scale: _scaleAnimation,
                    child: _buildUserInfoCard(),
                  ),

                const SizedBox(height: 20),

                // Bildirim tercihleri
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: _buildAnimatedSectionCard('Bildirim Tercihleri', [
                    _buildSwitchTile(
                      'Tüm Bildirimleri Aç',
                      'Uygulamadan gelen tüm bildirimleri etkinleştir',
                      Icons.notifications,
                      _notificationsEnabled,
                      (value) => _updateSetting(
                        'notifications',
                        value,
                        () => _notificationsEnabled = value,
                      ),
                    ),
                    _buildDivider(),
                    _buildSwitchTile(
                      'E-posta Bildirimleri',
                      'Önemli güncellemeleri e-posta ile al',
                      Icons.email,
                      _emailAlerts,
                      (value) => _updateSetting(
                        'emailAlerts',
                        value,
                        () => _emailAlerts = value,
                      ),
                    ),
                    _buildDivider(),
                    _buildSwitchTile(
                      'Acil Kan Talepleri',
                      'Kritik kan ihtiyacı durumlarında anında bilgilendirilme',
                      Icons.water_drop,
                      _emergencyNotifications,
                      (value) => _updateSetting(
                        'emergencyNotifications',
                        value,
                        () => _emergencyNotifications = value,
                      ),
                    ),
                    _buildDivider(),
                    _buildSwitchTile(
                      'Bağış Hatırlatmaları',
                      'Bağış yapabileceğin zamanları hatırlat',
                      Icons.schedule,
                      _donationReminders,
                      (value) => _updateSetting(
                        'donationReminders',
                        value,
                        () => _donationReminders = value,
                      ),
                    ),
                    _buildDivider(),
                    _buildSwitchTile(
                      'Yakındaki Talepler',
                      'Çevrenizdeki kan bağışı taleplerinden haberdar olun',
                      Icons.location_on,
                      _nearbyRequestNotifications,
                      (value) => _updateSetting(
                        'nearbyRequestNotifications',
                        value,
                        () => _nearbyRequestNotifications = value,
                      ),
                    ),
                    _buildDivider(),
                    _buildSwitchTile(
                      'Randevu Hatırlatmaları',
                      'Planlanmış bağış randevularınızı unutmayın',
                      Icons.event_note,
                      _appointmentReminders,
                      (value) => _updateSetting(
                        'appointmentReminders',
                        value,
                        () => _appointmentReminders = value,
                      ),
                    ),
                  ], 0),
                ),

                const SizedBox(height: 20),

                // Konum ayarları
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: _buildAnimatedSectionCard('Konum Ayarları', [
                    _buildSwitchTile(
                      'Konum Servisleri',
                      'Yakındaki hastaneleri ve bağış merkezlerini görmek için',
                      Icons.my_location,
                      _locationEnabled,
                      (value) => _updateSetting(
                        'locationEnabled',
                        value,
                        () => _locationEnabled = value,
                      ),
                    ),
                    _buildDivider(),
                    _buildSwitchTile(
                      'Otomatik Konum Güncellemesi',
                      'Konumunuz değiştiğinde otomatik güncelleme',
                      Icons.location_searching,
                      _autoLocationUpdate,
                      (value) => _updateSetting(
                        'autoLocationUpdate',
                        value,
                        () => _autoLocationUpdate = value,
                      ),
                    ),
                  ], 1),
                ),

                const SizedBox(height: 20),

                // Uygulama ayarları
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: _buildAnimatedSectionCard('Uygulama Ayarları', [
                    _buildSwitchTile(
                      'Karanlık Mod',
                      'Gece kullanım için karanlık tema',
                      Icons.dark_mode,
                      _darkMode,
                      (value) => _updateSetting(
                        'darkMode',
                        value,
                        () => _darkMode = value,
                      ),
                    ),
                    _buildDivider(),
                    _buildLanguageTile(),
                  ], 2),
                ),

                const SizedBox(height: 20),

                // 🔥 YENİ: Hesap Durumu
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: _buildAnimatedSectionCard('Hesap Durumu', [
                    _buildStatusInfoTile(
                      'Hesap Durumu',
                      _getAccountStatusText(_accountStatus),
                      Icons.account_circle,
                      _getAccountStatusColor(_accountStatus),
                    ),
                    _buildDivider(),
                    _buildSwitchTile(
                      'Aktif Durum',
                      'Hesabınızı aktif tut',
                      Icons.toggle_on,
                      _isActive,
                      (value) {
                        setState(() => _isActive = value);
                        _updateUserStatus('isActive', value);
                      },
                    ),
                    _buildDivider(),
                    _buildSwitchTile(
                      'Bağış İçin Müsait',
                      'Kan bağışı taleplerinde gösterilme',
                      Icons.favorite,
                      _isAvailable,
                      (value) {
                        setState(() => _isAvailable = value);
                        _updateUserStatus('isAvailable', value);
                      },
                    ),
                  ], 3),
                ),

                const SizedBox(height: 20),

                // Hesap güvenliği
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: _buildAnimatedSectionCard('Hesap Güvenliği', [
                    _buildActionTile(
                      'Şifre Değiştir',
                      'Hesap güvenliğinizi artırın',
                      Icons.lock_reset,
                      () => _showPasswordChangeDialog(),
                    ),
                    _buildDivider(),
                    _buildSwitchTile(
                      'İki Faktörlü Doğrulama',
                      'Hesabınız için ekstra güvenlik katmanı',
                      Icons.security,
                      _twoFactorAuth,
                      (value) => _updateSetting(
                        'twoFactorAuth',
                        value,
                        () => _twoFactorAuth = value,
                      ),
                    ),
                    _buildDivider(),
                    _buildSwitchTile(
                      'Biyometrik Giriş',
                      'Parmak izi veya yüz tanıma ile giriş',
                      Icons.fingerprint,
                      _biometricLogin,
                      (value) => _updateSetting(
                        'biometricLogin',
                        value,
                        () => _biometricLogin = value,
                      ),
                    ),
                    _buildDivider(),
                    _buildSwitchTile(
                      'Giriş Bildirimleri',
                      'Hesabınıza giriş yapıldığında bilgilendirilme',
                      Icons.login,
                      _loginNotifications,
                      (value) => _updateSetting(
                        'loginNotifications',
                        value,
                        () => _loginNotifications = value,
                      ),
                    ),
                  ], 4),
                ),

                const SizedBox(height: 20),

                // Yardım ve destek
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: _buildAnimatedSectionCard('Yardım ve Destek', [
                    _buildActionTile(
                      'Yardım Merkezi',
                      'Sık sorulan sorular ve kullanım rehberleri',
                      Icons.help_center,
                      () => _navigateToHelpCenter(),
                    ),
                    _buildDivider(),
                    _buildActionTile(
                      'Canlı Destek',
                      '7/24 müşteri hizmetleri ile iletişim',
                      Icons.chat,
                      () => _openLiveSupport(),
                    ),
                    _buildDivider(),
                    _buildActionTile(
                      'Geri Bildirim Gönder',
                      'Uygulamayı geliştirmemize yardımcı olun',
                      Icons.feedback,
                      () => _showFeedbackDialog(),
                    ),
                    _buildDivider(),
                    _buildActionTile(
                      'Hata Bildir',
                      'Karşılaştığınız sorunları bildirin',
                      Icons.bug_report,
                      () => _showBugReportDialog(),
                    ),
                  ], 5),
                ),

                const SizedBox(height: 20),

                // Hakkında
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: _buildAnimatedSectionCard('Hakkında', [
                    _buildActionTile(
                      'Kullanım Koşulları',
                      'Hizmet şartlarımızı inceleyin',
                      Icons.description,
                      () => _openTermsOfService(),
                    ),
                    _buildDivider(),
                    _buildActionTile(
                      'Gizlilik Politikası',
                      'Verilerinizi nasıl koruduğumuzu öğrenin',
                      Icons.privacy_tip,
                      () => _openPrivacyPolicy(),
                    ),
                    _buildDivider(),
                    _buildInfoTile('Uygulama Sürümü', _appVersion, Icons.info),
                  ], 6),
                ),

                const SizedBox(height: 30),

                // Çıkış yap butonu
                SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.5),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: _scaleController,
                      curve: const Interval(0.6, 1.0, curve: Curves.elasticOut),
                    ),
                  ),
                  child: ScaleTransition(
                    scale: _bounceAnimation,
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton(
                        onPressed: () {
                          _bounceController.forward().then((_) {
                            _bounceController.reverse();
                            _showLogoutDialog();
                          });
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade600,
                          side: BorderSide(
                            color: Colors.red.shade600,
                            width: 2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.logout, size: 20),
                            const SizedBox(width: 8),
                            const Text(
                              'Çıkış Yap',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 🔥 YENİ: Kullanıcı bilgi kartı - Firestore verilerinden
  Widget _buildUserInfoCard() {
    final userName =
        _userData?['name'] ?? _currentUser?.displayName ?? 'Kullanıcı';
    final userEmail = _currentUser?.email ?? '';
    final bloodGroup = _userData?['bloodGroup'] ?? 'Bilinmiyor';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.red.shade600, Colors.red.shade700],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withOpacity(0.3),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: Colors.white,
                child: Icon(Icons.person, color: Colors.red.shade600, size: 30),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      userEmail,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  bloodGroup,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(
                      _currentUser?.emailVerified == true
                          ? Icons.verified_user
                          : Icons.warning,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _currentUser?.emailVerified == true
                          ? 'Doğrulanmış'
                          : 'Doğrulanmamış',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (_isAvailable)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.favorite, color: Colors.white, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        'Bağış İçin Müsait',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // 🔥 YENİ: Hesap durumu rengi
  Color _getAccountStatusColor(String status) {
    switch (status) {
      case 'active':
        return Colors.green.shade600;
      case 'verified':
        return Colors.blue.shade600;
      case 'pending_verification':
        return Colors.orange.shade600;
      case 'suspended':
        return Colors.red.shade600;
      default:
        return Colors.grey.shade600;
    }
  }

  // 🔥 YENİ: Hesap durumu metni
  String _getAccountStatusText(String status) {
    switch (status) {
      case 'active':
        return 'Aktif';
      case 'verified':
        return 'Doğrulanmış';
      case 'pending_verification':
        return 'Doğrulama Bekliyor';
      case 'suspended':
        return 'Askıya Alındı';
      default:
        return status;
    }
  }

  // Ayar güncelleme helper'ı
  void _updateSetting(String key, dynamic value, VoidCallback updateFunction) {
    setState(() {
      updateFunction();
    });
    _updateSingleSetting(key, value);
  }

  // Widget builder metodları...
  Widget _buildAnimatedSectionCard(
    String title,
    List<Widget> children,
    int index,
  ) {
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 600 + (index * 100)),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionHeader(title),
                _buildSettingsCard(children),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.grey.shade700,
        ),
      ),
    );
  }

  Widget _buildSettingsCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildSwitchTile(
    String title,
    String subtitle,
    IconData icon,
    bool value,
    Function(bool) onChanged,
  ) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      child: ListTile(
        leading: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: value ? Colors.red.shade100 : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(10),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Icon(
              icon,
              key: ValueKey(value),
              color: value ? Colors.red.shade600 : Colors.grey.shade600,
              size: 20,
            ),
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        trailing: AnimatedScale(
          scale: value ? 1.1 : 1.0,
          duration: const Duration(milliseconds: 200),
          child: Switch(
            value: value,
            onChanged: (newValue) {
              onChanged(newValue);
              if (newValue) {
                _bounceController.forward().then((_) {
                  _bounceController.reverse();
                });
              }
            },
            activeColor: Colors.red.shade600,
          ),
        ),
      ),
    );
  }

  Widget _buildActionTile(
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap,
  ) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      child: InkWell(
        onTap: () {
          _bounceController.forward().then((_) {
            _bounceController.reverse();
          });
          onTap();
        },
        borderRadius: BorderRadius.circular(8),
        child: ListTile(
          leading: TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 300),
            tween: Tween(begin: 0.0, end: 1.0),
            builder: (context, value, child) {
              return Transform.rotate(
                angle: value * 0.1,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: Colors.grey.shade600, size: 20),
                ),
              );
            },
          ),
          title: Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          subtitle: Text(
            subtitle,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          trailing: Icon(
            Icons.arrow_forward_ios,
            color: Colors.grey.shade400,
            size: 16,
          ),
        ),
      ),
    );
  }

  Widget _buildInfoTile(String title, String value, IconData icon) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.blue.shade100,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: Colors.blue.shade600, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
      ),
      trailing: Text(
        value,
        style: TextStyle(
          fontSize: 14,
          color: Colors.grey.shade600,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  // 🔥 YENİ: Durum bilgi tile
  Widget _buildStatusInfoTile(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          value,
          style: TextStyle(
            fontSize: 14,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  // 🔥 YENİ: Dil seçim tile
  Widget _buildLanguageTile() {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(Icons.language, color: Colors.grey.shade600, size: 20),
      ),
      title: const Text(
        'Dil',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        _language == 'tr' ? 'Türkçe' : 'English',
        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
      ),
      trailing: DropdownButton<String>(
        value: _language,
        underline: const SizedBox(),
        items: const [
          DropdownMenuItem(value: 'tr', child: Text('TR')),
          DropdownMenuItem(value: 'en', child: Text('EN')),
        ],
        onChanged: (value) {
          if (value != null) {
            setState(() => _language = value);
            _updateSingleSetting('language', value);
          }
        },
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, color: Colors.grey.shade200, indent: 68);
  }

  // 🔥 YENİ: Şifre değiştirme dialog - changePassword fonksiyonu kullanıyor
  void _showPasswordChangeDialog() {
    final TextEditingController currentPasswordController =
        TextEditingController();
    final TextEditingController newPasswordController = TextEditingController();
    final TextEditingController confirmPasswordController =
        TextEditingController();

    bool isLoading = false;
    bool isCurrentPasswordVisible = false;
    bool isNewPasswordVisible = false;
    bool isConfirmPasswordVisible = false;

    bool hasMinLength = false;
    bool hasUpperCase = false;
    bool hasLowerCase = false;
    bool hasNumber = false;
    bool hasSpecialChar = false;
    bool isPasswordValid = false;
    bool doPasswordsMatch = false;

    void validatePassword(String password, StateSetter setState) {
      setState(() {
        hasMinLength = password.length >= 8;
        hasUpperCase = RegExp(r'[A-Z]').hasMatch(password);
        hasLowerCase = RegExp(r'[a-z]').hasMatch(password);
        hasNumber = RegExp(r'[0-9]').hasMatch(password);
        hasSpecialChar = RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password);

        isPasswordValid =
            hasMinLength &&
            hasUpperCase &&
            hasLowerCase &&
            hasNumber &&
            hasSpecialChar;

        doPasswordsMatch =
            newPasswordController.text.isNotEmpty &&
            confirmPasswordController.text.isNotEmpty &&
            newPasswordController.text == confirmPasswordController.text;
      });
    }

    Widget buildPasswordRequirement(String text, bool isValid) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(
              isValid ? Icons.check_circle : Icons.circle_outlined,
              size: 16,
              color: isValid ? Colors.green.shade600 : Colors.grey.shade400,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 13,
                  color: isValid ? Colors.green.shade700 : Colors.grey.shade600,
                  fontWeight: isValid ? FontWeight.w500 : FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
      );
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Icon(Icons.lock_reset, color: Colors.blue.shade600, size: 24),
                  const SizedBox(width: 8),
                  const Text('Şifre Değiştir'),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.grey.shade50,
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: TextField(
                        controller: currentPasswordController,
                        obscureText: !isCurrentPasswordVisible,
                        decoration: InputDecoration(
                          labelText: 'Mevcut Şifre',
                          labelStyle: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          prefixIcon: Icon(
                            Icons.lock_outline,
                            color: Colors.grey.shade600,
                            size: 20,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              isCurrentPasswordVisible
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: Colors.grey.shade600,
                              size: 20,
                            ),
                            onPressed: () {
                              setState(() {
                                isCurrentPasswordVisible =
                                    !isCurrentPasswordVisible;
                              });
                            },
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.grey.shade50,
                        border: Border.all(
                          color:
                              newPasswordController.text.isNotEmpty
                                  ? (isPasswordValid
                                      ? Colors.green.shade400
                                      : Colors.orange.shade400)
                                  : Colors.grey.shade300,
                          width: newPasswordController.text.isNotEmpty ? 2 : 1,
                        ),
                      ),
                      child: TextField(
                        controller: newPasswordController,
                        obscureText: !isNewPasswordVisible,
                        onChanged: (value) => validatePassword(value, setState),
                        decoration: InputDecoration(
                          labelText: 'Yeni Şifre',
                          labelStyle: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          prefixIcon: Icon(
                            Icons.lock,
                            color: Colors.grey.shade600,
                            size: 20,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              isNewPasswordVisible
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: Colors.grey.shade600,
                              size: 20,
                            ),
                            onPressed: () {
                              setState(() {
                                isNewPasswordVisible = !isNewPasswordVisible;
                              });
                            },
                          ),
                        ),
                      ),
                    ),

                    if (newPasswordController.text.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Şifre Gereksinimleri:',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            buildPasswordRequirement(
                              'En az 8 karakter',
                              hasMinLength,
                            ),
                            buildPasswordRequirement(
                              'En az 1 büyük harf (A-Z)',
                              hasUpperCase,
                            ),
                            buildPasswordRequirement(
                              'En az 1 küçük harf (a-z)',
                              hasLowerCase,
                            ),
                            buildPasswordRequirement(
                              'En az 1 rakam (0-9)',
                              hasNumber,
                            ),
                            buildPasswordRequirement(
                              'En az 1 özel karakter (!@#\$%^&*)',
                              hasSpecialChar,
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.grey.shade50,
                        border: Border.all(
                          color:
                              confirmPasswordController.text.isNotEmpty
                                  ? (doPasswordsMatch
                                      ? Colors.green.shade400
                                      : Colors.red.shade400)
                                  : Colors.grey.shade300,
                          width:
                              confirmPasswordController.text.isNotEmpty ? 2 : 1,
                        ),
                      ),
                      child: TextField(
                        controller: confirmPasswordController,
                        obscureText: !isConfirmPasswordVisible,
                        onChanged:
                            (value) => validatePassword(
                              newPasswordController.text,
                              setState,
                            ),
                        decoration: InputDecoration(
                          labelText: 'Yeni Şifre (Tekrar)',
                          labelStyle: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          prefixIcon: Icon(
                            Icons.lock,
                            color: Colors.grey.shade600,
                            size: 20,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              isConfirmPasswordVisible
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: Colors.grey.shade600,
                              size: 20,
                            ),
                            onPressed: () {
                              setState(() {
                                isConfirmPasswordVisible =
                                    !isConfirmPasswordVisible;
                              });
                            },
                          ),
                        ),
                      ),
                    ),

                    if (confirmPasswordController.text.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color:
                              doPasswordsMatch
                                  ? Colors.green.shade50
                                  : Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color:
                                doPasswordsMatch
                                    ? Colors.green.shade200
                                    : Colors.red.shade200,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              doPasswordsMatch
                                  ? Icons.check_circle
                                  : Icons.error,
                              size: 16,
                              color:
                                  doPasswordsMatch
                                      ? Colors.green.shade600
                                      : Colors.red.shade600,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              doPasswordsMatch
                                  ? 'Şifreler eşleşiyor'
                                  : 'Şifreler eşleşmiyor',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color:
                                    doPasswordsMatch
                                        ? Colors.green.shade700
                                        : Colors.red.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    if (isLoading) ...[
                      const SizedBox(height: 16),
                      const CircularProgressIndicator(),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isLoading ? null : () => Navigator.pop(context),
                  child: Text(
                    'İptal',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
                ElevatedButton(
                  onPressed:
                      (isPasswordValid && doPasswordsMatch && !isLoading)
                          ? () async {
                            if (currentPasswordController.text.trim().isEmpty) {
                              _showErrorSnackBar(
                                'Lütfen mevcut şifrenizi girin',
                              );
                              return;
                            }

                            setState(() {
                              isLoading = true;
                            });

                            try {
                              // 🔥 YENİ: _changePassword fonksiyonu çağrılıyor
                              await _changePassword(
                                currentPasswordController.text,
                                newPasswordController.text,
                              );

                              Navigator.pop(context);
                              _showSuccessSnackBar(
                                'Şifre başarıyla değiştirildi',
                              );
                            } catch (e) {
                              _showErrorSnackBar(e.toString());
                            } finally {
                              setState(() {
                                isLoading = false;
                              });
                            }
                          }
                          : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        (isPasswordValid && doPasswordsMatch)
                            ? Colors.blue.shade600
                            : Colors.grey.shade400,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Değiştir'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // 🔥 YENİ: Geri bildirim dialog - submitFeedback fonksiyonu kullanıyor
  void _showFeedbackDialog() {
    final TextEditingController feedbackController = TextEditingController();
    int rating = 5;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text('Geri Bildirim'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Uygulamayı değerlendirin:'),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      return IconButton(
                        onPressed: () {
                          setState(() {
                            rating = index + 1;
                          });
                        },
                        icon: Icon(
                          index < rating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 30,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: feedbackController,
                    maxLines: 5,
                    decoration: InputDecoration(
                      hintText: 'Görüşlerinizi bizimle paylaşın...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('İptal'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (feedbackController.text.trim().isEmpty) {
                      _showErrorSnackBar('Lütfen geri bildiriminizi yazın');
                      return;
                    }

                    try {
                      // 🔥 YENİ: _submitFeedback fonksiyonu çağrılıyor
                      await _submitFeedback(
                        rating: rating,
                        feedback: feedbackController.text,
                        platform: Theme.of(context).platform.toString(),
                        appVersion: _appVersion,
                      );

                      Navigator.pop(context);
                      _showSuccessSnackBar(
                        'Geri bildiriminiz gönderildi, teşekkürler!',
                      );
                    } catch (e) {
                      _showErrorSnackBar(e.toString());
                    }
                  },
                  child: const Text('Gönder'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // 🔥 YENİ: Hata raporu dialog - submitBugReport fonksiyonu kullanıyor
  void _showBugReportDialog() {
    final TextEditingController titleController = TextEditingController();
    final TextEditingController descriptionController = TextEditingController();
    String priority = 'Düşük';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text('Hata Bildir'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      labelText: 'Hata Başlığı',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      prefixIcon: const Icon(Icons.title),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: priority,
                    decoration: InputDecoration(
                      labelText: 'Öncelik Düzeyi',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      prefixIcon: const Icon(Icons.priority_high),
                    ),
                    items:
                        ['Düşük', 'Orta', 'Yüksek', 'Kritik'].map((
                          String value,
                        ) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                    onChanged: (String? newValue) {
                      setState(() {
                        priority = newValue!;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: descriptionController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: 'Hata Açıklaması',
                      hintText: 'Hatayı detaylı olarak açıklayın...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      prefixIcon: const Icon(Icons.description),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('İptal'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (titleController.text.trim().isEmpty ||
                        descriptionController.text.trim().isEmpty) {
                      _showErrorSnackBar('Lütfen tüm alanları doldurun');
                      return;
                    }

                    try {
                      // 🔥 YENİ: _submitBugReport fonksiyonu çağrılıyor
                      await _submitBugReport(
                        title: titleController.text,
                        description: descriptionController.text,
                        priority: priority,
                        platform: Theme.of(context).platform.toString(),
                        appVersion: _appVersion,
                      );

                      Navigator.pop(context);
                      _showSuccessSnackBar(
                        'Hata raporu gönderildi, teşekkürler!',
                      );
                    } catch (e) {
                      _showErrorSnackBar(e.toString());
                    }
                  },
                  child: const Text('Bildir'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _navigateToHelpCenter() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Yardım Merkezi'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.help_outline),
                  title: const Text('Sık Sorulan Sorular'),
                  onTap: () {
                    Navigator.pop(context);
                    _showSuccessSnackBar('SSS sayfası açılıyor...');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.book),
                  title: const Text('Kullanım Kılavuzu'),
                  onTap: () {
                    Navigator.pop(context);
                    _showSuccessSnackBar('Kullanım kılavuzu açılıyor...');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.video_library),
                  title: const Text('Video Eğitimler'),
                  onTap: () {
                    Navigator.pop(context);
                    _showSuccessSnackBar('Video eğitimler açılıyor...');
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kapat'),
              ),
            ],
          ),
    );
  }

  void _openLiveSupport() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Canlı Destek'),
            content: const Text(
              'Canlı destek hizmeti yakında aktif olacak. '
              'Şu anda geri bildirim formu üzerinden iletişime geçebilirsiniz.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Tamam'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _showFeedbackDialog();
                },
                child: const Text('Geri Bildirim Gönder'),
              ),
            ],
          ),
    );
  }

  void _openTermsOfService() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Kullanım Koşulları'),
            content: const SingleChildScrollView(
              child: Text(
                'Bu uygulamayı kullanarak aşağıdaki koşulları kabul etmiş olursunuz:\n\n'
                '1. Uygulamayı yasal amaçlar için kullanacaksınız.\n'
                '2. Kişisel bilgilerinizin doğruluğundan sorumlusunuz.\n'
                '3. Uygulamayı kötüye kullanmayacaksınız.\n'
                '4. Güncellemeleri takip edeceksiniz.\n\n'
                'Detaylı koşullar web sitemizde mevcuttur.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kapat'),
              ),
            ],
          ),
    );
  }

  void _openPrivacyPolicy() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Gizlilik Politikası'),
            content: const SingleChildScrollView(
              child: Text(
                'Gizliliğiniz bizim için önemlidir:\n\n'
                '• Kişisel verileriniz güvenli şekilde saklanır\n'
                '• Verileriniz üçüncü şahıslarla paylaşılmaz\n'
                '• Şifreleme teknolojileri kullanılır\n'
                '• KVKK uyumlu işlemler yapılır\n\n'
                'Detaylı politika web sitemizde mevcuttur.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kapat'),
              ),
            ],
          ),
    );
  }

  // 🔥 YENİ: Güncellenmiş çıkış yap dialog - _signOut fonksiyonu kullanıyor
  void _showLogoutDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(Icons.logout, color: Colors.red.shade600, size: 24),
              const SizedBox(width: 8),
              const Text('Çıkış Yap'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Hesabınızdan çıkış yapmak istediğinizden emin misiniz?',
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.orange.shade700,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Uygulama tamamen kapanacaktır.',
                        style: TextStyle(
                          color: Colors.orange.shade700,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'İptal',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  Navigator.pop(context);
                  _showLogoutProgress();

                  // 🔥 YENİ: _signOut fonksiyonu çağrılıyor
                  await _signOut();

                  await Future.delayed(const Duration(milliseconds: 1500));

                  SystemNavigator.pop();
                } catch (e) {
                  Navigator.pop(context);
                  _showErrorSnackBar('Çıkış yapılamadı: ${e.toString()}');
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.logout, size: 18),
                  const SizedBox(width: 6),
                  const Text(
                    'Çıkış Yap',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  void _showLogoutProgress() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
              ),
              const SizedBox(height: 20),
              const Text(
                'Çıkış yapılıyor...',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Text(
                'Lütfen bekleyin',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        );
      },
    );
  }
}
