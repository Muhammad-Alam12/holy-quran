import 'package:flutter/material.dart';

/// Brand palette for the Shia Islamic Companion app: emerald and deep
/// green with a warm gold accent on a warm ivory background.
class AppColors {
  AppColors._();

  /// Emerald: primary actions, selected states, links.
  static const Color primary = Color(0xFF145A46);

  /// Deep green: headers, gradients, emphasis.
  static const Color secondary = Color(0xFF0B382E);
  static const Color deepGreen = secondary;

  /// Gold: accents, highlights, ornaments.
  static const Color accent = Color(0xFFD4AF6E);
  static const Color gold = accent;

  static const Color background = Color(0xFFF8F6EF);
  static const Color card = Color(0xFFFFFFFF);
  static const Color text = Color(0xFF183B32);
  static const Color mutedText = Color(0xFF5B6F67);
  static const Color divider = Color(0xFFE8E2D3);

  /// Soft emerald and soft gold tints (redesign containers).
  static const Color emeraldSoft = Color(0xFFE6EFEA);
  static const Color goldSoft = Color(0xFFF4ECDB);
  static const Color primaryDark = secondary;

  /// Tinted surface for chips, inputs and selected tiles (light theme).
  static const Color surfaceTint = Color(0xFFEFF3EC);

  // Dark theme.
  static const Color darkBackground = Color(0xFF061B16);
  static const Color darkCard = Color(0xFF0E2A22);
  static const Color darkSurfaceHigh = Color(0xFF14362C);
  static const Color darkPrimary = Color(0xFF6CCBA6);
  static const Color lightText = Color(0xFFF3F1E8);
  static const Color darkMutedText = Color(0xFFA9BAB2);
  static const Color darkDivider = Color(0xFF1F4237);

  // Semantic colours (status, calendar events, compass).
  static const Color success = Color(0xFF2E8B57);
  static const Color warning = Color(0xFFC98A2B);
  static const Color danger = Color(0xFFB3412F);
  static const Color info = Color(0xFF3F5DA8);
  static const Color mourning = Color(0xFF7A2E2E);

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, secondary],
  );
}
