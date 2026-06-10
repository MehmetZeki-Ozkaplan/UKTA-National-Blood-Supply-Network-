import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math';

// Firebase imports
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with TickerProviderStateMixin {
  // --- Controllers & Animations ---
  late final AnimationController _fadeController;
  late final AnimationController _slideController;
  late final AnimationController _counterController;
  late final AnimationController _pulseController;
  late final AnimationController _scaleController;
  late final AnimationController _bloodDropController;
  late final AnimationController _heartbeatController;

  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<int> _livesCounterAnimation;
  late final Animation<int> _donationCounterAnimation;
  late final Animation<double> _pulseAnimation;
  late final Animation<double> _bloodDropAnimation;
  late final Animation<double> _heartbeatAnimation;
  late final Animation<double> _scaleAnimation;

  // Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // --- Kullanıcı verileri (Firebase'den gelecek) ---
  bool _isLoading = true;
  String? _error;

  // 🔥 YENİ SCHEMA: Kullanıcı bilgileri
  String userName = "";
  String userBloodType = "";
  String userEmail = "";
  String userPhone = "";
  String tcNumber = "";
  String address = "";
  String city = "";
  String emergencyContact = "";
  DateTime? birthDate;
  String gender = "";
  double? weight;
  double? height;

  // 🔥 YENİ SCHEMA: healthInfo object
  Map<String, dynamic> healthInfo = {};
  bool hasChronicDisease = false;
  List<String> chronicDiseases = [];
  bool takesRegularMedicine = false;
  List<String> medicines = [];
  bool hasAllergy = false;
  List<String> allergies = [];
  bool isPregnant = false;
  bool hasRecentSurgery = false;
  bool hasRecentTravel = false;
  String? additionalNotes;

  // 🔥 YENİ SCHEMA: donationHistory object
  int donationCount = 0;
  DateTime? lastDonationDate;
  DateTime? nextEligibleDate;
  bool hasPreviousDonation = false;
  int livesSaved = 0;

  // 🔥 YENİ SCHEMA: healthCheck object
  bool healthCheckPerformed = false;
  DateTime? healthCheckDate;
  List<String> healthCheckImageUrls = [];
  bool isDonorEligible = true;
  String anemiaRisk = "unknown";
  double confidence = 0.0;
  List<String> recommendations = [];

  // 🔥 YENİ SCHEMA: gamification object
  int userLevel = 1;
  int currentXP = 0;
  List<String> achievements = [];
  List<String> badges = [];

  // 🔥 YENİ SCHEMA: preferences object
  bool notificationsEnabled = true;
  bool emailAlertsEnabled = true;
  bool darkMode = false;
  String language = "tr";

  // 🔥 YENİ SCHEMA: Sistem bilgileri
  String accountStatus = "active";
  bool isActive = true;
  bool isAvailable = true;
  DateTime? createdAt;
  DateTime? lastLoginAt;
  DateTime? updatedAt;

  // Hesaplanan değerler
  int nextLevelXP = 100;
  String lastDonationDisplayDate = "";
  String nextDonationDisplayDate = "";

  // --- Gizlilik ayarları ---
  bool _showPersonalInfo = true;
  bool _showContactInfo = false;
  bool _showHealthInfo = true;

  // --- Başarı rozetleri ---
  List<Map<String, dynamic>> achievementsList = [];

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadUserData();
  }

  void _initializeAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );
    _counterController = AnimationController(
      duration: const Duration(milliseconds: 1400),
      vsync: this,
    );
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1800),
      vsync: this,
    );
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _bloodDropController = AnimationController(
      duration: const Duration(milliseconds: 3200),
      vsync: this,
    );
    _heartbeatController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _scaleController,
      curve: Curves.easeOutBack,
    );

    _bloodDropAnimation = CurvedAnimation(
      parent: _bloodDropController,
      curve: Curves.linear,
    );

    _heartbeatAnimation = Tween<double>(begin: 1.0, end: 1.14).animate(
      CurvedAnimation(parent: _heartbeatController, curve: Curves.easeInOut),
    );
  }

  void _startAnimations() {
    _fadeController.forward();
    _slideController.forward();
    _scaleController.forward();

    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _counterController.forward();
    });

    _pulseController.repeat(reverse: true);
    _bloodDropController.repeat();
    _heartbeatController.repeat(reverse: true);
  }

  // 🔥 YENİ SCHEMA: Firebase'den kullanıcı verilerini yükle
  Future<void> _loadUserData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('Kullanıcı oturum açmamış');
      }

      print('📥 Kullanıcı verisi yükleniyor: ${currentUser.uid}');

      // Kullanıcı bilgilerini Firestore'dan çek
      final DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(currentUser.uid).get();

      if (!userDoc.exists) {
        throw Exception('Kullanıcı verisi bulunamadı');
      }

      final data = userDoc.data() as Map<String, dynamic>;

      // 🔥 YENİ SCHEMA: Verileri parse et
      setState(() {
        // === KİMLİK BİLGİLERİ ===
        userName = data['name'] ?? '';
        userBloodType = data['bloodGroup'] ?? '';
        userEmail = data['email'] ?? currentUser.email ?? '';
        userPhone = data['phone'] ?? '';
        tcNumber = data['tcNumber'] ?? '';
        address = data['address'] ?? '';
        city = data['city'] ?? '';
        emergencyContact = data['emergencyContact'] ?? '';
        gender = data['gender'] ?? '';
        weight = (data['weight'] as num?)?.toDouble();
        height = (data['height'] as num?)?.toDouble();

        // Doğum tarihi
        if (data['birthDate'] != null) {
          if (data['birthDate'] is Timestamp) {
            birthDate = (data['birthDate'] as Timestamp).toDate();
          }
        }

        // === SAĞLIK BİLGİLERİ (healthInfo object) ===
        healthInfo = data['healthInfo'] ?? {};
        hasChronicDisease = healthInfo['hasChronicDisease'] ?? false;
        chronicDiseases = List<String>.from(
          healthInfo['chronicDiseases'] ?? [],
        );
        takesRegularMedicine = healthInfo['takesRegularMedicine'] ?? false;
        medicines = List<String>.from(healthInfo['medicines'] ?? []);
        hasAllergy = healthInfo['hasAllergy'] ?? false;
        allergies = List<String>.from(healthInfo['allergies'] ?? []);
        isPregnant = healthInfo['isPregnant'] ?? false;
        hasRecentSurgery = healthInfo['hasRecentSurgery'] ?? false;
        hasRecentTravel = healthInfo['hasRecentTravel'] ?? false;
        additionalNotes = healthInfo['additionalNotes'];

        // === BAĞIŞ GEÇMİŞİ (donationHistory object) ===
        final donationHistory = data['donationHistory'] ?? {};
        donationCount = donationHistory['totalDonations'] ?? 0;
        hasPreviousDonation = donationHistory['hasPreviousDonation'] ?? false;
        livesSaved = donationHistory['livesSaved'] ?? 0;

        if (donationHistory['lastDonationDate'] != null) {
          lastDonationDate =
              (donationHistory['lastDonationDate'] as Timestamp).toDate();
        }
        if (donationHistory['nextEligibleDate'] != null) {
          nextEligibleDate =
              (donationHistory['nextEligibleDate'] as Timestamp).toDate();
        }

        // === SAĞLIK KONTROL (healthCheck object) ===
        final healthCheck = data['healthCheck'] ?? {};
        healthCheckPerformed = healthCheck['performed'] ?? false;
        healthCheckImageUrls = List<String>.from(
          healthCheck['imageUrls'] ?? [],
        );

        if (healthCheck['date'] != null) {
          healthCheckDate = (healthCheck['date'] as Timestamp).toDate();
        }

        final healthCheckResult = healthCheck['result'];
        if (healthCheckResult != null) {
          isDonorEligible = healthCheckResult['isDonorEligible'] ?? true;
          anemiaRisk = healthCheckResult['anemiaRisk'] ?? 'unknown';
          confidence =
              (healthCheckResult['confidence'] as num?)?.toDouble() ?? 0.0;
          recommendations = List<String>.from(
            healthCheckResult['recommendations'] ?? [],
          );
        }

        // === GAMİFİCATION (gamification object) ===
        final gamification = data['gamification'] ?? {};
        userLevel = gamification['level'] ?? 1;
        currentXP = gamification['xp'] ?? 0;
        achievements = List<String>.from(gamification['achievements'] ?? []);
        badges = List<String>.from(gamification['badges'] ?? []);

        // === PREFERENCES (preferences object) ===
        final preferences = data['preferences'] ?? {};
        notificationsEnabled = preferences['notifications'] ?? true;
        emailAlertsEnabled = preferences['emailAlerts'] ?? true;
        darkMode = preferences['darkMode'] ?? false;
        language = preferences['language'] ?? 'tr';

        // === HESAP DURUMU ===
        accountStatus = data['accountStatus'] ?? 'active';
        isActive = data['isActive'] ?? true;
        isAvailable = data['isAvailable'] ?? true;

        // === SİSTEM BİLGİLERİ ===
        if (data['createdAt'] != null) {
          createdAt = (data['createdAt'] as Timestamp).toDate();
        }
        if (data['lastLoginAt'] != null) {
          lastLoginAt = (data['lastLoginAt'] as Timestamp).toDate();
        }
        if (data['updatedAt'] != null) {
          updatedAt = (data['updatedAt'] as Timestamp).toDate();
        }

        // Hesaplanan değerler
        _calculateDerivedValues();

        _isLoading = false;

        print('✅ Kullanıcı verisi yüklendi');
        print('🩸 Kan Grubu: $userBloodType');
        print('📊 Toplam Bağış: $donationCount');
        print('❤️ Kurtarılan Can: $livesSaved');
        print('⭐ Seviye: $userLevel, XP: $currentXP');
      });

      // Animasyonları başlat
      _startAnimations();
      _initializeCounterAnimations();
      _generateAchievements();
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });

      print('❌ Veri yükleme hatası: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Veriler yüklenirken hata: $e'),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    }
  }

  void _calculateDerivedValues() {
    // livesSaved zaten donationHistory'den geliyor
    // Ama güvenlik için kontrol
    if (livesSaved == 0 && donationCount > 0) {
      livesSaved = donationCount * 3;
    }

    // XP zaten gamification'dan geliyor
    // Level hesaplama (her 250 XP'de bir level)
    if (userLevel == 1 && currentXP > 0) {
      userLevel = (currentXP / 250).floor() + 1;
    }
    nextLevelXP = userLevel * 250;

    // Tarih formatları
    if (lastDonationDate != null) {
      lastDonationDisplayDate =
          '${lastDonationDate!.day.toString().padLeft(2, '0')}.${lastDonationDate!.month.toString().padLeft(2, '0')}.${lastDonationDate!.year}';
    }

    if (nextEligibleDate != null) {
      nextDonationDisplayDate =
          '${nextEligibleDate!.day.toString().padLeft(2, '0')}.${nextEligibleDate!.month.toString().padLeft(2, '0')}.${nextEligibleDate!.year}';
    }
  }

  void _initializeCounterAnimations() {
    _livesCounterAnimation = IntTween(begin: 0, end: livesSaved).animate(
      CurvedAnimation(parent: _counterController, curve: Curves.easeOutCubic),
    );

    _donationCounterAnimation = IntTween(begin: 0, end: donationCount).animate(
      CurvedAnimation(parent: _counterController, curve: Curves.easeOutCubic),
    );
  }

  void _generateAchievements() {
    achievementsList = [
      {
        "title": "İlk Bağış",
        "description": "İlk kan bağışını yaptı",
        "icon": Icons.favorite,
        "achieved": badges.contains("İlk Bağış") || donationCount >= 1,
        "color": Colors.red,
        "date":
            donationCount >= 1
                ? (createdAt != null
                    ? '${createdAt!.day.toString().padLeft(2, '0')}.${createdAt!.month.toString().padLeft(2, '0')}.${createdAt!.year}'
                    : 'Tarih yok')
                : null,
        "progress": donationCount >= 1 ? 100 : (donationCount * 100),
      },
      {
        "title": "5 Bağış",
        "description": "5 kan bağışı tamamladı",
        "icon": Icons.volunteer_activism,
        "achieved": badges.contains("5 Bağış") || donationCount >= 5,
        "color": Colors.orange,
        "date": donationCount >= 5 ? lastDonationDisplayDate : null,
        "progress":
            donationCount >= 5 ? 100 : ((donationCount / 5) * 100).round(),
      },
      {
        "title": "Hayat Kurtarıcı",
        "description": "10 can kurtardı",
        "icon": Icons.local_hospital,
        "achieved":
            achievements.contains("Hayat Kurtarıcı") || livesSaved >= 10,
        "color": Colors.green,
        "date": livesSaved >= 10 ? lastDonationDisplayDate : null,
        "progress": livesSaved >= 10 ? 100 : ((livesSaved / 10) * 100).round(),
      },
      {
        "title": "Süper Kahraman",
        "description": "25 bağış hedefi",
        "icon": Icons.star,
        "achieved": badges.contains("Süper Kahraman") || donationCount >= 25,
        "color": Colors.amber,
        "progress":
            donationCount >= 25 ? 100 : ((donationCount / 25) * 100).round(),
      },
    ];
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _counterController.dispose();
    _pulseController.dispose();
    _scaleController.dispose();
    _bloodDropController.dispose();
    _heartbeatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: _buildAppBar(),
      body:
          _isLoading
              ? _buildLoadingWidget()
              : _error != null
              ? _buildErrorWidget()
              : RefreshIndicator(
                onRefresh: _refreshProfile,
                color: Colors.red.shade600,
                strokeWidth: 2.5,
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  child: Column(
                    children: [
                      _buildProfileHeader(),
                      _buildQuickStats(),
                      const SizedBox(height: 20),
                      _buildActionCards(),
                      const SizedBox(height: 20),
                      _buildAchievementsSection(),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
    );
  }

  Widget _buildLoadingWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.red.shade600),
          ),
          const SizedBox(height: 16),
          Text(
            'Profil bilgileri yükleniyor...',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red.shade400),
            const SizedBox(height: 16),
            Text(
              'Profil bilgileri yüklenirken hata oluştu',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade800,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? 'Bilinmeyen hata',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadUserData,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
              child: const Text('Tekrar Dene'),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.red.shade600,
      elevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
        onPressed: () => Navigator.pop(context),
        tooltip: 'Geri',
      ),
      title: const Text(
        'Profilim',
        style: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.share, color: Colors.white, size: 18),
          tooltip: 'Paylaş',
          onPressed: _shareProfile,
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: Colors.white, size: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          offset: const Offset(0, 40),
          onSelected: _handleMenuSelection,
          itemBuilder:
              (context) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 18, color: Colors.black87),
                      SizedBox(width: 12),
                      Text('Düzenle', style: TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'settings',
                  child: Row(
                    children: [
                      Icon(Icons.settings, size: 18, color: Colors.black87),
                      SizedBox(width: 12),
                      Text('Ayarlar', style: TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(Icons.logout, size: 18, color: Colors.red),
                      SizedBox(width: 12),
                      Text(
                        'Çıkış Yap',
                        style: TextStyle(fontSize: 14, color: Colors.red),
                      ),
                    ],
                  ),
                ),
              ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildProfileHeader() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.red.shade500, Colors.red.shade700],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Stack(
        children: [
          ...List.generate(2, (index) => _buildFloatingBloodDrop(index)),
          FadeTransition(
            opacity: _fadeAnimation,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _changeProfilePhoto,
                    child: Hero(
                      tag: 'profile_photo',
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.12),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Stack(
                          children: [
                            Center(
                              child: CircleAvatar(
                                radius: 44,
                                backgroundColor: Colors.red.shade50,
                                child: Text(
                                  userName.isNotEmpty
                                      ? userName.substring(0, 1).toUpperCase()
                                      : 'U',
                                  style: TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.red.shade600,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 2,
                              right: 2,
                              child: Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.grey.shade200,
                                    width: 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.08),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  Icons.camera_alt,
                                  color: Colors.grey.shade600,
                                  size: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    userName.isNotEmpty ? userName : 'Kullanıcı Adı',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildBloodTypeWidget(),
                  const SizedBox(height: 16),
                  _buildLevelProgress(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingBloodDrop(int index) {
    return AnimatedBuilder(
      animation: _bloodDropAnimation,
      builder: (context, _) {
        final t = (_bloodDropAnimation.value + (index * 0.4)) % 1.0;
        return Positioned(
          left: 70 + (index * 90.0) + (10 * sin(t * 2 * pi)),
          top: 36 + (t * 180) + (6 * cos(t * 4 * pi)),
          child: Opacity(
            opacity: (sin(t * pi) * 0.18).clamp(0.0, 1.0),
            child: const Icon(Icons.water_drop, color: Colors.white24, size: 8),
          ),
        );
      },
    );
  }

  Widget _buildBloodTypeWidget() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.28), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _heartbeatAnimation,
            builder:
                (_, child) => Transform.scale(
                  scale: 0.92 + (_heartbeatAnimation.value * 0.08),
                  child: child,
                ),
            child: const Icon(Icons.bloodtype, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 8),
          Text(
            'Kan Grubu: ${userBloodType.isNotEmpty ? userBloodType : '—'}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelProgress() {
    final progress =
        nextLevelXP > 0 ? (currentXP / nextLevelXP).clamp(0.0, 1.0) : 0.0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.star, color: Colors.amber.shade200, size: 18),
              const SizedBox(width: 6),
              Text(
                'Seviye $userLevel',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              minHeight: 6,
              value: progress,
              backgroundColor: Colors.white.withOpacity(0.25),
              valueColor: AlwaysStoppedAnimation<Color>(Colors.orange.shade300),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$currentXP / $nextLevelXP XP',
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        children: [
          SlideTransition(
            position: _slideAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: AnimatedBuilder(
                animation: _pulseAnimation,
                builder:
                    (_, child) => Transform.scale(
                      scale: _pulseAnimation.value,
                      child: child,
                    ),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Colors.red.shade400, Colors.red.shade600],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.withOpacity(0.20),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedBuilder(
                            animation: _heartbeatAnimation,
                            builder:
                                (_, child) => Transform.scale(
                                  scale: _heartbeatAnimation.value,
                                  child: child,
                                ),
                            child: const Icon(
                              Icons.favorite,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Hayat Kurtaran',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.95),
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      AnimatedBuilder(
                        animation: _livesCounterAnimation,
                        builder:
                            (_, __) => Column(
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 250),
                                  transitionBuilder:
                                      (child, anim) => ScaleTransition(
                                        scale: anim,
                                        child: child,
                                      ),
                                  child: Text(
                                    '${_livesCounterAnimation.value}',
                                    key: ValueKey<int>(
                                      _livesCounterAnimation.value,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 34,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      height: 1.0,
                                    ),
                                  ),
                                ),
                                Text(
                                  'kişiye yeni bir başlangıç verdiniz',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.white.withOpacity(0.92),
                                    height: 1.2,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                      ),
                      const SizedBox(height: 12),
                      AnimatedBuilder(
                        animation: _donationCounterAnimation,
                        builder:
                            (_, __) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${_donationCounterAnimation.value} bağış ile',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildInfoSections(),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildMiniStatCard(
                  'Son Bağış',
                  _getTimeSinceLastDonation(),
                  Icons.access_time,
                  Colors.blue.shade600,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMiniStatCard(
                  'Sonraki Bağış',
                  _getDaysToNextDonation(),
                  Icons.calendar_today,
                  _canDonateNext()
                      ? Colors.green.shade600
                      : Colors.orange.shade600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Semantics(
      label: title,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🔥 YENİ: Tarih hesaplama yardımcıları - nextEligibleDate kullanıyor
  String _getTimeSinceLastDonation() {
    if (lastDonationDate == null) return '—';

    final now = DateTime.now();
    final diff = now.difference(lastDonationDate!);
    final months = (diff.inDays / 30).floor();

    if (months >= 1) return '$months ay önce';
    final weeks = (diff.inDays / 7).floor();
    if (weeks >= 1) return '$weeks hafta önce';
    if (diff.inDays > 0) return '${diff.inDays} gün önce';
    if (diff.inHours > 0) return '${diff.inHours} saat önce';
    return 'Az önce';
  }

  String _getDaysToNextDonation() {
    if (nextEligibleDate == null) return '—';

    final today = DateTime.now();
    final diffDays =
        nextEligibleDate!
            .difference(DateTime(today.year, today.month, today.day))
            .inDays;

    if (diffDays < 0) return 'Uygun';
    if (diffDays == 0) return 'Bugün';
    return '$diffDays gün kaldı';
  }

  bool _canDonateNext() {
    if (nextEligibleDate == null) return true;

    final today = DateTime.now();
    return !nextEligibleDate!.isAfter(
      DateTime(today.year, today.month, today.day),
    );
  }

  Widget _buildActionCards() {
    return SlideTransition(
      position: _slideAnimation,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _buildActionCard(
                    'Bağış Yap',
                    'Hayat kurtar',
                    Icons.favorite,
                    Colors.red,
                    _navigateToDonation,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionCard(
                    'Geçmiş',
                    'Bağışlarını gör',
                    Icons.history,
                    Colors.blue,
                    _showDonationHistory,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildActionCard(
                    'QR Kod',
                    'Hızlı erişim',
                    Icons.qr_code,
                    Colors.green,
                    _showQRCode,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionCard(
                    'Acil Kontak',
                    'Acil durumlar',
                    Icons.emergency,
                    Colors.orange,
                    _openEmergencyContacts,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Semantics(
      button: true,
      label: title,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.12)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: TextStyle(
                  color: color,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAchievementsSection() {
    return SlideTransition(
      position: _slideAnimation,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Başarı Rozetleri',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Colors.grey.shade800,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${achievementsList.where((a) => a['achieved'] == true).length}/${achievementsList.length}',
                    style: TextStyle(
                      color: Colors.green.shade700,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 85,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: achievementsList.length,
                itemBuilder: (context, index) {
                  final achievement = achievementsList[index];
                  return Container(
                    margin: EdgeInsets.only(
                      right: index == achievementsList.length - 1 ? 0 : 16,
                    ),
                    child: _buildAchievementBadge(achievement),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementBadge(Map<String, dynamic> achievement) {
    final achieved = achievement['achieved'] == true;
    final Color baseColor =
        achieved ? (achievement['color'] as Color) : Colors.grey.shade400;

    return GestureDetector(
      onTap: () => _showAchievementDetail(achievement),
      child: SizedBox(
        width: 68,
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient:
                    achieved
                        ? LinearGradient(
                          colors: [
                            baseColor.withOpacity(0.14),
                            baseColor.withOpacity(0.24),
                          ],
                        )
                        : LinearGradient(
                          colors: [Colors.grey.shade100, Colors.grey.shade200],
                        ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color:
                      achieved
                          ? baseColor.withOpacity(0.30)
                          : Colors.grey.shade300,
                  width: 1.3,
                ),
              ),
              child: Center(
                child: Icon(
                  achievement['icon'] as IconData,
                  color: baseColor,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              achievement['title'] as String,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: achieved ? Colors.grey.shade800 : Colors.grey.shade500,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // Bilgi bölümleri
  Widget _buildInfoSections() {
    return SlideTransition(
      position: _slideAnimation,
      child: Column(
        children: [
          _buildPersonalInfoSection(),
          const SizedBox(height: 16),
          _buildHealthInfoSection(),
          const SizedBox(height: 16),
          _buildDonationInfoSection(),
        ],
      ),
    );
  }

  Widget _buildPersonalInfoSection() {
    return _infoCard(
      leadingIcon: Icons.person,
      leadingBg: Colors.blue.shade50,
      leadingColor: Colors.blue.shade600,
      title: 'Kişisel Bilgiler',
      // ✅ trailing parametresini kaldırdık (Switch artık yok)
      child: Column(
        children: [
          const SizedBox(height: 12),
          _buildInfoRow(
            Icons.email,
            'E-posta',
            userEmail.isNotEmpty ? userEmail : '—',
            // ✅ Artık doğrudan gösteriliyor
          ),
          _buildInfoRow(
            Icons.phone,
            'Telefon',
            userPhone.isNotEmpty ? userPhone : '—',
            // ✅ Artık doğrudan gösteriliyor
          ),
          _buildInfoRow(
            Icons.location_city,
            'Şehir',
            city.isNotEmpty ? city : '—',
          ),
          _buildInfoRow(
            Icons.cake,
            'Doğum Tarihi',
            birthDate != null
                ? '${birthDate!.day.toString().padLeft(2, '0')}.${birthDate!.month.toString().padLeft(2, '0')}.${birthDate!.year}'
                : '—',
          ),
          _buildInfoRow(
            Icons.credit_card,
            'TC Kimlik',
            tcNumber.isNotEmpty ? tcNumber : '—',
            // ✅ Artık doğrudan gösteriliyor
          ),
        ],
      ),
    );
  }

  Widget _buildHealthInfoSection() {
    return _infoCard(
      leadingIcon: Icons.medical_services,
      leadingBg: Colors.green.shade50,
      leadingColor: Colors.green.shade600,
      title: 'Sağlık Bilgileri',
      child: Column(
        children: [
          const SizedBox(height: 12),
          _buildInfoRow(
            Icons.bloodtype,
            'Kan Grubu',
            _showHealthInfo
                ? (userBloodType.isNotEmpty ? userBloodType : '—')
                : '••',
          ),
          _buildInfoRow(
            Icons.monitor_weight,
            'Kilo',
            _showHealthInfo
                ? (weight != null ? '${weight!.toInt()} kg' : '—')
                : '•• kg',
          ),
          _buildInfoRow(
            Icons.height,
            'Boy',
            _showHealthInfo
                ? (height != null ? '${height!.toInt()} cm' : '—')
                : '••• cm',
          ),
          if (hasChronicDisease && chronicDiseases.isNotEmpty)
            _buildInfoRow(
              Icons.warning,
              'Kronik Hastalık',
              chronicDiseases.join(', '),
            ),
          if (takesRegularMedicine && medicines.isNotEmpty)
            _buildInfoRow(Icons.medication, 'İlaçlar', medicines.join(', ')),
          if (hasAllergy && allergies.isNotEmpty)
            _buildInfoRow(Icons.sick, 'Alerjiler', allergies.join(', ')),
          if (healthCheckPerformed)
            _buildInfoRowWithStatus(
              Icons.health_and_safety,
              'Sağlık Tarama',
              isDonorEligible ? 'Uygun' : 'Kontrol Gerekli',
              isDonorEligible ? Colors.green : Colors.orange,
            ),
          if (healthCheckPerformed && anemiaRisk != 'unknown')
            _buildInfoRowWithStatus(
              Icons.analytics,
              'Anemi Riski',
              anemiaRisk == 'low'
                  ? 'Düşük'
                  : anemiaRisk == 'medium'
                  ? 'Orta'
                  : 'Yüksek',
              anemiaRisk == 'low'
                  ? Colors.green
                  : anemiaRisk == 'medium'
                  ? Colors.orange
                  : Colors.red,
            ),
        ],
      ),
    );
  }

  Widget _buildDonationInfoSection() {
    return _infoCard(
      leadingIcon: Icons.favorite,
      leadingBg: Colors.red.shade50,
      leadingColor: Colors.red.shade600,
      title: 'Bağış Bilgileri',
      child: Column(
        children: [
          const SizedBox(height: 12),
          _buildInfoRow(
            Icons.history,
            'Son Bağış',
            lastDonationDisplayDate.isNotEmpty
                ? lastDonationDisplayDate
                : 'Henüz bağış yok',
          ),
          if (nextDonationDisplayDate.isNotEmpty)
            _buildInfoRowWithStatus(
              Icons.schedule,
              'Sonraki Bağış',
              nextDonationDisplayDate,
              _canDonateNext() ? Colors.green : Colors.orange,
            ),
          _buildInfoRow(
            Icons.volunteer_activism,
            'Toplam Bağış',
            '$donationCount bağış',
          ),
          _buildInfoRow(
            Icons.favorite_border,
            'Kurtarılan Can',
            '$livesSaved kişi',
          ),
          const SizedBox(height: 16),
          _buildNextDonationCountdown(),
        ],
      ),
    );
  }

  Widget _infoCard({
    required IconData leadingIcon,
    required Color leadingBg,
    required Color leadingColor,
    required String title,
    Widget? trailing,
    required Widget child,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: leadingBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(leadingIcon, color: leadingColor, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.grey.shade800,
                  ),
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          child,
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade500),
          const SizedBox(width: 12),
          Text(
            '$label:',
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Colors.grey.shade800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRowWithStatus(
    IconData icon,
    String label,
    String value,
    Color statusColor,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: statusColor),
          const SizedBox(width: 12),
          Text(
            '$label:',
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextDonationCountdown() {
    if (nextEligibleDate == null && lastDonationDate == null) {
      // Hiç bağış yapılmamış
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.blue.shade50, Colors.blue.shade100],
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.blue,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.volunteer_activism,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'İlk bağışınızı yapmaya hazırsınız!',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: Colors.blue.shade800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Hayat kurtarmaya şimdi başlayın',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final today = DateTime.now();
    final days =
        nextEligibleDate == null
            ? null
            : nextEligibleDate!
                .difference(DateTime(today.year, today.month, today.day))
                .inDays;

    final statusText =
        days == null
            ? 'Tarih bilgisi yok'
            : days < 0
            ? 'Bağış için uygunsunuz'
            : days == 0
            ? 'Bağış günü: Bugün'
            : 'Sonraki bağışa $days gün kaldı';

    final isOk = days != null && days <= 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors:
              isOk
                  ? [Colors.green.shade50, Colors.green.shade100]
                  : [Colors.orange.shade50, Colors.orange.shade100],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isOk ? Colors.green : Colors.orange,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.timer, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusText,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color:
                        isOk ? Colors.green.shade800 : Colors.orange.shade800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isOk
                      ? 'İsterseniz bugün bağış yapabilirsiniz'
                      : 'Yakında tekrar bağış yapabilirsiniz',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Action methods
  Future<void> _refreshProfile() async {
    await _loadUserData();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Profil güncellendi'),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  void _shareProfile() {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Profil paylaşılıyor...'),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _handleMenuSelection(String value) {
    switch (value) {
      case 'edit':
        _editProfile();
        break;
      case 'settings':
        _openAccountSettings();
        break;
      case 'logout':
        _logout();
        break;
    }
  }

  Future<void> _logout() async {
    try {
      await _auth.signOut();

      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/login');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Çıkış yapılırken hata: $e'),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    }
  }

  void _changeProfilePhoto() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder:
          (context) => Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Profil Fotoğrafını Değiştir',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.grey.shade800,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _buildPhotoOption(
                        'Kamera',
                        Icons.camera_alt,
                        Colors.blue,
                        () {
                          Navigator.pop(context);
                          // TODO: Kamera ile fotoğraf çekme işlemi
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildPhotoOption(
                        'Galeri',
                        Icons.photo_library,
                        Colors.green,
                        () {
                          Navigator.pop(context);
                          // TODO: Galeriden fotoğraf seçme işlemi
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
    );
  }

  Widget _buildPhotoOption(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.18)),
        ),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToDonation() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Bağış sayfasına yönlendiriliyor...'),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showDonationHistory() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Bağış geçmişi açılıyor...'),
        backgroundColor: Colors.blue.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showQRCode() {
    showDialog(
      context: context,
      builder:
          (context) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'QR Kodunuz',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    width: 180,
                    height: 180,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.qr_code,
                          size: 80,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tcNumber.isNotEmpty ? tcNumber : 'TC: ***',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Kapat',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  void _openEmergencyContacts() {
    showDialog(
      context: context,
      builder:
          (context) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.emergency,
                          color: Colors.orange.shade600,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Acil Durum Kişisi',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.grey.shade800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (emergencyContact.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Acil Durum İletişim',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.orange.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            emergencyContact,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.orange.shade800,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Acil durum kişisi tanımlanmamış',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange.shade600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Kapat',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  void _showAchievementDetail(Map<String, dynamic> achievement) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        final achieved = achievement['achieved'] == true;
        final Color baseColor =
            achieved ? (achievement['color'] as Color) : Colors.grey.shade600;

        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        baseColor.withOpacity(0.15),
                        baseColor.withOpacity(0.25),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    achievement['icon'] as IconData,
                    color: baseColor,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  achievement['title'] as String,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  achievement['description'] as String,
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                if (!achieved)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'İlerleme',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${achievement['progress']}%',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade800,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: (achievement['progress'] as num) / 100.0,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: AlwaysStoppedAnimation<Color>(baseColor),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: Colors.green.shade600,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Kazanıldı: ${achievement['date'] ?? 'Tarih yok'}',
                          style: TextStyle(
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Tamam',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _editProfile() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Profil düzenleme sayfası açılıyor...'),
        backgroundColor: Colors.blue.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _openAccountSettings() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Hesap ayarları açılıyor...'),
        backgroundColor: Colors.grey.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}
