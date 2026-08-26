import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

class AddressSearchScreen extends StatefulWidget {
  final String initialAddress;

  const AddressSearchScreen({super.key, this.initialAddress = ''});

  @override
  State<AddressSearchScreen> createState() => _AddressSearchScreenState();
}

class _AddressSearchScreenState extends State<AddressSearchScreen> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  static const _suggestions = [
    '12 Rue Didouche Mourad, Alger',
    'Centre-ville, Constantine',
    'Rue Larbi Ben M’hidi, Oran',
    'Cité El Boustane, Blida',
  ];

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialAddress);
    _focusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  List<String> get _visibleSuggestions {
    final query = _controller.text.trim().toLowerCase();
    if (query.isEmpty) return _suggestions;
    return _suggestions
        .where((suggestion) => suggestion.toLowerCase().contains(query))
        .toList();
  }

  void _selectAddress(String address) {
    Navigator.of(context).pop(address);
  }

  void _useCurrentLocation() {
    // TODO: request GPS permission and reverse-geocode the device position.
    _selectAddress('Ma position actuelle');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
                color: AppColors.textPrimary,
                tooltip: 'Fermer',
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Où se trouve votre réservoir d’eau ?',
              style: AppTextStyles.formSectionLabel.copyWith(fontSize: 16),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _controller,
              focusNode: _focusNode,
              onChanged: (_) => setState(() {}),
              style: AppTextStyles.inputText,
              decoration: InputDecoration(
                hintText: 'Rechercher une adresse',
                hintStyle: AppTextStyles.inputPlaceholder,
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.textSecondary,
                ),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _controller.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                        tooltip: 'Effacer',
                      ),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.lg),
              child: InkWell(
                onTap: _useCurrentLocation,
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
                        size: 15,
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
            const SizedBox(height: AppSpacing.section),
            Text('Suggestions', style: AppTextStyles.formSectionLabel),
            const SizedBox(height: AppSpacing.sm),
            for (final suggestion in _visibleSuggestions)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.location_on_outlined,
                  color: AppColors.textSecondary,
                ),
                title: Text(suggestion, style: AppTextStyles.inputText),
                onTap: () => _selectAddress(suggestion),
              ),
          ],
        ),
      ),
    );
  }
}
