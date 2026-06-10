class Hospital {
  final String name;
  final String distance;
  final String imageUrl;
  final double latitude;
  final double longitude;
  final String address;
  final String urgencyLevel;
  final String neededBloodType;
  final DateTime lastUpdated;
  final int waitingPatients;

  Hospital({
    required this.name,
    required this.distance,
    required this.imageUrl,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.urgencyLevel,
    required this.neededBloodType,
    required this.lastUpdated,
    required this.waitingPatients,
  });
}
