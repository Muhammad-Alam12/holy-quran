import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'islamic_pattern.dart';

/// Emerald & gold "premium" building blocks, ported from the redesign
/// (feature/premium-ui-content-audit) onto the v0.2.8 app. They only
/// draw; callers pass already-translated strings so every screen keeps
/// its own v0.2.8 localisation and RTL behaviour.

const double kPagePadding = 16;
const double kGap = 12;

/// Small rotated gold square used as a section ornament.
class GoldDiamond extends StatelessWidget {
  const GoldDiamond({super.key, this.size = 9});
  final double size;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: 0.785398,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );
}

/// Rounded card with hairline border and press ripple.
class PremiumCard extends StatelessWidget {
  const PremiumCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.color,
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final radius = Theme.of(context).cardTheme.shape is RoundedRectangleBorder
        ? (Theme.of(context).cardTheme.shape! as RoundedRectangleBorder)
              .borderRadius
        : BorderRadius.circular(20);
    return Padding(
      padding: margin,
      child: DecoratedBox(
        // v1.3.0: soft warm elevation under every card.
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: AppShadows.soft(context),
        ),
        child: Card(
          color: color,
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

/// Emerald hero panel with the geometric pattern and a soft shadow.
class HeroPanel extends StatelessWidget {
  const HeroPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 26,
    this.showArch = true,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// The faint mihrab arch (off for small entry tiles).
  final bool showArch;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: AppShadows.raised(context),
      ),
      child: PatternedPanel(
        borderRadius: radius,
        padding: padding,
        showArch: showArch,
        child: child,
      ),
    );
  }
}

/// Rounded square icon on a soft tint.
class IconBadge extends StatelessWidget {
  const IconBadge(
    this.icon, {
    super.key,
    this.color,
    this.size = 44,
    this.iconSize = 22,
  });
  final IconData icon;
  final Color? color;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        // v1.3.0: tonal gradient tile with a hairline edge.
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            c.withValues(alpha: dark ? 0.26 : 0.18),
            c.withValues(alpha: dark ? 0.10 : 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.32),
        border: Border.all(color: c.withValues(alpha: dark ? 0.30 : 0.16)),
      ),
      child: Icon(icon, color: c, size: iconSize),
    );
  }
}

/// Number inside an 8-point star, used for surah, juz and list numbers.
class StarNumber extends StatelessWidget {
  const StarNumber(this.number, {super.key, this.size = 40, this.label});
  final int number;
  final double size;

  /// Text shown instead of [number] (e.g. localised digits).
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = label ?? '$number';
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _StarPainter(theme.colorScheme.primary, AppColors.accent),
        child: Center(
          child: Text(
            text,
            maxLines: 1,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: size * (text.length > 2 ? 0.27 : 0.32),
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.color, this.gold);
  final Color color;
  final Color gold;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width * 0.40;
    for (final (i, rot) in [0.0, 0.785398].indexed) {
      final p = Paint()
        ..color = (i == 0 ? color : gold).withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(rot);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: r * 1.45,
            height: r * 1.45,
          ),
          const Radius.circular(2.5),
        ),
        p,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _StarPainter old) =>
      old.color != color || old.gold != gold;
}

/// Settings-style row inside a [SettingsGroup].
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.color,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: IconBadge(icon, color: color, size: 38, iconSize: 19),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing:
          trailing ??
          (onTap == null
              ? null
              : Icon(
                  Icons.chevron_right_rounded,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                )),
    );
  }
}

/// A titled group of rows inside one rounded card (gold small-caps title).
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 6, bottom: 8),
            child: Text(
              title.toUpperCase(),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.brightness == Brightness.dark
                    ? AppColors.accent
                    : AppColors.goldDeep,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          PremiumCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const Divider(indent: 66),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Small rounded label (category, occasion, count).
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color});
  final String text;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: c,
          height: 1.3,
        ),
      ),
    );
  }
}

/// Fades and slides a child in once, used for list/dashboard entrances.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    // Respect the system "remove animations" setting.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 260 + (index.clamp(0, 8) * 45)),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, (1 - v) * 14),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// v1.3.0 ornament: a gold hairline that fades out at both ends with a
/// small diamond in the middle. Used between sections and under titles.
class OrnamentRule extends StatelessWidget {
  const OrnamentRule({super.key, this.width, this.color, this.padding});

  /// Fixed width; fills the available width when null.
  final double? width;
  final Color? color;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.accent;
    Widget line(bool startFade) => Expanded(
      child: Container(
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: AlignmentDirectional.centerStart,
            end: AlignmentDirectional.centerEnd,
            colors: startFade
                ? [c.withValues(alpha: 0), c.withValues(alpha: 0.7)]
                : [c.withValues(alpha: 0.7), c.withValues(alpha: 0)],
          ),
        ),
      ),
    );
    final row = Row(
      children: [
        line(true),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: GoldDiamond(size: 6),
        ),
        line(false),
      ],
    );
    return ExcludeSemantics(
      child: Padding(
        padding: padding ?? EdgeInsets.zero,
        child: width == null ? row : SizedBox(width: width, child: row),
      ),
    );
  }
}
