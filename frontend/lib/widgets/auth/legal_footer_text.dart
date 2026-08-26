import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

class LegalFooterText extends StatelessWidget {
  final VoidCallback? onTermsTap;
  final VoidCallback? onPrivacyTap;
  final bool isAccepted;
  final ValueChanged<bool?>? onAcceptanceChanged;

  const LegalFooterText({
    super.key,
    this.onTermsTap,
    this.onPrivacyTap,
    this.isAccepted = false,
    this.onAcceptanceChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: isAccepted,
          onChanged: onAcceptanceChanged,
          activeColor: AppColors.primary,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: RichText(
            textAlign: TextAlign.left,
            text: TextSpan(
              style: AppTextStyles.legalText,
              children: [
                TextSpan(text: l10n.legalPrefix),
                TextSpan(
                  text: l10n.legalTerms,
                  style: AppTextStyles.legalLink,
                  recognizer: TapGestureRecognizer()..onTap = onTermsTap,
                ),
                TextSpan(text: l10n.legalAnd),
                TextSpan(
                  text: l10n.legalPrivacy,
                  style: AppTextStyles.legalLink,
                  recognizer: TapGestureRecognizer()..onTap = onPrivacyTap,
                ),
                const TextSpan(text: '.'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
