import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// A single tappable row in the Profile menu: tinted leading icon chip,
/// label, chevron.
///
/// The container around the list owns the grouping; each row only draws
/// a hairline inset divider (skipped for the last row via [showDivider])
/// so the section reads clean instead of boxy.
class ProfileMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  /// Accent color for the icon. Defaults to the primary blue.
  final Color? iconColor;

  /// Tint behind the icon. Defaults to the primary blue tint.
  final Color? iconBackground;

  /// Whether to draw the hairline divider below this row.
  final bool showDivider;

  const ProfileMenuItem({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.iconColor,
    this.iconBackground,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final color = iconColor ?? AppColors.primary;
    final background = iconBackground ?? AppColors.primaryBg;

    return Column(
      children: [
        Material(
          color: AppColors.surface,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: background,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: Icon(icon, size: 18, color: color),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(label, style: AppTextStyles.supportTitle),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: AppColors.textSecondary.withValues(alpha: 0.7),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          // Hairline divider aligned after the icon chip (16 padding +
          // 36 chip + 12 gap) so the rows read as one group.
          const Divider(
            height: 1,
            indent: 64,
            color: AppColors.border,
          ),
      ],
    );
  }
}