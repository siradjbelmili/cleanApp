import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// The "Adresse" field: a text input with a pin icon, plus an outlined
/// "Utiliser ma position actuelle" button underneath.
class AddressField extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback? onUseCurrentLocation;
  final bool hasError;

  const AddressField({
    super.key,
    required this.controller,
    this.onUseCurrentLocation,
    this.hasError = false,
  });

  @override
  State<AddressField> createState() => _AddressFieldState();
}

class _AddressFieldState extends State<AddressField> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    setState(() {});
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(
              color: widget.hasError
                  ? AppColors.statusCancelled
                  : _focusNode.hasFocus
                      ? AppColors.primary
                      : AppColors.border,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focusNode,
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  style: AppTextStyles.inputText,
                  decoration: InputDecoration(
                    hintText: l10n.addressPlaceholder,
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
        const SizedBox(height: AppSpacing.sm),
        Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          child: InkWell(
            onTap: widget.onUseCurrentLocation,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.primary, width: 1.5),
                borderRadius: BorderRadius.circular(AppRadii.lg),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.near_me_outlined,
                    size: 13,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    l10n.useCurrentLocation,
                    style: AppTextStyles.outlineButtonLabel,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
