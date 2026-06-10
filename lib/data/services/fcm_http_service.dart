import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FCMHttpService {
  static final FCMHttpService _instance = FCMHttpService._internal();
  factory FCMHttpService() => _instance;
  FCMHttpService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // 🔥 FCM SERVER KEY (Firebase Console > Project Settings > Cloud Messaging)
  static const String _fcmServerKey = 'YOUR_FCM_SERVER_KEY_HERE';
  static const String _fcmEndpoint = 'https://fcm.googleapis.com/fcm/send';

  // 🔥 YENİ KAN TALEBİ OLUŞTURULDUĞUNDA BİLDİRİM GÖNDER
  Future<void> sendBloodRequestNotifications({
    required String requestId,
    required String bloodGroup,
    required String hospitalName,
    required String city,
    required String urgencyLevel,
    required int unitsNeeded,
  }) async {
    try {
      print('🔥 Kan talebi bildirimleri gönderiliyor...');

      // 1. Uyumlu kan gruplarını hesapla
      final compatibleGroups = _getCompatibleDonorBloodGroups(bloodGroup);
      print('✅ Uyumlu gruplar: $compatibleGroups');

      // 2. Uygun bağışçıları bul (max 100)
      final usersSnapshot =
          await _firestore
              .collection('users')
              .where('bloodGroup', whereIn: compatibleGroups.take(10).toList())
              .where('isAvailable', isEqualTo: true)
              .where('city', isEqualTo: city)
              .limit(100)
              .get();

      if (usersSnapshot.docs.isEmpty) {
        print('⚠️ Uygun bağışçı bulunamadı');
        return;
      }

      print('✅ ${usersSnapshot.docs.length} uygun bağışçı bulundu');

      // 3. FCM token'ları topla ve notifications oluştur
      final batch = _firestore.batch();
      final List<String> fcmTokens = [];

      for (var userDoc in usersSnapshot.docs) {
        final userData = userDoc.data();

        // FCM token varsa listeye ekle
        if (userData['fcmToken'] != null &&
            userData['fcmToken'].toString().isNotEmpty) {
          fcmTokens.add(userData['fcmToken']);
        }

        // Notification koleksiyonuna ekle
        final notificationRef = _firestore.collection('notifications').doc();
        batch.set(notificationRef, {
          'recipientUid': userDoc.id,
          'recipientType': 'user',
          'type': 'urgent_request',
          'title': '$hospitalName: $bloodGroup Kan İhtiyacı',
          'body':
              '$city bölgesinde ${_getUrgencyLabel(urgencyLevel)} kan talebi var!',
          'priority':
              urgencyLevel == 'critical'
                  ? 'critical'
                  : urgencyLevel == 'urgent'
                  ? 'high'
                  : 'normal',
          'actionType': 'navigate',
          'actionData': {
            'screen': 'BloodRequestDetailScreen',
            'params': {'requestId': requestId},
          },
          'relatedEntityType': 'blood_request',
          'relatedEntityId': requestId,
          'createdAt': FieldValue.serverTimestamp(),
          'expiresAt': Timestamp.fromDate(
            DateTime.now().add(const Duration(days: 30)),
          ),
          'isRead': false,
          'isDelivered': false,
          'pushSent': false,
        });
      }

      // 4. Batch commit
      await batch.commit();
      print('✅ ${usersSnapshot.docs.length} bildirim veritabanına eklendi');

      // 5. Push notification gönder
      if (fcmTokens.isNotEmpty) {
        await _sendPushNotificationToMultiple(
          tokens: fcmTokens,
          title: '$hospitalName: $bloodGroup Acil İhtiyaç',
          body: '$city - $unitsNeeded ünite kan gerekiyor!',
          data: {
            'type': 'blood_request',
            'requestId': requestId,
            'bloodGroup': bloodGroup,
            'urgencyLevel': urgencyLevel,
            'hospitalName': hospitalName,
            'city': city,
          },
        );
        print('✅ ${fcmTokens.length} kullanıcıya push notification gönderildi');
      }
    } catch (e) {
      print('❌ Bildirim gönderme hatası: $e');
      // rethrow kullanma - sadece log bas
    }
  }

  // 🆕 BASITLEŞTIRILMIŞ ve GÜVENLİ: BAĞIŞÇI YANIT BİLDİRİMİ
  Future<void> sendDonorResponseNotification({
    required String requestId,
    required String hospitalId,
    required String donorName,
    required String donorBloodGroup,
  }) async {
    try {
      print('🔥 Bağışçı yanıt bildirimi gönderiliyor...');

      // 1. Notification oluştur (Hastane bilgisi olmadan)
      await _firestore.collection('notifications').add({
        'recipientUid': hospitalId,
        'recipientType': 'hospital',
        'type': 'donor_response',
        'title': 'Yeni Bağışçı Yanıtı',
        'body': '$donorName ($donorBloodGroup) kan talebinize yanıt verdi',
        'priority': 'high',
        'actionType': 'navigate',
        'actionData': {
          'screen': 'BloodRequestDetailScreen',
          'params': {'requestId': requestId},
        },
        'relatedEntityType': 'blood_request',
        'relatedEntityId': requestId,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 30)),
        ),
        'isRead': false,
        'isDelivered': false,
        'pushSent': false,
      });

      print('✅ Notification oluşturuldu');

      // 2. Hastane token'ını al
      final hospitalDoc =
          await _firestore.collection('hospitals').doc(hospitalId).get();

      if (hospitalDoc.exists) {
        final hospitalData = hospitalDoc.data()!;
        final hospitalToken = hospitalData['fcmToken'] as String?;

        // 3. Push notification gönder (varsa)
        if (hospitalToken != null && hospitalToken.isNotEmpty) {
          await _sendPushNotificationSafe(
            token: hospitalToken,
            title: '🎉 Yeni Bağışçı Yanıtı',
            body: '$donorName kan talebinize yanıt verdi',
            data: {
              'type': 'donor_response',
              'requestId': requestId,
              'donorName': donorName,
              'donorBloodGroup': donorBloodGroup,
            },
          );
        } else {
          print('⚠️ Hastane FCM token bulunamadı');
        }
      } else {
        print('⚠️ Hastane bulunamadı: $hospitalId');
      }

      print('✅ Bildirim işlemi tamamlandı');
    } catch (e) {
      print('⚠️ Bildirim hatası: $e');
      // ASLA rethrow kullanma - sadece log bas
    }
  }

  // 🆕 GÜVENLİ PUSH NOTIFICATION (ASLA HATA FIRLATMAZ)
  Future<void> _sendPushNotificationSafe({
    required String token,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse(_fcmEndpoint),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'key=$_fcmServerKey',
            },
            body: jsonEncode({
              'to': token,
              'priority': 'high',
              'notification': {
                'title': title,
                'body': body,
                'sound': 'default',
                'badge': '1',
                'click_action': 'FLUTTER_NOTIFICATION_CLICK',
              },
              'data': data ?? {},
            }),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        print('✅ Push notification gönderildi');
      } else {
        print('⚠️ Push notification hatası: ${response.statusCode}');
        print('   Response body: ${response.body}');
      }
    } catch (e) {
      print('⚠️ Push notification exception: $e');
      // Hata fırlatma - sadece log bas
    }
  }

  // 🔥 ÇOKLU TOKEN'A PUSH NOTIFICATION GÖNDER (500'lük gruplar)
  Future<void> _sendPushNotificationToMultiple({
    required List<String> tokens,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      const batchSize = 500;

      for (int i = 0; i < tokens.length; i += batchSize) {
        final batch = tokens.skip(i).take(batchSize).toList();

        try {
          final response = await http
              .post(
                Uri.parse(_fcmEndpoint),
                headers: {
                  'Content-Type': 'application/json',
                  'Authorization': 'key=$_fcmServerKey',
                },
                body: jsonEncode({
                  'registration_ids': batch,
                  'priority': 'high',
                  'notification': {
                    'title': title,
                    'body': body,
                    'sound': 'default',
                    'badge': '1',
                    'click_action': 'FLUTTER_NOTIFICATION_CLICK',
                  },
                  'data': data ?? {},
                }),
              )
              .timeout(const Duration(seconds: 15));

          if (response.statusCode == 200) {
            final responseData = jsonDecode(response.body);
            print('✅ Batch ${(i ~/ batchSize) + 1} gönderildi');
            print('   Success: ${responseData['success']}');
            print('   Failure: ${responseData['failure']}');

            if (responseData['failure'] > 0) {
              await _cleanupInvalidTokens(batch, responseData);
            }
          } else {
            print('❌ Batch gönderme hatası: ${response.statusCode}');
          }
        } catch (e) {
          print('⚠️ Batch ${(i ~/ batchSize) + 1} hatası: $e');
          // Devam et, diğer batch'leri gönder
        }

        // Rate limiting için kısa bekleme
        await Future.delayed(const Duration(milliseconds: 100));
      }
    } catch (e) {
      print('❌ Çoklu bildirim gönderme hatası: $e');
      // Hata fırlatma
    }
  }

  // 🔥 GEÇERSİZ TOKEN'LARI TEMİZLE
  Future<void> _cleanupInvalidTokens(
    List<String> tokens,
    Map<String, dynamic> response,
  ) async {
    try {
      final results = response['results'] as List<dynamic>;
      final batch = _firestore.batch();

      for (int i = 0; i < results.length; i++) {
        final result = results[i] as Map<String, dynamic>;

        if (result.containsKey('error')) {
          final error = result['error'] as String;

          // Token geçersizse temizle
          if (error == 'InvalidRegistration' ||
              error == 'NotRegistered' ||
              error == 'MismatchSenderId') {
            final invalidToken = tokens[i];

            final usersSnapshot =
                await _firestore
                    .collection('users')
                    .where('fcmToken', isEqualTo: invalidToken)
                    .limit(1)
                    .get();

            if (usersSnapshot.docs.isNotEmpty) {
              final userRef = usersSnapshot.docs.first.reference;
              batch.update(userRef, {'fcmToken': FieldValue.delete()});
              print('🗑️ Geçersiz token temizlendi: $invalidToken');
            }
          }
        }
      }

      await batch.commit();
      print('✅ Token temizleme tamamlandı');
    } catch (e) {
      print('❌ Token temizleme hatası: $e');
    }
  }

  // 🔥 UYUMLU KAN GRUPLARI
  List<String> _getCompatibleDonorBloodGroups(String requestedBloodGroup) {
    final compatibility = {
      'A Rh+': ['A Rh+', 'A Rh-', '0 Rh+', '0 Rh-'],
      'A Rh-': ['A Rh-', '0 Rh-'],
      'B Rh+': ['B Rh+', 'B Rh-', '0 Rh+', '0 Rh-'],
      'B Rh-': ['B Rh-', '0 Rh-'],
      'AB Rh+': [
        'A Rh+',
        'A Rh-',
        'B Rh+',
        'B Rh-',
        'AB Rh+',
        'AB Rh-',
        '0 Rh+',
        '0 Rh-',
      ],
      'AB Rh-': ['A Rh-', 'B Rh-', 'AB Rh-', '0 Rh-'],
      '0 Rh+': ['0 Rh+', '0 Rh-'],
      '0 Rh-': ['0 Rh-'],
    };
    return compatibility[requestedBloodGroup] ?? [requestedBloodGroup];
  }

  // 🔥 ACİLİYET ETİKETİ
  String _getUrgencyLabel(String urgency) {
    switch (urgency) {
      case 'critical':
        return 'KRİTİK';
      case 'urgent':
        return 'ACİL';
      case 'normal':
        return 'NORMAL';
      default:
        return urgency.toUpperCase();
    }
  }
}
