import 'package:flutter/material.dart';

/// ألوان التطبيق - Zoul Courier (نفس هوية Zoul Market)
class AppColors {
  AppColors._();

  // Primary - برتقالي زول
  static const Color primary = Color(0xFFF5A623);
  static const Color primaryLight = Color(0xFFFFBF4A);
  static const Color primaryDark = Color(0xFFE08A00);
  static const Color onPrimary = Colors.white;

  // Secondary - ذهبي
  static const Color secondary = Color(0xFFD4A84B);

  // Accent - أخضر
  static const Color accent = Color(0xFF4CAF50);

  // Background & Surface
  static const Color background = Color(0xFFFFFBF5);
  static const Color surface = Colors.white;
  static const Color surfaceVariant = Color(0xFFFFF3E0);

  // Dark Mode
  static const Color backgroundDark = Color(0xFF1A1A2E);
  static const Color surfaceDark = Color(0xFF16213E);
  static const Color surfaceVariantDark = Color(0xFF323940);

  // Text
  static const Color textPrimary = Color(0xFF1A1F24);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFFBDBDBD);
  static const Color textPrimaryDark = Color(0xFFF5F5F5);
  static const Color textSecondaryDark = Color(0xFFB0B0B0);

  // Status
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFF9800);
  static const Color error = Color(0xFFF44336);
  static const Color info = Color(0xFF2196F3);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, primaryLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient africanGradient = LinearGradient(
    colors: [Color(0xFFE88A00), Color(0xFFF5A623), Color(0xFFD4A84B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
