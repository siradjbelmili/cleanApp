import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../models/reservation_options.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_header.dart';
import '../../widgets/reservation/additional_info_field.dart';
import '../../widgets/reservation/address_field.dart';
import '../../widgets/reservation/capacity_dropdown_field.dart';
import '../../widgets/reservation/form_section.dart';
import '../../widgets/reservation/orientation_selector.dart';
import '../../widgets/reservation/photo_upload_box.dart';
import '../../widgets/reservation/reservation_bottom_bar.dart';
import '../../widgets/reservation/segmented_toggle.dart';
import '../../widgets/reservation/service_option_card.dart';

/// The Reservation form screen ("Réserver un nettoyage").
///
/// Like HomeScreen, this only lays widgets out and holds local UI state
/// (selected tank type/orientation/capacity/service, text controllers).
/// Nothing here talks to a backend yet — submitting is a TODO hook.
class ReservationScreen extends StatefulWidget {
  const ReservationScreen({super.key});

  @override
  State<ReservationScreen> createState() => _ReservationScreenState();
}

class _ReservationScreenState extends State<ReservationScreen> {
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  TankType _tankType = TankType.citerne;
  TankOrientation _orientation = TankOrientation.verticale;
  String _capacity = '2 000 L';
  int _selectedServiceIndex =
      0; // "Nettoyage et désinfection" pre-selected, matching Figma

  @override
  void dispose() {
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _useCurrentLocation() {
    // TODO: hook up device geolocation + reverse geocoding later.
  }

  bool _isLeaveDialogOpen = false;

  void _onContinue() {
    // TODO: validate fields and navigate to the Récapitulatif screen
    // once it's built.
  }

  Future<void> _confirmLeave() async {
    if (_isLeaveDialogOpen) return;
    _isLeaveDialogOpen = true;

    final l10n = AppLocalizations.of(context)!;
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
          title: Text(
            l10n.leaveReservationTitle,
            style: AppTextStyles.formSectionLabel,
          ),
          content: Text(
            l10n.leaveReservationMessage,
            style: AppTextStyles.sectionHelperText,
          ),
          actionsPadding: EdgeInsets.zero,
          actions: [
            SizedBox(
              width: double.infinity,
              child: Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        l10n.stayOnReservation,
                        style: AppTextStyles.segmentInactive,
                      ),
                    ),
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        l10n.leaveReservation,
                        style: AppTextStyles.ctaButton,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );

    _isLeaveDialogOpen = false;
    if (shouldLeave == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppHeader(
          title: l10n.reservationTitle,
          onBackTap: _confirmLeave,
        ),
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(top: AppSpacing.section),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FormSection(
                            label: l10n.addressLabel,
                            child: AddressField(
                              controller: _addressController,
                              onUseCurrentLocation: _useCurrentLocation,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.section),

                          FormSection(
                            label: l10n.tankTypeLabel,
                            child: SegmentedToggle(
                              options: [
                                l10n.tankTypeCiterne,
                                l10n.tankTypeBacheAEau,
                              ],
                              selectedIndex: _tankType.index,
                              onChanged: (index) {
                                setState(
                                  () => _tankType = TankType.values[index],
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: AppSpacing.section),

                          FormSection(
                            label: l10n.orientationLabel,
                            child: OrientationSelector(
                              selected: _orientation,
                              onChanged: (value) =>
                                  setState(() => _orientation = value),
                              verticaleLabel: l10n.orientationVerticale,
                              horizontaleLabel: l10n.orientationHorizontale,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.section),

                          FormSection(
                            label: l10n.capacityLabel,
                            child: CapacityDropdownField(
                              selectedLabel: _capacity,
                              onSelected: (value) =>
                                  setState(() => _capacity = value),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.section),

                          FormSection(
                            label: l10n.serviceLabel,
                            child: Column(
                              children: List.generate(
                                ServiceOption.mockOptions.length,
                                (index) {
                                  final service =
                                      ServiceOption.mockOptions[index];
                                  return Padding(
                                    padding: EdgeInsets.only(
                                      bottom:
                                          index ==
                                              ServiceOption.mockOptions.length -
                                                  1
                                          ? 0
                                          : AppSpacing.sm,
                                    ),
                                    child: ServiceOptionCard(
                                      service: service,
                                      isSelected:
                                          index == _selectedServiceIndex,
                                      onTap: () => setState(
                                        () => _selectedServiceIndex = index,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.section),

                          FormSection(
                            label: l10n.photosLabel,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.md,
                                  ),
                                  child: Text(
                                    l10n.photosHelper,
                                    style: AppTextStyles.sectionHelperText,
                                  ),
                                ),
                                PhotoUploadBox(
                                  onTap: () {
                                    // TODO: wire up an image picker package later.
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.section),

                          FormSection(
                            label: l10n.additionalInfoLabel,
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: BorderRadius.circular(
                                  AppRadii.pill,
                                ),
                              ),
                              child: Text(
                                l10n.optionalBadge,
                                style: AppTextStyles.optionalBadge,
                              ),
                            ),
                            child: AdditionalInfoField(
                              controller: _notesController,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.section),
                    ReservationBottomBar(
                      priceValue: '2 500',
                      priceCurrency: 'DA',
                      onContinue: _onContinue,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
