import 'package:flutter/material.dart';
import 'dart:async';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Local imports
import 'profile_screen.dart';
import 'calendar_screen.dart';
import 'settings_screen.dart';
import 'blood_request_screen.dart';
import 'package:sifa_donor/data/services/location_service.dart';
import 'package:sifa_donor/data/services/map_service.dart';

// === 🔥 YENİ MODELS - Güncellenmiş Koleksiyon Yapısına Göre ===

class BloodRequest {
  final String id;
  final String hospitalName;
  final String hospitalId;
  final String bloodGroup;
  final String urgencyLevel;
  final String distance;
  final String contactNumber;
  final String contactPerson;
  final bool isMyBloodType;
  final DateTime createdAt;
  final DateTime lastUpdated;
  final int waitingPatients;
  final bool isVerified;
  final int unitsNeeded;
  final int unitsRemaining;
  final String departmentName;
  final String status;

  BloodRequest({
    required this.id,
    required this.hospitalName,
    required this.hospitalId,
    required this.bloodGroup,
    required this.urgencyLevel,
    required this.distance,
    required this.contactNumber,
    required this.contactPerson,
    required this.isMyBloodType,
    required this.createdAt,
    required this.lastUpdated,
    required this.waitingPatients,
    required this.isVerified,
    required this.unitsNeeded,
    required this.unitsRemaining,
    required this.departmentName,
    required this.status,
  });

  factory BloodRequest.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    return BloodRequest(
      id: doc.id,
      hospitalName: data['hospitalName'] ?? '',
      hospitalId: data['hospitalId'] ?? '',
      bloodGroup: data['bloodGroup'] ?? '',
      urgencyLevel: data['urgencyLevel'] ?? 'normal',
      distance: '0 km', // Hesaplanacak
      contactNumber: data['contactNumber'] ?? '',
      contactPerson: data['contactPerson'] ?? '',
      isMyBloodType: false, // Sonra hesaplanacak
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastUpdated:
          (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      waitingPatients: data['waitingPatients'] ?? 0,
      isVerified: data['isVerified'] ?? false,
      unitsNeeded: data['unitsNeeded'] ?? 0,
      unitsRemaining: data['unitsRemaining'] ?? 0,
      departmentName: data['departmentName'] ?? '',
      status: data['status'] ?? 'active',
    );
  }
}

class DonorProfile {
  final String uid;
  final String name;
  final String bloodGroup;
  final int totalDonations;
  final bool canDonate;
  final int daysUntilNextDonation;
  final int livesSaved;
  final DateTime? lastDonationDate;
  final DateTime? nextEligibleDate;
  final List<String> achievements;
  final String email;
  final String phone;

  DonorProfile({
    required this.uid,
    required this.name,
    required this.bloodGroup,
    this.totalDonations = 0,
    this.canDonate = true,
    this.daysUntilNextDonation = 0,
    this.livesSaved = 0,
    this.lastDonationDate,
    this.nextEligibleDate,
    this.achievements = const [],
    this.email = '',
    this.phone = '',
  });

  factory DonorProfile.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    // donationHistory'den bilgileri al
    Map<String, dynamic> donationHistory =
        data['donationHistory'] as Map<String, dynamic>? ?? {};

    DateTime? lastDonation;
    if (donationHistory['lastDonationDate'] != null) {
      lastDonation =
          (donationHistory['lastDonationDate'] as Timestamp).toDate();
    }

    DateTime? nextEligible;
    if (donationHistory['nextEligibleDate'] != null) {
      nextEligible =
          (donationHistory['nextEligibleDate'] as Timestamp).toDate();
    }

    bool canDonate = true;
    int daysUntilNext = 0;

    if (nextEligible != null) {
      final daysUntilEligible = nextEligible.difference(DateTime.now()).inDays;
      if (daysUntilEligible > 0) {
        canDonate = false;
        daysUntilNext = daysUntilEligible;
      }
    }

    int totalDonations = donationHistory['totalDonations'] ?? 0;
    int livesSaved = donationHistory['livesSaved'] ?? (totalDonations * 3);

    // Gamification'dan başarıları al
    Map<String, dynamic> gamification =
        data['gamification'] as Map<String, dynamic>? ?? {};
    List<String> badges = List<String>.from(gamification['badges'] ?? []);

