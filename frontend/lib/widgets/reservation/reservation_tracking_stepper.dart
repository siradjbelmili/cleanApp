import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/reservation.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

enum ReservationTrackingStep {
  requestSent,
  searchingProvider,
  providerAssigned,
  appointmentConfirmed,
  serviceCompleted,
}

/// Vertical tracking timeline for a reservation.
class ReservationTrackingStepper extends StatelessWidget {
  final ReservationStatus status;

  const ReservationTrackingStepper({super.key, required this.status});

  static List<ReservationTrackingStep> get steps =>
      ReservationTrackingStep.values;

  /// Index of the in-progress step, or `steps.length` when everything is
  /// done, or `-1` when cancelled (no in-progress marker).
  static int activeIndexFor(ReservationStatus status) {
    return switch (status) {
      ReservationStatus.searching => 1,
      ReservationStatus.confirmed => 2,
      ReservationStatus.completed => steps.length,
      ReservationStatus.cancelled => -1,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final activeIndex = activeIndexFor(status);

    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          _TrackingStepRow(
            title: _label(l10n, steps[i]),
            hint: steps[i] == ReservationTrackingStep.searchingProvider &&
                    status == ReservationStatus.searching
                ? l10n.reservationTrackingSearchingHint
                : null,
            isLast: i == steps.length - 1,
            isComplete: status == ReservationStatus.completed ||
                (activeIndex >= 0 && i < activeIndex),
            isCurrent: i == activeIndex,
            inProgressLabel: l10n.reservationTrackingInProgress,
          ),
      ],
    );
  }

  String _label(AppLocalizations l10n, ReservationTrackingStep step) {
    return switch (step) {
      ReservationTrackingStep.requestSent => l10n.reservationTrackingRequestSent,
      ReservationTrackingStep.searchingProvider =>
        l10n.reservationTrackingSearching,
      ReservationTrackingStep.providerAssigned =>
        l10n.reservationTrackingProviderAssigned,
      ReservationTrackingStep.appointmentConfirmed =>
        l10n.reservationTrackingAppointmentConfirmed,
      ReservationTrackingStep.serviceCompleted =>
        l10n.reservationTrackingServiceDone,
    };
  }
}

class _TrackingStepRow extends StatelessWidget {
  final String title;
  final String? hint;
  final bool isLast;
  final bool isComplete;
  final bool isCurrent;
  final String inProgressLabel;

  const _TrackingStepRow({
    required this.title,
    required this.hint,
    required this.isLast,
    required this.isComplete,
    required this.isCurrent,
    required this.inProgressLabel,
  });

  @override
  Widget build(BuildContext context) {
    final circleColor = isComplete
        ? AppColors.primary
        : isCurrent
            ? AppColors.statusSearching
            : AppColors.borderMedium;
    final lineColor = isComplete ? AppColors.primary : AppColors.border;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                _StepDot(
                  color: circleColor,
                  isComplete: isComplete,
                  isCurrent: isCurrent,
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: lineColor,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.formSectionLabel.copyWith(
                          color: isComplete || isCurrent
                              ? AppColors.textPrimary
                              : AppColors.textPlaceholder,
                        ),
                      ),
                      if (isCurrent)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.statusSearchingBg,
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                          child: Text(
                            inProgressLabel,
                            style: AppTextStyles.badgeText.copyWith(
                              color: AppColors.statusSearching,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (hint != null) ...[
                    const SizedBox(height: 4),
                    Text(hint!, style: AppTextStyles.sectionHelperText),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  final Color color;
  final bool isComplete;
  final bool isCurrent;

  const _StepDot({
    required this.color,
    required this.isComplete,
    required this.isCurrent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: isComplete || isCurrent ? color : AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
      child: isComplete
          ? const Icon(Icons.check_rounded, size: 14, color: AppColors.onPrimary)
          : isCurrent
              ? Center(
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.onPrimary,
                      shape: BoxShape.circle,
                    ),
                  ),
                )
              : null,
    );
  }
}
