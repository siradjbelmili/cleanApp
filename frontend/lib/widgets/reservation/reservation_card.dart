import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/reservation.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/reservation_formatters.dart';
import 'reservation_status_badge.dart';

/// A single reservation card on the "Mes réservations" screen.
///
/// The information shown depends on the reservation status:
/// * EN RECHERCHE — service, reservoir, capacity, location. No date/time.
/// * CONFIRMÉE  — adds the scheduled cleaning date/time and worker.
/// * TERMINÉE   — adds the actual completion date and worker.
/// * ANNULÉE    — service, reservoir, capacity, location. No date/time.
///
/// Tapping the card is a hook for future detail navigation.
class ReservationCard extends StatelessWidget {
  final Reservation reservation;
  final String statusLabel;

  /// Localized label shown above the date, e.g. "Nettoyage prévu" /
  /// "Nettoyé le". Null when no date is shown.
  final String? dateLabel;

  /// The date string to display (already formatted). Null when none.
  final String? dateValue;

  /// The time string to display next to the date. Null when none.
  final String? timeValue;

  final VoidCallback? onTap;

  const ReservationCard({
    super.key,
    required this.reservation,
    required this.statusLabel,
    this.dateLabel,
    this.dateValue,
    this.timeValue,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final title = reservationCardTitle(l10n, reservation);
    final hasWorker =
        reservation.worker != null && reservation.worker!.isNotEmpty;
    final showDate = dateValue != null && dateValue!.isNotEmpty;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: AppColors.border, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: AppColors.cardShadow,
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(height: 2, color: reservation.status.color),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ReservationStatusBadge(
                          status: reservation.status,
                          label: statusLabel,
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      title,
                      style: AppTextStyles.cardTitle,
                    ),
                    const SizedBox(height: AppSpacing.grouped),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        _TagChip(label: reservation.reservoirType),
                        _TagChip(label: reservation.capacity),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.grouped),
                    Divider(height: 1, color: AppColors.border),
                    const SizedBox(height: AppSpacing.md),
                    _MetaItem(
                      icon: Icons.location_on_outlined,
                      label: reservation.location,
                    ),
                    if (showDate) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _ScheduledDate(
                        dateLabel: dateLabel,
                        dateValue: dateValue!,
                        timeValue: timeValue,
                      ),
                    ],
                    if (hasWorker) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _MetaItem(
                        icon: Icons.person_outline_rounded,
                        label: reservation.worker!,
                        style: AppTextStyles.metaTextDark,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScheduledDate extends StatelessWidget {
  /// Optional label line above the value (e.g. "Nettoyé le"). Null when
  /// the value is a self-contained sentence (e.g. "Prévu le … à …").
  final String? dateLabel;
  final String dateValue;
  final String? timeValue;

  const _ScheduledDate({
    this.dateLabel,
    required this.dateValue,
    this.timeValue,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            Icons.event_outlined,
            size: 13,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (dateLabel != null) ...[
                Text(dateLabel!, style: AppTextStyles.helperHint),
                const SizedBox(height: 1),
              ],
              Text(
                timeValue == null ? dateValue : '$dateValue  •  $timeValue',
                style: AppTextStyles.metaTextDark,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;

  const _TagChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(label, style: AppTextStyles.chipText),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final TextStyle? style;

  const _MetaItem({required this.icon, required this.label, this.style});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            style: style ?? AppTextStyles.metaTextMuted,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
