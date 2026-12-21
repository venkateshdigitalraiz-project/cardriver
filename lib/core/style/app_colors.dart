import 'package:flutter/material.dart';

/// AppColors defines the DRIVONIX brand color palette for the Car Driver application.
class AppColors {
  AppColors._();

  // DRIVONIX Brand Colors
  static const Color primary = Color(0xFFF58220); // Primary Orange
  static const Color primaryLight = Color(0xFFFFF3E8); // Light Orange
  static const Color primaryDark = Color(0xFFDC6B10); // Dark Orange
  static const Color lightOrange = Color(0xFFFFF3E8);
  static const Color darkOrange = Color(0xFFDC6B10);

  static const Color primaryGradientStart = Color(0xFFF58220);
  static const Color primaryGradientEnd = Color(0xFFDC6B10);

  static const Color secondary = Color(0xFF159447); // Secondary Green
  static const Color lightGreen = Color(0xFFE9F8EF);
  static const Color darkGreen = Color(0xFF117B3A);
  static const Color accentBlue = Color(0xFF2878D0);
  static const Color accentIndigo = Color(0xFF2878D0);
  static const Color premiumGold = Color(0xFFD4A64A);

  // Neutral Surfaces & Backgrounds
  static const Color background = Color(0xFFF8F9FA);
  static const Color card = Color(0xFFFFFFFF);
  static const Color lightBackground = Color(0xFFF8F9FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightCardBorder = Color(0xFFDEE2E6);
  static const Color lightInputFill = Color(0xFFFFFFFF);

  static const Color darkBackground = Color(0xFF111111);
  static const Color darkSurface = Color(0xFF1A1D20);
  static const Color darkCard = Color(0xFF1E2226);
  static const Color darkCardBorder = Color(0xFF343A40);
  static const Color darkInputFill = Color(0xFF1A1D20);

  // Text Colors
  static const Color textPrimary = Color(0xFF111111);
  static const Color textSecondary = Color(0xFF343A40);
  static const Color hint = Color(0xFF6C757D);
  static const Color border = Color(0xFFDEE2E6);

  static const Color textPrimaryDark = Color(0xFFFFFFFF);
  static const Color textSecondaryDark = Color(0xFFDEE2E6);
  static const Color textMutedDark = Color(0xFF6C757D);

  static const Color textPrimaryLight = Color(0xFF111111);
  static const Color textSecondaryLight = Color(0xFF343A40);
  static const Color textMutedLight = Color(0xFF6C757D);
  static const Color borderLight = Color(0xFFDEE2E6);

  // Status & Feedback Colors
  static const Color success = Color(0xFF159447);
  static const Color successBackground = Color(0xFFE9F8EF);
  static const Color warning = Color(0xFFF5A623);
  static const Color error = Color(0xFFD93636);
  static const Color errorBackground = Color(0xFFFDECEC);
  static const Color info = Color(0xFF2878D0);

  // Driver Status Indicator Colors
  static const Color driverOnline = Color(0xFF159447);
  static const Color driverOffline = Color(0xFF6C757D);
  static const Color driverOnTrip = Color(0xFFF58220);

  // Neutral Grays & Overlays
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF111111);
  static const Color transparent = Colors.transparent;
  static const Color overlayDark = Color(0x80111111);
  static const Color glassBorder = Color(0x33FFFFFF);

  // Gradients
  static const LinearGradient driverPrimaryGradient = LinearGradient(
    colors: [primaryGradientStart, primaryGradientEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient primaryGradient = driverPrimaryGradient;

  static const LinearGradient darkCardGradient = LinearGradient(
    colors: [Color(0xFF1E2226), Color(0xFF111111)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient neonAccentGradient = LinearGradient(
    colors: [Color(0xFF159447), Color(0xFF117B3A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
