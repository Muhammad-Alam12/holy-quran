import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Octagonal ayah number badge.
class AyahNumberBadge extends StatelessWidget {
  const AyahNumberBadge({super.key, required this.number, this.size = 34});

  final int number;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.rotate(
            angle: 0.785398,
            child: Container(
              width: size * 0.72,
              height: size * 0.72,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.10),
                border: Border.all(color: AppColors.accent, width: 1.4),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
          Container(
            width: size * 0.72,
            height: size * 0.72,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.accent, width: 1.4),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          Text(
            '$number',
            style: TextStyle(
              fontSize: size * 0.32,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}
