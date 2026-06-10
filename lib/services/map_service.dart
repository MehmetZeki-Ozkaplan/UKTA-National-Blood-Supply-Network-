import 'dart:convert';
import 'package:http/http.dart' as http;

class HospitalLocation {
  final String name;
  final double latitude;
  final double longitude;
  final String address;
  final String? phoneNumber;
  final double? distance;

  HospitalLocation({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.address,
    this.phoneNumber,
    this.distance,
  });

  factory HospitalLocation.fromJson(Map<String, dynamic> json) {
    return HospitalLocation(
      name: json['display_name']?.split(',')[0] ?? 'İsimsiz Hastane',
      latitude: double.parse(json['lat'].toString()),
      longitude: double.parse(json['lon'].toString()),
      address: json['display_name'] ?? 'Adres bilgisi yok',
      phoneNumber: json['extratags']?['phone'],
    );
  }

  HospitalLocation copyWith({double? distance}) {
    return HospitalLocation(
      name: name,
      latitude: latitude,
      longitude: longitude,
      address: address,
      phoneNumber: phoneNumber,
      distance: distance ?? this.distance,
    );
  }
}

class MapService {
  static const String _baseUrl = 'https://nominatim.openstreetmap.org';

  // User-Agent sabiti - Daha spesifik ve tanımlayıcı
  static const String _userAgent =
      'BloodDonationApp/1.0 (contact@blooddonation.app)';

