import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../i18n/l10n.dart';

import 'package:get/get.dart';

import '../theme/app_colors.dart';
import 'premium.dart';

export 'premium.dart';

/// Section title with an optional trailing action. Emerald & gold
/// redesign: a small gold diamond ornament before the title.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing, this.icon});
  final String text;
  final Widget? trailing;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // v1.3.0: gold diamond, optional icon, the title, then a gold hairline
    // fading out towards the end (or the trailing action).
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 22, 4, 12),
      child: Row(
        children: [
          const GoldDiamond(),
          const SizedBox(width: 10),
          if (icon != null) ...[
            Icon(icon, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: 6),
          ],
          Flexible(
            flex: 5,
            child: Text(
              text,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.15,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ExcludeSemantics(
              child: Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerStart,
                    end: AlignmentDirectional.centerEnd,
                    colors: [
                      AppColors.accent.withValues(alpha: 0.55),
                      AppColors.accent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

/// Small rounded label, e.g. "Machine translation".
class InfoBadge extends StatelessWidget {
  const InfoBadge(this.text, {super.key, this.color, this.icon});
  final String text;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.accent;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: dark ? 0.22 : 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: dark ? Colors.white : _darken(c)),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: dark ? Colors.white : _darken(c),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Color _darken(Color c) {
    final h = HSLColor.fromColor(c);
    return h.withLightness((h.lightness * 0.55).clamp(0, 1)).toColor();
  }
}

/// Circular progress ring with rounded ends.
class ProgressRingPainter extends CustomPainter {
  ProgressRingPainter({
    required this.progress,
    required this.track,
    required this.color,
    this.stroke = 14,
    this.segments = 0,
  });

  final double progress;
  final Color track;
  final Color color;
  final double stroke;

  /// Draws this many bead dots on the track (0 = none).
  final int segments;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = (math.min(size.width, size.height) - stroke) / 2;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    if (segments > 0 && segments <= 120) {
      final dot = Paint()..color = color.withValues(alpha: 0.25);
      for (var i = 0; i < segments; i++) {
        final a = -math.pi / 2 + i * 2 * math.pi / segments;
        canvas.drawCircle(
          c + Offset(math.cos(a), math.sin(a)) * r,
          stroke * 0.12,
          dot,
        );
      }
    }
    final p = progress.clamp(0.0, 1.0);
    if (p > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * p,
        false,
        Paint()
          ..shader = SweepGradient(
            startAngle: -math.pi / 2,
            endAngle: 3 * math.pi / 2,
            colors: [color.withValues(alpha: 0.7), color],
            transform: const GradientRotation(-math.pi / 2),
          ).createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant ProgressRingPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.track != track ||
      old.segments != segments;
}

/// A rounded tappable tile with an icon, used by the home sections.
class FeatureTile extends StatelessWidget {
  const FeatureTile({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.color,
  });

  final String label;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    // Deep green tiles (monthly a'maal) read as emerald in the dark theme.
    final base = color ?? theme.colorScheme.primary;
    final c = dark && base == AppColors.secondary
        ? theme.colorScheme.secondary
        : base;
    final scaler = MediaQuery.textScalerOf(context);
    final labelStyle = theme.textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w600,
      height: L10n.isUrdu ? 1.6 : 1.25,
    );
    final subStyle = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
    );
    final labelLine =
        scaler.scale(labelStyle?.fontSize ?? 12) *
            (labelStyle?.height ?? 1.25) +
        1;
    final subLine = scaler.scale(subStyle?.fontSize ?? 11) * 1.45;
    // v1.3.0: soft elevation, hairline border, tonal gradient icon tile
    // with a gold edge.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.soft(context),
      ),
      child: Material(
        color: theme.cardTheme.color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: theme.dividerColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            // Long Urdu labels or a large text size can need more height than
            // the grid cell has: lay out at the cell's width, then scale down
            // to fit instead of overflowing or clipping.
            child: LayoutBuilder(
              builder: (context, box) => Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: box.maxWidth,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: AlignmentDirectional.topStart,
                              end: AlignmentDirectional.bottomEnd,
                              colors: [
                                c.withValues(alpha: dark ? 0.30 : 0.16),
                                c.withValues(alpha: dark ? 0.12 : 0.05),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: AppColors.accent.withValues(
                                alpha: dark ? 0.35 : 0.40,
                              ),
                              width: 0.8,
                            ),
                          ),
                          child: Icon(icon, size: 23, color: c),
                        ),
                        const SizedBox(height: 8),
                        // v1.4: the label always gets two lines of room and
                        // the count line is always reserved, so every tile
                        // in a row lines up (icon, label and count at the
                        // same heights) whatever the label length.
                        SizedBox(
                          height: labelLine * 2,
                          child: Center(
                            child: Text(
                              label,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: labelStyle,
                            ),
                          ),
                        ),
                        SizedBox(
                          height: subLine,
                          child: subtitle == null
                              ? null
                              : Text(
                                  subtitle!,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: subStyle,
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// English / اردو switch: two equal options, each written in its own
/// language and script, with a clear selected state (filled tint, accent
/// border and check). Switching applies at once; no restart, no new screen.
class LanguageSelector extends StatelessWidget {
  const LanguageSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  /// 'en' or 'ur'.
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _LanguageOption(
            key: const Key('lang-en'),
            label: 'English',
            selected: selected == 'en',
            onTap: () => onChanged('en'),
            textDirection: TextDirection.ltr,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _LanguageOption(
            key: const Key('lang-ur'),
            label: 'اردو',
            selected: selected == 'ur',
            onTap: () => onChanged('ur'),
            textDirection: TextDirection.rtl,
            fontFamily: 'NotoNaskhArabic',
          ),
        ),
      ],
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.textDirection,
    this.fontFamily,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final TextDirection textDirection;
  final String? fontFamily;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected
            ? primary.withValues(alpha: 0.12)
            : theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? AppColors.accent : theme.dividerColor,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: selected ? null : onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 10, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    textDirection: textDirection,
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: fontFamily,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: selected ? primary : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: selected
                      ? Icon(
                          Icons.check_circle_rounded,
                          key: const ValueKey('on'),
                          color: primary,
                          size: 22,
                        )
                      : Icon(
                          Icons.radio_button_unchecked_rounded,
                          key: const ValueKey('off'),
                          color: theme.dividerColor,
                          size: 22,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact app-bar pill "EN | اردو" with the current language filled.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({
    super.key,
    required this.urdu,
    required this.onChanged,
  });

  final bool urdu;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    Widget part(String code, String text, bool on, TextDirection dir) =>
        Semantics(
          button: true,
          selected: on,
          label: code == 'en' ? 'English' : 'اردو',
          excludeSemantics: true,
          child: GestureDetector(
            key: Key('toggle-$code'),
            behavior: HitTestBehavior.opaque,
            onTap: on ? null : () => onChanged(code),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: on ? primary : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                text,
                textDirection: dir,
                style: TextStyle(
                  fontFamily: code == 'ur' ? 'NotoNaskhArabic' : null,
                  fontSize: 13,
                  height: code == 'ur' ? 1.3 : 1.2,
                  fontWeight: FontWeight.w700,
                  color: on ? Colors.white : theme.colorScheme.onSurface,
                ),
              ),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 4),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: primary.withValues(alpha: 0.35)),
        ),
        // Always English first, like the selector in Settings.
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              part('en', 'EN', !urdu, TextDirection.ltr),
              part('ur', 'اردو', urdu, TextDirection.rtl),
            ],
          ),
        ),
      ),
    );
  }
}

