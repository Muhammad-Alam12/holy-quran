import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_fonts.dart';
import 'app_typography.dart';

/// The app's single design system: one colour scheme, one type scale and
/// one set of component shapes, for the light and the dark theme. Screens
/// take their look from here (and from the shared widgets in ui_kit.dart)
/// instead of styling themselves.
///
/// v1.3.0: refined emerald / midnight / gold palette, tonal surfaces, warm
/// soft elevation (AppShadows), a spacing scale (AppSpacing) and a gold
/// accented navigation bar, segmented buttons and sliders.
class AppTheme {
  AppTheme._();

  /// Corner radii used across the app.
  /// v1.5.0: softer, rounder corners for a modern look.
  static const double radiusXs = 10;
  static const double radiusSm = 14;
  static const double radiusMd = 18;
  static const double radiusLg = 24;
  static const double radiusXl = 32;

  static ThemeData light({bool urdu = false, AppTypography? typography}) {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.emeraldSoft,
      onPrimaryContainer: AppColors.secondary,
      secondary: AppColors.secondary,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFDCE9E2),
      onSecondaryContainer: AppColors.secondary,
      tertiary: AppColors.accent,
      onTertiary: AppColors.secondary,
      tertiaryContainer: AppColors.goldSoft,
      onTertiaryContainer: Color(0xFF5A4316),
      // (gold text on light surfaces uses AppColors.goldDeep)
      error: AppColors.danger,
      onError: Colors.white,
      surface: AppColors.card,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.mutedText,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Color(0xFFFBF9F3),
      surfaceContainer: AppColors.surfaceTint,
      surfaceContainerHigh: Color(0xFFE8EFE8),
      surfaceContainerHighest: Color(0xFFE0E9E2),
      outline: Color(0xFFC9C0A8),
      outlineVariant: AppColors.divider,
      shadow: Colors.black,
      inverseSurface: AppColors.secondary,
      onInverseSurface: AppColors.lightText,
      inversePrimary: AppColors.darkPrimary,
    );
    return _build(
      scheme,
      urdu: urdu,
      typography: typography,
      background: AppColors.background,
      card: AppColors.card,
      divider: AppColors.divider,
    );
  }

  static ThemeData dark({bool urdu = false, AppTypography? typography}) {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.darkPrimary,
      onPrimary: Color(0xFF03261C),
      primaryContainer: Color(0xFF184A40),
      onPrimaryContainer: Color(0xFFCDEFE1),
      secondary: Color(0xFF9FD7C0),
      onSecondary: Color(0xFF03261C),
      secondaryContainer: AppColors.darkSurfaceHigh,
      onSecondaryContainer: AppColors.lightText,
      tertiary: AppColors.accent,
      onTertiary: Color(0xFF2B1F05),
      tertiaryContainer: Color(0xFF473819),
      onTertiaryContainer: Color(0xFFF5E9CF),
      error: Color(0xFFF0A08F),
      onError: Color(0xFF4A0F05),
      surface: AppColors.darkCard,
      onSurface: AppColors.lightText,
      onSurfaceVariant: AppColors.darkMutedText,
      surfaceContainerLowest: Color(0xFF031013),
      surfaceContainerLow: Color(0xFF091D21),
      surfaceContainer: Color(0xFF0F2B2F),
      surfaceContainerHigh: AppColors.darkSurfaceHigh,
      surfaceContainerHighest: Color(0xFF193B40),
      outline: Color(0xFF3B6160),
      outlineVariant: AppColors.darkDivider,
      shadow: Colors.black,
      inverseSurface: AppColors.lightText,
      onInverseSurface: AppColors.secondary,
      inversePrimary: AppColors.primary,
    );
    return _build(
      scheme,
      urdu: urdu,
      typography: typography,
      background: AppColors.darkBackground,
      card: AppColors.darkCard,
      divider: AppColors.darkDivider,
    );
  }

  static ThemeData _build(
    ColorScheme scheme, {
    required bool urdu,
    required AppTypography? typography,
    required Color background,
    required Color card,
    required Color divider,
  }) {
    final typo = typography ?? AppTypography.fromSettings();
    final dark = scheme.brightness == Brightness.dark;
    // Urdu UI: Noto Naskh Arabic is the primary face, so line boxes use
    // its (taller) metrics and nothing clips; Latin comes from the English
    // font. English UI uses the chosen English font with Naskh as fallback
    // for any Urdu/Arabic word inside it.
    final family = urdu ? AppFonts.urdu : typo.englishFont.family;
    final fallback = urdu ? [typo.englishFont.family] : const [AppFonts.urdu];
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: scheme.brightness,
      fontFamily: family,
      fontFamilyFallback: fallback,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      dividerColor: divider,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      // Redesign: soft fade-forward page transitions on Android.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
    final text = _textTheme(base.textTheme, scheme, urdu);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusMd),
    );
    return base.copyWith(
      textTheme: text,
      primaryTextTheme: text,
      extensions: [typo],
      dividerTheme: DividerThemeData(color: divider, thickness: 1, space: 1),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          // v1.5.0: a lighter hairline; the soft shadow carries the card.
          side: BorderSide(color: divider.withValues(alpha: dark ? 0.7 : 0.55)),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        shadowColor: Colors.black26,
        centerTitle: true,
        foregroundColor: scheme.onSurface,
        iconTheme: IconThemeData(color: scheme.onSurface),
        actionsIconTheme: IconThemeData(color: scheme.primary),
        titleTextStyle: text.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: 0.1,
          color: scheme.onSurface,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        // Gold-tinted pill behind the selected destination.
        // v1.5.0: emerald-tinted pill behind the selected destination.
        indicatorColor: scheme.primary.withValues(alpha: dark ? 0.22 : 0.12),
        indicatorShape: const StadiumBorder(),
        elevation: 3,
        height: 72,
        shadowColor: Colors.black26,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 11.5,
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: scheme.primary,
        unselectedLabelColor: scheme.onSurfaceVariant,
        indicatorColor: AppColors.accent,
        indicatorSize: TabBarIndicatorSize.label,
        indicator: const UnderlineTabIndicator(
          borderSide: BorderSide(color: AppColors.accent, width: 3),
          borderRadius: BorderRadius.vertical(top: Radius.circular(3)),
        ),
        dividerColor: divider,
        labelStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: text.titleSmall,
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        backgroundColor: card,
        selectedColor: scheme.primary.withValues(alpha: dark ? 0.30 : 0.14),
        side: WidgetStateBorderSide.resolveWith(
          (s) => BorderSide(
            color: s.contains(WidgetState.selected)
                ? AppColors.accent.withValues(alpha: 0.7)
                : divider,
          ),
        ),
        labelStyle: text.labelLarge,
        checkmarkColor: scheme.primary,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          side: WidgetStatePropertyAll(
            BorderSide(color: scheme.primary.withValues(alpha: 0.35)),
          ),
          // v1.3.0: the selected segment is filled emerald.
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? scheme.primary
                : Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? scheme.onPrimary
                : scheme.onSurface,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          // v1.5.0: pill buttons.
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          side: BorderSide(color: scheme.primary.withValues(alpha: 0.45)),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSm),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: scheme.primary),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: shape,
        iconColor: scheme.primary,
        textColor: scheme.onSurface,
        subtitleTextStyle: text.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: scheme.primary,
        collapsedIconColor: scheme.onSurfaceVariant,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? (dark ? scheme.onPrimary : Colors.white)
              : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? scheme.primary : null,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? Colors.transparent
              : scheme.outline,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? scheme.primary : null,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? scheme.primary : null,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.primary.withValues(alpha: 0.18),
        thumbColor: AppColors.accent,
        trackHeight: 4,
        overlayColor: scheme.primary.withValues(alpha: 0.12),
        valueIndicatorColor: scheme.primary,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.primary.withValues(alpha: 0.12),
        circularTrackColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        // v1.5.0: soft tonal fields with no heavy outline.
        fillColor: dark ? scheme.surfaceContainer : card,
        prefixIconColor: scheme.onSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: divider.withValues(alpha: 0.6)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: divider.withValues(alpha: 0.6)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusXl),
        ),
        titleTextStyle: text.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
        contentTextStyle: text.bodyMedium?.copyWith(color: scheme.onSurface),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
        dragHandleColor: divider,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXl)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: BorderSide(color: divider),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? AppColors.darkSurfaceHigh : AppColors.secondary,
        contentTextStyle: text.bodyMedium?.copyWith(color: AppColors.lightText),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.secondary.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(color: AppColors.lightText, fontSize: 12),
      ),
    );
  }

  static TextTheme _textTheme(TextTheme t, ColorScheme scheme, bool urdu) {
    final c = scheme.onSurface;
    var text = t
        .apply(bodyColor: c, displayColor: c)
        .copyWith(
          headlineSmall: t.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: c,
          ),
          titleLarge: t.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
            color: c,
          ),
          titleMedium: t.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: c,
          ),
          labelLarge: t.labelLarge?.copyWith(fontWeight: FontWeight.w600),
          bodySmall: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          labelSmall: t.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        );
    if (!urdu) return text;
    // Naskh needs a little more line height than Latin faces for Urdu
    // marks.
    text = text.copyWith(
      bodyLarge: text.bodyLarge?.copyWith(height: 1.7),
      bodyMedium: text.bodyMedium?.copyWith(height: 1.7),
      bodySmall: text.bodySmall?.copyWith(height: 1.7),
    );
    return text;
  }
}
