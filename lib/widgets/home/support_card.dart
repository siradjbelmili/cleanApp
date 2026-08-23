import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// "Contacter le support" card shown under the "Besoin d'aide ?" heading.
class SupportCard extends StatelessWidget {
  final VoidCallback? onContactTap;

  const SupportCard({super.key, this.onContactTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.statusConfirmedBg,
              borderRadius: BorderRadius.circular(AppRadii.xl),
            ),
            child: const Icon(
              Icons.headset_mic_outlined,
              size: 17,
              color: AppColors.statusConfirmed,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Contacter le support', style: AppTextStyles.supportTitle),
                const SizedBox(height: 2),
                RichText(
                  text: TextSpan(
                    style: AppTextStyles.supportSubtitle,
                    children: [
                      const TextSpan(text: 'Notre équipe est disponible '),
                      TextSpan(
                        text: '7j/7',
                        style: AppTextStyles.supportSubtitleBold,
                      ),
                      const TextSpan(text: ' pour vous aider.'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Material(
            color: AppColors.primaryBg,
            borderRadius: BorderRadius.circular(AppRadii.xl),
            child: InkWell(
              onTap: onContactTap,
              borderRadius: BorderRadius.circular(AppRadii.xl),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Text('Contacter', style: AppTextStyles.contactButton),
              ),
            ),
          ),
        ],
      ),
    );
  }
}