/// Surface for bottom sheets: a real Material (so list tiles and switches
/// show their ink) with the app's rounded top, scrolling when the content
/// is taller than the sheet (large text, Urdu line heights).
class SheetSurface extends StatelessWidget {
  const SheetSurface({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: padding ?? const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: child,
        ),
      ),
    );
  }
}

/// The app's standard card: surface colour, hairline border, rounded
/// corners from the theme; optional tap with ink.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    this.margin = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppShadows.soft(context),
        ),
        child: Material(
          color: color ?? theme.cardTheme.color,
          shape: theme.cardTheme.shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// A titled group of settings or links: [SectionTitle] over one card
/// holding [children] (list tiles, switches, sliders).
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.children,
    this.icon,
    this.padding,
  });

  final String title;
  final IconData? icon;
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Redesign: settings-group look, a small gold icon badge and a gold
    // label over one rounded card.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(4, 20, 4, 8),
          child: Row(
            children: [
              if (icon != null) ...[
                IconBadge(
                  icon!,
                  color: AppColors.accent,
                  size: 28,
                  iconSize: 16,
                ),
                const SizedBox(width: 8),
              ] else ...[
                const GoldDiamond(),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.brightness == Brightness.dark
                        ? AppColors.accent
                        : AppColors.goldDeep,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
        ),
        PremiumCard(
          padding: EdgeInsets.zero,
          child: Padding(
            padding: padding ?? const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ],
    );
  }
}

/// Centred progress indicator for screens that are loading data.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message});
  final String? message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 34,
              height: 34,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: theme.colorScheme.primary,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 14),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Friendly empty / error state: an icon in a soft circle, a message and
/// an optional action button.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  });

  /// Same look, for a failure.
  const EmptyState.error({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
  }) : icon = Icons.error_outline_rounded,
       isError = true;

  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = isError ? theme.colorScheme.error : theme.colorScheme.primary;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: c.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 30, color: c),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 14),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Full-width primary action (filled) or secondary action (outlined).
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.secondary = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool secondary;

  @override
  Widget build(BuildContext context) {
    final text = Text(label, textAlign: TextAlign.center);
    final Widget b = secondary
        ? (icon == null
              ? OutlinedButton(onPressed: onPressed, child: text)
              : OutlinedButton.icon(
                  onPressed: onPressed,
                  icon: Icon(icon),
                  label: text,
                ))
        : (icon == null
              ? FilledButton(onPressed: onPressed, child: text)
              : FilledButton.icon(
                  onPressed: onPressed,
                  icon: Icon(icon),
                  label: text,
                ));
    return SizedBox(width: double.infinity, child: b);
  }
}

/// Opens [child] as the app's standard bottom sheet.
Future<T?> showAppSheet<T>(Widget child) =>
    Get.bottomSheet<T>(child, isScrollControlled: true);

/// Drag handle shown at the top of bottom sheets.
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 40,
      height: 4,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).dividerColor,
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );
}
