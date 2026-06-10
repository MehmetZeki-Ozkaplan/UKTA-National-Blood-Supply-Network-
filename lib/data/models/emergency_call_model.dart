import 'package:cloud_firestore/cloud_firestore.dart';

/// Emergency call model - represents an urgent blood donation request
class EmergencyCallModel {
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
  final List<Map<String, dynamic>> respondedDonors;

  EmergencyCallModel({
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
    this.respondedDonors = const [],
  });

  factory EmergencyCallModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final location = data['location'] as GeoPoint?;

    List<Map<String, dynamic>> donors = [];
    if (data['respondedDonors'] != null) {
      donors = List<Map<String, dynamic>>.from(data['respondedDonors']);
    }

    return EmergencyCallModel(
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
      respondedDonors: donors,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'bloodGroup': bloodGroup,
      'hospitalName': hospitalName,
      'hospitalId': hospitalId,
      'urgencyLevel': urgencyLevel,
      'createdAt': Timestamp.fromDate(requestTime),
      'unitsNeeded': unitsNeeded,
      'unitsRemaining': unitsRemaining,
      'contactNumber': contactInfo,
      'location': GeoPoint(latitude, longitude),
      'status': status,
      'respondedDonors': respondedDonors,
    };
  }

  /// Check if user has responded to this emergency call
  bool hasUserResponded(String userUid) {
    return respondedDonors.any((donor) => donor['donorUid'] == userUid);
  }

  /// Get user's response type (if responded)
  String? getUserResponseType(String userUid) {
    try {
      final donor = respondedDonors.firstWhere((d) => d['donorUid'] == userUid);
      return donor['responseType'] as String?;
    } catch (e) {
      return null;
    }
  }

  /// Check if emergency is still active
  bool get isActive => status.toLowerCase() == 'active';

  /// Check if emergency is critical
  bool get isCritical => urgencyLevel.toLowerCase() == 'critical';

  /// Get time ago string
  Duration get timeSinceRequest => DateTime.now().difference(requestTime);
}
