import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/theme/app_typography.dart';

/// Status indicator chip with semantic coloring.
///
/// Use for displaying statuses, tags, or categories.
enum ChipVariant { primary, success, warning, danger, neutral }

class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.variant = ChipVariant.neutral,
    this.icon,
  });

  final String label;
  final ChipVariant variant;
  final IconData? icon;

  Color get _backgroundColor {
    switch (variant) {
      case ChipVariant.primary:
        return AppColors.primary.withAlpha(25);
      case ChipVariant.success:
        return AppColors.successLight;
      case ChipVariant.warning:
        return AppColors.warningLight;
      case ChipVariant.danger:
        return AppColors.dangerLight;
      case ChipVariant.neutral:
        return AppColors.surfaceVariant;
    }
  }

  Color get _foregroundColor {
    switch (variant) {
      case ChipVariant.primary:
        return AppColors.primary;
      case ChipVariant.success:
        return AppColors.success;
      case ChipVariant.warning:
        return AppColors.warning;
      case ChipVariant.danger:
        return AppColors.danger;
      case ChipVariant.neutral:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: _foregroundColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: _foregroundColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
