import 'package:flutter/material.dart';

/// Brand palette for the Shia Islamic Companion app.
/// Emerald and gold, matched to the app icon (golden shrine on deep green).
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF0B6E4F); // emerald
  static const Color secondary = Color(0xFF07402E); // deep green
  static const Color accent = Color(0xFFD4AF37); // gold
  static const Color accentSoft = Color(0xFFF3E3A6);

  static const Color background = Color(0xFFF5F7F2);
  static const Color card = Color(0xFFFFFFFF);
  static const Color text = Color(0xFF14211B);
  static const Color mutedText = Color(0xFF5E6B64);
  static const Color divider = Color(0xFFE3E8E1);

  static const Color darkBackground = Color(0xFF06130E);
  static const Color darkCard = Color(0xFF0F2219);
  static const Color darkCardHigh = Color(0xFF15302A);
  static const Color lightText = Color(0xFFF2F6F3);
  static const Color darkMutedText = Color(0xFF9DB0A6);
  static const Color darkDivider = Color(0xFF1D3A2F);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0E7A57), Color(0xFF064330), Color(0xFF042A1F)],
    stops: [0, 0.6, 1],
  );

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF1D77A), Color(0xFFD4AF37), Color(0xFFA9831F)],
  );

  /// Soft tint colours for feature tiles (icon background + icon colour).
  static const List<Color> tileHues = [
    Color(0xFF0B6E4F), // emerald
    Color(0xFFB7862B), // gold-brown
    Color(0xFF2F6FA3), // blue
    Color(0xFF8A4FBF), // violet
    Color(0xFFB4473F), // red
    Color(0xFF1F8A8A), // teal
  ];
}
