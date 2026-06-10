import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'dart:math' as math;

class AnemiaCheckResult {
  final double hemoglobinLevel;
  final bool isDonorEligible;
  final String recommendation;
  final Map<String, double> scores;

  AnemiaCheckResult({
    required this.hemoglobinLevel,
    required this.isDonorEligible,
    required this.recommendation,
    required this.scores,
  });
}

class AnemiaCheckService {
  // Minimum hemoglobin seviyeleri (g/dL)
  static const double minHbMale = 13.0;
  static const double minHbFemale = 12.5;

  /// Konjonktiva (alt göz kapağı) analizi
  Future<Map<String, double>> analyzeConjunctiva(File imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final image = img.decodeImage(Uint8List.fromList(bytes));
      
      if (image == null) {
        throw Exception('Görüntü işlenemedi');
      }

      // Görüntüyü analiz et
      final analysis = _analyzeImageColors(image);
      
      // Konjonktiva için özel analiz
      final redness = analysis['red'] ?? 0.0;
      final pinkness = analysis['pink'] ?? 0.0;
      final paleness = analysis['pale'] ?? 0.0;
      
      // Skor hesaplama (0-100)
      double conjunctivaScore = _calculateConjunctivaScore(redness, pinkness, paleness);
      
      return {
        'conjunctiva_score': conjunctivaScore,
        'redness': redness,
        'pinkness': pinkness,
        'paleness': paleness,
      };
    } catch (e) {
      throw Exception('Konjonktiva analizi başarısız: $e');
    }
  }

  /// Dudak mukozası analizi
  Future<Map<String, double>> analyzeLipMucosa(File imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final image = img.decodeImage(Uint8List.fromList(bytes));
      
      if (image == null) {
        throw Exception('Görüntü işlenemedi');
      }

      final analysis = _analyzeImageColors(image);
      
      // Dudak mukozası için özel analiz
      final redIntensity = analysis['red'] ?? 0.0;
      final saturation = analysis['saturation'] ?? 0.0;
      final brightness = analysis['brightness'] ?? 0.0;
      
      double lipScore = _calculateLipMucosaScore(redIntensity, saturation, brightness);
      
      return {
        'lip_mucosa_score': lipScore,
        'red_intensity': redIntensity,
        'saturation': saturation,
        'brightness': brightness,
      };
    } catch (e) {
      throw Exception('Dudak mukozası analizi başarısız: $e');
    }
  }

  /// AnemoCheck (tırnak analizi)
  Future<Map<String, double>> analyzeNailBed(File imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final image = img.decodeImage(Uint8List.fromList(bytes));
      
      if (image == null) {
        throw Exception('Görüntü işlenemedi');
      }

      final analysis = _analyzeImageColors(image);
      
      // Tırnak yatağı için özel analiz
      final pinkIntensity = analysis['pink'] ?? 0.0;
      final capillaryRefill = analysis['circulation'] ?? 0.0;
      final paleness = analysis['pale'] ?? 0.0;
      
      double nailScore = _calculateNailBedScore(pinkIntensity, capillaryRefill, paleness);
      
      return {
        'nail_bed_score': nailScore,
        'pink_intensity': pinkIntensity,
        'capillary_refill': capillaryRefill,
        'paleness': paleness,
      };
    } catch (e) {
      throw Exception('Tırnak analizi başarısız: $e');
    }
  }

  /// Tüm analizleri birleştirip sonuç üret
  Future<AnemiaCheckResult> performCompleteAnalysis({
    required File conjunctivaImage,
    required File lipImage,
    required File nailImage,
    required String gender, // 'male' veya 'female'
  }) async {
    try {
      // Üç analizi paralel olarak çalıştır
      final results = await Future.wait([
        analyzeConjunctiva(conjunctivaImage),
        analyzeLipMucosa(lipImage),
        analyzeNailBed(nailImage),
      ]);

      final conjunctivaResult = results[0];
      final lipResult = results[1];
      final nailResult = results[2];

      // Skorları birleştir
      final combinedScores = <String, double>{
        ...conjunctivaResult,
        ...lipResult,
        ...nailResult,
      };

      // Hemoglobin tahmini (kombinasyon algoritması)
      final estimatedHemoglobin = _estimateHemoglobin(
        conjunctivaResult['conjunctiva_score'] ?? 0.0,
        lipResult['lip_mucosa_score'] ?? 0.0,
        nailResult['nail_bed_score'] ?? 0.0,
      );

      // Uygunluk kontrolü
      final minRequired = gender.toLowerCase() == 'male' ? minHbMale : minHbFemale;
      final isEligible = estimatedHemoglobin >= minRequired;

      // Öneri oluştur
      final recommendation = _generateRecommendation(estimatedHemoglobin, isEligible, gender);

      return AnemiaCheckResult(
        hemoglobinLevel: estimatedHemoglobin,
        isDonorEligible: isEligible,
        recommendation: recommendation,
        scores: combinedScores,
      );

    } catch (e) {
      throw Exception('Analiz tamamlanamadı: $e');
    }
  }

  /// Görüntü renk analizi
  Map<String, double> _analyzeImageColors(img.Image image) {
    // Görüntüyü küçült (performans için)
    final resized = img.copyResize(image, width: 100);
    
    double totalRed = 0, totalGreen = 0, totalBlue = 0;
    int pixelCount = 0;
    
    // Image paketinin yeni API'sini kullan
    for (int y = 0; y < resized.height; y++) {
      for (int x = 0; x < resized.width; x++) {
        final pixel = resized.getPixel(x, y);
        
        // Pixel değerlerini doğru şekilde al
        final r = pixel.r * 255;
        final g = pixel.g * 255;
        final b = pixel.b * 255;
        
        totalRed += r;
        totalGreen += g;
        totalBlue += b;
        pixelCount++;
      }
    }

    final avgRed = totalRed / pixelCount;
    final avgGreen = totalGreen / pixelCount;
    final avgBlue = totalBlue / pixelCount;

    // HSV hesaplama
    final hsv = _rgbToHsv(avgRed / 255, avgGreen / 255, avgBlue / 255);
    
    return {
      'red': avgRed / 255.0 * 100,
      'green': avgGreen / 255.0 * 100,
      'blue': avgBlue / 255.0 * 100,
      'pink': _calculatePinkness(avgRed, avgGreen, avgBlue),
      'pale': _calculatePaleness(avgRed, avgGreen, avgBlue),
      'saturation': hsv[1] * 100,
      'brightness': hsv[2] * 100,
      'circulation': _calculateCirculation(avgRed, avgGreen, avgBlue),
    };
  }

  double _calculateConjunctivaScore(double redness, double pinkness, double paleness) {
    // Konjonktiva için skor hesaplama algoritması
    double score = (redness * 0.4 + pinkness * 0.4 - paleness * 0.2);
    return math.max(0.0, math.min(100.0, score));
  }

  double _calculateLipMucosaScore(double redIntensity, double saturation, double brightness) {
    // Dudak mukozası için skor hesaplama
    double score = (redIntensity * 0.5 + saturation * 0.3 + brightness * 0.2);
    return math.max(0.0, math.min(100.0, score));
  }

  double _calculateNailBedScore(double pinkIntensity, double capillaryRefill, double paleness) {
    // Tırnak yatağı için skor hesaplama
    double score = (pinkIntensity * 0.5 + capillaryRefill * 0.3 - paleness * 0.2);
    return math.max(0.0, math.min(100.0, score));
  }

  double _estimateHemoglobin(double conjunctivaScore, double lipScore, double nailScore) {
    // Basit lineer regresyon modeli (gerçek uygulamada ML modeli kullanılır)
    final avgScore = (conjunctivaScore + lipScore + nailScore) / 3;
    
    // Skor'u hemoglobin değerine çevir (g/dL)
    // Bu formül gerçek verilerle kalibre edilmelidir
    final hemoglobin = 8.0 + (avgScore / 100.0) * 8.0; // 8-16 g/dL arası
    
    return double.parse(hemoglobin.toStringAsFixed(1));
  }

  String _generateRecommendation(double hemoglobin, bool isEligible, String gender) {
    if (isEligible) {
      return 'Hemoglobin seviyeniz kan bağışı için uygun görünüyor (${hemoglobin} g/dL). '
             'Ancak kesin değerlendirme için sağlık kontrolü yapmanızı öneririz.';
    } else {
      final minRequired = gender.toLowerCase() == 'male' ? minHbMale : minHbFemale;
      return 'Hemoglobin seviyeniz kan bağışı için yeterli görünmüyor (${hemoglobin} g/dL, '
             'minimum: ${minRequired} g/dL). Lütfen bir sağlık kuruluşuna başvurunuz.';
    }
  }

  // Yardımcı fonksiyonlar
  double _calculatePinkness(double r, double g, double b) {
    // Pembelik hesaplama
    return ((r + b) / 2 - g).abs() / 255.0 * 100;
  }

  double _calculatePaleness(double r, double g, double b) {
    // Solgunluk hesaplama
    final brightness = (r + g + b) / 3;
    final saturation = _calculateSaturation(r, g, b);
    return (brightness / 255.0 * 100) - saturation;
  }

  double _calculateCirculation(double r, double g, double b) {
    // Dolaşım kalitesi hesaplama (kırmızılık bazlı)
    return (r / (r + g + b + 1)) * 100;
  }

  double _calculateSaturation(double r, double g, double b) {
    final max = math.max(r, math.max(g, b));
    final min = math.min(r, math.min(g, b));
    return max > 0 ? (max - min) / max * 100 : 0;
  }

  List<double> _rgbToHsv(double r, double g, double b) {
    final max = math.max(r, math.max(g, b));
    final min = math.min(r, math.min(g, b));
    final diff = max - min;
    
    double h = 0;
    if (diff != 0) {
      if (max == r) h = (60 * ((g - b) / diff) + 360) % 360;
      else if (max == g) h = (60 * ((b - r) / diff) + 120) % 360;
      else if (max == b) h = (60 * ((r - g) / diff) + 240) % 360;
    }
    
    final s = max == 0 ? 0.0 : diff / max;
    final v = max;
    
    return [h, s, v];
  }
}