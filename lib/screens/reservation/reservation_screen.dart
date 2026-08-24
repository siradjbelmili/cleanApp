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
import '../../widgets/reservation/service_options_section.dart';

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
  final _bacheCapacityController = TextEditingController();

  TankType _tankType = TankType.citerne;
  TankOrientation _orientation = TankOrientation.verticale;
  String _capacity = '500 - 1 000 L';
  Set<ServiceKind> _selectedServices = {ServiceKind.nettoyage};
  FilterType? _selectedFilterType;

  List<ServiceOption> _serviceOptions(AppLocalizations l10n) {
    final common = ServiceOption(
      kind: ServiceKind.nettoyage,
      title: l10n.cleaningService,
      subtitle: l10n.cleaningServiceSubtitle,
      icon: Icons.auto_awesome_outlined,
    );
    final options = [
      common,
      ServiceOption(
        kind: ServiceKind.installationFiltre,
        title: l10n.filterService,
        subtitle: l10n.filterServiceSubtitle,
        icon: Icons.filter_alt_outlined,
        isExpandable: true,
      ),
      ServiceOption(
        kind: ServiceKind.maintenancePompe,
        title: l10n.pumpService,
        subtitle: l10n.pumpServiceSubtitle,
        icon: Icons.build_outlined,
      ),
    ];
    if (_tankType == TankType.bacheAEau) {
      options.addAll([
        ServiceOption(
          kind: ServiceKind.peinture,
          title: l10n.paintingService,
          subtitle: l10n.paintingServiceSubtitle,
          icon: Icons.format_paint_outlined,
        ),
        ServiceOption(
          kind: ServiceKind.installationTampon,
          title: l10n.tamponService,
          subtitle: l10n.tamponServiceSubtitle,
          icon: Icons.build_outlined,
        ),
      ]);
    }
    return options;
  }

  @override
  void dispose() {
    _addressController.dispose();
    _notesController.dispose();
    _bacheCapacityController.dispose();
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
                                setState(() {
                                  _tankType = TankType.values[index];
                                  _selectedServices = {ServiceKind.nettoyage};
                                  _selectedFilterType = null;
                                });
                              },
                            ),
                          ),
                          const SizedBox(height: AppSpacing.section),

                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 240),
                            reverseDuration: const Duration(milliseconds: 180),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, animation) {
                              return FadeTransition(
                                opacity: animation,
                                child: SizeTransition(
                                  sizeFactor: animation,
                                  alignment: Alignment.topCenter,
                                  child: child,
                                ),
                              );
                            },
                            child: _tankType == TankType.citerne
                                ? Column(
                                    key: const ValueKey(TankType.citerne),
                                    children: [
                                      FormSection(
                                        label: l10n.orientationLabel,
                                        child: OrientationSelector(
                                          selected: _orientation,
                                          onChanged: (value) => setState(
                                            () => _orientation = value,
                                          ),
                                          verticaleLabel:
                                              l10n.orientationVerticale,
                                          horizontaleLabel:
                                              l10n.orientationHorizontale,
                                        ),
                                      ),
                                      const SizedBox(
                                        height: AppSpacing.section,
                                      ),
                                    ],
                                  )
                                : const SizedBox(
                                    key: ValueKey(TankType.bacheAEau),
                                  ),
                          ),

                          FormSection(
                            label: l10n.capacityLabel,
                            child: CapacityDropdownField(
                              selectedLabel: _capacity,
                              isTextField: _tankType == TankType.bacheAEau,
                              controller: _bacheCapacityController,
                              hintText: 'Exemple: 2 000',
                              onSelected: (value) =>
                                  setState(() => _capacity = value),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.section),

                          FormSection(
                            label: l10n.serviceLabel,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              switchInCurve: Curves.easeOutCubic,
                              transitionBuilder: (child, animation) =>
                                  FadeTransition(
                                    opacity: animation,
                                    child: child,
                                  ),
                              child: ServiceOptionsSection(
                                key: ValueKey(_tankType),
                                options: _serviceOptions(l10n),
                                selectedServices: _selectedServices,
                                selectedFilterType: _selectedFilterType,
                                filterTypeLabels: {
                                  FilterType.simple: l10n.simpleFilter,
                                  FilterType.double: l10n.doubleFilter,
                                  FilterType.triple: l10n.tripleFilter,
                                },
                                onServiceChanged: (kind) {
                                  if (kind == ServiceKind.nettoyage) return;
                                  setState(() {
                                    final next = {..._selectedServices};
                                    if (next.contains(kind)) {
                                      next.remove(kind);
                                      if (kind ==
                                          ServiceKind.installationFiltre) {
                                        _selectedFilterType = null;
                                      }
                                    } else {
                                      next.add(kind);
                                      if (kind ==
                                          ServiceKind.installationFiltre) {
                                        _selectedFilterType = FilterType.simple;
                                      }
                                    }
                                    _selectedServices = next;
                                  });
                                },
                                onFilterTypeChanged: (type) =>
                                    setState(() => _selectedFilterType = type),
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
