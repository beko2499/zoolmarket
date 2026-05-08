import 'package:flutter/material.dart';

/// ألوان التطبيق - Zoul Market Brand Identity
/// مستوحاة من اللوجو (برتقالي/ذهبي مع نقوش أفريقية)
class AppColors {
  AppColors._();

  // Primary - برتقالي زول (من اللوجو)
  static const Color primary = Color(0xFFF5A623);
  static const Color primaryLight = Color(0xFFFFBF4A);
  static const Color primaryDark = Color(0xFFE08A00);
  static const Color onPrimary = Colors.white;

  // Secondary - ذهبي (من حدود اللوجو)
  static const Color secondary = Color(0xFFD4A84B);
  static const Color secondaryLight = Color(0xFFE8C87A);
  static const Color secondaryDark = Color(0xFFB08A2E);
  static const Color onSecondary = Colors.white;

  // Accent - أخضر للنباتات والطازج
  static const Color accent = Color(0xFF4CAF50);
  static const Color accentLight = Color(0xFF80E27E);
  static const Color accentDark = Color(0xFF087F23);

  // Background & Surface
  static const Color background = Color(0xFFFFFBF5);
  static const Color surface = Colors.white;
  static const Color surfaceVariant = Color(0xFFFFF3E0);
  
  // Dark Mode
  static const Color backgroundDark = Color(0xFF1A1F24);
  static const Color surfaceDark = Color(0xFF252B32);
  static const Color surfaceVariantDark = Color(0xFF323940);

  // Text
  static const Color textPrimary = Color(0xFF1A1F24);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFFBDBDBD);
  static const Color textPrimaryDark = Color(0xFFF5F5F5);
  static const Color textSecondaryDark = Color(0xFFB0B0B0);

  // Status Colors
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFF9800);
  static const Color error = Color(0xFFF44336);
  static const Color info = Color(0xFF2196F3);

  // Order Status Colors
  static const Color statusPending = Color(0xFFFFC107);
  static const Color statusPaid = Color(0xFF4CAF50);
  static const Color statusPickup = Color(0xFF2196F3);
  static const Color statusDelivering = Color(0xFF9C27B0);
  static const Color statusDelivered = Color(0xFF00BCD4);
  static const Color statusCancelled = Color(0xFFF44336);

  // Gradient - برتقالي ذهبي
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, primaryLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient splashGradient = LinearGradient(
    colors: [Color(0xFFF5A623), Color(0xFFD4A84B)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // African Pattern Gradient
  static const LinearGradient africanGradient = LinearGradient(
    colors: [Color(0xFFE88A00), Color(0xFFF5A623), Color(0xFFD4A84B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Card Gradient for Dark Mode
  static const LinearGradient darkCardGradient = LinearGradient(
    colors: [Color(0xFF2D3439), Color(0xFF1A1F24)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// Extension لتسهيل الوصول للألوان حسب الثيم
extension ThemeColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  
  /// لون الخلفية الثانوي (للبطاقات)
  Color get surfaceColor => isDark ? AppColors.surfaceDark : AppColors.surface;
  
  /// لون الخلفية المتغير (للحقول والأزرار)
  Color get surfaceVariantColor => isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant;
  
  /// لون النص الأساسي
  Color get textColor => isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
  
  /// لون النص الثانوي
  Color get textSecondaryColor => isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
  
  /// لون التلميح
  Color get hintColor => isDark ? AppColors.textSecondaryDark : AppColors.textHint;
  
  /// لون الحدود والفواصل
  Color get dividerColor => isDark ? const Color(0xFF404040) : const Color(0xFFE0E0E0);
  
  /// لون الأيقونات الثانوية
  Color get iconSecondaryColor => isDark ? const Color(0xFF9E9E9E) : const Color(0xFF757575);
}
