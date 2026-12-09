import 'package:flutter/material.dart';

/// Brand palette for the Tawalla app (v1.3.0 design
/// system): a rich emerald and a deep midnight green with a burnished gold
/// accent, on a warm parchment-ivory background. The dark theme sits on a
/// midnight teal with the same gold.
class AppColors {
  AppColors._();

  /// Emerald: primary actions, selected states, links.
  static const Color primary = Color(0xFF0F6B50);

  /// Deep green: headers, gradients, emphasis.
  static const Color secondary = Color(0xFF08392D);
  static const Color deepGreen = secondary;

  /// Midnight: the darkest stop of the hero gradients.
  static const Color midnight = Color(0xFF0A2229);

  /// Gold: accents, highlights, ornaments.
  static const Color accent = Color(0xFFCDA866);
  static const Color gold = accent;

  /// Light gold for ornaments drawn on the emerald hero panels.
  static const Color goldLight = Color(0xFFE9D3A0);

  /// Deep gold for gold text on light surfaces (readable contrast).
  static const Color goldDeep = Color(0xFF85652A);

  static const Color background = Color(0xFFF7F4EC);
  static const Color card = Color(0xFFFFFFFF);
  static const Color text = Color(0xFF12322A);
  static const Color mutedText = Color(0xFF56695F);
  static const Color divider = Color(0xFFE7E0CF);

  /// Soft emerald and soft gold tints (tonal containers).
  static const Color emeraldSoft = Color(0xFFE2EEE8);
  static const Color goldSoft = Color(0xFFF5ECD8);
  static const Color primaryDark = secondary;

  /// Tinted surface for chips, inputs and selected tiles (light theme).
  static const Color surfaceTint = Color(0xFFEEF3EC);

  // Dark theme.
  static const Color darkBackground = Color(0xFF051518);
  static const Color darkCard = Color(0xFF0C2327);
  static const Color darkSurfaceHigh = Color(0xFF133238);
  static const Color darkPrimary = Color(0xFF63CFA6);
  static const Color lightText = Color(0xFFF4F1E7);
  static const Color darkMutedText = Color(0xFFA6B9B2);
  static const Color darkDivider = Color(0xFF1E3D40);

  // Semantic colours (status, calendar events, compass).
  static const Color success = Color(0xFF2E8B57);
  static const Color warning = Color(0xFFC98A2B);
  static const Color danger = Color(0xFFB3412F);
  static const Color info = Color(0xFF3F5DA8);
  static const Color mourning = Color(0xFF7A2E2E);

  /// Hero gradient: emerald into deep green into midnight.
  static const LinearGradient headerGradient = LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [Color(0xFF137A5B), secondary, midnight],
    stops: [0, 0.58, 1],
  );

  /// Dark-theme hero gradient: deeper, so the panel still reads as a
  /// raised surface on the midnight background.
  static const LinearGradient headerGradientDark = LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [Color(0xFF0F5C47), Color(0xFF0A3A31), Color(0xFF07232A)],
    stops: [0, 0.6, 1],
  );

  /// Thin gold sheen used for hairlines on hero panels and ornaments.
  static const LinearGradient goldSheen = LinearGradient(
    colors: [Color(0x00CDA866), accent, Color(0x00CDA866)],
  );
}

/// Spacing scale (dp). Screens space their blocks with these steps.
class AppSpacing {
  AppSpacing._();
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
}

/// Elevation: soft, warm shadows instead of Material's grey drop shadows.
class AppShadows {
  AppShadows._();

  /// Resting cards.
  static List<BoxShadow> soft(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: (dark ? Colors.black : AppColors.secondary).withValues(
          alpha: dark ? 0.30 : 0.07,
        ),
        // v1.5.0: wider, softer, more diffuse (modern "floating" cards).
        blurRadius: 24,
        spreadRadius: -6,
        offset: const Offset(0, 8),
      ),
      BoxShadow(
        color: (dark ? Colors.black : AppColors.secondary).withValues(
          alpha: dark ? 0.18 : 0.03,
        ),
        blurRadius: 3,
        offset: const Offset(0, 1),
      ),
    ];
  }

  /// Hero panels and raised elements.
  static List<BoxShadow> raised(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: (dark ? Colors.black : AppColors.secondary).withValues(
          alpha: dark ? 0.45 : 0.24,
        ),
        blurRadius: 24,
        spreadRadius: -4,
        offset: const Offset(0, 12),
      ),
    ];
  }
}
