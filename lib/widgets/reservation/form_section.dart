import 'package:flutter/material.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Bold section label (e.g. "Adresse") with its field/content below it.
///
/// Every field group in the Reservation form uses this exact label style
/// and spacing, so it's factored out once instead of repeated 8 times.
class FormSection extends StatelessWidget {
  final String label;
  final Widget child;
  final Widget? trailing;

  const FormSection({
    super.key,
    required this.label,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppTextStyles.formSectionLabel),
            if (trailing != null) trailing!,
          ],
        ),
        const SizedBox(height: AppSpacing.grouped),
        child,
      ],
    );
  }
}
