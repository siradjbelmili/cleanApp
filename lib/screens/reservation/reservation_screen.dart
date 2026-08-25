import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../l10n/app_localizations.dart';
import '../../models/reservation_options.dart';
import '../../models/reservation_pricing.dart';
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
import 'reservation_summary_screen.dart';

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
  final _paintLengthController = TextEditingController();
  final _paintWidthController = TextEditingController();
  final _paintHeightController = TextEditingController();

  TankType _tankType = TankType.citerne;
  TankOrientation _orientation = TankOrientation.verticale;
  String _capacity = '1500 - 5000 L';
  Set<ServiceKind> _selectedServices = {ServiceKind.nettoyage};
  FilterType? _selectedFilterType;
  bool _showValidationWarnings = false;
  final List<XFile> _selectedPhotos = [];

  Future<void> _pickPhotos() async {
    final picker = ImagePicker();
    final images = await picker.pickMultiImage();

    if (!mounted || images.isEmpty) return;

    setState(() {
      _selectedPhotos
        ..clear()
        ..addAll(images);
      _showValidationWarnings = false;
    });
  }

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
          kind: ServiceKind.installationTampon,
          title: l10n.tamponService,
          subtitle: l10n.tamponServiceSubtitle,
          icon: Icons.build_outlined,
        ),
        ServiceOption(
          kind: ServiceKind.peinture,
          title: l10n.paintingService,
          subtitle: l10n.paintingServiceSubtitle,
          icon: Icons.format_paint_outlined,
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
    _paintLengthController.dispose();
    _paintWidthController.dispose();
    _paintHeightController.dispose();
    super.dispose();
  }

  int get _estimatedPrice => ReservationPricing.calculateTotal(
        tankType: _tankType,
        capacity: _tankType == TankType.bacheAEau
            ? _bacheCapacityController.text
            : _capacity,
        selectedServices: _selectedServices,
        selectedFilterType: _selectedFilterType,
        paintLength: _paintLengthController.text,
        paintWidth: _paintWidthController.text,
        paintHeight: _paintHeightController.text,
      );

  List<String> get _missingFields {
    final missing = <String>[];

    if (_addressController.text.trim().isEmpty) {
      missing.add('Adresse requise');
    }

    if (_tankType == TankType.bacheAEau &&
        _bacheCapacityController.text.trim().isEmpty) {
      missing.add('Capacité requise');
    }

    if (_selectedServices.isEmpty) {
      missing.add('Service requis');
    }

    if (_selectedServices.contains(ServiceKind.installationFiltre) &&
        _selectedFilterType == null) {
      missing.add('Type de filtre requis');
    }

    if (_selectedServices.contains(ServiceKind.peinture) &&
        (_paintLengthController.text.trim().isEmpty ||
            _paintWidthController.text.trim().isEmpty ||
            _paintHeightController.text.trim().isEmpty)) {
      missing.add('Dimensions de peinture requises');
    }

    if (_selectedPhotos.isEmpty) {
      missing.add('Photos requises');
    }

    return missing;
  }

  bool get _hasMissingFields => _missingFields.isNotEmpty;

  void _useCurrentLocation() {
    // TODO: hook up device geolocation + reverse geocoding later.
  }

  bool _isLeaveDialogOpen = false;

  void _onContinue() {
    if (_hasMissingFields) {
      setState(() => _showValidationWarnings = true);
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ReservationSummaryScreen(
          address: _addressController.text,
          tankType: _tankType,
          orientation: _orientation,
          capacity: _tankType == TankType.bacheAEau
              ? _bacheCapacityController.text
              : _capacity,
          selectedServices: _selectedServices,
          additionalInfo: _notesController.text,
          totalPrice: _estimatedPrice,
        ),
      ),
    );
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
                              hasError: _showValidationWarnings &&
                                  _addressController.text.trim().isEmpty,
                            ),
                          ),
                          if (_showValidationWarnings &&
                              _addressController.text.trim().isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: AppSpacing.sm),
                              child: Text(
                                'Adresse requise',
                                style: AppTextStyles.sectionHelperText.copyWith(
                                  color: AppColors.statusCancelled,
                                ),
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
                              hasError: _showValidationWarnings &&
                                  _tankType == TankType.bacheAEau &&
                                  _bacheCapacityController.text.trim().isEmpty,
                              onSelected: (value) {
                                setState(() {
                                  _capacity = value;
                                  _showValidationWarnings = false;
                                });
                              },
                            ),
                          ),
                          if (_showValidationWarnings &&
                              _tankType == TankType.bacheAEau &&
                              _bacheCapacityController.text.trim().isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: AppSpacing.sm),
                              child: Text(
                                'Capacité requise',
                                style: AppTextStyles.sectionHelperText.copyWith(
                                  color: AppColors.statusCancelled,
                                ),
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
                                    _showValidationWarnings = false;
                                  });
                                },
                                onFilterTypeChanged: (type) =>
                                    setState(() {
                                      _selectedFilterType = type;
                                      _showValidationWarnings = false;
                                    }),
                              ),
                            ),
                          ),
                          if (_showValidationWarnings &&
                              (_selectedServices.isEmpty ||
                                  (_selectedServices.contains(
                                          ServiceKind.installationFiltre) &&
                                      _selectedFilterType == null)))
                            Padding(
                              padding: const EdgeInsets.only(top: AppSpacing.sm),
                              child: Text(
                                _selectedServices.isEmpty
                                    ? 'Sélectionnez au moins un service'
                                    : 'Type de filtre requis',
                                style: AppTextStyles.sectionHelperText.copyWith(
                                  color: AppColors.statusCancelled,
                                ),
                              ),
                            ),
                          if (_selectedServices.contains(ServiceKind.peinture))
                            Padding(
                              padding: const EdgeInsets.only(top: AppSpacing.md),
                              child: Container(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  border: Border.all(
                                    color: _showValidationWarnings &&
                                            (_paintLengthController.text
                                                        .trim()
                                                        .isEmpty ||
                                                    _paintWidthController.text
                                                        .trim()
                                                        .isEmpty ||
                                                    _paintHeightController.text
                                                        .trim()
                                                        .isEmpty)
                                        ? AppColors.statusCancelled
                                        : AppColors.border,
                                    width: 1.5,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.lg,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      'Dimensions du revêtement',
                                      style: AppTextStyles.formSectionLabel,
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _MeasurementInput(
                                            controller: _paintLengthController,
                                            label: 'Longueur (m)',
                                            hasError: _showValidationWarnings &&
                                                _paintLengthController.text
                                                    .trim()
                                                    .isEmpty,
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Expanded(
                                          child: _MeasurementInput(
                                            controller: _paintWidthController,
                                            label: 'Largeur (m)',
                                            hasError: _showValidationWarnings &&
                                                _paintWidthController.text
                                                    .trim()
                                                    .isEmpty,
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Expanded(
                                          child: _MeasurementInput(
                                            controller: _paintHeightController,
                                            label: 'Hauteur (m)',
                                            hasError: _showValidationWarnings &&
                                                _paintHeightController.text
                                                    .trim()
                                                    .isEmpty,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          if (_showValidationWarnings &&
                              _selectedServices.contains(ServiceKind.peinture) &&
                              (_paintLengthController.text.trim().isEmpty ||
                                  _paintWidthController.text.trim().isEmpty ||
                                  _paintHeightController.text.trim().isEmpty))
                            Padding(
                              padding: const EdgeInsets.only(top: AppSpacing.sm),
                              child: Text(
                                'Dimensions de peinture requises',
                                style: AppTextStyles.sectionHelperText.copyWith(
                                  color: AppColors.statusCancelled,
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
                                  onTap: _pickPhotos,
                                  hasError: _showValidationWarnings &&
                                      _selectedPhotos.isEmpty,
                                  selectedCount: _selectedPhotos.length,
                                ),
                              ],
                            ),
                          ),
                          if (_showValidationWarnings &&
                              _selectedPhotos.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: AppSpacing.sm),
                              child: Text(
                                'Photos requises',
                                style: AppTextStyles.sectionHelperText.copyWith(
                                  color: AppColors.statusCancelled,
                                ),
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
                    if (_showValidationWarnings && _hasMissingFields)
                      Container(
                        margin: const EdgeInsets.only(bottom: AppSpacing.md),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.statusCancelled.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(AppRadii.lg),
                          border: Border.all(
                            color: AppColors.statusCancelled,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          'Champs manquants : ${_missingFields.join(', ')}',
                          style: AppTextStyles.sectionHelperText.copyWith(
                            color: AppColors.statusCancelled,
                          ),
                        ),
                      ),
                    ReservationBottomBar(
                      priceValue: _estimatedPrice.toString().replaceAllMapped(
                        RegExp(r'\B(?=(\d{3})+(?!\d))'),
                        (match) => ' ',
                      ),
                      priceCurrency: 'DA',
                      onContinue: _showValidationWarnings
                          ? () => _onContinue()
                          : _onContinue,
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

class _MeasurementInput extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool hasError;

  const _MeasurementInput({
    required this.controller,
    required this.label,
    required this.hasError,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: (_) => FocusScope.of(context).unfocus(),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: AppTextStyles.inputText,
      decoration: InputDecoration(
        hintText: label,
        hintStyle: AppTextStyles.inputPlaceholder,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          borderSide: BorderSide(
            color: hasError ? AppColors.statusCancelled : AppColors.border,
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          borderSide: BorderSide(
            color: hasError ? AppColors.statusCancelled : AppColors.primary,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}
