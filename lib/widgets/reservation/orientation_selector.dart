import 'package:flutter/material.dart';
import '../../models/reservation_options.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Row of two selectable illustrated cards for "Orientation du réservoir".
///
/// NOTE on assets: Figma uses two custom tank illustrations here (one
/// vertical, one horizontal) — same situation as the Home screen's hero
/// image. Export them from Figma and place them at:
///   assets/images/tank_vertical.png
///   assets/images/tank_horizontal.png
/// Until those exist, each card falls back to a simple Material icon so
/// the screen still runs.
class OrientationSelector extends StatelessWidget {
  final TankOrientation selected;
  final ValueChanged<TankOrientation> onChanged;
  final String verticaleLabel;
  final String horizontaleLabel;

  const OrientationSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.verticaleLabel,
    required this.horizontaleLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _OrientationCard(
            label: verticaleLabel,
            assetPath: 'assets/images/tank_vertical.png',
            fallbackIcon: Icons.water_drop_outlined,
            isSelected: selected == TankOrientation.verticale,
            onTap: () => onChanged(TankOrientation.verticale),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _OrientationCard(
            label: horizontaleLabel,
            assetPath: 'assets/images/tank_horizontal.png',
            fallbackIcon: Icons.propane_tank_outlined,
            isSelected: selected == TankOrientation.horizontale,
            onTap: () => onChanged(TankOrientation.horizontale),
          ),
        ),
      ],
    );
  }
}

class _OrientationCard extends StatelessWidget {
  final String label;
  final String assetPath;
  final IconData fallbackIcon;
  final bool isSelected;
  final VoidCallback onTap;

  const _OrientationCard({
    required this.label,
    required this.assetPath,
    required this.fallbackIcon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 153,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.lg,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBg : AppColors.surface,
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Image.asset(
                assetPath,
                errorBuilder: (context, error, stackTrace) => Icon(
                  fallbackIcon,
                  size: 48,
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                isSelected
                    ? Container(
                        width: 16,
                        height: 16,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check,
                          size: 10,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.borderMedium,
                            width: 1.5,
                          ),
                        ),
                      ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  label,
                  style: isSelected
                      ? AppTextStyles.orientationLabelSelected
                      : AppTextStyles.orientationLabelUnselected,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
