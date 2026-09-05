import 'package:flutter/material.dart';

import '../../models/reservation.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// A single selectable filter chip.
class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: Material(
        color: isSelected ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.border,
                width: 1.5,
              ),
            ),
            child: Text(
              label,
              style: isSelected
                  ? AppTextStyles.chipText.copyWith(color: AppColors.onPrimary)
                  : AppTextStyles.chipText,
            ),
          ),
        ),
      ),
    );
  }
}

/// Horizontal, scrollable row of reservation filter chips.
class ReservationFilterBar extends StatelessWidget {
  /// Map of each filterable status to its localized label. `null` stands for
  /// the "all" filter.
  final Map<ReservationStatus?, String> filters;
  final ReservationStatus? selected;
  final ValueChanged<ReservationStatus?> onChanged;

  const ReservationFilterBar({
    super.key,
    required this.filters,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: filters.entries
            .map(
              (entry) => _FilterChip(
                label: entry.value,
                isSelected: entry.key == selected,
                onTap: () => onChanged(entry.key),
              ),
            )
            .toList(),
      ),
    );
  }
}
