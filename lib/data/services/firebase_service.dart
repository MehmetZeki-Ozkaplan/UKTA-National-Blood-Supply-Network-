import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FirebaseService {
  // Singleton pattern
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  // Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collections
  static const String _usersCollection = 'users';
  static const String _feedbackCollection = 'feedback';
  static const String _bugReportsCollection = 'bug_reports';

  // Current user getter
  User? get currentUser => _auth.currentUser;

  // Authentication Methods
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw Exception('Çıkış yapılamadı: $e');
    }
  }

  Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('Kullanıcı bulunamadı');

      // Re-authenticate user
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
    } catch (e) {
      throw Exception('Şifre değiştirilemedi: $e');
    }
  }

  // User Settings Methods
  Future<Map<String, dynamic>> loadUserSettings() async {
    try {
      final user = currentUser;
      if (user == null) return {};

      // Load from Firestore
      final userDoc =
          await _firestore.collection(_usersCollection).doc(user.uid).get();

      Map<String, dynamic> firestoreSettings = {};
      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        firestoreSettings = data['settings'] ?? {};
      }

      // Load from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final localSettings = {
        'biometricLogin': prefs.getBool('biometric_login') ?? false,
        'darkMode': prefs.getBool('dark_mode') ?? false,
      };

      // Merge settings with Firestore taking priority
      return {
        // Default values
        'notificationsEnabled': true,
        'emergencyNotifications': true,
        'donationReminders': true,
        'nearbyRequestNotifications': true,
        'appointmentReminders': true,
        'locationEnabled': true,
        'autoLocationUpdate': true,
        'twoFactorAuth': false,
        'biometricLogin': false,
        'loginNotifications': true,
        'darkMode': false,

        // Override with local settings
        ...localSettings,

        // Override with Firestore settings
        ...firestoreSettings,
      };
    } catch (e) {
      throw Exception('Ayarlar yüklenirken hata: $e');
    }
  }

  Future<void> saveUserSettings(Map<String, dynamic> settings) async {
    try {
      final user = currentUser;
      if (user == null) throw Exception('Kullanıcı bulunamadı');

      // Add timestamp
      final settingsWithTimestamp = {
        ...settings,
        'lastUpdated': FieldValue.serverTimestamp(),
      };

      // Save to Firestore
      await _firestore.collection(_usersCollection).doc(user.uid).set({
        'settings': settingsWithTimestamp,
      }, SetOptions(merge: true));

      // Save specific settings to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      if (settings.containsKey('biometricLogin')) {
        await prefs.setBool('biometric_login', settings['biometricLogin']);
      }
      if (settings.containsKey('darkMode')) {
        await prefs.setBool('dark_mode', settings['darkMode']);
      }
    } catch (e) {
      throw Exception('Ayarlar kaydedilirken hata: $e');
    }
  }

  Future<void> updateSingleSetting(String key, dynamic value) async {
    try {
      final user = currentUser;
      if (user == null) throw Exception('Kullanıcı bulunamadı');

      // Update in Firestore
      await _firestore.collection(_usersCollection).doc(user.uid).set({
        'settings': {key: value, 'lastUpdated': FieldValue.serverTimestamp()},
      }, SetOptions(merge: true));

      // Update in SharedPreferences if needed
      if (key == 'biometricLogin' || key == 'darkMode') {
        final prefs = await SharedPreferences.getInstance();
        final prefKey =
            key == 'biometricLogin' ? 'biometric_login' : 'dark_mode';
        await prefs.setBool(prefKey, value);
      }
    } catch (e) {
      throw Exception('Ayar güncellenirken hata: $e');
    }
  }

  // User Data Methods
  Future<void> syncUserData(String platform) async {
    try {
      final user = currentUser;
      if (user == null) throw Exception('Kullanıcı bulunamadı');

      await _firestore.collection(_usersCollection).doc(user.uid).set({
        'lastSyncTime': FieldValue.serverTimestamp(),
        'deviceInfo': {
          'platform': platform,
          'lastActive': FieldValue.serverTimestamp(),
        },
      }, SetOptions(merge: true));
    } catch (e) {
      throw Exception('Senkronizasyon başarısız: $e');
    }
  }

  // Feedback Methods
  Future<void> submitFeedback({
    required int rating,
    required String feedback,
    required String platform,
    required String appVersion,
  }) async {
    try {
      await _firestore.collection(_feedbackCollection).add({
        'userId': currentUser?.uid,
        'rating': rating,
        'feedback': feedback.trim(),
        'timestamp': FieldValue.serverTimestamp(),
        'deviceInfo': {'platform': platform, 'appVersion': appVersion},
      });
    } catch (e) {
      throw Exception('Geri bildirim gönderilemedi: $e');
    }
  }

  // Bug Report Methods
  Future<void> submitBugReport({
    required String title,
    required String description,
    required String priority,
    required String platform,
    required String appVersion,
  }) async {
    try {
      await _firestore.collection(_bugReportsCollection).add({
        'userId': currentUser?.uid,
        'title': title.trim(),
        'description': description.trim(),
        'priority': priority,
        'status': 'Açık',
        'timestamp': FieldValue.serverTimestamp(),
        'deviceInfo': {'platform': platform, 'appVersion': appVersion},
      });
    } catch (e) {
      throw Exception('Hata raporu gönderilemedi: $e');
    }
  }

  // User Profile Methods
  Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      final user = currentUser;
      if (user == null) return null;

      final userDoc =
          await _firestore.collection(_usersCollection).doc(user.uid).get();

      if (userDoc.exists) {
        return userDoc.data() as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      throw Exception('Kullanıcı profili alınamadı: $e');
    }
  }

  Future<void> updateUserProfile(Map<String, dynamic> profileData) async {
    try {
      final user = currentUser;
      if (user == null) throw Exception('Kullanıcı bulunamadı');

      await _firestore.collection(_usersCollection).doc(user.uid).set({
        ...profileData,
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      throw Exception('Profil güncellenemedi: $e');
    }
  }

  // Security Methods
  Future<void> enableTwoFactorAuth() async {
    try {
      await updateSingleSetting('twoFactorAuth', true);
      // Burada gerçek 2FA implementasyonu olacak
    } catch (e) {
      throw Exception('İki faktörlü doğrulama etkinleştirilemedi: $e');
    }
  }

  Future<void> disableTwoFactorAuth() async {
    try {
      await updateSingleSetting('twoFactorAuth', false);
      // Burada gerçek 2FA devre dışı bırakma işlemi olacak
    } catch (e) {
      throw Exception('İki faktörlü doğrulama devre dışı bırakılamadı: $e');
    }
  }

  // Notification Methods
  Future<void> updateNotificationSettings(
    Map<String, bool> notificationSettings,
  ) async {
    try {
      final settings = <String, dynamic>{};

      notificationSettings.forEach((key, value) {
        settings[key] = value;
      });

      await saveUserSettings(settings);
    } catch (e) {
      throw Exception('Bildirim ayarları güncellenemedi: $e');
    }
  }

  // Location Methods
  Future<void> updateLocationSettings({
    required bool locationEnabled,
    required bool autoLocationUpdate,
  }) async {
    try {
      await saveUserSettings({
        'locationEnabled': locationEnabled,
        'autoLocationUpdate': autoLocationUpdate,
      });
    } catch (e) {
      throw Exception('Konum ayarları güncellenemedi: $e');
    }
  }

  // Utility Methods
  Future<bool> isEmailVerified() async {
    await currentUser?.reload();
    return currentUser?.emailVerified ?? false;
  }

  Future<void> sendEmailVerification() async {
    try {
      await currentUser?.sendEmailVerification();
    } catch (e) {
      throw Exception('E-posta doğrulama gönderilemedi: $e');
    }
  }

  // Stream methods for real-time updates
  Stream<DocumentSnapshot> getUserSettingsStream() {
    final user = currentUser;
    if (user == null) {
      return const Stream.empty();
    }

    return _firestore.collection(_usersCollection).doc(user.uid).snapshots();
  }

  // Cleanup method
  Future<void> clearLocalSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('biometric_login');
      await prefs.remove('dark_mode');
    } catch (e) {
      throw Exception('Yerel ayarlar temizlenemedi: $e');
    }
  }

  // Backup and restore methods
  Future<Map<String, dynamic>> backupUserData() async {
    try {
      final user = currentUser;
      if (user == null) throw Exception('Kullanıcı bulunamadı');

      final userDoc =
          await _firestore.collection(_usersCollection).doc(user.uid).get();

      if (userDoc.exists) {
        return userDoc.data() as Map<String, dynamic>;
      }

      return {};
    } catch (e) {
      throw Exception('Veri yedekleme başarısız: $e');
    }
  }

  Future<void> restoreUserData(Map<String, dynamic> backupData) async {
    try {
      final user = currentUser;
      if (user == null) throw Exception('Kullanıcı bulunamadı');

      await _firestore.collection(_usersCollection).doc(user.uid).set({
        ...backupData,
        'restoredAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      throw Exception('Veri geri yükleme başarısız: $e');
    }
  }
}
