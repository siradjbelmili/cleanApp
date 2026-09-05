import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

enum CancelReservationReason { wrong, noNeed, otherProvider, other }

/// Frontend-only cancel confirmation sheet. Confirming does not call an
/// API; the caller decides what to do with the selected reason.
Future<CancelReservationReason?> showCancelReservationSheet(
  BuildContext context,
) {
  return showModalBottomSheet<CancelReservationReason>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
    ),
    builder: (context) => const CancelReservationSheet(),
  );
}

class CancelReservationSheet extends StatefulWidget {
  const CancelReservationSheet({super.key});

  @override
  State<CancelReservationSheet> createState() => _CancelReservationSheetState();
}

class _CancelReservationSheetState extends State<CancelReservationSheet> {
  CancelReservationReason? _reason;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.lg,
          AppSpacing.xl,
          AppSpacing.lg + bottomInset,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.cancelReservationTitle,
                style: AppTextStyles.welcomeHeading.copyWith(fontSize: 18),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.cancelReservationBody,
                style: AppTextStyles.authSubtitle,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.cancelReservationWhy,
                style: AppTextStyles.formSectionLabel,
              ),
              const SizedBox(height: AppSpacing.sm),
              _ReasonTile(
                label: l10n.cancelReasonWrong,
                value: CancelReservationReason.wrong,
                groupValue: _reason,
                onChanged: (value) => setState(() => _reason = value),
              ),
              _ReasonTile(
                label: l10n.cancelReasonNoNeed,
                value: CancelReservationReason.noNeed,
                groupValue: _reason,
                onChanged: (value) => setState(() => _reason = value),
              ),
              _ReasonTile(
                label: l10n.cancelReasonOtherProvider,
                value: CancelReservationReason.otherProvider,
                groupValue: _reason,
                onChanged: (value) => setState(() => _reason = value),
              ),
              _ReasonTile(
                label: l10n.cancelReasonOther,
                value: CancelReservationReason.other,
                groupValue: _reason,
                onChanged: (value) => setState(() => _reason = value),
              ),
              const SizedBox(height: AppSpacing.lg),
              Material(
                color: _reason == null
                    ? AppColors.surfaceMuted
                    : AppColors.statusCancelled,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                child: InkWell(
                  key: const ValueKey('confirm-cancellation-button'),
                  onTap: _reason == null
                      ? null
                      : () => Navigator.of(context).pop(_reason),
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                  child: SizedBox(
                    height: 52,
                    child: Center(
                      child: Text(
                        l10n.cancelConfirm,
                        style: AppTextStyles.continueButtonLabel.copyWith(
                          color: _reason == null
                              ? AppColors.textSecondary
                              : AppColors.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                child: InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                      border: Border.all(color: AppColors.border, width: 1.5),
                    ),
                    child: Center(
                      child: Text(
                        l10n.cancelBack,
                        style: AppTextStyles.ctaButton,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReasonTile extends StatelessWidget {
  final String label;
  final CancelReservationReason value;
  final CancelReservationReason? groupValue;
  final ValueChanged<CancelReservationReason> onChanged;

  const _ReasonTile({
    required this.label,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(value),
      borderRadius: BorderRadius.circular(AppRadii.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Radio<CancelReservationReason>(
              value: value,
              groupValue: groupValue,
              onChanged: (selected) {
                if (selected != null) onChanged(selected);
              },
              activeColor: AppColors.primary,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            Expanded(
              child: Text(label, style: AppTextStyles.inputText),
            ),
          ],
        ),
      ),
    );
  }
}
