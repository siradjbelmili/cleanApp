import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../l10n/app_localizations.dart';
import '../../models/reservation_options.dart';
import '../../models/reservation_pricing.dart';
import '../../models/selected_location.dart';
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
import 'location_picker_screen.dart';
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
  SelectedLocation? _selectedLocation;
  bool _showValidationWarnings = false;
  bool _showPaintMeasurementWarnings = false;
  bool _paintMeasurementsConfirmed = false;

  /// Local copies of the user-selected reservation photos. These are
  /// forwarded to the summary screen which uploads them to the backend
  /// and includes the returned storage keys in `POST /reservations`.
  /// Pure UI state: no network calls happen here.
  final List<File> _selectedPhotos = [];
  final ImagePicker _imagePicker = ImagePicker();

  static const int _maxReservationPhotos = 5;
  static const int _minReservationPhotos = 2;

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
    paintLength: _paintMeasurementsConfirmed
        ? _paintLengthController.text
        : null,
    paintWidth: _paintMeasurementsConfirmed ? _paintWidthController.text : null,
    paintHeight: _paintMeasurementsConfirmed
        ? _paintHeightController.text
        : null,
  );

  List<String> _missingFields(AppLocalizations l10n) {
    final missing = <String>[];

    if (_selectedLocation == null) {
      missing.add(l10n.reservationErrorAddressRequired);
    }

    if (_tankType == TankType.bacheAEau &&
        _bacheCapacityController.text.trim().isEmpty) {
      missing.add(l10n.reservationErrorCapacityRequired);
    }

    if (_selectedServices.isEmpty) {
      missing.add(l10n.reservationErrorServiceRequired);
    }

    if (_selectedServices.contains(ServiceKind.installationFiltre) &&
        _selectedFilterType == null) {
      missing.add(l10n.reservationErrorFilterTypeRequired);
    }

    if (_selectedServices.contains(ServiceKind.peinture) &&
        (!_paintMeasurementsConfirmed ||
            _paintLengthController.text.trim().isEmpty ||
            _paintWidthController.text.trim().isEmpty ||
            _paintHeightController.text.trim().isEmpty)) {
      missing.add(l10n.reservationErrorPaintDimensions);
    }

    if (_selectedPhotos.length < _minReservationPhotos) {
      missing.add(l10n.reservationErrorPhotosMinimum(_minReservationPhotos));
    }

    return missing;
  }

  bool _hasMissingFields(AppLocalizations l10n) =>
      _missingFields(l10n).isNotEmpty;

  void _confirmPaintMeasurements() {
    final hasAllMeasurements =
        _paintLengthController.text.trim().isNotEmpty &&
        _paintWidthController.text.trim().isNotEmpty &&
        _paintHeightController.text.trim().isNotEmpty;

    FocusScope.of(context).unfocus();
    setState(() {
      _paintMeasurementsConfirmed = hasAllMeasurements;
      _showPaintMeasurementWarnings = !hasAllMeasurements;
    });
  }

  void _onPaintMeasurementChanged() {
    if (_paintMeasurementsConfirmed) {
      setState(() => _paintMeasurementsConfirmed = false);
    }
  }

  Widget _paintingDetails() {
    final l10n = AppLocalizations.of(context)!;
    final hasMissingMeasurement =
        (_showValidationWarnings || _showPaintMeasurementWarnings) &&
        (!_paintMeasurementsConfirmed ||
            _paintLengthController.text.trim().isEmpty ||
            _paintWidthController.text.trim().isEmpty ||
            _paintHeightController.text.trim().isEmpty);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(
          color: hasMissingMeasurement
              ? AppColors.statusCancelled
              : AppColors.border,
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(AppRadii.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.reservationPaintSectionTitle,
            style: AppTextStyles.formSectionLabel,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _MeasurementInput(
                  controller: _paintLengthController,
                  label: l10n.reservationLengthLabel,
                  hasError:
                      (_showValidationWarnings ||
                          _showPaintMeasurementWarnings) &&
                      _paintLengthController.text.trim().isEmpty,
                  onChanged: _onPaintMeasurementChanged,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MeasurementInput(
                  controller: _paintWidthController,
                  label: l10n.reservationWidthLabel,
                  hasError:
                      (_showValidationWarnings ||
                          _showPaintMeasurementWarnings) &&
                      _paintWidthController.text.trim().isEmpty,
                  onChanged: _onPaintMeasurementChanged,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MeasurementInput(
                  controller: _paintHeightController,
                  label: l10n.reservationHeightLabel,
                  hasError:
                      (_showValidationWarnings ||
                          _showPaintMeasurementWarnings) &&
                      _paintHeightController.text.trim().isEmpty,
                  onChanged: _onPaintMeasurementChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: _confirmPaintMeasurements,
              icon: Icon(
                _paintMeasurementsConfirmed ? Icons.check_circle : Icons.check,
                size: 16,
              ),
              label: Text(
                _paintMeasurementsConfirmed
                    ? l10n.reservationMeasurementConfirmed
                    : l10n.reservationMeasurementConfirm,
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _paintMeasurementsConfirmed
                    ? AppColors.statusConfirmed
                    : AppColors.primary,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openLocationPicker() async {
    final location = await Navigator.of(context).push<SelectedLocation>(
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(
          initialLocation: _selectedLocation,
        ),
      ),
    );

    if (location != null && mounted) {
      setState(() {
        _selectedLocation = location;
        _addressController.text = location.address;
        _showValidationWarnings = false;
      });
    }
  }

  Future<void> _pickPhotos() async {
    final remaining = _maxReservationPhotos - _selectedPhotos.length;
    if (remaining <= 0) return;

    final picked = await _imagePicker.pickMultiImage(
      imageQuality: 85,
      maxWidth: 1920,
      maxHeight: 1920,
    );
    if (picked.isEmpty || !mounted) return;

    setState(() {
      for (final xfile in picked) {
        if (_selectedPhotos.length >= _maxReservationPhotos) break;
        _selectedPhotos.add(File(xfile.path));
      }
    });
  }

  void _removePhotoAt(int index) {
    if (index < 0 || index >= _selectedPhotos.length) return;
    setState(() => _selectedPhotos.removeAt(index));
  }

  bool _isLeaveDialogOpen = false;

  void _onContinue() {
    final l10n = AppLocalizations.of(context)!;
    if (_hasMissingFields(l10n)) {
      setState(() => _showValidationWarnings = true);
      return;
    }

    final paintLength = double.tryParse(_paintLengthController.text.trim());
    final paintWidth = double.tryParse(_paintWidthController.text.trim());
    final paintHeight = double.tryParse(_paintHeightController.text.trim());

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ReservationSummaryScreen(
          location: _selectedLocation!,
          tankType: _tankType,
          orientation: _orientation,
          capacity: _tankType == TankType.bacheAEau
              ? _bacheCapacityController.text
              : _capacity,
          selectedServices: _selectedServices,
          additionalInfo: _notesController.text,
          filterType: _selectedFilterType,
          paintLength: paintLength,
          paintWidth: paintWidth,
          paintHeight: paintHeight,
          totalPrice: _estimatedPrice,
          selectedPhotos: List.of(_selectedPhotos),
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
                              onTap: _openLocationPicker,
                              hasError:
                                  _showValidationWarnings &&
                                  _selectedLocation == null,
                            ),
                          ),
                          if (_showValidationWarnings &&
                              _selectedLocation == null)
                            Padding(
                              padding: const EdgeInsets.only(
                                top: AppSpacing.sm,
                              ),
                              child: Text(
                                l10n.reservationErrorAddressRequired,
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
                              hintText: l10n.reservationCapacityHint,
                              hasError:
                                  _showValidationWarnings &&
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
                              padding: const EdgeInsets.only(
                                top: AppSpacing.sm,
                              ),
                              child: Text(
                                l10n.reservationErrorCapacityRequired,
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
                                paintingDetails: _paintingDetails(),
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
                                      if (kind == ServiceKind.peinture) {
                                        _paintMeasurementsConfirmed = false;
                                      }
                                      if (kind ==
                                          ServiceKind.installationFiltre) {
                                        _selectedFilterType = null;
                                      }
                                    } else {
                                      next.add(kind);
                                      if (kind == ServiceKind.peinture) {
                                        _paintMeasurementsConfirmed = false;
                                      }
                                      if (kind ==
                                          ServiceKind.installationFiltre) {
                                        _selectedFilterType = FilterType.simple;
                                      }
                                    }
                                    _selectedServices = next;
                                    _showValidationWarnings = false;
                                  });
                                },
                                onFilterTypeChanged: (type) => setState(() {
                                  _selectedFilterType = type;
                                  _showValidationWarnings = false;
                                }),
                              ),
                            ),
                          ),
                          if (_showValidationWarnings &&
                              (_selectedServices.isEmpty ||
                                  (_selectedServices.contains(
                                        ServiceKind.installationFiltre,
                                      ) &&
                                      _selectedFilterType == null)))
                            Padding(
                              padding: const EdgeInsets.only(
                                top: AppSpacing.sm,
                              ),
                              child: Text(
                                _selectedServices.isEmpty
                                    ? l10n.reservationErrorSelectService
                                    : l10n.reservationErrorFilterTypeRequired,
                                style: AppTextStyles.sectionHelperText.copyWith(
                                  color: AppColors.statusCancelled,
                                ),
                              ),
                            ),
                          if (_showValidationWarnings &&
                              _selectedServices.contains(
                                ServiceKind.peinture,
                              ) &&
                              (!_paintMeasurementsConfirmed ||
                                  _paintLengthController.text.trim().isEmpty ||
                                  _paintWidthController.text.trim().isEmpty ||
                                  _paintHeightController.text.trim().isEmpty))
                            Padding(
                              padding: const EdgeInsets.only(
                                top: AppSpacing.sm,
                              ),
                              child: Text(
                                l10n.reservationErrorPaintDimensions,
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
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.info_outline,
                                        size: 14,
                                        color: AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          l10n.reservationErrorPhotosMinimum(
                                            _minReservationPhotos,
                                          ),
                                          style: AppTextStyles.sectionHelperText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                PhotoUploadBox(
                                  photos: _selectedPhotos,
                                  maxPhotos: _maxReservationPhotos,
                                  onAddPhotos: _pickPhotos,
                                  onRemovePhoto: _removePhotoAt,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        l10n.reservationPhotosCount(
                                          _selectedPhotos.length,
                                          _maxReservationPhotos,
                                        ),
                                        style: AppTextStyles.uploadHint,
                                      ),
                                    ),
                                    if (_selectedPhotos.length <
                                        _minReservationPhotos)
                                      Text(
                                        l10n.reservationPhotosMissing(
                                          _minReservationPhotos -
                                              _selectedPhotos.length,
                                        ),
                                        style: AppTextStyles.uploadHint
                                            .copyWith(
                                          color: AppColors.statusCancelled,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                                if (_showValidationWarnings &&
                                    _selectedPhotos.length <
                                        _minReservationPhotos)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      top: AppSpacing.sm,
                                    ),
                                    child: Text(
                                      l10n.reservationErrorPhotosMinimum(
                                        _minReservationPhotos,
                                      ),
                                      style:
                                          AppTextStyles.sectionHelperText.copyWith(
                                        color: AppColors.statusCancelled,
                                      ),
                                    ),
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
                    if (_showValidationWarnings &&
                        _hasMissingFields(l10n))
                      Container(
                        margin: const EdgeInsets.only(bottom: AppSpacing.md),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.statusCancelled.withValues(
                            alpha: 0.08,
                          ),
                          borderRadius: BorderRadius.circular(AppRadii.lg),
                          border: Border.all(
                            color: AppColors.statusCancelled,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          l10n.reservationMissingFieldsSummary(
                            _missingFields(l10n).join(', '),
                          ),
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

class _MeasurementInput extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final bool hasError;
  final VoidCallback onChanged;

  const _MeasurementInput({
    required this.controller,
    required this.label,
    required this.hasError,
    required this.onChanged,
  });

  @override
  State<_MeasurementInput> createState() => _MeasurementInputState();
}

class _MeasurementInputState extends State<_MeasurementInput> {
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()..addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChanged)
      ..dispose();
    super.dispose();
  }

  void _onFocusChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      focusNode: _focusNode,
      onChanged: (_) => widget.onChanged(),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: AppTextStyles.inputText,
      decoration: InputDecoration(
        hintText: widget.label,
        hintStyle: AppTextStyles.inputPlaceholder,
        suffixText: _focusNode.hasFocus ? 'm' : null,
        suffixStyle: AppTextStyles.inputText,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          borderSide: BorderSide(
            color: widget.hasError
                ? AppColors.statusCancelled
                : AppColors.border,
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          borderSide: BorderSide(
            color: widget.hasError
                ? AppColors.statusCancelled
                : AppColors.primary,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}
