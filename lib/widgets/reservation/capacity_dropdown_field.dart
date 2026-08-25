import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../models/reservation_options.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Button styled like a dropdown showing the selected capacity. Tapping
/// it opens a simple bottom sheet with mock capacity options — no
/// backend, just local state.
class CapacityDropdownField extends StatelessWidget {
  final String selectedLabel;
  final bool isTextField;
  final TextEditingController? controller;
  final String? hintText;
  final bool hasError;
  final ValueChanged<String> onSelected;

  const CapacityDropdownField({
    super.key,
    required this.selectedLabel,
    this.isTextField = false,
    this.controller,
    this.hintText,
    this.hasError = false,
    required this.onSelected,
  });

  Future<void> _openPicker(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;

    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.72,
            ),
            child: ListView(
              shrinkWrap: true,
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    l10n.capacityPickerTitle,
                    style: AppTextStyles.formSectionLabel,
                  ),
                ),
                for (final option in CapacityOption.mockOptions)
                  ListTile(
                    title: Text(option.label, style: AppTextStyles.inputText),
                    trailing: option.label == selectedLabel
                        ? const Icon(
                            Icons.check,
                            color: AppColors.primary,
                            size: 18,
                          )
                        : null,
                    onTap: () => Navigator.of(sheetContext).pop(option.label),
                  ),
                const SizedBox(height: AppSpacing.md),
              ],
            ),
          ),
        );
      },
    );

    if (result != null) {
      onSelected(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isTextField) {
      return TextField(
        controller: controller,
        onChanged: onSelected,
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        style: AppTextStyles.inputText,
        keyboardType: TextInputType.text,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppTextStyles.inputPlaceholder,
          suffixText: 'L',
          suffixStyle: AppTextStyles.inputText,
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: AppColors.border, width: 1.5),
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: AppColors.primary, width: 1.5),
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
        ),
      );
    }
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: InkWell(
        onTap: () => _openPicker(context),
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border, width: 1.5),
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(selectedLabel, style: AppTextStyles.dropdownValue),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
