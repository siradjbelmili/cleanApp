import 'package:flutter/material.dart';
import '../../models/reservation_options.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import 'service_option_card.dart';

class ServiceOptionsSection extends StatelessWidget {
  final List<ServiceOption> options;
  final Set<ServiceKind> selectedServices;
  final FilterType? selectedFilterType;
  final Map<FilterType, String> filterTypeLabels;
  final Widget? paintingDetails;
  final ValueChanged<ServiceKind> onServiceChanged;
  final ValueChanged<FilterType> onFilterTypeChanged;

  const ServiceOptionsSection({
    super.key,
    required this.options,
    required this.selectedServices,
    required this.selectedFilterType,
    required this.filterTypeLabels,
    this.paintingDetails,
    required this.onServiceChanged,
    required this.onFilterTypeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < options.length; index++) ...[
          ServiceOptionCard(
            service: options[index],
            isSelected: selectedServices.contains(options[index].kind),
            onTap: () => onServiceChanged(options[index].kind),
          ),
            if (options[index].kind == ServiceKind.peinture &&
              paintingDetails != null) ...[
            const SizedBox(height: AppSpacing.sm),
            ClipRect(
              child: AnimatedSize(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeInOutCubic,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 190),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => SizeTransition(
                    sizeFactor: animation,
                    alignment: Alignment.topCenter,
                    child: child,
                  ),
                  child: selectedServices.contains(ServiceKind.peinture)
                      ? KeyedSubtree(
                          key: const ValueKey('painting-details-open'),
                          child: paintingDetails!,
                        )
                      : const SizedBox(
                          key: ValueKey('painting-details-closed'),
                        ),
                ),
              ),
            ),
          ],
          if (options[index].isExpandable) ...[
            const SizedBox(height: AppSpacing.sm),
            ClipRect(
              child: AnimatedSize(
                duration: selectedServices.contains(options[index].kind)
                    ? const Duration(milliseconds: 240)
                    : const Duration(milliseconds: 140),
                curve: Curves.easeInOutCubic,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: selectedServices.contains(options[index].kind)
                      ? const Duration(milliseconds: 190)
                      : const Duration(milliseconds: 120),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => SizeTransition(
                    sizeFactor: animation,
                    alignment: Alignment.topCenter,
                    child: child,
                  ),
                  child: selectedServices.contains(options[index].kind)
                      ? _FilterTypeChoices(
                          key: const ValueKey('filter-choices-open'),
                          selected: selectedFilterType,
                          labels: filterTypeLabels,
                          onChanged: onFilterTypeChanged,
                        )
                      : const SizedBox(key: ValueKey('filter-choices-closed')),
                ),
              ),
            ),
          ],
          if (index < options.length - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _FilterTypeChoices extends StatelessWidget {
  final FilterType? selected;
  final Map<FilterType, String> labels;
  final ValueChanged<FilterType> onChanged;

  const _FilterTypeChoices({
    super.key,
    required this.selected,
    required this.labels,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final type in FilterType.values)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _FilterTypeCard(
              label: labels[type]!,
              isSelected: selected == type,
              onTap: () => onChanged(type),
            ),
          ),
      ],
    );
  }
}

class _FilterTypeCard extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterTypeCard({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBg : AppColors.surface,
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
        child: Row(
          children: [
            Icon(
              Icons.filter_alt_outlined,
              size: 18,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(label, style: AppTextStyles.inputText)),
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 18,
              color: isSelected ? AppColors.primary : AppColors.borderMedium,
            ),
          ],
        ),
      ),
    );
  }
}
