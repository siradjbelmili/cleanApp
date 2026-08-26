import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_text_styles.dart';

class HelpFooter extends StatelessWidget {
  final VoidCallback? onContactTap;

  const HelpFooter({super.key, this.onContactTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      children: [
        Text(l10n.needHelpTitle, style: AppTextStyles.helpFooterText),
        const SizedBox(height: 2),
        GestureDetector(
          onTap: onContactTap,
          child: Text(l10n.contactSupportLink, style: AppTextStyles.helpFooterLink),
        ),
      ],
    );
  }
}
