import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' as LatLong;
import 'dart:async';
import 'package:flutter/services.dart';

// SERVİS IMPORTLARI
import 'package:sifa_donor/data/services/location_service.dart';
import 'package:sifa_donor/data/services/map_service.dart';
import 'package:sifa_donor/data/services/fcm_http_service.dart';

// === CONSTANTS ===
class AppColors {
  static const primary = Colors.red;
  static const secondary = Colors.blue;
  static const success = Colors.green;
  static const warning = Colors.orange;

  static final primarySwatch = MaterialColor(0xFFD32F2F, {
    50: Colors.red.shade50,
    100: Colors.red.shade100,
    200: Colors.red.shade200,
    300: Colors.red.shade300,
    400: Colors.red.shade400,
    500: Colors.red.shade500,
    600: Colors.red.shade600,
    700: Colors.red.shade700,
    800: Colors.red.shade800,
    900: Colors.red.shade900,
  });
}

class AppDimens {
  static const double paddingS = 8.0;
  static const double paddingM = 16.0;
  static const double paddingL = 20.0;
  static const double radiusM = 12.0;
  static const double radiusL = 16.0;
  static const double iconM = 20.0;
  static const double iconL = 24.0;
}

class AppTextStyles {
  static const headline1 = TextStyle(fontSize: 24, fontWeight: FontWeight.bold);
  static const headline2 = TextStyle(fontSize: 20, fontWeight: FontWeight.bold);
  static const subtitle1 = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
  static const body1 = TextStyle(fontSize: 14, fontWeight: FontWeight.normal);
  static const caption = TextStyle(fontSize: 12, fontWeight: FontWeight.w500);
}

// === MODELS ===

class BloodRequest {
  final String id;
  final String bloodGroup;
  final String hospitalName;
  final String hospitalId;
  final String urgencyLevel;
  final String contactNumber;
  final String contactPerson;
  final DateTime createdAt;
  final int unitsNeeded;
  final int unitsCollected;
  final int unitsRemaining;
  final double latitude;
  final double longitude;
  final String address;
  final String city;
  final String district;
  final String status;
  final bool isActive;
  final String? departmentName;
  final int? waitingPatients;
  final List<Map<String, dynamic>> respondedDonors;

  BloodRequest({
    required this.id,
    required this.bloodGroup,
    required this.hospitalName,
    required this.hospitalId,
    required this.urgencyLevel,
    required this.contactNumber,
    required this.contactPerson,
    required this.createdAt,
    required this.unitsNeeded,
    required this.unitsCollected,
    required this.unitsRemaining,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.city,
    required this.district,
    required this.status,
    required this.isActive,
    this.departmentName,
    this.waitingPatients,
    this.respondedDonors = const [],
  });

  factory BloodRequest.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final location = data['location'] as GeoPoint?;

    List<Map<String, dynamic>> donors = [];
    if (data['respondedDonors'] != null) {
      donors = List<Map<String, dynamic>>.from(data['respondedDonors']);
    }

    return BloodRequest(
      id: doc.id,
      bloodGroup: data['bloodGroup'] ?? '',
      hospitalName: data['hospitalName'] ?? '',
      hospitalId: data['hospitalId'] ?? '',
      urgencyLevel: data['urgencyLevel'] ?? 'normal',
      contactNumber: data['contactNumber'] ?? '',
      contactPerson: data['contactPerson'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      unitsNeeded: data['unitsNeeded'] ?? 0,
      unitsCollected: data['unitsCollected'] ?? 0,
      unitsRemaining: data['unitsRemaining'] ?? 0,
      latitude: location?.latitude ?? 37.1591,
      longitude: location?.longitude ?? 38.7969,
      address: data['address'] ?? '',
      city: data['city'] ?? '',
      district: data['district'] ?? '',
      status: data['status'] ?? 'active',
      isActive: data['isActive'] ?? true,
      departmentName: data['departmentName'],
      waitingPatients: data['waitingPatients'],
      respondedDonors: donors,
    );
  }
}

class DonationCenter {
  final String id;
  final String name;
  final String address;
  final String city;
  final String district;
  final String workingHours;
  final String contactInfo;
  final bool hasDonationCenter;
  final int capacity;
  final bool requiresAppointment;
  double distance;
  final double latitude;
  final double longitude;

  DonationCenter({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.district,
    required this.workingHours,
    required this.contactInfo,
    required this.hasDonationCenter,
    required this.capacity,
    required this.requiresAppointment,
    required this.distance,
    required this.latitude,
    required this.longitude,
  });

  factory DonationCenter.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final location = data['location'] as GeoPoint?;
    final donationCenter =
        data['donationCenter'] as Map<String, dynamic>? ?? {};

    return DonationCenter(
      id: doc.id,
      name: data['name'] ?? '',
      address: data['address'] ?? '',
      city: data['city'] ?? '',
      district: data['district'] ?? '',
      workingHours: '08:00-17:00',
      contactInfo: data['phone'] ?? '',
      hasDonationCenter: donationCenter['hasDonationCenter'] ?? false,
      capacity: donationCenter['capacity'] ?? 0,
      requiresAppointment: donationCenter['requiresAppointment'] ?? false,
      distance: 0.0,
      latitude: location?.latitude ?? 37.1591,
      longitude: location?.longitude ?? 38.7969,
    );
  }
}

class BloodBank {
  final String id;
  final String name;
  final String address;
  final String city;
  final Map<String, int> bloodStock;
  final String contactInfo;
  final String urgencyLevel;
  double distance;
  final double latitude;
  final double longitude;
  final bool hasBloodBank;

  BloodBank({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.bloodStock,
    required this.contactInfo,
    required this.urgencyLevel,
    required this.distance,
    required this.latitude,
    required this.longitude,
    required this.hasBloodBank,
  });

  static Future<BloodBank> fromFirestore(
    String hospitalId,
    FirebaseFirestore firestore,
  ) async {
    final hospitalDoc =
        await firestore.collection('hospitals').doc(hospitalId).get();
    final hospitalData = hospitalDoc.data() as Map<String, dynamic>;
    final location = hospitalData['location'] as GeoPoint?;
    final bloodBank = hospitalData['bloodBank'] as Map<String, dynamic>? ?? {};

    final inventorySnapshot =
        await firestore
            .collection('blood_inventory')
            .where('hospitalId', isEqualTo: hospitalId)
            .get();

    Map<String, int> bloodStock = {};
    String urgencyLevel = 'Normal';
    int totalCritical = 0;

    for (var doc in inventorySnapshot.docs) {
      final data = doc.data();
      final bloodGroup = data['bloodGroup'] ?? '';
      final availableUnits = data['availableUnits'] ?? 0;
      final alertLevel = data['alertLevel'] ?? 'normal';

      bloodStock[bloodGroup] = availableUnits;
      if (alertLevel == 'critical') totalCritical++;
    }

    if (totalCritical > 3) {
      urgencyLevel = 'Yüksek';
    } else if (totalCritical > 0) {
      urgencyLevel = 'Orta';
    }

    return BloodBank(
      id: hospitalId,
      name: hospitalData['name'] ?? '',
      address: hospitalData['address'] ?? '',
      city: hospitalData['city'] ?? '',
      bloodStock: bloodStock,
      contactInfo: bloodBank['bloodBankPhone'] ?? hospitalData['phone'] ?? '',
      urgencyLevel: urgencyLevel,
      distance: 0.0,
      latitude: location?.latitude ?? 37.1591,
      longitude: location?.longitude ?? 38.7969,
      hasBloodBank: bloodBank['hasBloodBank'] ?? false,
    );
  }
}

// 🆕 GÜNCELLENMIŞ EmergencyCall Model
class EmergencyCall {
  final String id;
  final String bloodGroup;
  final String hospitalName;
  final String hospitalId;
  final String urgencyLevel;
  final DateTime requestTime;
  final int unitsNeeded;
  final int unitsRemaining;
  double distance;
  final String contactInfo;
  final double latitude;
  final double longitude;
  final String status;
  final List<Map<String, dynamic>> respondedDonors; // 🆕 Eklendi

  EmergencyCall({
    required this.id,
    required this.bloodGroup,
    required this.hospitalName,
    required this.hospitalId,
    required this.urgencyLevel,
    required this.requestTime,
    required this.unitsNeeded,
    required this.unitsRemaining,
    required this.distance,
    required this.contactInfo,
    required this.latitude,
    required this.longitude,
    required this.status,
    this.respondedDonors = const [], // 🆕 Eklendi
  });

  factory EmergencyCall.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final location = data['location'] as GeoPoint?;