  Future<List<HospitalLocation>> searchNearbyHospitals({
    required double latitude,
    required double longitude,
    int radius = 5000,
    int limit = 20,
  }) async {
    try {
      print(
        '🏥 Hastaneler aranıyor... Konum: $latitude, $longitude, Yarıçap: ${radius}m',
      );

      final overpassUrl = 'https://overpass-api.de/api/interpreter';

      final query = '''
        [out:json][timeout:25];
        (
          node["amenity"="hospital"](around:$radius,$latitude,$longitude);
          way["amenity"="hospital"](around:$radius,$latitude,$longitude);
          relation["amenity"="hospital"](around:$radius,$latitude,$longitude);
        );
        out body center $limit;
      ''';

      print('🌐 Overpass sorgusu gönderiliyor...');
      print(
        '📍 Yarıçap: ${radius}m (~${(radius / 1000).toStringAsFixed(1)}km)',
      );

      final response = await http
          .post(
            Uri.parse(overpassUrl),
            body: {'data': query},
            headers: {
              'User-Agent': _userAgent,
              'Accept': 'application/json',
              'Content-Type': 'application/x-www-form-urlencoded',
            },
          )
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () {
              print('⏱️ Overpass API isteği zaman aşımına uğradı');
              throw Exception('Overpass API isteği zaman aşımına uğradı');
            },
          );

      print('📡 API yanıt kodu: ${response.statusCode}');

      if (response.statusCode == 200) {
        Map<String, dynamic> data = json.decode(response.body);
        List<dynamic> elements = data['elements'] ?? [];
        print(
          '✅ ${elements.length} hastane bulundu (${radius}m yarıçap içinde)',
        );

        List<HospitalLocation> hospitals =
            elements.map((element) {
              double lat = element['lat'] ?? element['center']?['lat'] ?? 0.0;
              double lon = element['lon'] ?? element['center']?['lon'] ?? 0.0;

              String name =
                  element['tags']?['name'] ??
                  element['tags']?['official_name'] ??
                  'İsimsiz Hastane';

              String address = _buildAddress(element['tags']);
              String? phone =
                  element['tags']?['phone'] ??
                  element['tags']?['contact:phone'];

              return HospitalLocation(
                name: name,
                latitude: lat,
                longitude: lon,
                address: address,
                phoneNumber: phone,
              );
            }).toList();

        return hospitals;
      } else {
        print('❌ Overpass API Hatası: ${response.statusCode}');
        print('📄 Yanıt: ${response.body}');
        return [];
      }
    } catch (e) {
      print('❌ Hastane arama hatası (Overpass): $e');
      return [];
    }
  }

  Future<List<HospitalLocation>> searchHospitalsInRadius({
    required double latitude,
    required double longitude,
    double radiusInKm = 5.0,
  }) async {
    try {
      print('🏥 Overpass API ile hastaneler aranıyor...');

      final overpassUrl = 'https://overpass-api.de/api/interpreter';

      final query = '''
        [out:json][timeout:25];
        (
          node["amenity"="hospital"](around:${radiusInKm * 1000},$latitude,$longitude);
          way["amenity"="hospital"](around:${radiusInKm * 1000},$latitude,$longitude);
          relation["amenity"="hospital"](around:${radiusInKm * 1000},$latitude,$longitude);
        );
        out center;
      ''';

      print('🌐 Overpass sorgusu gönderiliyor...');

      final response = await http
          .post(
            Uri.parse(overpassUrl),
            body: {'data': query},
            headers: {
              'User-Agent': _userAgent,
              'Accept': 'application/json',
              'Content-Type': 'application/x-www-form-urlencoded',
            },
          )
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () {
              print('⏱️ Overpass API isteği zaman aşımına uğradı');
              throw Exception('Overpass API isteği zaman aşımına uğradı');
            },
          );

      print('📡 Overpass API yanıt kodu: ${response.statusCode}');

      if (response.statusCode == 200) {
        Map<String, dynamic> data = json.decode(response.body);
        List<dynamic> elements = data['elements'] ?? [];
        print('✅ Overpass: ${elements.length} hastane bulundu');

        List<HospitalLocation> hospitals =
            elements.map((element) {
              double lat = element['lat'] ?? element['center']?['lat'] ?? 0.0;
              double lon = element['lon'] ?? element['center']?['lon'] ?? 0.0;

              String name =
                  element['tags']?['name'] ??
                  element['tags']?['official_name'] ??
                  'İsimsiz Hastane';

              String address = _buildAddress(element['tags']);
              String? phone =
                  element['tags']?['phone'] ??
                  element['tags']?['contact:phone'];

              return HospitalLocation(
                name: name,
                latitude: lat,
                longitude: lon,
                address: address,
                phoneNumber: phone,
              );
            }).toList();

        return hospitals;
      } else {
        print('❌ Overpass API Hatası: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('❌ Hastane arama hatası (Overpass): $e');
      print('🔄 Nominatim API\'ye geçiliyor...');
      return searchNearbyHospitals(latitude: latitude, longitude: longitude);
    }
  }

  String _buildAddress(Map<String, dynamic>? tags) {
    if (tags == null) return 'Adres bilgisi yok';

    List<String> addressParts = [];

    if (tags['addr:street'] != null) {
      addressParts.add(tags['addr:street']);
    }
    if (tags['addr:housenumber'] != null) {
      addressParts.add('No: ${tags['addr:housenumber']}');
    }
    if (tags['addr:district'] != null) {
      addressParts.add(tags['addr:district']);
    }
    if (tags['addr:city'] != null) {
      addressParts.add(tags['addr:city']);
    }

    return addressParts.isNotEmpty
        ? addressParts.join(', ')
        : 'Adres bilgisi yok';
  }

  Future<Map<String, dynamic>?> getLocationDetails({
    required double latitude,
    required double longitude,
  }) async {
    try {
      print('🔍 Konum detayları alınıyor...');

      final uri = Uri.parse('$_baseUrl/reverse').replace(
        queryParameters: {
          'format': 'json',
          'lat': latitude.toString(),
          'lon': longitude.toString(),
          'zoom': '18',
          'addressdetails': '1',
        },
      );

      final response = await http
          .get(
            uri,
            headers: {'User-Agent': _userAgent, 'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        print('✅ Konum detayları alındı');
        return json.decode(response.body);
      }

      print('❌ Konum detayları alınamadı: ${response.statusCode}');
      return null;
    } catch (e) {
      print('❌ Konum detayları alma hatası: $e');
      return null;
    }
  }
}
