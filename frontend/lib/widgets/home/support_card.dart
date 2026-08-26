import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// "Contacter le support" card shown under the "Besoin d'aide ?" heading.
class SupportCard extends StatelessWidget {
  final VoidCallback? onContactTap;

  const SupportCard({super.key, this.onContactTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.statusConfirmedBg,
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            child: const Icon(
              Icons.headset_mic_outlined,
              size: 15,
              color: AppColors.statusConfirmed,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.supportTitle, style: AppTextStyles.supportTitle),
                const SizedBox(height: 1),
                RichText(
                  text: TextSpan(
                    style: AppTextStyles.supportSubtitle,
                    children: [
                      TextSpan(text: l10n.supportSubtitlePrefix),
                      TextSpan(
                        text: l10n.supportSubtitleBold,
                        style: AppTextStyles.supportSubtitleBold,
                      ),
                      TextSpan(text: l10n.supportSubtitleSuffix),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Material(
            color: AppColors.primaryBg,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            child: InkWell(
              onTap: onContactTap,
              borderRadius: BorderRadius.circular(AppRadii.lg),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Text(l10n.contactButton, style: AppTextStyles.contactButton),
              ),
            ),
          ),
        ],
      ),
    );
  }
}