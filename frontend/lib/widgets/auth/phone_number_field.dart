import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

class PhoneNumberField extends StatelessWidget {
  final TextEditingController controller;

  const PhoneNumberField({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.phoneNumberLabel, style: AppTextStyles.inputFieldLabel),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: AppColors.background,
            border: Border.all(color: AppColors.border, width: 1.5),
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
          child: Row(
            children: [
              const Icon(Icons.call_outlined, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: AppSpacing.sm),
              Container(width: 1, height: 20, color: AppColors.border),
              const SizedBox(width: AppSpacing.sm),
              const Text('🇩🇿', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Text('+213', style: AppTextStyles.phoneCountryCode),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                width: 1,
                height: 20,
                color: AppColors.border,
              ),
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.phone,
                  onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
                  style: AppTextStyles.inputText,
                  decoration: InputDecoration(
                    hintText: l10n.phoneNumberPlaceholder,
                    hintStyle: AppTextStyles.inputPlaceholder,
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
