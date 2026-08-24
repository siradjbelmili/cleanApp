import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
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
/// Colors come from AppColors only (statusConfirmed, infoAccent,
/// primaryDark), each with an opacity-derived light background.
class TrustBadgeRow extends StatelessWidget {
  const TrustBadgeRow({super.key});

  // Was a static const list — moved into a method because the labels now
  // come from AppLocalizations, which needs a BuildContext to resolve
  // the current language.
  List<_TrustBadgeData> _badges(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return [
      _TrustBadgeData(
        icon: Icons.verified_outlined,
        iconColor: AppColors.statusConfirmed,
        backgroundColor: AppColors.statusConfirmedBg,
        label: l10n.trustVerifiedTechs,
      ),
      _TrustBadgeData(
        icon: Icons.water_drop_outlined,
        iconColor: AppColors.infoAccent,
        backgroundColor: AppColors.infoAccentBg,
        label: l10n.trustCertifiedWater,
      ),
      _TrustBadgeData(
        icon: Icons.schedule_outlined,
        iconColor: AppColors.primaryDark,
        backgroundColor: AppColors.primaryDarkBg,
        label: l10n.trustPunctual,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: _badges(context)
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
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: data.backgroundColor,
            borderRadius: BorderRadius.circular(17),
          ),
          child: Icon(data.icon, size: 15, color: data.iconColor),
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