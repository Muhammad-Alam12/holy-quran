import 'package:flutter/material.dart';

/// Brand palette for the Shia Islamic Companion app.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF0F766E);
  static const Color secondary = Color(0xFF14532D);
  static const Color accent = Color(0xFFD4AF37);

  static const Color background = Color(0xFFF8FAF5);
  static const Color card = Color(0xFFFFFFFF);
  static const Color text = Color(0xFF1F2937);
  static const Color mutedText = Color(0xFF6B7280);
  static const Color divider = Color(0xFFE5E7EB);

  static const Color darkBackground = Color(0xFF071C17);
  static const Color darkCard = Color(0xFF102B23);
  static const Color lightText = Color(0xFFF8FAFC);
  static const Color darkMutedText = Color(0xFF9CA3AF);
  static const Color darkDivider = Color(0xFF1E3A31);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, secondary],
  );
}
