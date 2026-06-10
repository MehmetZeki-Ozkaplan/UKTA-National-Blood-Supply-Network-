import 'package:cloud_firestore/cloud_firestore.dart';

/// Donation center model - represents a blood donation center at a hospital
class DonationCenterModel {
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

  DonationCenterModel({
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

  factory DonationCenterModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final location = data['location'] as GeoPoint?;
    final donationCenter =
        data['donationCenter'] as Map<String, dynamic>? ?? {};

    return DonationCenterModel(
      id: doc.id,
      name: data['name'] ?? '',
      address: data['address'] ?? '',
      city: data['city'] ?? '',
      district: data['district'] ?? '',
      workingHours: donationCenter['workingHours'] ?? '08:00-17:00',
      contactInfo: data['phone'] ?? '',
      hasDonationCenter: donationCenter['hasDonationCenter'] ?? false,
      capacity: donationCenter['capacity'] ?? 0,
      requiresAppointment: donationCenter['requiresAppointment'] ?? false,
      distance: 0.0,
      latitude: location?.latitude ?? 37.1591,
      longitude: location?.longitude ?? 38.7969,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'address': address,
      'city': city,
      'district': district,
      'phone': contactInfo,
      'location': GeoPoint(latitude, longitude),
      'donationCenter': {
        'hasDonationCenter': hasDonationCenter,
        'capacity': capacity,
        'requiresAppointment': requiresAppointment,
        'workingHours': workingHours,
      },
    };
  }
}
