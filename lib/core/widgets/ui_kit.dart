import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Section title with an optional trailing action.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing, this.icon});
  final String text;
  final Widget? trailing;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          if (icon != null) ...[
            Icon(icon, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          ?trailing,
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
    final c = color ?? theme.colorScheme.primary;
    return Material(
      color: theme.cardTheme.color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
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
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: c.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(icon, size: 23, color: c),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.6,
                            ),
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
