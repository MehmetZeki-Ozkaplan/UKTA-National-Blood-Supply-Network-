import 'package:intl/intl.dart';
import 'package:flutter/services.dart';

/// Formatting utilities for the UKTA Blood Donation App
class Formatters {
  // Prevent instantiation
  Formatters._();

  /// Formats Turkish phone number (0555 123 45 67)
  static String formatPhone(String phone) {
    // Remove all non-digit characters
    final digits = phone.replaceAll(RegExp(r'\D'), '');

    // If starts with +90, remove it
    String cleanDigits = digits;
    if (digits.startsWith('90') && digits.length == 12) {
      cleanDigits = '0${digits.substring(2)}';
    }

    // Format as 0xxx xxx xx xx
    if (cleanDigits.length == 11 && cleanDigits.startsWith('0')) {
      return '${cleanDigits.substring(0, 4)} ${cleanDigits.substring(4, 7)} ${cleanDigits.substring(7, 9)} ${cleanDigits.substring(9, 11)}';
    }

    return phone;
  }

  /// Formats date to Turkish format (DD.MM.YYYY)
  static String formatDate(DateTime date) {
    return DateFormat('dd.MM.yyyy').format(date);
  }

  /// Formats date to short format (DD MMM)
  static String formatDateShort(DateTime date) {
    return DateFormat('dd MMM', 'tr_TR').format(date);
  }

  /// Formats date to long format (DD MMMM YYYY)
  static String formatDateLong(DateTime date) {
    return DateFormat('dd MMMM yyyy', 'tr_TR').format(date);
  }

  /// Formats time (HH:mm)
  static String formatTime(DateTime dateTime) {
    return DateFormat('HH:mm').format(dateTime);
  }

  /// Formats date and time (DD.MM.YYYY HH:mm)
  static String formatDateTime(DateTime dateTime) {
    return DateFormat('dd.MM.yyyy HH:mm').format(dateTime);
  }

  /// Formats relative time (e.g., "2 saat önce", "3 gün önce")
  static String formatRelativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Şimdi';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} dakika önce';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} saat önce';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} gün önce';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks hafta önce';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months ay önce';
    } else {
      final years = (difference.inDays / 365).floor();
      return '$years yıl önce';
    }
  }

  /// Formats TC number with spaces (123 456 789 01)
  static String formatTC(String tc) {
    final digits = tc.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 11) {
      return '${digits.substring(0, 3)} ${digits.substring(3, 6)} ${digits.substring(6, 9)} ${digits.substring(9, 11)}';
    }
    return tc;
  }

  /// Formats number with thousand separator (1.234.567)
  static String formatNumber(int number) {
    return NumberFormat('#,###', 'tr_TR').format(number);
  }

  /// Formats decimal number (12,34)
  static String formatDecimal(double number, {int decimalPlaces = 2}) {
    return number.toStringAsFixed(decimalPlaces).replaceAll('.', ',');
  }

  /// Formats currency (₺1.234,56)
  static String formatCurrency(double amount) {
    return '₺${NumberFormat('#,##0.00', 'tr_TR').format(amount)}';
  }

  /// Formats distance (1,5 km or 500 m)
  static String formatDistance(double distanceInKm) {
    if (distanceInKm < 1) {
      return '${(distanceInKm * 1000).round()} m';
    } else {
      return '${distanceInKm.toStringAsFixed(1).replaceAll('.', ',')} km';
    }
  }

  /// Formats blood units (e.g., "5 ünite")
  static String formatBloodUnits(int units) {
    return '$units ünite';
  }

  /// Formats hemoglobin level (e.g., "13,5 g/dL")
  static String formatHemoglobin(double level) {
    return '${level.toStringAsFixed(1).replaceAll('.', ',')} g/dL';
  }

  /// Capitalizes first letter of each word
  static String capitalizeWords(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  /// Formats urgency level to Turkish
  static String formatUrgencyLevel(String urgencyLevel) {
    switch (urgencyLevel.toLowerCase()) {
      case 'critical':
        return 'Kritik';
      case 'high':
        return 'Yüksek';
      case 'medium':
        return 'Orta';
      case 'normal':
        return 'Normal';
      default:
        return urgencyLevel;
    }
  }

  /// Formats donation status
  static String formatDonationStatus(String status) {
    switch (status.toLowerCase()) {
      case 'eligible':
        return 'Uygun';
      case 'not_eligible':
        return 'Uygun Değil';
      case 'pending':
        return 'Beklemede';
      case 'completed':
        return 'Tamamlandı';
      case 'cancelled':
        return 'İptal Edildi';
      default:
        return status;
    }
  }
}

/// Phone number input formatter for Turkish phone numbers
class PhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    
    // Remove all non-digit characters
    final digits = text.replaceAll(RegExp(r'\D'), '');
    
    // Limit to 11 digits
    if (digits.length > 11) {
      return oldValue;
    }

    // Format as 0xxx xxx xx xx
    String formatted = '';
    for (int i = 0; i < digits.length && i < 11; i++) {
      if (i == 4 || i == 7 || i == 9) {
        formatted += ' ';
      }
      formatted += digits[i];
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// TC number input formatter
class TCInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    
    // Remove all non-digit characters
    final digits = text.replaceAll(RegExp(r'\D'), '');
    
    // Limit to 11 digits
    if (digits.length > 11) {
      return oldValue;
    }

    // Format as xxx xxx xxx xx
    String formatted = '';
    for (int i = 0; i < digits.length && i < 11; i++) {
      if (i == 3 || i == 6 || i == 9) {
        formatted += ' ';
      }
      formatted += digits[i];
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