    // Eğer badges boşsa, donation sayısına göre oluştur
    if (badges.isEmpty && totalDonations > 0) {
      badges = [];
      if (totalDonations > 0) badges.add('İlk Bağış');
      if (totalDonations >= 3) badges.add('Düzenli Bağışçı');
      if (totalDonations >= 5) badges.add('5 Bağış');
      if (totalDonations >= 10) badges.add('Kahraman');
    }

    return DonorProfile(
      uid: doc.id,
      name: data['name'] ?? '',
      bloodGroup: data['bloodGroup'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      totalDonations: totalDonations,
      canDonate: canDonate,
      daysUntilNextDonation: daysUntilNext,
      livesSaved: livesSaved,
      lastDonationDate: lastDonation,
      nextEligibleDate: nextEligible,
      achievements: badges,
    );
  }
}

class CommunityStats {
  final int todayDonations;
  final int thisMonthDonations;
  final int thisWeekDonations;
  final int livesSavedToday;
  final String lastDonorName;
  final int activeRequests;
  final int totalUsers;

  CommunityStats({
    required this.todayDonations,
    required this.thisMonthDonations,
    required this.thisWeekDonations,
    required this.livesSavedToday,
    required this.lastDonorName,
    required this.activeRequests,
    required this.totalUsers,
  });

  factory CommunityStats.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    // today bilgilerini al
    Map<String, dynamic> today = data['today'] as Map<String, dynamic>? ?? {};
    Map<String, dynamic> thisWeek =
        data['thisWeek'] as Map<String, dynamic>? ?? {};
    Map<String, dynamic> thisMonth =
        data['thisMonth'] as Map<String, dynamic>? ?? {};
    Map<String, dynamic> allTime =
        data['allTime'] as Map<String, dynamic>? ?? {};

    return CommunityStats(
      todayDonations: today['donations'] ?? 0,
      thisWeekDonations: thisWeek['donations'] ?? 0,
      thisMonthDonations: thisMonth['donations'] ?? 0,
      livesSavedToday: today['livesSaved'] ?? 0,
      lastDonorName: today['lastDonorName'] ?? 'Bilinmiyor',
      activeRequests: today['activeRequests'] ?? 0,
      totalUsers: allTime['totalUsers'] ?? 0,
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _selectedIndex = 2;
  bool _isDarkMode = false;
  Timer? _updateTimer;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Servisler
  final LocationService _locationService = LocationService();
  final MapService _mapService = MapService();

  // Kullanıcı verisi
  DonorProfile? _donor;
  CommunityStats? _communityStats;
  List<BloodRequest> _urgentRequests = [];

  // Hastane verileri
  List<HospitalLocation> _nearbyHospitals = [];
  Position? _currentPosition;
  bool _isLoadingHospitals = false;

  // Loading states
  bool _isLoadingProfile = true;
  bool _isLoadingStats = true;
  bool _isLoadingRequests = true;

  @override
  void initState() {
    super.initState();
    _startUpdateTimer();
    _initializeAnimations();
    _loadUserData();
    _loadCommunityData();
    _loadUrgentRequests();
    _loadNearbyHospitals();
  }

  void _initializeAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _pulseController.repeat(reverse: true);
  }

