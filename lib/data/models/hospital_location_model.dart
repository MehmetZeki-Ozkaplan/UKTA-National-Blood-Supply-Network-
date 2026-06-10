class HospitalLocation {
  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final double? distance;
  final String? phoneNumber;

  HospitalLocation({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.distance,
    this.phoneNumber,
  });

  HospitalLocation copyWith({
    String? id,
    String? name,
    String? address,
    double? latitude,
    double? longitude,
    double? distance,
    String? phoneNumber,
  }) {
    return HospitalLocation(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      distance: distance ?? this.distance,
      phoneNumber: phoneNumber ?? this.phoneNumber,
    );
  }

  factory HospitalLocation.fromJson(Map<String, dynamic> json) {
    return HospitalLocation(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? 'İsimsiz Hastane',
      address: json['address'] ?? '',
      latitude: json['latitude'] ?? 0.0,
      longitude: json['longitude'] ?? 0.0,
      distance: json['distance'],
      phoneNumber: json['phoneNumber'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'distance': distance,
      'phoneNumber': phoneNumber,
    };
  }
}