    // 🆕 respondedDonors'ı parse et
    List<Map<String, dynamic>> donors = [];
    if (data['respondedDonors'] != null) {
      donors = List<Map<String, dynamic>>.from(data['respondedDonors']);
    }

    return EmergencyCall(
      id: doc.id,
      bloodGroup: data['bloodGroup'] ?? '',
      hospitalName: data['hospitalName'] ?? '',
      hospitalId: data['hospitalId'] ?? '',
      urgencyLevel: data['urgencyLevel'] ?? 'normal',
      requestTime:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      unitsNeeded: data['unitsNeeded'] ?? 0,
      unitsRemaining: data['unitsRemaining'] ?? 0,
      distance: 0.0,
      contactInfo: data['contactNumber'] ?? '',
      latitude: location?.latitude ?? 37.1591,
      longitude: location?.longitude ?? 38.7969,
      status: data['status'] ?? 'active',
      respondedDonors: donors, // 🆕 Eklendi
    );
  }

  // 🆕 Kullanıcının yanıt durumunu kontrol et
  bool hasUserResponded(String userUid) {
    return respondedDonors.any((donor) => donor['donorUid'] == userUid);
  }

  // 🆕 Kullanıcının yanıt tipini al
  String? getUserResponseType(String userUid) {
    try {
      final donor = respondedDonors.firstWhere((d) => d['donorUid'] == userUid);
      return donor['responseType'] as String?;
    } catch (e) {
      return null;
    }
  }
}

// === CUSTOM WIDGETS ===
class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final IconData? icon;
  final bool isLoading;
  final bool isOutlined;
  final double? height;

  const CustomButton({
    Key? key,
    required this.text,
    this.onPressed,
    this.backgroundColor,
    this.foregroundColor,
    this.icon,
    this.isLoading = false,
    this.isOutlined = false,
    this.height,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final child =
        isLoading
            ? SizedBox(
              width: AppDimens.iconL,
              height: AppDimens.iconL,
              child: CircularProgressIndicator(
                color: foregroundColor ?? Colors.white,
                strokeWidth: 2,
              ),
            )
            : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: AppDimens.iconL),
                  const SizedBox(width: AppDimens.paddingS),
                ],
                Text(
                  text,
                  style: AppTextStyles.subtitle1.copyWith(
                    color: foregroundColor,
                  ),
                ),
              ],
            );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppDimens.radiusL),
    );

    return SizedBox(
      height: height ?? 56,
      child:
          isOutlined
              ? OutlinedButton(
                onPressed: onPressed,
                style: OutlinedButton.styleFrom(
                  foregroundColor: foregroundColor ?? AppColors.primary,
                  side: BorderSide(
                    color: backgroundColor ?? AppColors.primary,
                    width: 2,
                  ),
                  shape: shape,
                ),
                child: child,
              )
              : ElevatedButton(
                onPressed: onPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: backgroundColor ?? AppColors.success,
                  foregroundColor: foregroundColor ?? Colors.white,
                  elevation: 4,
                  shape: shape,
                ),
                child: child,
              ),
    );
  }
}

// === MAP WIDGET ===
class BloodMapWidget extends StatefulWidget {
  final List<DonationCenter> donationCenters;
  final List<BloodBank> bloodBanks;
  final List<EmergencyCall> emergencyCalls;
  final List<HospitalLocation> nearbyHospitals;
  final Function(dynamic item, String type)? onMarkerTap;
  final LatLng? userLocation;

  const BloodMapWidget({
    Key? key,
    required this.donationCenters,
    required this.bloodBanks,
    required this.emergencyCalls,
    required this.nearbyHospitals,
    this.onMarkerTap,
    this.userLocation,
  }) : super(key: key);

  @override
  State<BloodMapWidget> createState() => _BloodMapWidgetState();
}

class _BloodMapWidgetState extends State<BloodMapWidget> {
  final MapController _mapController = MapController();

  @override
  void didUpdateWidget(covariant BloodMapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.userLocation != null && oldWidget.userLocation == null) {
      _mapController.move(widget.userLocation!, 14.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final initialCenter = widget.userLocation ?? LatLng(37.1591, 38.7969);

    return Container(
      height: 300,
      margin: const EdgeInsets.symmetric(horizontal: AppDimens.paddingL),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppDimens.radiusL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDimens.radiusL),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: initialCenter,
                initialZoom: 12.0,
                minZoom: 10.0,
                maxZoom: 18.0,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
                  subdomains: const ['a', 'b', 'c'],
                  userAgentPackageName: 'com.blooddonation.app',
                  maxNativeZoom: 17,
                  additionalOptions: const {
                    'attribution': '© OpenStreetMap contributors',
                  },
                ),
                MarkerLayer(markers: _buildAllMarkers()),
              ],
            ),
            Positioned(
              bottom: 16,
              right: 16,
              child: Column(
                children: [
                  _buildZoomButton(Icons.add, () {
                    _mapController.move(
                      _mapController.camera.center,
                      _mapController.camera.zoom + 1,
                    );
                  }),
                  const SizedBox(height: 8),
                  _buildZoomButton(Icons.remove, () {
                    _mapController.move(
                      _mapController.camera.center,
                      _mapController.camera.zoom - 1,
                    );
                  }),
                  const SizedBox(height: 8),
                  _buildZoomButton(Icons.my_location, () {
                    final targetLocation = widget.userLocation ?? initialCenter;
                    _mapController.move(targetLocation, 14.0);
                  }),
                ],
              ),
            ),
            Positioned(top: 16, left: 16, child: _buildMapLegend()),
          ],
        ),
      ),
    );
  }

  List<Marker> _buildAllMarkers() {
    List<Marker> markers = [];

    if (widget.userLocation != null) {
      markers.add(
        Marker(
          point: widget.userLocation!,
          width: 60,
          height: 60,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.blue.shade600,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.6),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(
              Icons.person_pin_circle,
              color: Colors.white,
              size: 36,
            ),
          ),
        ),
      );
    }

    for (var call in widget.emergencyCalls) {
      markers.add(
        Marker(
          point: LatLng(call.latitude, call.longitude),
          width: 40,
          height: 40,
          child: GestureDetector(
            onTap: () => widget.onMarkerTap?.call(call, 'emergency'),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.red.shade800,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(Icons.emergency, color: Colors.white, size: 24),
            ),
          ),
        ),
      );
    }

    for (var bank in widget.bloodBanks) {
      markers.add(
        Marker(
          point: LatLng(bank.latitude, bank.longitude),
          width: 40,
          height: 40,
          child: GestureDetector(
            onTap: () => widget.onMarkerTap?.call(bank, 'bloodbank'),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.orange.shade500,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.orange.withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.inventory_2,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ),
      );
    }

    for (var center in widget.donationCenters) {
      markers.add(
        Marker(
          point: LatLng(center.latitude, center.longitude),
          width: 40,
          height: 40,
          child: GestureDetector(
            onTap: () => widget.onMarkerTap?.call(center, 'donation'),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.amber.shade400,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.amber.withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(Icons.favorite, color: Colors.white, size: 24),
            ),
          ),
        ),
      );
    }

    for (var hospital in widget.nearbyHospitals) {
      markers.add(
        Marker(
          point: LatLng(hospital.latitude, hospital.longitude),
          width: 40,
          height: 40,
          child: GestureDetector(
            onTap: () => widget.onMarkerTap?.call(hospital, 'hospital'),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.red.shade600,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.local_hospital,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ),
      );
    }

    return markers;
  }

  Widget _buildZoomButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.red.shade600, size: 20),
      ),
    );
  }

  Widget _buildMapLegend() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.95),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildLegendItem(Colors.blue.shade600, 'Konumunuz'),
          const SizedBox(height: 6),
          _buildLegendItem(Colors.red.shade800, 'Acil Çağrı'),
          const SizedBox(height: 6),
          _buildLegendItem(Colors.red.shade600, 'Yakın Hastane'),
          const SizedBox(height: 6),
          _buildLegendItem(Colors.orange.shade500, 'Kan Bankası'),
          const SizedBox(height: 6),
          _buildLegendItem(Colors.amber.shade400, 'Bağış Merkezi'),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

// === 🔥 SWIPEABLE EMERGENCY CALLS SECTION ===
class SwipeableEmergencyCallsSection extends StatefulWidget {
  final List<EmergencyCall> emergencyCalls;
  final Function(EmergencyCall)? onCallTap;
  final Function(EmergencyCall)? onResponseTap;
  final String? currentUserUid; // 🆕 Eklendi

