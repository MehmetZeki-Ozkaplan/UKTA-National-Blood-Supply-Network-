import 'package:cloud_firestore/cloud_firestore.dart';

/// Blood bank model - represents a hospital blood bank with inventory
class BloodBankModel {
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

  BloodBankModel({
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

  static Future<BloodBankModel> fromFirestore(
    String hospitalId,
    FirebaseFirestore firestore,
  ) async {
    final hospitalDoc =
        await firestore.collection('hospitals').doc(hospitalId).get();
    final hospitalData = hospitalDoc.data() as Map<String, dynamic>;
    final location = hospitalData['location'] as GeoPoint?;
    final bloodBank = hospitalData['bloodBank'] as Map<String, dynamic>? ?? {};

    final inventorySnapshot = await firestore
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

    return BloodBankModel(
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

  /// Get stock level for a specific blood group
  int getStockForBloodGroup(String bloodGroup) {
    return bloodStock[bloodGroup] ?? 0;
  }

  /// Check if blood bank has low stock for any blood group
  bool hasLowStock({int threshold = 5}) {
    return bloodStock.values.any((stock) => stock < threshold);
  }
}
