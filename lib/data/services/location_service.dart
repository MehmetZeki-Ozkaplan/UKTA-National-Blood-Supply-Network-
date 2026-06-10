import 'dart:async';

import 'package:geolocator/geolocator.dart';

class LocationService {
  // Konum iznini kontrol et ve iste
  Future<bool> requestLocationPermission() async {
    try {
      // Konum servisinin açık olup olmadığını kontrol et
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('⚠️ Konum servisi kapalı');
        return false;
      }

      // Konum izinlerini kontrol et
      LocationPermission permission = await Geolocator.checkPermission();
      print('📍 Mevcut izin durumu: $permission');

      if (permission == LocationPermission.denied) {
        print('🔔 Konum izni isteniyor...');
        permission = await Geolocator.requestPermission();
        print('✅ Yeni izin durumu: $permission');

        if (permission == LocationPermission.denied) {
          print('❌ Konum izni reddedildi');
          return false;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        print('🚫 Konum izni kalıcı olarak reddedildi');
        // Kullanıcıyı ayarlara yönlendir
        await Geolocator.openAppSettings();
        return false;
      }

      print('✅ Konum izni verildi');
      return true;
    } catch (e) {
      print('❌ İzin kontrolü sırasında hata: $e');
      return false;
    }
  }

  // Kullanıcının mevcut konumunu al
  Future<Position?> getCurrentLocation() async {
    try {
      print('🔍 Konum izni kontrol ediliyor...');
      bool hasPermission = await requestLocationPermission();

      if (!hasPermission) {
        print('❌ Konum izni yok');
        return null;
      }

      print('📍 Konum alınıyor...');
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      print('✅ Konum alındı: ${position.latitude}, ${position.longitude}');
      print('   Doğruluk: ${position.accuracy.toStringAsFixed(1)}m');
      
      return position;
    } on TimeoutException catch (e) {
      print('⏱️ Konum alma zaman aşımına uğradı: $e');
      return null;
    } on LocationServiceDisabledException catch (e) {
      print('❌ Konum servisi devre dışı: $e');
      return null;
    } on PermissionDeniedException catch (e) {
      print('❌ Konum izni reddedildi: $e');
      return null;
    } catch (e) {
      print('❌ Konum alınırken beklenmeyen hata: $e');
      return null;
    }
  }

  // Konum servisinin açık olup olmadığını kontrol et
  Future<bool> isLocationServiceEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (e) {
      print('❌ Konum servisi kontrolü hatası: $e');
      return false;
    }
  }

  // Mevcut izin durumunu kontrol et
  Future<LocationPermission> checkPermission() async {
    try {
      return await Geolocator.checkPermission();
    } catch (e) {
      print('❌ İzin durumu kontrolü hatası: $e');
      return LocationPermission.denied;
    }
  }

  // Uygulama ayarlarını aç
  Future<bool> openAppSettings() async {
    try {
      return await Geolocator.openAppSettings();
    } catch (e) {
      print('❌ Ayarlar açılırken hata: $e');
      return false;
    }
  }

  // Konum ayarlarını aç
  Future<bool> openLocationSettings() async {
    try {
      return await Geolocator.openLocationSettings();
    } catch (e) {
      print('❌ Konum ayarları açılırken hata: $e');
      return false;
    }
  }

  // İki konum arasındaki mesafeyi hesapla (kilometre cinsinden)
  double calculateDistance(
    double startLat,
    double startLon,
    double endLat,
    double endLon,
  ) {
    try {
      double distanceInMeters = Geolocator.distanceBetween(
        startLat,
        startLon,
        endLat,
        endLon,
      );
      return distanceInMeters / 1000; // Kilometre'ye çevir
    } catch (e) {
      print('❌ Mesafe hesaplama hatası: $e');
      return 0.0;
    }
  }

  // Mesafeyi formatla
  String formatDistance(double distanceInKm) {
    try {
      if (distanceInKm < 0) return '0 m';
      
      if (distanceInKm < 1) {
        return '${(distanceInKm * 1000).toInt()} m';
      } else if (distanceInKm < 10) {
        return '${distanceInKm.toStringAsFixed(1)} km';
      } else {
        return '${distanceInKm.toStringAsFixed(0)} km';
      }
    } catch (e) {
      print('❌ Mesafe formatlama hatası: $e');
      return '0 m';
    }
  }

  // Konum doğruluğunu kontrol et
  bool isAccuracyAcceptable(Position position, {double maxAccuracyMeters = 100}) {
    return position.accuracy <= maxAccuracyMeters;
  }

  // Gelişmiş konum alma - birkaç deneme yap
  Future<Position?> getCurrentLocationWithRetry({int maxRetries = 3}) async {
    for (int i = 0; i < maxRetries; i++) {
      print('🔄 Konum alma denemesi ${i + 1}/$maxRetries');
      
      Position? position = await getCurrentLocation();
      
      if (position != null) {
        if (isAccuracyAcceptable(position)) {
          print('✅ Kabul edilebilir doğrulukta konum alındı');
          return position;
        } else {
          print('⚠️ Düşük doğruluk: ${position.accuracy.toStringAsFixed(1)}m');
          if (i < maxRetries - 1) {
            await Future.delayed(const Duration(seconds: 2));
            continue;
          }
          return position; // Son denemede doğruluk düşük olsa da döndür
        }
      }
      
      if (i < maxRetries - 1) {
        await Future.delayed(const Duration(seconds: 2));
      }
    }
    
    print('❌ $maxRetries denemeden sonra konum alınamadı');
    return null;
  }
}