  // 🔥 YENİ: Hospitals koleksiyonundan yakındaki hastaneleri yükle
  Future<void> _loadNearbyHospitals() async {
    setState(() {
      _isLoadingHospitals = true;
    });

    try {
      bool serviceEnabled = await _locationService.isLocationServiceEnabled();

      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Lütfen cihazınızın konum servisini açın'),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 4),
              action: SnackBarAction(
                label: 'Ayarlar',
                textColor: Colors.white,
                onPressed: () async {
                  await _locationService.openLocationSettings();
                },
              ),
            ),
          );
        }
        setState(() {
          _isLoadingHospitals = false;
        });
        return;
      }

      Position? position = await _locationService.getCurrentLocation();

      if (position == null) {
        if (mounted) {
          LocationPermission permission =
              await _locationService.checkPermission();
          String message = 'Konum izni verilmedi. Hastaneler yüklenemedi.';

          if (permission == LocationPermission.deniedForever) {
            message =
                'Konum izni kalıcı olarak reddedildi.\nLütfen uygulama ayarlarından izin verin.';
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: 'Ayarlar',
                textColor: Colors.white,
                onPressed: () async {
                  await _locationService.openAppSettings();
                },
              ),
            ),
          );
        }
        setState(() {
          _isLoadingHospitals = false;
        });
        return;
      }

      setState(() {
        _currentPosition = position;
      });

      print('📍 Kullanıcı konumu: ${position.latitude}, ${position.longitude}');

      // Overpass API ile hastane ara
      List<HospitalLocation> hospitals = await _mapService
          .searchNearbyHospitals(
            latitude: position.latitude,
            longitude: position.longitude,
            radius: 5000,
            limit: 10,
          );

      print('📦 API\'den ${hospitals.length} hastane döndü');

      if (hospitals.isEmpty) {
        print('⚠️ 5km içinde hastane yok, 10km deneniyor...');
        hospitals = await _mapService.searchNearbyHospitals(
          latitude: position.latitude,
          longitude: position.longitude,
          radius: 10000,
          limit: 10,
        );
      }

      // Mesafeleri hesapla
      for (int i = 0; i < hospitals.length; i++) {
        double distance = _locationService.calculateDistance(
          position.latitude,
          position.longitude,
          hospitals[i].latitude,
          hospitals[i].longitude,
        );
        hospitals[i] = hospitals[i].copyWith(distance: distance);
      }

      hospitals.sort((a, b) => (a.distance ?? 0).compareTo(b.distance ?? 0));

      print('✅ ${hospitals.length} hastane bulundu ve sıralandı');

      if (mounted) {
        setState(() {
          _nearbyHospitals = hospitals;
          _isLoadingHospitals = false;
        });

        if (hospitals.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Yakınınızda hastane bulunamadı.'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      print('❌ Hastaneler yüklenirken hata: $e');
      if (mounted) {
        setState(() {
          _isLoadingHospitals = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hastaneler yüklenirken hata: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  // 🔥 YENİ: Users koleksiyonundan kullanıcı verilerini yükle
  Future<void> _loadUserData() async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        print('📥 Kullanıcı verileri yükleniyor: ${user.uid}');

        DocumentSnapshot userDoc =
            await _firestore.collection('users').doc(user.uid).get();

        if (userDoc.exists && mounted) {
          setState(() {
            _donor = DonorProfile.fromFirestore(userDoc);
            _isLoadingProfile = false;
          });
          print('✅ Kullanıcı profili yüklendi: ${_donor?.name}');
        }
      }
    } catch (e) {
      print('❌ Kullanıcı verisi yüklenirken hata: $e');
      if (mounted) {
        setState(() {
          _isLoadingProfile = false;
        });
      }
    }
  }

  // 🔥 YENİ: community_stats/global koleksiyonundan topluluk istatistiklerini yükle
  Future<void> _loadCommunityData() async {
    try {
      print('📥 Topluluk istatistikleri yükleniyor...');

      DocumentSnapshot statsDoc =
          await _firestore.collection('community_stats').doc('global').get();

      if (statsDoc.exists && mounted) {
        setState(() {
          _communityStats = CommunityStats.fromFirestore(statsDoc);
          _isLoadingStats = false;
        });
        print('✅ Topluluk istatistikleri yüklendi');
      } else {
        // Eğer global doküman yoksa varsayılan değerler oluştur
        print(
          '⚠️ community_stats/global dokümanı bulunamadı, varsayılan değerler kullanılıyor',
        );
        setState(() {
          _communityStats = CommunityStats(
            todayDonations: 0,
            thisMonthDonations: 0,
            thisWeekDonations: 0,
            livesSavedToday: 0,
            lastDonorName: 'Bilinmiyor',
            activeRequests: 0,
            totalUsers: 0,
          );
          _isLoadingStats = false;
        });
      }
    } catch (e) {
      print('❌ Topluluk verileri yüklenirken hata: $e');
      if (mounted) {
        setState(() {
          _communityStats = CommunityStats(
            todayDonations: 0,
            thisMonthDonations: 0,
            thisWeekDonations: 0,
            livesSavedToday: 0,
            lastDonorName: 'Bilinmiyor',
            activeRequests: 0,
            totalUsers: 0,
          );
          _isLoadingStats = false;
        });
      }
    }
  }

  // 🔥 YENİ: blood_requests koleksiyonundan acil talepleri yükle
  Future<void> _loadUrgentRequests() async {
    try {
      print('📥 Acil kan talepleri yükleniyor...');

      QuerySnapshot requestsSnapshot =
          await _firestore
              .collection('blood_requests')
              .where('isActive', isEqualTo: true)
              .where('urgencyLevel', isEqualTo: 'critical')
              .where('status', whereIn: ['active', 'partially_fulfilled'])
              .orderBy('createdAt', descending: true)
              .limit(5)
              .get();

      List<BloodRequest> requests = [];
      String? userBloodType = _donor?.bloodGroup;

      for (var doc in requestsSnapshot.docs) {
        BloodRequest request = BloodRequest.fromFirestore(doc);

        // Kan grubu uyumluluğunu kontrol et
        bool isCompatible = false;
        if (userBloodType != null) {
          isCompatible = _isBloodTypeCompatible(
            userBloodType,
            request.bloodGroup,
          );
        }

        // Mesafeyi hesapla (eğer konum varsa)
        String distanceText = '0 km';
        if (_currentPosition != null) {
          var data = doc.data() as Map<String, dynamic>;
          GeoPoint? location = data['location'] as GeoPoint?;

          if (location != null) {
            double distance = _locationService.calculateDistance(
              _currentPosition!.latitude,
              _currentPosition!.longitude,
              location.latitude,
              location.longitude,
            );
            distanceText = _locationService.formatDistance(distance);
          }
        }

        requests.add(
          BloodRequest(
            id: request.id,
            hospitalName: request.hospitalName,
            hospitalId: request.hospitalId,
            bloodGroup: request.bloodGroup,
            urgencyLevel: request.urgencyLevel,
            distance: distanceText,
            contactNumber: request.contactNumber,
            contactPerson: request.contactPerson,
            isMyBloodType: isCompatible,
            createdAt: request.createdAt,
            lastUpdated: request.lastUpdated,
            waitingPatients: request.waitingPatients,
            isVerified: request.isVerified,
            unitsNeeded: request.unitsNeeded,
            unitsRemaining: request.unitsRemaining,
            departmentName: request.departmentName,
            status: request.status,
          ),
        );
      }

      print('✅ ${requests.length} acil talep yüklendi');

      if (mounted) {
        setState(() {
          _urgentRequests = requests;
          _isLoadingRequests = false;
        });
      }
    } catch (e) {
      print('❌ Acil talepler yüklenirken hata: $e');
      if (mounted) {
        setState(() {
          _isLoadingRequests = false;
        });
      }
    }
  }

  bool _isBloodTypeCompatible(String donorType, String requestedType) {
    if (donorType == requestedType) return true;
    if (donorType == '0 Rh-') return true;
    if (donorType == '0 Rh+' && requestedType.contains('Rh+')) return true;

    // A Rh- -> A+, A-, AB+, AB-
    if (donorType == 'A Rh-' &&
        (requestedType.startsWith('A') || requestedType.startsWith('AB')))
      return true;

    // B Rh- -> B+, B-, AB+, AB-
    if (donorType == 'B Rh-' &&
        (requestedType.startsWith('B') || requestedType.startsWith('AB')))
      return true;

    // AB Rh- -> AB+, AB-
    if (donorType == 'AB Rh-' && requestedType.startsWith('AB')) return true;

    return false;
  }

  void _startUpdateTimer() {
    _updateTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
      if (mounted) {
        _loadCommunityData();
        _loadUrgentRequests();
      }
    });
  }

  Future<void> _makeCall(String phoneNumber) async {
    final Uri uri = Uri(scheme: 'tel', path: phoneNumber);
    await launchUrl(uri);
  }

  Future<void> _openMaps(double latitude, double longitude) async {
    final Uri googleMapsUri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
    );
    if (await canLaunchUrl(googleMapsUri)) {
      await launchUrl(googleMapsUri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _isDarkMode ? Colors.grey[900] : Colors.grey[50],
      appBar: _buildAppBar(),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            _loadUserData(),
            _loadCommunityData(),
            _loadUrgentRequests(),
            _loadNearbyHospitals(),
          ]);
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeCard(),
              const SizedBox(height: 20),

              if (!_isLoadingRequests && _urgentRequests.isNotEmpty) ...[
                _buildUrgentRequests(),
                const SizedBox(height: 20),
              ],

              _buildNearbyHospitals(),
              const SizedBox(height: 20),

              _buildCommunityStats(),
              const SizedBox(height: 20),

              _buildQuickActions(),
              const SizedBox(height: 20),

              _buildDonationStatus(),
              const SizedBox(height: 20),

              if (_donor != null && _donor!.achievements.isNotEmpty) ...[
                _buildAchievements(),
                const SizedBox(height: 20),
              ],

              _buildTipsCard(),
              const SizedBox(height: 20),

              _buildBloodCompatibilityCard(),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      title: Image.asset(
        'lib/assets/images/logo.png',
        height: 75,
        fit: BoxFit.contain,
      ),
      // actions kısmını tamamen kaldırdık
    );
  }

  Widget _buildNearbyHospitals() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.local_hospital, color: Colors.green, size: 24),
            const SizedBox(width: 8),
            const Text(
              'Yakındaki Hastaneler',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            if (_isLoadingHospitals)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              IconButton(
                icon: const Icon(Icons.refresh, size: 20),
                onPressed: _loadNearbyHospitals,
                tooltip: 'Yenile',
              ),
          ],
        ),
        const SizedBox(height: 12),

        if (_isLoadingHospitals)
          Container(
            height: 150,
            decoration: BoxDecoration(
              color: _isDarkMode ? Colors.grey[800] : Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(child: CircularProgressIndicator()),
          )
        else if (_nearbyHospitals.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _isDarkMode ? Colors.grey[800] : Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Icon(Icons.location_off, size: 48, color: Colors.grey[400]),
                const SizedBox(height: 12),
                Text(
                  'Yakınınızda hastane bulunamadı',
                  style: TextStyle(
                    color: _isDarkMode ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _loadNearbyHospitals,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tekrar Dene'),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 180,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _nearbyHospitals.length,
              itemBuilder: (context, index) {
                final hospital = _nearbyHospitals[index];
                return _buildHospitalCard(hospital);
              },
            ),
          ),
      ],
    );
  }

  Widget _buildHospitalCard(HospitalLocation hospital) {
    String distanceText = _locationService.formatDistance(
      hospital.distance ?? 0,
    );

    return Container(
      width: 280,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: _isDarkMode ? Colors.grey[800] : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openMaps(hospital.latitude, hospital.longitude),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.local_hospital,
                        color: Colors.green,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hospital.name,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: _isDarkMode ? Colors.white : Colors.black87,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.location_on, size: 14, color: Colors.blue[600]),
                    const SizedBox(width: 4),
                    Text(
                      distanceText,
                      style: TextStyle(
                        color: Colors.blue[600],
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  hospital.address,
                  style: TextStyle(
                    color: _isDarkMode ? Colors.grey[400] : Colors.grey[600],
                    fontSize: 11,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const Spacer(),
                Row(
                  children: [
                    if (hospital.phoneNumber != null)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _makeCall(hospital.phoneNumber!),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.green,
                            side: const BorderSide(color: Colors.green),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          icon: const Icon(Icons.phone, size: 14),
                          label: const Text(
                            'Ara',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    if (hospital.phoneNumber != null) const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed:
                            () => _openMaps(
                              hospital.latitude,
                              hospital.longitude,
                            ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.directions, size: 14),
                        label: const Text(
                          'Yol Tarifi',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeCard() {
    if (_isLoadingProfile) {
      return Container(
        width: double.infinity,
        height: 200,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.red[400]!, Colors.red[600]!],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.red[400]!, Colors.red[600]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(27),
                  child: Icon(Icons.person, color: Colors.red[600], size: 30),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Merhaba ${_donor?.name ?? 'Kullanıcı'}!',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _getMotivationalMessage(),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bloodtype, color: Colors.white, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      _donor?.bloodGroup ?? '---',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              _buildStatItem(
                '${_donor?.totalDonations ?? 0}',
                'Bağışım',
                Icons.favorite,
              ),
              _buildStatItem(
                '${_donor?.livesSaved ?? 0}',
                'Hayat',
                Icons.people,
              ),
              _buildStatItem(
                _getNextDonationText(),
                'Durum',
                (_donor?.canDonate ?? true)
                    ? Icons.check_circle
                    : Icons.schedule,
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getMotivationalMessage() {
    if (_donor?.canDonate ?? true) {
      return 'Bugün birilerinin kahramanı olabilirsin!';
    } else {
      return 'Dinlenme zamanın. Yakında tekrar bağış yapabilirsin!';
    }
  }

  String _getNextDonationText() {
    if (_donor?.canDonate ?? true) return 'Hazır';
    return '${_donor?.daysUntilNextDonation ?? 0} gün';
  }

  Widget _buildStatItem(String value, String label, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.8),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommunityStats() {
    if (_isLoadingStats) {
      return Container(
        height: 120,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.blue[400]!, Colors.blue[600]!],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue[400]!, Colors.blue[600]!],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.2),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.group, color: Colors.white, size: 24),
              const SizedBox(width: 12),
              const Text(
                'Topluluk İstatistikleri',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Canlı',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildCommunityStatItem(
                  '${_communityStats?.todayDonations ?? 0}',
                  'Bugün bağış',
                  Icons.today,
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.white.withOpacity(0.3),
              ),
              Expanded(
                child: _buildCommunityStatItem(
                  '${_communityStats?.livesSavedToday ?? 0}',
                  'Kurtarılan hayat',
                  Icons.favorite,
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.white.withOpacity(0.3),
              ),
              Expanded(
                child: _buildCommunityStatItem(
                  '${_communityStats?.thisMonthDonations ?? 0}',
                  'Bu ay toplam',
                  Icons.calendar_month,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.star, color: Colors.yellow, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Son bağışçı: ${_communityStats?.lastDonorName ?? 'Bilinmiyor'}',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommunityStatItem(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 16),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 10),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildUrgentRequests() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ScaleTransition(
              scale: _pulseAnimation,
              child: Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Acil Kan Talebi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'CANLI',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.red[700],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ..._urgentRequests.map((request) => _buildUrgentCard(request)),
      ],
    );
  }

  Widget _buildUrgentCard(BloodRequest request) {
    final timeDifference = DateTime.now().difference(request.lastUpdated);
    final minutesAgo = timeDifference.inMinutes;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _isDarkMode ? Colors.grey[800] : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: request.isMyBloodType ? Colors.red : Colors.orange,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: (request.isMyBloodType ? Colors.red : Colors.orange)
                .withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Stack(
                children: [
                  Icon(
                    Icons.local_hospital,
                    color: request.isMyBloodType ? Colors.red : Colors.orange,
                    size: 24,
                  ),
                  if (request.isVerified)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check,
                          color: Colors.white,
                          size: 8,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.hospitalName,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _isDarkMode ? Colors.white : Colors.black87,
                      ),
                    ),
                    if (request.departmentName.isNotEmpty)
                      Text(
                        request.departmentName,
                        style: TextStyle(
                          color:
                              _isDarkMode ? Colors.grey[400] : Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 14,
                          color: Colors.blue[600],
                        ),
                        Text(
                          '${request.distance} • ',
                          style: TextStyle(
                            color: Colors.blue[600],
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          '${request.waitingPatients} hasta bekliyor',
                          style: TextStyle(
                            color:
                                _isDarkMode
                                    ? Colors.grey[400]
                                    : Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '$minutesAgo dakika önce güncellendi',
                      style: TextStyle(
                        color:
                            _isDarkMode ? Colors.grey[500] : Colors.grey[500],
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: request.isMyBloodType ? Colors.red : Colors.orange,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      request.bloodGroup,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${request.unitsRemaining}/${request.unitsNeeded} ünite',
                      style: TextStyle(
                        color: Colors.red[700],
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (request.isMyBloodType) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.priority_high, color: Colors.red, size: 16),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Kan grubunuz uyuyor! Siz bu hastaların hayatını kurtarabilirsiniz.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.red,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const BloodRequestScreen(),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.favorite, size: 16),
                    label: const Text(
                      'Hayat Kurtar',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _makeCall(request.contactNumber),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.green,
                      side: const BorderSide(color: Colors.green),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.phone, size: 14),
                    label: const Text('Ara'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Hızlı İşlemler',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                'Şimdi Bağış Yap',
                'Hemen başvur',
                Icons.favorite,
                Colors.red,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const BloodRequestScreen(),
                  ),
                ),
                isPrimary: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                'Randevu Al',
                'Tarih planla',
                Icons.calendar_today,
                Colors.blue,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CalendarScreen(),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                'Yakın Hastane',
                'Haritada gör',
                Icons.local_hospital,
                Colors.green,
                () {
                  if (_nearbyHospitals.isNotEmpty) {
                    _openMaps(
                      _nearbyHospitals.first.latitude,
                      _nearbyHospitals.first.longitude,
                    );
                  } else {
                    _loadNearbyHospitals();
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                'Bağış Geçmişi',
                'Raporlarım',
                Icons.history,
                Colors.purple,
                () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Bağış geçmişi özelliği yakında eklenecek'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap, {
    bool isPrimary = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color:
              isPrimary
                  ? color.withOpacity(0.1)
                  : (_isDarkMode ? Colors.grey[800] : Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: isPrimary ? Border.all(color: color.withOpacity(0.3)) : null,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(_isDarkMode ? 0.2 : 0.1),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(isPrimary ? 0.2 : 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color:
                    isPrimary
                        ? color
                        : (_isDarkMode ? Colors.white : Colors.black87),
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: _isDarkMode ? Colors.grey[400] : Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDonationStatus() {
    if (_isLoadingProfile) {
      return Container(
        height: 100,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _isDarkMode ? Colors.grey[800] : Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _isDarkMode ? Colors.grey[800] : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: ((_donor?.canDonate ?? true)
                          ? Colors.green
                          : Colors.orange)
                      .withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  (_donor?.canDonate ?? true)
                      ? Icons.check_circle
                      : Icons.schedule,
                  color:
                      (_donor?.canDonate ?? true)
                          ? Colors.green
                          : Colors.orange,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (_donor?.canDonate ?? true)
                          ? 'Bağış Yapabilirsiniz!'
                          : 'Bekleme Süresi',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      (_donor?.canDonate ?? true)
                          ? 'Son bağışınızdan yeterli süre geçti'
                          : 'Sonraki bağış için ${_donor?.daysUntilNextDonation ?? 0} gün',
                      style: TextStyle(
                        color:
                            _isDarkMode ? Colors.grey[400] : Colors.grey[600],
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              if (_donor?.canDonate ?? true)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'HAZIR',
                    style: TextStyle(
                      color: Colors.green,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          if (!(_donor?.canDonate ?? true)) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: (56 - (_donor?.daysUntilNextDonation ?? 0)) / 56,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation<Color>(Colors.orange[400]!),
            ),
            const SizedBox(height: 8),
            Text(
              'Bağışlar arası 56 gün bekleme süresi (8 hafta)',
              style: TextStyle(
                fontSize: 11,
                color: _isDarkMode ? Colors.grey[500] : Colors.grey[500],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAchievements() {
    if (_donor == null || _donor!.achievements.isEmpty) return Container();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Başarılarınız',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 80,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _donor!.achievements.length,
            itemBuilder: (context, index) {
              return Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.yellow[300]!, Colors.orange[400]!],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.orange.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.emoji_events,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _donor!.achievements[index],
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTipsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green[400]!, Colors.green[600]!],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.2),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.lightbulb, color: Colors.white, size: 24),
              SizedBox(width: 12),
              Text(
                'Bugünün İpucu',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Kan bağışından önce bol su için ve iyi beslenmeyi unutmayın. Demir açısından zengin gıdalar (ıspanak, kırmızı et) kan kalitesini artırır.',
            style: TextStyle(color: Colors.white.withOpacity(0.9), height: 1.5),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(
                Icons.restaurant,
                color: Colors.white.withOpacity(0.8),
                size: 16,
              ),
              const SizedBox(width: 8),
              const Text(
                'Bağıştan 4 saat önce yemek yiyin',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.local_drink,
                color: Colors.white.withOpacity(0.8),
                size: 16,
              ),
              const SizedBox(width: 8),
              const Text(
                'Günde en az 2 litre su için',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBloodCompatibilityCard() {
    String userBloodType = _donor?.bloodGroup ?? '';

    Map<String, Map<String, dynamic>> compatibilityData = {
      'A Rh+': {
        'canGiveTo': ['A Rh+', 'AB Rh+'],
        'canReceiveFrom': ['A Rh+', 'A Rh-', '0 Rh+', '0 Rh-'],
        'description':
            'A Rh+ kan grubu sahipleri A+ ve AB+ kan gruplarına kan verebilir.',
        'percentage': '34%',
      },
      'A Rh-': {
        'canGiveTo': ['A Rh+', 'A Rh-', 'AB Rh+', 'AB Rh-'],
        'canReceiveFrom': ['A Rh-', '0 Rh-'],
        'description':
            'A Rh- kan grubu sahipleri tüm A ve AB kan gruplarına kan verebilir.',
        'percentage': '6%',
      },
      'B Rh+': {
        'canGiveTo': ['B Rh+', 'AB Rh+'],
        'canReceiveFrom': ['B Rh+', 'B Rh-', '0 Rh+', '0 Rh-'],
        'description':
            'B Rh+ kan grubu sahipleri B+ ve AB+ kan gruplarına kan verebilir.',
        'percentage': '9%',
      },
      'B Rh-': {
        'canGiveTo': ['B Rh+', 'B Rh-', 'AB Rh+', 'AB Rh-'],
        'canReceiveFrom': ['B Rh-', '0 Rh-'],
        'description':
            'B Rh- kan grubu sahipleri tüm B ve AB kan gruplarına kan verebilir.',
        'percentage': '2%',
      },
      'AB Rh+': {
        'canGiveTo': ['AB Rh+'],
        'canReceiveFrom': [
          'A Rh+',
          'A Rh-',
          'B Rh+',
          'B Rh-',
          'AB Rh+',
          'AB Rh-',
          '0 Rh+',
          '0 Rh-',
        ],
        'description':
            'AB Rh+ evrensel alıcıdır, herkesten kan alabilir ancak sadece AB+ grubuna verebilir.',
        'percentage': '3%',
      },
      'AB Rh-': {
        'canGiveTo': ['AB Rh+', 'AB Rh-'],
        'canReceiveFrom': ['A Rh-', 'B Rh-', 'AB Rh-', '0 Rh-'],
        'description':
            'AB Rh- kan grubu sahipleri AB+ ve AB- kan gruplarına kan verebilir.',
        'percentage': '1%',
      },
      '0 Rh+': {
        'canGiveTo': ['A Rh+', 'B Rh+', 'AB Rh+', '0 Rh+'],
        'canReceiveFrom': ['0 Rh+', '0 Rh-'],
        'description':
            '0 Rh+ kan grubu sahipleri tüm Rh+ kan gruplarına kan verebilir.',
        'percentage': '38%',
      },
      '0 Rh-': {
        'canGiveTo': [
          'A Rh+',
          'A Rh-',
          'B Rh+',
          'B Rh-',
          'AB Rh+',
          'AB Rh-',
          '0 Rh+',
          '0 Rh-',
        ],
        'canReceiveFrom': ['0 Rh-'],
        'description':
            '0 Rh- evrensel bağışçıdır, herkese kan verebilir ancak sadece 0- dan alabilir.',
        'percentage': '7%',
      },
    };

    var userCompatibility = compatibilityData[userBloodType];
    bool hasUserData = userCompatibility != null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple[400]!, Colors.purple[600]!],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.2),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.bloodtype,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kan Grubu Uyumluluğu',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (hasUserData)
                      Text(
                        'Nüfusun ${userCompatibility['percentage']} kadarı $userBloodType kan grubuna sahip',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              if (hasUserData)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    userBloodType,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (hasUserData) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    userCompatibility['description'],
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.arrow_forward,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Kan verebileceğiniz gruplar:',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children:
                                  (userCompatibility['canGiveTo']
                                          as List<String>)
                                      .map(
                                        (type) => Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(
                                              0.2,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Text(
                                            type,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kan grubu bilginizi güncelleyin ve hangi kan gruplarına yardım edebileceğinizi öğrenin.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildBloodTypeGrid(),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildCompatibilityInfo(
                  '0 Rh-',
                  'Evrensel Bağışçı',
                  'Herkese kan verebilir',
                  Colors.red.shade300,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildCompatibilityInfo(
                  'AB Rh+',
                  'Evrensel Alıcı',
                  'Herkesten kan alabilir',
                  Colors.blue.shade300,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBloodTypeGrid() {
    List<String> bloodTypes = [
      'A+',
      'A-',
      'B+',
      'B-',
      'AB+',
      'AB-',
      '0+',
      '0-',
    ];

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children:
          bloodTypes
              .map(
                (type) => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    type,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              )
              .toList(),
    );
  }

  Widget _buildCompatibilityInfo(
    String type,
    String title,
    String description,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            type,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            description,
            style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 8),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: _isDarkMode ? Colors.grey[800] : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              _buildNavItem(Icons.settings, 'Ayarlar', 0),
              _buildNavItem(Icons.favorite, 'Bağış', 1),
              _buildNavItem(Icons.home, 'Ana Sayfa', 2),
              _buildNavItem(Icons.calendar_today, 'Takvim', 3),
              _buildNavItem(Icons.person, 'Profil', 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _selectedIndex == index;

    return Expanded(
      child: InkWell(
        onTap: () {
          if (index == 2) {
            setState(() => _selectedIndex = index);
            return;
          }

          setState(() => _selectedIndex = index);

          Widget? screen;
          switch (index) {
            case 0:
              screen = const SettingsScreen();
              break;
            case 1:
              screen = const BloodRequestScreen();
              break;
            case 3:
              screen = const CalendarScreen();
              break;
            case 4:
              screen = const ProfileScreen();
              break;
          }

          if (screen != null) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => screen!),
            ).then((_) => setState(() => _selectedIndex = 2));
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isSelected ? Colors.red : Colors.grey,
                size: 24,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: isSelected ? Colors.red : Colors.grey,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