  const SwipeableEmergencyCallsSection({
    Key? key,
    required this.emergencyCalls,
    this.onCallTap,
    this.onResponseTap,
    this.currentUserUid, // 🆕 Eklendi
  }) : super(key: key);

  @override
  State<SwipeableEmergencyCallsSection> createState() =>
      _SwipeableEmergencyCallsSectionState();
}

class _SwipeableEmergencyCallsSectionState
    extends State<SwipeableEmergencyCallsSection>
    with SingleTickerProviderStateMixin {
  late PageController _pageController;
  int _currentPage = 0;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.92);
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.emergencyCalls.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.paddingL),
          child: Row(
            children: [
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.shade800.withOpacity(
                        0.1 + (_pulseController.value * 0.15),
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.red.shade800.withOpacity(
                            0.3 * _pulseController.value,
                          ),
                          blurRadius: 12 * _pulseController.value,
                          spreadRadius: 4 * _pulseController.value,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.emergency,
                      color: Colors.red.shade800,
                      size: 24,
                    ),
                  );
                },
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ACİL KAN ÇAĞRILARI',
                      style: AppTextStyles.headline2.copyWith(
                        color: Colors.red.shade800,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.emergencyCalls.length} kritik talep',
                      style: AppTextStyles.caption.copyWith(
                        color: Colors.red.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.emergencyCalls.length > 1)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Text(
                    '${_currentPage + 1}/${widget.emergencyCalls.length}',
                    style: TextStyle(
                      color: Colors.red.shade800,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
              HapticFeedback.lightImpact();
            },
            itemCount: widget.emergencyCalls.length,
            itemBuilder: (context, index) {
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: Duration(milliseconds: 400 + (index * 100)),
                curve: Curves.easeOutBack,
                builder: (context, value, child) {
                  return Transform.scale(
                    scale: 0.8 + (0.2 * value),
                    child: Opacity(
                      opacity: value,
                      child: _buildEmergencyCard(
                        widget.emergencyCalls[index],
                        index,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        if (widget.emergencyCalls.length > 1) ...[
          const SizedBox(height: 12),
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                widget.emergencyCalls.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _currentPage == index ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color:
                        _currentPage == index
                            ? Colors.red.shade800
                            : Colors.red.shade200,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // 🆕 GÜNCELLENMIŞ _buildEmergencyCard
  Widget _buildEmergencyCard(EmergencyCall call, int index) {
    // 🆕 Kullanıcının yanıt durumunu kontrol et
    final hasResponded =
        widget.currentUserUid != null &&
        call.hasUserResponded(widget.currentUserUid!);
    final userResponseType =
        widget.currentUserUid != null
            ? call.getUserResponseType(widget.currentUserUid!)
            : null;

    return GestureDetector(
      onTap: () {
        HapticFeedback.mediumImpact();
        widget.onCallTap?.call(call);
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.red.shade800, Colors.red.shade600],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.red.shade800.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Animated background gradient
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withOpacity(0.0),
                          Colors.white.withOpacity(
                            0.1 * _pulseController.value,
                          ),
                          Colors.white.withOpacity(0.0),
                        ],
                        stops: [
                          _pulseController.value - 0.3,
                          _pulseController.value,
                          _pulseController.value + 0.3,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  );
                },
              ),
            ),

            // 🆕 Yanıt durumu badge'i
            if (hasResponded)
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color:
                        userResponseType == 'positive'
                            ? Colors.green
                            : Colors.orange.shade600,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        userResponseType == 'positive'
                            ? Icons.check_circle
                            : Icons.cancel,
                        color: Colors.white,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        userResponseType == 'positive'
                            ? 'Ulaşabilirsiniz'
                            : 'Ulaşamazsınız',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header with blood group
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.25),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.5),
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.emergency,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'ACİL',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              call.hospitalName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                shadows: [
                                  Shadow(
                                    color: Colors.black26,
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: 1.0 + (0.1 * _pulseController.value),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.white.withOpacity(
                                      0.3 * _pulseController.value,
                                    ),
                                    blurRadius: 12 * _pulseController.value,
                                    spreadRadius: 4 * _pulseController.value,
                                  ),
                                ],
                              ),
                              child: Text(
                                call.bloodGroup,
                                style: TextStyle(
                                  color: Colors.red.shade800,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Info chips
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _buildInfoChip(
                        Icons.bloodtype,
                        '${call.unitsNeeded} ünite',
                        Colors.white.withOpacity(0.25),
                      ),
                      _buildInfoChip(
                        Icons.straighten,
                        '${call.distance.toStringAsFixed(1)} km',
                        Colors.white.withOpacity(0.25),
                      ),
                      _buildInfoChip(
                        Icons.access_time,
                        _getTimeAgo(call.requestTime),
                        Colors.white.withOpacity(0.25),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Action button
                  Container(
                    width: double.infinity,
                    height: 44,
                    decoration: BoxDecoration(
                      color:
                          hasResponded
                              ? Colors.white.withOpacity(0.3)
                              : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow:
                          hasResponded
                              ? []
                              : [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap:
                            hasResponded
                                ? null
                                : () {
                                  HapticFeedback.mediumImpact();
                                  widget.onResponseTap?.call(call);
                                },
                        borderRadius: BorderRadius.circular(14),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              hasResponded
                                  ? Icons.check
                                  : Icons.volunteer_activism,
                              color:
                                  hasResponded
                                      ? Colors.white
                                      : Colors.red.shade800,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              hasResponded ? 'YANITLADINIZ' : 'HEMEN YANITLA',
                              style: TextStyle(
                                color:
                                    hasResponded
                                        ? Colors.white
                                        : Colors.red.shade800,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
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
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label, Color backgroundColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              shadows: [
                Shadow(
                  color: Colors.black26,
                  blurRadius: 2,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);
    if (difference.inMinutes < 60) {
      return '${difference.inMinutes}dk önce';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}sa önce';
    } else {
      return '${difference.inDays}g önce';
    }
  }
}

// === 🔥 HORIZONTAL NEARBY HOSPITALS SECTION ===
class HorizontalNearbyHospitalsSection extends StatelessWidget {
  final List<HospitalLocation> hospitals;
  final Function(HospitalLocation)? onHospitalTap;

  const HorizontalNearbyHospitalsSection({
    Key? key,
    required this.hospitals,
    this.onHospitalTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (hospitals.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.paddingL),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.local_hospital,
                  color: Colors.red.shade600,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Yakındaki Hastaneler',
                      style: AppTextStyles.headline2.copyWith(
                        color: Colors.red.shade800,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${hospitals.length} hastane bulundu',
                      style: AppTextStyles.caption.copyWith(
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 160,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppDimens.paddingL),
            itemCount: hospitals.length,
            itemBuilder: (context, index) {
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: Duration(milliseconds: 400 + (index * 80)),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) {
                  return Transform.translate(
                    offset: Offset(30 * (1 - value), 0),
                    child: Opacity(
                      opacity: value,
                      child: _buildHospitalCard(hospitals[index]),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHospitalCard(HospitalLocation hospital) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onHospitalTap?.call(hospital);
      },
      child: Container(
        width: 280,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.red.shade600, Colors.red.shade400],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.red.shade400.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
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
                    color: Colors.white.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.local_hospital,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    hospital.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              hospital.address,
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                fontSize: 12,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.straighten,
                        size: 12,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        hospital.distance != null
                            ? '${hospital.distance!.toStringAsFixed(1)} km'
                            : 'Bilinmiyor',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.directions,
                    color: Colors.red.shade600,
                    size: 18,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// === 🔥 TAB VIEW FOR BLOOD BANKS & DONATION CENTERS ===
class BloodServicesTabView extends StatefulWidget {
  final List<BloodBank> bloodBanks;
  final List<DonationCenter> donationCenters;
  final Function(BloodBank)? onBloodBankTap;
  final Function(DonationCenter)? onDonationCenterTap;

  const BloodServicesTabView({
    Key? key,
    required this.bloodBanks,
    required this.donationCenters,
    this.onBloodBankTap,
    this.onDonationCenterTap,
  }) : super(key: key);

  @override
  State<BloodServicesTabView> createState() => _BloodServicesTabViewState();
}

class _BloodServicesTabViewState extends State<BloodServicesTabView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.bloodBanks.isEmpty && widget.donationCenters.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: AppDimens.paddingL),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(16),
          ),
          child: TabBar(
            controller: _tabController,
            indicator: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.orange.shade600, Colors.orange.shade400],
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.orange.shade400.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            labelColor: Colors.white,
            unselectedLabelColor: Colors.grey.shade600,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            onTap: (index) => HapticFeedback.lightImpact(),
            tabs: [
              Tab(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.inventory_2, size: 16),
                        const SizedBox(width: 4),
                        Text('Bankalar (${widget.bloodBanks.length})'),
                      ],
                    ),
                  ),
                ),
              ),
              Tab(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.favorite, size: 16),
                        const SizedBox(width: 4),
                        Text('Merkezler (${widget.donationCenters.length})'),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 400,
          child: TabBarView(
            controller: _tabController,
            children: [_buildBloodBanksList(), _buildDonationCentersList()],
          ),
        ),
      ],
    );
  }

  Widget _buildBloodBanksList() {
    if (widget.bloodBanks.isEmpty) {
      return _buildEmptyState(
        Icons.inventory_2,
        'Kan Bankası Bulunamadı',
        'Yakınınızda kan bankası bulunmamaktadır.',
        Colors.orange,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.paddingL),
      itemCount: widget.bloodBanks.length,
      itemBuilder: (context, index) {
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: 300 + (index * 80)),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) {
            return Transform.translate(
              offset: Offset(30 * (1 - value), 0),
              child: Opacity(
                opacity: value,
                child: _buildBloodBankCard(widget.bloodBanks[index]),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDonationCentersList() {
    if (widget.donationCenters.isEmpty) {
      return _buildEmptyState(
        Icons.favorite,
        'Bağış Merkezi Bulunamadı',
        'Yakınınızda bağış merkezi bulunmamaktadır.',
        Colors.amber,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.paddingL),
      itemCount: widget.donationCenters.length,
      itemBuilder: (context, index) {
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: 300 + (index * 80)),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) {
            return Transform.translate(
              offset: Offset(30 * (1 - value), 0),
              child: Opacity(
                opacity: value,
                child: _buildDonationCenterCard(widget.donationCenters[index]),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBloodBankCard(BloodBank bank) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onBloodBankTap?.call(bank);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.orange.shade600, Colors.orange.shade400],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.orange.shade400.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.inventory_2,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bank.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        bank.address,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.85),
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                    color: _getUrgencyColor(bank.urgencyLevel),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    bank.urgencyLevel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildSmallInfoChip(
                  Icons.straighten,
                  '${bank.distance.toStringAsFixed(1)} km',
                ),
                const SizedBox(width: 8),
                _buildSmallInfoChip(Icons.location_city, bank.city),
              ],
            ),
            if (bank.bloodStock.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children:
                      bank.bloodStock.entries.take(4).map((entry) {
                        return Column(
                          children: [
                            Text(
                              entry.key,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${entry.value}',
                              style: TextStyle(
                                color:
                                    entry.value < 5
                                        ? Colors.red.shade100
                                        : Colors.green.shade100,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDonationCenterCard(DonationCenter center) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onDonationCenterTap?.call(center);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.amber.shade600, Colors.amber.shade400],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.amber.shade400.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.favorite,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        center.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        center.address,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.85),
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildSmallInfoChip(Icons.schedule, center.workingHours),
                const SizedBox(width: 8),
                _buildSmallInfoChip(
                  Icons.straighten,
                  '${center.distance.toStringAsFixed(1)} km',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildSmallInfoChip(
                  Icons.calendar_today,
                  center.requiresAppointment
                      ? 'Randevu gerekli'
                      : 'Randevu değil',
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.people,
                        size: 14,
                        color: Colors.amber.shade800,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${center.capacity}',
                        style: TextStyle(
                          color: Colors.amber.shade800,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSmallInfoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.25),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(
    IconData icon,
    String title,
    String message,
    MaterialColor color,
  ) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: color.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 48, color: color.shade600),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color.shade800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Color _getUrgencyColor(String urgency) {
    switch (urgency.toLowerCase()) {
      case 'yüksek':
        return Colors.red.shade700;
      case 'orta':
        return Colors.orange.shade700;
      default:
        return Colors.green.shade700;
    }
  }
}

// === MAIN SCREEN ===
class BloodRequestScreen extends StatefulWidget {
  const BloodRequestScreen({Key? key}) : super(key: key);

  @override
  State<BloodRequestScreen> createState() => _BloodRequestScreenState();
}

class _BloodRequestScreenState extends State<BloodRequestScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final LocationService _locationService = LocationService();
  final MapService _mapService = MapService();

  StreamSubscription<QuerySnapshot>? _bloodRequestsSubscription;
  StreamSubscription<QuerySnapshot>? _emergencyCallsSubscription;
  StreamSubscription<DocumentSnapshot>? _userSubscription;
  StreamSubscription<QuerySnapshot>? _bloodBanksSubscription;
  StreamSubscription<QuerySnapshot>? _donationCentersSubscription;

  BloodRequest? _currentRequest;
  List<BloodRequest> _allCompatibleRequests = [];
  List<DonationCenter> _donationCenters = [];
  List<BloodBank> _bloodBanks = [];
  List<EmergencyCall> _emergencyCalls = [];
  List<HospitalLocation> _nearbyHospitals = [];
  bool _isLoading = true;

  LatLng? _userLocation;
  String? _userBloodGroup;
  int _unreadNotificationCount = 0;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  @override
  void dispose() {
    _bloodRequestsSubscription?.cancel();
    _emergencyCallsSubscription?.cancel();
    _userSubscription?.cancel();
    _bloodBanksSubscription?.cancel();
    _donationCentersSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initializeData() async {
    setState(() => _isLoading = true);

    try {
      await _loadUserData();
      _setupBloodRequestsListener();
      _setupEmergencyCallsListener();
      _setupBloodBanksListener();
      _setupDonationCentersListener();
      _setupNotificationListener();
      await _determinePosition();
    } catch (e) {
      print('❌ Başlatma hatası: $e');
      _showErrorSnackBar('Veriler yüklenirken hata: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadUserData() async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return;

      final userDoc =
          await _firestore.collection('users').doc(currentUser.uid).get();
      if (userDoc.exists) {
        final userData = userDoc.data() as Map<String, dynamic>;
        setState(() {
          _userBloodGroup = userData['bloodGroup'] as String?;
        });
        print('✅ Kullanıcı kan grubu: $_userBloodGroup');
      }
    } catch (e) {
      print('❌ Kullanıcı verileri yüklenemedi: $e');
    }
  }

  void _setupBloodRequestsListener() {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      print('⚠️ Kullanıcı giriş yapmamış');
      return;
    }

    print('🔥 Kan talepleri real-time listener başlatılıyor...');

    Query query = _firestore
        .collection('blood_requests')
        .where('isActive', isEqualTo: true)
        .where('status', whereIn: ['active', 'partially_fulfilled']);

    if (_userBloodGroup != null && _userBloodGroup!.isNotEmpty) {
      final compatibleGroups = _getCompatibleBloodGroups(_userBloodGroup!);
      print('✅ Uyumlu kan grupları: $compatibleGroups');

      if (compatibleGroups.length <= 10) {
        query = query.where('bloodGroup', whereIn: compatibleGroups);
      } else {
        query = query.where(
          'bloodGroup',
          whereIn: compatibleGroups.take(10).toList(),
        );
        print('⚠️ Uyumlu grup sayısı 10\'dan fazla, ilk 10\'u kullanılıyor');
      }
    }

    query = query.orderBy('createdAt', descending: true).limit(50);

    _bloodRequestsSubscription = query.snapshots().listen(
      (snapshot) {
        if (!mounted) return;

        print('🔥 Kan talebi güncellemesi: ${snapshot.docs.length} talep');

        if (snapshot.docs.isEmpty) {
          print('⚠️ Hiç kan talebi bulunamadı');
          if (mounted) {
            setState(() {
              _allCompatibleRequests = [];
              _currentRequest = null;
            });
          }
          return;
        }

        final requests =
            snapshot.docs
                .map((doc) {
                  try {
                    return BloodRequest.fromFirestore(doc);
                  } catch (e) {
                    print('⚠️ Parse hatası (${doc.id}): $e');
                    return null;
                  }
                })
                .whereType<BloodRequest>()
                .toList();

        if (requests.isEmpty) {
          print('⚠️ Parse edilen kan talebi yok');
          if (mounted) {
            setState(() {
              _allCompatibleRequests = [];
              _currentRequest = null;
            });
          }
          return;
        }

        if (_userLocation != null) {
          const distance = LatLong.Distance();
          for (var request in requests) {
            final dist =
                distance(
                  _userLocation!,
                  LatLng(request.latitude, request.longitude),
                ) /
                1000;
            print(
              '   - ${request.hospitalName}: ${dist.toStringAsFixed(1)} km - ${request.bloodGroup}',
            );
          }

          requests.sort((a, b) {
            final distanceA = distance(
              _userLocation!,
              LatLng(a.latitude, a.longitude),
            );
            final distanceB = distance(
              _userLocation!,
              LatLng(b.latitude, b.longitude),
            );
            return distanceA.compareTo(distanceB);
          });
        }

        if (mounted) {
          setState(() {
            _allCompatibleRequests = requests;
            _currentRequest = requests.first;
          });
        }

        print('✅ Toplam ${_allCompatibleRequests.length} uyumlu talep bulundu');
        print('✅ Aktif gösterilen: ${_currentRequest?.hospitalName ?? "Yok"}');
      },
      onError: (error) {
        print('❌ Listener hatası: $error');
        if (mounted) {
          setState(() {
            _allCompatibleRequests = [];
            _currentRequest = null;
          });
        }
      },
    );
  }

  void _setupEmergencyCallsListener() {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    print('🔥 Acil çağrılar real-time listener başlatılıyor...');

    Query query = _firestore
        .collection('blood_requests')
        .where('isActive', isEqualTo: true)
        .where('urgencyLevel', isEqualTo: 'critical');

    if (_userBloodGroup != null && _userBloodGroup!.isNotEmpty) {
      final compatibleGroups = _getCompatibleBloodGroups(_userBloodGroup!);
      query = query.where('bloodGroup', whereIn: compatibleGroups);
    }

    query = query.orderBy('createdAt', descending: true).limit(20);

    _emergencyCallsSubscription = query.snapshots().listen(
      (snapshot) {
        if (!mounted) return;

        print('🔥 Acil çağrı güncellemesi: ${snapshot.docs.length} çağrı');

        List<EmergencyCall> calls =
            snapshot.docs
                .map((doc) => EmergencyCall.fromFirestore(doc))
                .toList();

        if (_userLocation != null) {
          const distance = LatLong.Distance();
          for (int i = 0; i < calls.length; i++) {
            calls[i].distance =
                distance(
                  _userLocation!,
                  LatLng(calls[i].latitude, calls[i].longitude),
                ) /
                1000;
          }
          calls.sort((a, b) => a.distance.compareTo(b.distance));
        }

        if (mounted) {
          setState(() {
            _emergencyCalls = calls;
          });
        }

        print('✅ ${_emergencyCalls.length} acil çağrı yüklendi');
      },
      onError: (error) {
        print('❌ Acil çağrılar listener hatası: $error');
      },
    );
  }

  void _setupBloodBanksListener() {
    print('🔥 Kan bankaları real-time listener başlatılıyor...');

    _bloodBanksSubscription = _firestore
        .collection('hospitals')
        .where('bloodBank.hasBloodBank', isEqualTo: true)
        .where('isActive', isEqualTo: true)
        .limit(20)
        .snapshots()
        .listen(
          (snapshot) async {
            if (!mounted) return;

            print('🔥 Kan bankası güncellemesi: ${snapshot.docs.length} banka');

            List<BloodBank> banks = [];

            for (var doc in snapshot.docs) {
              try {
                final bank = await BloodBank.fromFirestore(doc.id, _firestore);
                if (bank.hasBloodBank) {
                  banks.add(bank);
                }
              } catch (e) {
                print('⚠️ Kan bankası parse hatası: $e');
              }
            }

            if (_userLocation != null) {
              const distance = LatLong.Distance();
              for (int i = 0; i < banks.length; i++) {
                banks[i].distance =
                    distance(
                      _userLocation!,
                      LatLng(banks[i].latitude, banks[i].longitude),
                    ) /
                    1000;
              }
              banks.sort((a, b) => a.distance.compareTo(b.distance));
            }

            if (mounted) {
              setState(() {
                _bloodBanks = banks;
              });
            }

            print('✅ ${_bloodBanks.length} kan bankası yüklendi');
          },
          onError: (error) {
            print('❌ Kan bankaları listener hatası: $error');
          },
        );
  }

  void _setupDonationCentersListener() {
    print('🔥 Bağış merkezleri real-time listener başlatılıyor...');

    _donationCentersSubscription = _firestore
        .collection('hospitals')
        .where('donationCenter.hasDonationCenter', isEqualTo: true)
        .where('isActive', isEqualTo: true)
        .limit(20)
        .snapshots()
        .listen(
          (snapshot) {
            if (!mounted) return;

            print(
              '🔥 Bağış merkezi güncellemesi: ${snapshot.docs.length} merkez',
            );

            List<DonationCenter> centers =
                snapshot.docs
                    .map((doc) {
                      try {
                        return DonationCenter.fromFirestore(doc);
                      } catch (e) {
                        print('⚠️ Bağış merkezi parse hatası (${doc.id}): $e');
                        return null;
                      }
                    })
                    .whereType<DonationCenter>()
                    .toList();

            if (_userLocation != null) {
              const distance = LatLong.Distance();
              for (int i = 0; i < centers.length; i++) {
                centers[i].distance =
                    distance(
                      _userLocation!,
                      LatLng(centers[i].latitude, centers[i].longitude),
                    ) /
                    1000;
              }
              centers.sort((a, b) => a.distance.compareTo(b.distance));
            }

            if (mounted) {
              setState(() {
                _donationCenters = centers;
              });
            }

            print('✅ ${_donationCenters.length} bağış merkezi yüklendi');
          },
          onError: (error) {
            print('❌ Bağış merkezleri listener hatası: $error');
          },
        );
  }

  void _setupNotificationListener() {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    print('🔥 Bildirimler real-time listener başlatılıyor...');

    _firestore
        .collection('notifications')
        .where('recipientUid', isEqualTo: currentUser.uid)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .listen(
          (snapshot) {
            if (!mounted) return;

            setState(() {
              _unreadNotificationCount = snapshot.docs.length;
            });

            print('📬 Okunmamış bildirim sayısı: $_unreadNotificationCount');
          },
          onError: (error) {
            print('❌ Bildirimler listener hatası: $error');
          },
        );
  }

  List<String> _getCompatibleBloodGroups(String userBloodGroup) {
    final donorCompatibility = {
      'A Rh+': ['A Rh+', 'AB Rh+'],
      'A Rh-': ['A Rh+', 'A Rh-', 'AB Rh+', 'AB Rh-'],
      'B Rh+': ['B Rh+', 'AB Rh+'],
      'B Rh-': ['B Rh+', 'B Rh-', 'AB Rh+', 'AB Rh-'],
      'AB Rh+': ['AB Rh+'],
      'AB Rh-': ['AB Rh+', 'AB Rh-'],
      '0 Rh+': ['A Rh+', 'B Rh+', 'AB Rh+', '0 Rh+'],
      '0 Rh-': [
        'A Rh+',
        'A Rh-',
        'B Rh+',
        'B Rh-',
        'AB Rh+',
        'AB Rh-',
        '0 Rh+',
        '0 Rh-',
      ],
    };

    final compatible = donorCompatibility[userBloodGroup] ?? [userBloodGroup];
    print(
      '🩸 $userBloodGroup kan grubu şu taleplere yanıt verebilir: $compatible',
    );
    return compatible;
  }

  Future<void> _determinePosition() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showErrorSnackBar('Konum servisleri kapalı.');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showErrorSnackBar('Konum izni reddedildi.');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _showErrorSnackBar('Konum izni kalıcı olarak reddedildi.');
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final userLatLng = LatLng(position.latitude, position.longitude);

      setState(() {
        _userLocation = userLatLng;
      });

      _calculateDistances(userLatLng);
      await _loadNearbyHospitals(position);

      print('✅ Konum alındı: ${position.latitude}, ${position.longitude}');
    } catch (e) {
      print('❌ Konum hatası: $e');
      _showErrorSnackBar('Konum alınamadı: $e');
    }
  }

  Future<void> _loadNearbyHospitals(Position position) async {
    try {
      print('🏥 Yakındaki hastaneler yükleniyor...');

      List<HospitalLocation> hospitals = await _mapService
          .searchNearbyHospitals(
            latitude: position.latitude,
            longitude: position.longitude,
            radius: 5000,
            limit: 10,
          );

      if (hospitals.isEmpty) {
        print('⚠️ 5km içinde hastane yok, 10km deneniyor...');
        hospitals = await _mapService.searchNearbyHospitals(
          latitude: position.latitude,
          longitude: position.longitude,
          radius: 10000,
          limit: 10,
        );
      }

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

      if (mounted) {
        setState(() {
          _nearbyHospitals = hospitals;
        });
      }

      print('✅ ${hospitals.length} hastane yüklendi');
    } catch (e) {
      print('❌ Hastaneler yüklenemedi: $e');
    }
  }

  void _calculateDistances(LatLng userPoint) {
    const LatLong.Distance distance = LatLong.Distance();

    for (var call in _emergencyCalls) {
      call.distance =
          distance(userPoint, LatLng(call.latitude, call.longitude)) / 1000;
    }

    for (var bank in _bloodBanks) {
      bank.distance =
          distance(userPoint, LatLng(bank.latitude, bank.longitude)) / 1000;
    }

    for (var center in _donationCenters) {
      center.distance =
          distance(userPoint, LatLng(center.latitude, center.longitude)) / 1000;
    }

    for (int i = 0; i < _nearbyHospitals.length; i++) {
      final calculatedDistance =
          distance(
            userPoint,
            LatLng(_nearbyHospitals[i].latitude, _nearbyHospitals[i].longitude),
          ) /
          1000;

      _nearbyHospitals[i] = _nearbyHospitals[i].copyWith(
        distance: calculatedDistance,
      );
    }
  }

  Future<void> _loadAllData() async {
    await _determinePosition();
    _showSuccessSnackBar('Veriler güncellendi');
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: AppColors.primary),
              const SizedBox(height: 16),
              const Text('Veriler yükleniyor...'),
              if (_userBloodGroup != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Kan grubunuz: $_userBloodGroup',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(),
      body: RefreshIndicator(
        onRefresh: _loadAllData,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: [
              const SizedBox(height: AppDimens.paddingL),

              // Kan Grubu Info Card
              if (_userBloodGroup != null) _buildBloodGroupInfoCard(),
              const SizedBox(height: AppDimens.paddingL),

              // Harita
              BloodMapWidget(
                donationCenters: _donationCenters,
                bloodBanks: _bloodBanks,
                emergencyCalls: _emergencyCalls,
                nearbyHospitals: _nearbyHospitals,
                onMarkerTap: _handleItemTap,
                userLocation: _userLocation,
              ),
              const SizedBox(height: 30),

              // 🆕 Swipeable Emergency Calls (currentUserUid eklendi)
              SwipeableEmergencyCallsSection(
                emergencyCalls: _emergencyCalls,
                onCallTap: _showEmergencyCallDetails,
                onResponseTap: _handleEmergencyResponse,
                currentUserUid: _auth.currentUser?.uid, // 🆕 Eklendi
              ),
              const SizedBox(height: 30),

              // Horizontal Nearby Hospitals
              HorizontalNearbyHospitalsSection(
                hospitals: _nearbyHospitals,
                onHospitalTap: _showHospitalDetails,
              ),
              const SizedBox(height: 30),

              // Tab View for Blood Banks & Donation Centers
              BloodServicesTabView(
                bloodBanks: _bloodBanks,
                donationCenters: _donationCenters,
                onBloodBankTap: _showBloodBankDetails,
                onDonationCenterTap: _showDonationCenterDetails,
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBloodGroupInfoCard() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 30 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Container(
              margin: const EdgeInsets.symmetric(
                horizontal: AppDimens.paddingL,
              ),
              padding: const EdgeInsets.all(AppDimens.paddingM),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.red.shade50, Colors.red.shade100],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppDimens.radiusL),
                border: Border.all(color: Colors.red.shade200, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withOpacity(0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade600,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.red.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.water_drop,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: AppDimens.paddingM),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kan Grubunuz: $_userBloodGroup',
                          style: AppTextStyles.subtitle1.copyWith(
                            color: Colors.red.shade900,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Size uygun kan talepleri gösteriliyor',
                          style: AppTextStyles.caption.copyWith(
                            color: Colors.red.shade700,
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
                      color: Colors.green.shade600,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.withOpacity(0.3),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Aktif',
                          style: AppTextStyles.caption.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.primary.shade600,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text(
        'Acil Kan İhtiyacı',
        style: AppTextStyles.subtitle1.copyWith(color: Colors.white),
      ),
      actions: [
        Stack(
          children: [
            IconButton(
              icon: const Icon(Icons.notifications, color: Colors.white),
              onPressed: () {
                _showSuccessSnackBar('Bildirimler sayfası yakında eklenecek');
              },
            ),
            if (_unreadNotificationCount > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade600,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  child: Text(
                    _unreadNotificationCount > 9
                        ? '9+'
                        : _unreadNotificationCount.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
        if (_currentRequest != null)
          IconButton(
            icon: const Icon(Icons.directions, color: Colors.white),
            onPressed: _openInGoogleMaps,
          ),
        IconButton(
          icon: const Icon(Icons.share, color: Colors.white),
          onPressed: _showShareOptions,
        ),
        IconButton(
          icon: const Icon(Icons.refresh, color: Colors.white),
          onPressed: _loadAllData,
        ),
      ],
    );
  }

  void _handleItemTap(dynamic item, String type) {
    switch (type) {
      case 'emergency':
        _showEmergencyCallDetails(item as EmergencyCall);
        break;
      case 'bloodbank':
        _showBloodBankDetails(item as BloodBank);
        break;
      case 'donation':
        _showDonationCenterDetails(item as DonationCenter);
        break;
      case 'hospital':
        _showHospitalDetails(item as HospitalLocation);
        break;
    }
  }

  void _showEmergencyCallDetails(EmergencyCall call) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimens.radiusL),
            ),
            title: Row(
              children: [
                Icon(Icons.emergency, color: Colors.red.shade800, size: 24),
                const SizedBox(width: AppDimens.paddingS),
                const Expanded(child: Text('Acil Kan Çağrısı')),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    call.hospitalName,
                    style: AppTextStyles.subtitle1.copyWith(fontSize: 18),
                  ),
                  const SizedBox(height: AppDimens.paddingM),
                  _buildDetailRow(
                    Icons.water_drop,
                    'Kan Grubu',
                    call.bloodGroup,
                    Colors.red,
                  ),
                  _buildDetailRow(
                    Icons.bloodtype,
                    'İhtiyaç',
                    '${call.unitsNeeded} ünite',
                    Colors.orange,
                  ),
                  _buildDetailRow(
                    Icons.event_busy,
                    'Kalan',
                    '${call.unitsRemaining} ünite',
                    Colors.red,
                  ),
                  _buildDetailRow(
                    Icons.straighten,
                    'Mesafe',
                    '${call.distance.toStringAsFixed(1)} km',
                    Colors.purple,
                  ),
                  _buildDetailRow(
                    Icons.phone,
                    'İletişim',
                    call.contactInfo,
                    Colors.green,
                  ),
                  _buildDetailRow(
                    Icons.access_time,
                    'Zaman',
                    _getTimeAgo(call.requestTime),
                    Colors.blue,
                  ),
                  const SizedBox(height: AppDimens.paddingM),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.red.shade50, Colors.red.shade100],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.shade300),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: Colors.red.shade700,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Bu acil bir durumdur! Lütfen en kısa sürede yanıt verin.',
                            style: TextStyle(
                              color: Colors.red.shade900,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kapat'),
              ),
              CustomButton(
                text: 'Yanıtla',
                icon: Icons.volunteer_activism,
                onPressed: () {
                  Navigator.pop(context);
                  _handleEmergencyResponse(call);
                },
                backgroundColor: Colors.red.shade600,
                height: 40,
              ),
            ],
          ),
    );
  }

  void _showBloodBankDetails(BloodBank bank) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimens.radiusL),
            ),
            title: Row(
              children: [
                Icon(
                  Icons.inventory_2,
                  color: Colors.orange.shade600,
                  size: 24,
                ),
                const SizedBox(width: AppDimens.paddingS),
                const Expanded(child: Text('Kan Bankası')),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bank.name,
                    style: AppTextStyles.subtitle1.copyWith(fontSize: 18),
                  ),
                  const SizedBox(height: AppDimens.paddingM),
                  _buildDetailRow(
                    Icons.location_on,
                    'Adres',
                    bank.address,
                    Colors.teal,
                  ),
                  _buildDetailRow(
                    Icons.location_city,
                    'Şehir',
                    bank.city,
                    Colors.blue,
                  ),
                  _buildDetailRow(
                    Icons.straighten,
                    'Mesafe',
                    '${bank.distance.toStringAsFixed(1)} km',
                    Colors.purple,
                  ),
                  _buildDetailRow(
                    Icons.phone,
                    'İletişim',
                    bank.contactInfo,
                    Colors.green,
                  ),
                  _buildDetailRow(
                    Icons.priority_high,
                    'Aciliyet',
                    bank.urgencyLevel,
                    _getUrgencyColor(bank.urgencyLevel),
                  ),
                  const SizedBox(height: AppDimens.paddingM),
                  const Text('Kan Stoku:', style: AppTextStyles.subtitle1),
                  const SizedBox(height: AppDimens.paddingS),
                  if (bank.bloodStock.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text('Stok bilgisi mevcut değil'),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Column(
                        children:
                            bank.bloodStock.entries.map((entry) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.water_drop,
                                          size: 18,
                                          color:
                                              entry.value < 5
                                                  ? Colors.red
                                                  : Colors.green,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '${entry.key}:',
                                          style: AppTextStyles.body1.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            entry.value < 5
                                                ? Colors.red.shade100
                                                : Colors.green.shade100,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${entry.value} ünite',
                                        style: AppTextStyles.body1.copyWith(
                                          color:
                                              entry.value < 5
                                                  ? Colors.red.shade900
                                                  : Colors.green.shade900,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kapat'),
              ),
              CustomButton(
                text: 'İletişime Geç',
                icon: Icons.phone,
                onPressed: () {
                  Navigator.pop(context);
                  _contactBloodBank(bank);
                },
                backgroundColor: Colors.orange.shade600,
                height: 40,
              ),
            ],
          ),
    );
  }

  void _showDonationCenterDetails(DonationCenter center) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimens.radiusL),
            ),
            title: Row(
              children: [
                Icon(Icons.favorite, color: Colors.amber.shade700, size: 24),
                const SizedBox(width: AppDimens.paddingS),
                const Expanded(child: Text('Bağış Noktası')),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    center.name,
                    style: AppTextStyles.subtitle1.copyWith(fontSize: 18),
                  ),
                  const SizedBox(height: AppDimens.paddingM),
                  _buildDetailRow(
                    Icons.location_on,
                    'Adres',
                    center.address,
                    Colors.teal,
                  ),
                  _buildDetailRow(
                    Icons.location_city,
                    'Şehir',
                    center.city,
                    Colors.blue,
                  ),
                  _buildDetailRow(
                    Icons.map,
                    'İlçe',
                    center.district,
                    Colors.indigo,
                  ),
                  _buildDetailRow(
                    Icons.schedule,
                    'Çalışma Saatleri',
                    center.workingHours,
                    Colors.orange,
                  ),
                  _buildDetailRow(
                    Icons.straighten,
                    'Mesafe',
                    '${center.distance.toStringAsFixed(1)} km',
                    Colors.purple,
                  ),
                  _buildDetailRow(
                    Icons.phone,
                    'İletişim',
                    center.contactInfo,
                    Colors.green,
                  ),
                  _buildDetailRow(
                    Icons.people,
                    'Kapasite',
                    '${center.capacity} kişi',
                    Colors.cyan,
                  ),
                  _buildDetailRow(
                    Icons.calendar_today,
                    'Randevu',
                    center.requiresAppointment ? 'Gerekli' : 'Gerekli Değil',
                    center.requiresAppointment ? Colors.orange : Colors.green,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kapat'),
              ),
              CustomButton(
                text: 'Randevu Al',
                icon: Icons.calendar_month,
                onPressed: () {
                  Navigator.pop(context);
                  _bookDonationAppointment(center);
                },
                backgroundColor: Colors.amber.shade700,
                height: 40,
              ),
            ],
          ),
    );
  }

  void _showHospitalDetails(HospitalLocation hospital) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimens.radiusL),
            ),
            title: Row(
              children: [
                Icon(
                  Icons.local_hospital,
                  color: Colors.red.shade600,
                  size: 24,
                ),
                const SizedBox(width: AppDimens.paddingS),
                const Expanded(child: Text('Yakın Hastane')),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hospital.name,
                  style: AppTextStyles.subtitle1.copyWith(fontSize: 18),
                ),
                const SizedBox(height: AppDimens.paddingM),
                _buildDetailRow(
                  Icons.location_on,
                  'Adres',
                  hospital.address,
                  Colors.teal,
                ),
                _buildDetailRow(
                  Icons.straighten,
                  'Mesafe',
                  _locationService.formatDistance(hospital.distance ?? 0.0),
                  Colors.purple,
                ),
                if (hospital.phoneNumber != null)
                  _buildDetailRow(
                    Icons.phone,
                    'Telefon',
                    hospital.phoneNumber!,
                    Colors.green,
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Kapat'),
              ),
              CustomButton(
                text: 'Yol Tarifi',
                icon: Icons.directions,
                onPressed: () async {
                  Navigator.pop(context);
                  await _openDirections(
                    hospital.latitude,
                    hospital.longitude,
                    hospital.name,
                  );
                },
                backgroundColor: Colors.blue.shade600,
                height: 40,
              ),
            ],
          ),
    );
  }

  Widget _buildDetailRow(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          SizedBox(
            width: 85,
            child: Text(
              '$label:',
              style: AppTextStyles.caption.copyWith(
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.body1.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Color _getUrgencyColor(String urgency) {
    switch (urgency.toLowerCase()) {
      case 'yüksek':
        return Colors.red.shade700;
      case 'orta':
        return Colors.orange.shade700;
      default:
        return Colors.green.shade700;
    }
  }

  String _getTimeAgo(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);
    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} dakika önce';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} saat önce';
    } else {
      return '${difference.inDays} gün önce';
    }
  }

  // 🆕 TAMAMEN DÜZELTİLMİŞ _handleEmergencyResponse
  Future<void> _handleEmergencyResponse(EmergencyCall call) async {
    // Önce kullanıcıya seçenek sunalım
    final result = await _showResponseDialog(call);

    if (result == null) return; // İptal edildi

    final canCome = result['canCome'] as bool;
    final responseType = result['responseType'] as String;

    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        _showErrorSnackBar('Lütfen giriş yapın');
        return;
      }

      print('📞 Acil çağrıya yanıt veriliyor: ${call.id}');

      final userDoc =
          await _firestore.collection('users').doc(currentUser.uid).get();
      final userData = userDoc.data() as Map<String, dynamic>;

      // Kullanıcının mesafesini hesapla
      double distance = 0.0;
      if (_userLocation != null) {
        const latLongDistance = LatLong.Distance();
        distance =
            latLongDistance(
              _userLocation!,
              LatLng(call.latitude, call.longitude),
            ) /
            1000;
      }

      // Firestore transaction'ını tamamla
      await _firestore.runTransaction((transaction) async {
        final requestRef = _firestore.collection('blood_requests').doc(call.id);
        final requestDoc = await transaction.get(requestRef);

        if (!requestDoc.exists) {
          throw Exception('Talep bulunamadı');
        }

        final requestData = requestDoc.data() as Map<String, dynamic>;
        final respondedDonors = List<Map<String, dynamic>>.from(
          requestData['respondedDonors'] ?? [],
        );

        final existingIndex = respondedDonors.indexWhere(
          (donor) => donor['donorUid'] == currentUser.uid,
        );

        final donorResponse = {
          'donorUid': currentUser.uid,
          'donorName': userData['name'] ?? 'Adsız Bağışçı',
          'bloodGroup': userData['bloodGroup'] ?? '',
          'phone': userData['phone'] ?? '',
          'email': userData['email'] ?? '',
          'respondedAt': FieldValue.serverTimestamp(),
          'status': 'pending',
          'responseType': responseType,
          'canCome': canCome,
          'distance': distance,
        };

        if (existingIndex >= 0) {
          respondedDonors[existingIndex] = donorResponse;
        } else {
          respondedDonors.add(donorResponse);
        }

        transaction.update(requestRef, {
          'respondedDonors': respondedDonors,
          'responseCount': respondedDonors.length,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      print('✅ Firestore güncellendi');

      // 🆕 Bildirim gönderme işlemini TAMAMEN AYIR
      _sendNotificationSilently(
        requestId: call.id,
        hospitalId: call.hospitalId,
        donorName: userData['name'] ?? 'Adsız Bağışçı',
        donorBloodGroup: userData['bloodGroup'] ?? '',
      );

      // Kullanıcıya HEMEN geri dönüş yap
      if (canCome) {
        _showSuccessSnackBar(
          'Yanıt gönderildi! Yol tarifi için yönlendiriliyorsunuz...',
        );
        await Future.delayed(const Duration(seconds: 1));
        await _openDirections(call.latitude, call.longitude, call.hospitalName);
      } else {
        _showSuccessSnackBar('Yanıtınız kaydedildi. Teşekkür ederiz.');
      }

      print('✅ Yanıt başarıyla gönderildi');
    } catch (e, stackTrace) {
      print('❌ Yanıt hatası: $e');
      print('❌ Stack trace: $stackTrace');
      _showErrorSnackBar('Yanıt gönderilemedi. Lütfen tekrar deneyin.');
    }
  }

  // 🆕 TAMAMEN YENİDEN YAZILMIŞ: Sessiz bildirim gönderme
  void _sendNotificationSilently({
    required String requestId,
    required String hospitalId,
    required String donorName,
    required String donorBloodGroup,
  }) {
    print('📬 Bildirim sessizce gönderilecek...');

    // scheduleMicrotask ile TAMAMEN ana işlemden ayır
    scheduleMicrotask(() {
      print('📬 Bildirim microtask başlatıldı');

      // runZonedGuarded ile TÜM hataları yakala
      runZonedGuarded(
        () {
          print('📬 Zone içinde bildirim gönderiliyor...');

          // Future.delayed ile 100ms bekle, sonra gönder
          Future.delayed(const Duration(milliseconds: 100), () {
            print('📬 FCM servisi çağrılıyor...');

            FCMHttpService()
                .sendDonorResponseNotification(
                  requestId: requestId,
                  hospitalId: hospitalId,
                  donorName: donorName,
                  donorBloodGroup: donorBloodGroup,
                )
                .then((_) {
                  print('✅ Bildirim başarıyla gönderildi (sessiz)');
                })
                .catchError((error) {
                  print('⚠️ Bildirim hatası (sessiz): $error');
                  return null;
                })
                .timeout(
                  const Duration(seconds: 5),
                  onTimeout: () {
                    print('⚠️ Bildirim timeout (sessiz)');
                    return null;
                  },
                );
          }).catchError((error) {
            print('⚠️ Future.delayed hatası: $error');
          });
        },
        (error, stack) {
          // Zone içinde oluşan TÜM hataları yakala
          print('⚠️ Zone hatası yakalandı: $error');
          print('⚠️ Zone stack: $stack');
        },
      );

      print('✅ Bildirim işlemi zone\'a alındı');
    });

    print('✅ scheduleMicrotask tamamlandı');
  }

  // 🆕 YENI: Response Dialog
  Future<Map<String, dynamic>?> _showResponseDialog(EmergencyCall call) async {
    return showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimens.radiusL),
            ),
            title: Column(
              children: [
                Icon(
                  Icons.volunteer_activism,
                  color: Colors.red.shade600,
                  size: 48,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Acil Kan Talebi',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Hastane:',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Flexible(
                            child: Text(
                              call.hospitalName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.end,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Kan Grubu:',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red.shade600,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              call.bloodGroup,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Mesafe:',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${call.distance.toStringAsFixed(1)} km',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Bu acil kan talebine ulaşabilir misiniz?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ],
            ),
            actions: [
              // ULAŞAMAM Butonu
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    Navigator.pop(context, {
                      'canCome': false,
                      'responseType': 'negative',
                    });
                  },
                  icon: const Icon(Icons.cancel, size: 20),
                  label: const Text('ULAŞAMAM'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.orange.shade700,
                    side: BorderSide(color: Colors.orange.shade700, width: 2),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // ULAŞABİLİRİM Butonu
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    Navigator.pop(context, {
                      'canCome': true,
                      'responseType': 'positive',
                    });
                  },
                  icon: const Icon(Icons.check_circle, size: 20),
                  label: const Text('ULAŞABİLİRİM'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            actionsAlignment: MainAxisAlignment.spaceBetween,
          ),
    );
  }

  // 🆕 YENI: Google Maps Yönlendirme
  Future<void> _openDirections(
    double lat,
    double lng,
    String destinationName,
  ) async {
    try {
      // Google Maps URL oluştur
      final uri = Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        'destination': '$lat,$lng',
        'travelmode': 'driving',
      });

      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        print('✅ Google Maps açıldı: $destinationName');
      } else {
        // Alternatif: geo: URI scheme
        final geoUri = Uri.parse('geo:$lat,$lng?q=$lat,$lng($destinationName)');
        if (await canLaunchUrl(geoUri)) {
          await launchUrl(geoUri, mode: LaunchMode.externalApplication);
        } else {
          _showErrorSnackBar('Harita uygulaması açılamadı');
        }
      }
    } catch (e) {
      print('❌ Yönlendirme hatası: $e');
      _showErrorSnackBar('Yol tarifi alınamadı: ${e.toString()}');
    }
  }

  Future<void> _contactBloodBank(BloodBank bank) async {
    _showSuccessSnackBar('${bank.name} ile iletişime geçiliyor...');
    final uri = Uri(scheme: 'tel', path: bank.contactInfo);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _bookDonationAppointment(DonationCenter center) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        _showErrorSnackBar('Lütfen giriş yapın');
        return;
      }

      print('📅 Randevu oluşturuluyor...');

      final userDoc =
          await _firestore.collection('users').doc(currentUser.uid).get();
      final userData = userDoc.data() as Map<String, dynamic>;

      final appointmentDate = DateTime.now().add(const Duration(days: 2));
      final confirmationCode =
          (100000 + DateTime.now().millisecondsSinceEpoch % 900000).toString();

      final appointmentRef = await _firestore.collection('appointments').add({
        'donorUid': currentUser.uid,
        'donorName': userData['name'] ?? '',
        'donorPhone': userData['phone'] ?? '',
        'donorBloodGroup': userData['bloodGroup'] ?? '',
        'hospitalId': center.id,
        'hospitalName': center.name,
        'appointmentDate': Timestamp.fromDate(appointmentDate),
        'appointmentTime': '10:00',
        'appointmentType': 'donation',
        'duration': 30,
        'status': 'scheduled',
        'confirmationCode': confirmationCode,
        'reminderSent': false,
        'smsReminderSent': false,
        'emailReminderSent': false,
        'donorNotes': 'Mobil uygulama üzerinden oluşturuldu',
        'hospitalNotes': '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdBy': currentUser.uid,
      });

      await _firestore.collection('blood_donation_events').add({
        'userId': currentUser.uid,
        'title': 'Kan Bağışı Randevusu',
        'date': Timestamp.fromDate(appointmentDate),
        'type': 'appointment',
        'hospitalId': center.id,
        'hospitalName': center.name,
        'bloodType': userData['bloodGroup'] ?? '',
        'notes': 'Onay Kodu: $confirmationCode',
        'status': 'scheduled',
        'appointmentId': appointmentRef.id,
        'donationId': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _firestore.collection('notifications').add({
        'recipientUid': currentUser.uid,
        'recipientType': 'user',
        'type': 'appointment_reminder',
        'title': 'Randevu Oluşturuldu',
        'body':
            '${center.name} için randevunuz oluşturuldu. Onay kodu: $confirmationCode',
        'priority': 'normal',
        'actionType': 'navigate',
        'actionData': {
          'screen': 'AppointmentDetailScreen',
          'params': {'appointmentId': appointmentRef.id},
        },
        'isRead': false,
        'isDelivered': false,
        'relatedEntityType': 'appointment',
        'relatedEntityId': appointmentRef.id,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 30)),
        ),
        'pushSent': false,
      });

      _showSuccessSnackBar(
        'Randevu oluşturuldu! Onay kodu: $confirmationCode\n'
        'Tarih: ${appointmentDate.day}/${appointmentDate.month}/${appointmentDate.year} - 10:00',
      );

      print('✅ Randevu oluşturuldu: ${appointmentRef.id}');
    } catch (e) {
      print('❌ Randevu hatası: $e');
      _showErrorSnackBar('Randevu oluşturulamadı: $e');
    }
  }

  Future<void> _openInGoogleMaps() async {
    final req = _currentRequest;
    if (req == null) return;
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${req.latitude},${req.longitude}',
    });
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showShareOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimens.radiusL),
        ),
      ),
      builder:
          (context) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  margin: const EdgeInsets.symmetric(
                    vertical: AppDimens.paddingM,
                  ),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.all(AppDimens.paddingL),
                  child: Text(
                    'Paylaşım Seçenekleri',
                    style: AppTextStyles.headline2,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.link),
                  title: const Text('Bağlantıyı kopyala'),
                  onTap: () {
                    Navigator.pop(context);
                    _showSuccessSnackBar('Bağlantı kopyalandı');
                  },
                ),
                const SizedBox(height: AppDimens.paddingL),
              ],
            ),
          ),
    );
  }
}
