import 'package:cloud_firestore/cloud_firestore.dart';

/// Community statistics model - represents blood donation community stats
class CommunityStatsModel {
  final int todayDonations;
  final int thisMonthDonations;
  final int thisWeekDonations;
  final int livesSavedToday;
  final String lastDonorName;
  final int activeRequests;
  final int totalUsers;

  CommunityStatsModel({
    required this.todayDonations,
    required this.thisMonthDonations,
    required this.thisWeekDonations,
    required this.livesSavedToday,
    required this.lastDonorName,
    required this.activeRequests,
    required this.totalUsers,
  });

  factory CommunityStatsModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    // Extract time-based statistics
    Map<String, dynamic> today = data['today'] as Map<String, dynamic>? ?? {};
    Map<String, dynamic> thisWeek =
        data['thisWeek'] as Map<String, dynamic>? ?? {};
    Map<String, dynamic> thisMonth =
        data['thisMonth'] as Map<String, dynamic>? ?? {};
    Map<String, dynamic> allTime =
        data['allTime'] as Map<String, dynamic>? ?? {};

    return CommunityStatsModel(
      todayDonations: today['donations'] ?? 0,
      thisWeekDonations: thisWeek['donations'] ?? 0,
      thisMonthDonations: thisMonth['donations'] ?? 0,
      livesSavedToday: today['livesSaved'] ?? 0,
      lastDonorName: today['lastDonorName'] ?? 'Bilinmiyor',
      activeRequests: today['activeRequests'] ?? 0,
      totalUsers: allTime['totalUsers'] ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'today': {
        'donations': todayDonations,
        'livesSaved': livesSavedToday,
        'lastDonorName': lastDonorName,
        'activeRequests': activeRequests,
      },
      'thisWeek': {
        'donations': thisWeekDonations,
      },
      'thisMonth': {
        'donations': thisMonthDonations,
      },
      'allTime': {
        'totalUsers': totalUsers,
      },
    };
  }

  /// Get average donations per day this month
  double get averageDonationsPerDay {
    final daysInMonth = DateTime.now().day;
    return daysInMonth > 0 ? thisMonthDonations / daysInMonth : 0.0;
  }

  /// Check if community is active today
  bool get isActiveToday => todayDonations > 0;
}
