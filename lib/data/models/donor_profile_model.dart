import 'package:cloud_firestore/cloud_firestore.dart';

/// Donor profile model - represents a blood donor's information and donation history
class DonorProfileModel {
  final String uid;
  final String name;
  final String bloodGroup;
  final int totalDonations;
  final bool canDonate;
  final int daysUntilNextDonation;
  final int livesSaved;
  final DateTime? lastDonationDate;
  final DateTime? nextEligibleDate;
  final List<String> achievements;
  final String email;
  final String phone;

  DonorProfileModel({
    required this.uid,
    required this.name,
    required this.bloodGroup,
    this.totalDonations = 0,
    this.canDonate = true,
    this.daysUntilNextDonation = 0,
    this.livesSaved = 0,
    this.lastDonationDate,
    this.nextEligibleDate,
    this.achievements = const [],
    this.email = '',
    this.phone = '',
  });

  factory DonorProfileModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    // Donation history information
    Map<String, dynamic> donationHistory =
        data['donationHistory'] as Map<String, dynamic>? ?? {};

    DateTime? lastDonation;
    if (donationHistory['lastDonationDate'] != null) {
      lastDonation =
          (donationHistory['lastDonationDate'] as Timestamp).toDate();
    }

    DateTime? nextEligible;
    if (donationHistory['nextEligibleDate'] != null) {
      nextEligible =
          (donationHistory['nextEligibleDate'] as Timestamp).toDate();
    }

    bool canDonate = true;
    int daysUntilNext = 0;

    if (nextEligible != null) {
      final daysUntilEligible = nextEligible.difference(DateTime.now()).inDays;
      if (daysUntilEligible > 0) {
        canDonate = false;
        daysUntilNext = daysUntilEligible;
      }
    }

    int totalDonations = donationHistory['totalDonations'] ?? 0;
    int livesSaved = donationHistory['livesSaved'] ?? (totalDonations * 3);

    // Gamification achievements
    Map<String, dynamic> gamification =
        data['gamification'] as Map<String, dynamic>? ?? {};
    List<String> badges = List<String>.from(gamification['badges'] ?? []);

    // Generate default badges based on donation count if empty
    if (badges.isEmpty && totalDonations > 0) {
      badges = [];
      if (totalDonations > 0) badges.add('İlk Bağış');
      if (totalDonations >= 3) badges.add('Düzenli Bağışçı');
      if (totalDonations >= 5) badges.add('5 Bağış');
      if (totalDonations >= 10) badges.add('Kahraman');
    }

    return DonorProfileModel(
      uid: doc.id,
      name: data['name'] ?? '',
      bloodGroup: data['bloodGroup'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      totalDonations: totalDonations,
      canDonate: canDonate,
      daysUntilNextDonation: daysUntilNext,
      livesSaved: livesSaved,
      lastDonationDate: lastDonation,
      nextEligibleDate: nextEligible,
      achievements: badges,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'bloodGroup': bloodGroup,
      'email': email,
      'phone': phone,
      'donationHistory': {
        'totalDonations': totalDonations,
        'livesSaved': livesSaved,
        if (lastDonationDate != null)
          'lastDonationDate': Timestamp.fromDate(lastDonationDate!),
        if (nextEligibleDate != null)
          'nextEligibleDate': Timestamp.fromDate(nextEligibleDate!),
      },
      'gamification': {
        'badges': achievements,
      },
    };
  }

  /// Check if donor is eligible to donate
  bool get isEligible => canDonate && daysUntilNextDonation == 0;

  /// Get donor level based on total donations
  String get donorLevel {
    if (totalDonations >= 50) return 'Efsane';
    if (totalDonations >= 25) return 'Uzman';
    if (totalDonations >= 10) return 'İleri Seviye';
    if (totalDonations >= 5) return 'Tecrübeli';
    if (totalDonations >= 1) return 'Başlangıç';
    return 'Yeni';
  }
}
