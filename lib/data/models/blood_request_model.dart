import 'package:cloud_firestore/cloud_firestore.dart';

/// Blood request model - represents a blood donation request from a hospital
class BloodRequestModel {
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

  BloodRequestModel({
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

  factory BloodRequestModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final location = data['location'] as GeoPoint?;

    List<Map<String, dynamic>> donors = [];
    if (data['respondedDonors'] != null) {
      donors = List<Map<String, dynamic>>.from(data['respondedDonors']);
    }

    return BloodRequestModel(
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

  Map<String, dynamic> toFirestore() {
    return {
      'bloodGroup': bloodGroup,
      'hospitalName': hospitalName,
      'hospitalId': hospitalId,
      'urgencyLevel': urgencyLevel,
      'contactNumber': contactNumber,
      'contactPerson': contactPerson,
      'createdAt': Timestamp.fromDate(createdAt),
      'unitsNeeded': unitsNeeded,
      'unitsCollected': unitsCollected,
      'unitsRemaining': unitsRemaining,
      'location': GeoPoint(latitude, longitude),
      'address': address,
      'city': city,
      'district': district,
      'status': status,
      'isActive': isActive,
      if (departmentName != null) 'departmentName': departmentName,
      if (waitingPatients != null) 'waitingPatients': waitingPatients,
      'respondedDonors': respondedDonors,
    };
  }

  BloodRequestModel copyWith({
    String? id,
    String? bloodGroup,
    String? hospitalName,
    String? hospitalId,
    String? urgencyLevel,
    String? contactNumber,
    String? contactPerson,
    DateTime? createdAt,
    int? unitsNeeded,
    int? unitsCollected,
    int? unitsRemaining,
    double? latitude,
    double? longitude,
    String? address,
    String? city,
    String? district,
    String? status,
    bool? isActive,
    String? departmentName,
    int? waitingPatients,
    List<Map<String, dynamic>>? respondedDonors,
  }) {
    return BloodRequestModel(
      id: id ?? this.id,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      hospitalName: hospitalName ?? this.hospitalName,
      hospitalId: hospitalId ?? this.hospitalId,
      urgencyLevel: urgencyLevel ?? this.urgencyLevel,
      contactNumber: contactNumber ?? this.contactNumber,
      contactPerson: contactPerson ?? this.contactPerson,
      createdAt: createdAt ?? this.createdAt,
      unitsNeeded: unitsNeeded ?? this.unitsNeeded,
      unitsCollected: unitsCollected ?? this.unitsCollected,
      unitsRemaining: unitsRemaining ?? this.unitsRemaining,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      city: city ?? this.city,
      district: district ?? this.district,
      status: status ?? this.status,
      isActive: isActive ?? this.isActive,
      departmentName: departmentName ?? this.departmentName,
      waitingPatients: waitingPatients ?? this.waitingPatients,
      respondedDonors: respondedDonors ?? this.respondedDonors,
    );
  }
}
