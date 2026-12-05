import 'package:flutter/material.dart';

/// Brand palette — emerald and gold, inspired by classical Islamic
/// manuscript illumination. One palette for the whole app.
class AppColors {
  AppColors._();

  // Light
  static const Color primary = Color(0xFF145A46); // emerald
  static const Color primaryDark = Color(0xFF0B382E); // deep green
  static const Color secondary = Color(0xFF0B382E);
  static const Color gold = Color(0xFFD4AF6E);
  static const Color accent = Color(0xFFB99350); // antique gold
  static const Color background = Color(0xFFF8F6EF); // parchment
  static const Color card = Color(0xFFFFFFFF);
  static const Color text = Color(0xFF183B32);
  static const Color mutedText = Color(0xFF78877F);
  static const Color divider = Color(0xFFE9E4D6);
  static const Color goldSoft = Color(0xFFF4ECDB);
  static const Color emeraldSoft = Color(0xFFE6EFEA);

  // Dark
  static const Color darkBackground = Color(0xFF071F19);
  static const Color darkCard = Color(0xFF0E2C24);
  static const Color darkSurfaceHigh = Color(0xFF143A30);
  static const Color darkPrimary = Color(0xFF5FB896);
  static const Color lightText = Color(0xFFF1EEE4);
  static const Color darkMutedText = Color(0xFF9DB0A7);
  static const Color darkDivider = Color(0xFF1E4136);

  // Occasion colours (calendar)
  static const Color birth = Color(0xFF2E7D5B);
  static const Color martyrdom = Color(0xFF8B2E2E);
  static const Color night = Color(0xFF3E4A89);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryDark],
  );
}
