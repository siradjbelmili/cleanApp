import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

class _TrustBadgeData {
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final String label;

  const _TrustBadgeData({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.label,
  });
}

/// Row of the three trust badges shown near the bottom of the Home screen.
class TrustBadgeRow extends StatelessWidget {
  const TrustBadgeRow({super.key});

  static const List<_TrustBadgeData> _badges = [
    _TrustBadgeData(
      icon: Icons.verified_outlined,
      iconColor: AppColors.badgeGreenIcon,
      backgroundColor: AppColors.badgeGreenBg,
      label: 'Techniciens vérifiés',
    ),
    _TrustBadgeData(
      icon: Icons.water_drop_outlined,
      iconColor: AppColors.badgeTealIcon,
      backgroundColor: AppColors.badgeTealBg,
      label: 'Eau certifiée',
    ),
    _TrustBadgeData(
      icon: Icons.schedule_outlined,
      iconColor: AppColors.badgeBlueIcon,
      backgroundColor: AppColors.badgeBlueBg,
      label: 'Ponctuel garanti',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: _badges
          .map((badge) => Expanded(child: _TrustBadge(data: badge)))
          .toList(),
    );
  }
}

class _TrustBadge extends StatelessWidget {
  final _TrustBadgeData data;

  const _TrustBadge({required this.data});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: data.backgroundColor,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(data.icon, size: 16, color: data.iconColor),
        ),
        const SizedBox(height: 6),
        Text(
          data.label,
          textAlign: TextAlign.center,
          style: AppTextStyles.trustLabel,
        ),
      ],
    );
  }
}
