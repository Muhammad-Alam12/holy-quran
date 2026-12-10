import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';

/// One big shortcut on the Home screen.
class QuickAccessItem {
  const QuickAccessItem({
    required this.title,
    required this.subtitle,
    required this.arabic,
    required this.icon,
    required this.colors,
    required this.onTap,
  });
  final String title;
  final String subtitle;
  final String arabic;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;
}

/// v1.6 Home: four large gradient shortcuts in a 2 × 2 grid. Every tile
/// has exactly the same height (long Urdu titles shrink to fit instead of
/// making one tile taller than the others).
class QuickAccessGrid extends StatelessWidget {
  const QuickAccessGrid({super.key, required this.items, this.height = 112});
  final List<QuickAccessItem> items;
  final double height;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: 12));
      rows.add(
        SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _QuickTile(items[i])),
              const SizedBox(width: 12),
              Expanded(
                child: i + 1 < items.length
                    ? _QuickTile(items[i + 1])
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(children: rows),
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile(this.item);
  final QuickAccessItem item;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: item.colors.last.withValues(alpha: dark ? 0.45 : 0.28),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: item.colors,
            ),
          ),
          child: InkWell(
            onTap: item.onTap,
            child: Stack(
              children: [
                // Large faint Arabic word as a watermark.
                PositionedDirectional(
                  end: -6,
                  bottom: -14,
                  child: ExcludeSemantics(
                    child: Text(
                      item.arabic,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: AppFonts.arabic,
                        fontSize: 46,
                        height: 1.2,
                        color: Colors.white.withValues(alpha: 0.13),
                      ),
                    ),
                  ),
                ),
                // Thin gold edge at the top.
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: SizedBox(
                    height: 2,
                    child: DecoratedBox(
                      decoration: BoxDecoration(gradient: AppColors.goldSheen),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Icon(item.icon, color: Colors.white, size: 21),
                      ),
                      // v1.6.1: the texts shrink to fit with large system
                      // font sizes instead of overflowing the tile.
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, c) => FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.bottomStart,
                            child: SizedBox(
                              width: c.maxWidth,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          item.title,
                          maxLines: 1,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      Text(
                        item.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 12,
                        ),
                      ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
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

/// Gradients for the shortcuts, all from the app's emerald / gold family.
class QuickPalette {
  QuickPalette._();
  static const emerald = [Color(0xFF1A8A66), Color(0xFF0B4A3A)];
  static const teal = [Color(0xFF1F7C8C), Color(0xFF0D3D4A)];
  static const gold = [Color(0xFFC39A4E), Color(0xFF7A5520)];
  static const maroon = [Color(0xFF9A3B3B), Color(0xFF5A1E2A)];
}
