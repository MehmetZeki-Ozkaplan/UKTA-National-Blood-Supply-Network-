import 'package:flutter/material.dart';

/// Centralized color palette for the UKTA Blood Donation App
/// All colors used throughout the application are defined here
class AppColors {
  // Prevent instantiation
  AppColors._();

  // Primary colors
  static const Color primary = Color(0xFFD32F2F);
  static const Color primaryLight = Color(0xFFEF5350);
  static const Color primaryDark = Color(0xFFB71C1C);

  // Secondary colors
  static const Color secondary = Color(0xFF1976D2);
  static const Color secondaryLight = Color(0xFF42A5F5);
  static const Color secondaryDark = Color(0xFF0D47A1);

  // Accent colors
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFF9800);
  static const Color error = Color(0xFFF44336);
  static const Color info = Color(0xFF2196F3);

  // Blood type colors
  static const Color bloodOPositive = Color(0xFFE53935);
  static const Color bloodONegative = Color(0xFFD32F2F);
  static const Color bloodAPositive = Color(0xFFFB8C00);
  static const Color bloodANegative = Color(0xFFF57C00);
  static const Color bloodBPositive = Color(0xFF7B1FA2);
  static const Color bloodBNegative = Color(0xFF6A1B9A);
  static const Color bloodABPositive = Color(0xFF1976D2);
  static const Color bloodABNegative = Color(0xFF1565C0);

  // Urgency level colors
  static const Color urgencyCritical = Color(0xFFB71C1C);
  static const Color urgencyHigh = Color(0xFFD32F2F);
  static const Color urgencyMedium = Color(0xFFFF9800);
  static const Color urgencyNormal = Color(0xFF4CAF50);

  // Map marker colors
  static const Color mapUserLocation = Color(0xFF1976D2);
  static const Color mapEmergency = Color(0xFFB71C1C);
  static const Color mapHospital = Color(0xFFD32F2F);
  static const Color mapBloodBank = Color(0xFFFF9800);
  static const Color mapDonationCenter = Color(0xFFFFC107);

  // Neutral colors
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color grey100 = Color(0xFFF5F5F5);
  static const Color grey200 = Color(0xFFEEEEEE);
  static const Color grey300 = Color(0xFFE0E0E0);
  static const Color grey400 = Color(0xFFBDBDBD);
  static const Color grey500 = Color(0xFF9E9E9E);
  static const Color grey600 = Color(0xFF757575);
  static const Color grey700 = Color(0xFF616161);
  static const Color grey800 = Color(0xFF424242);
  static const Color grey900 = Color(0xFF212121);

  // Background colors
  static const Color scaffoldBackground = Color(0xFFF5F5F5);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color dialogBackground = Color(0xFFFFFFFF);

  // Text colors
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);
  static const Color textHint = Color(0xFFBDBDBD);
  static const Color textDisabled = Color(0xFF9E9E9E);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Border colors
  static const Color borderLight = Color(0xFFE0E0E0);
  static const Color borderMedium = Color(0xFFBDBDBD);
  static const Color borderDark = Color(0xFF757575);

  // Shadow colors
  static const Color shadowLight = Color(0x1A000000);
  static const Color shadowMedium = Color(0x33000000);
  static const Color shadowDark = Color(0x4D000000);

  // MaterialColor swatch for theme
  static const MaterialColor primarySwatch = MaterialColor(
    0xFFD32F2F,
    <int, Color>{
      50: Color(0xFFFCE4E4),
      100: Color(0xFFF8BBBB),
      200: Color(0xFFF48E8E),
      300: Color(0xFFF06060),
      400: Color(0xFFEC3E3E),
      500: Color(0xFFD32F2F),
      600: Color(0xFFCB2A2A),
      700: Color(0xFFC42323),
      800: Color(0xFFBD1D1D),
      900: Color(0xFFB71C1C),
    },
  );
}
