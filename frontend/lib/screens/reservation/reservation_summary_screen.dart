import 'dart:io';

import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../models/reservation_options.dart';
import '../../models/selected_location.dart';
import '../../services/reservation_api_service.dart';
import '../../services/token_storage.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_header.dart';
import 'booking_confirmation_screen.dart';

/// Summary / recap screen shown after filling the reservation form.
///
/// Receives all form values from [ReservationScreen] and displays them
/// in read-only cards before the user confirms. Navigation: back goes
/// to the form (pop), "Confirmer" uploads any selected photos to the
/// backend and creates the reservation via the API.
class ReservationSummaryScreen extends StatefulWidget {
  final SelectedLocation location;
  final TankType tankType;
  final TankOrientation orientation;
  final String capacity;
  final Set<ServiceKind> selectedServices;
  final FilterType? filterType;
  final double? paintLength;
  final double? paintWidth;
  final double? paintHeight;
  final String additionalInfo;
  final int totalPrice;

  /// Local copies of the user-selected reservation photos. They will be
  /// uploaded to the backend as opaque storage keys before the
  /// reservation is created. The summary screen enforces the same
  /// 2..5 photo range as the form and the backend.
  final List<File> selectedPhotos;

  const ReservationSummaryScreen({
    super.key,
    required this.location,
    required this.tankType,
    required this.orientation,
    required this.capacity,
    required this.selectedServices,
    this.filterType,
    this.paintLength,
    this.paintWidth,
    this.paintHeight,
    required this.additionalInfo,
    required this.totalPrice,
    this.selectedPhotos = const [],
  }) : assert(selectedPhotos.length >= 2 && selectedPhotos.length <= 5,
            'Reservation requires 2..5 photos');

  @override
  State<ReservationSummaryScreen> createState() =>
      _ReservationSummaryScreenState();
}

class _ReservationSummaryScreenState extends State<ReservationSummaryScreen> {
  bool _isSubmitting = false;

  /// Optional human-readable status shown next to the spinner while
  /// the upload + create flow is running. Empty when no status to show.
  String _submittingStatus = '';
  final _reservationApi = ReservationApiService();
  final _tokenStorage = SecureTokenStorage();

  // ── helpers ────────────────────────────────────────────────────────────

  String _tankTypeLabel(AppLocalizations l10n) =>
      widget.tankType == TankType.citerne
          ? l10n.tankTypeCiterne
          : l10n.tankTypeBacheAEau;

  String _orientationLabel(AppLocalizations l10n) =>
      widget.orientation == TankOrientation.verticale
          ? l10n.orientationVerticale
          : l10n.orientationHorizontale;

  String _serviceLabel(ServiceKind kind, AppLocalizations l10n) {
    switch (kind) {
      case ServiceKind.nettoyage:
        return l10n.cleaningService;
      case ServiceKind.installationFiltre:
        return l10n.filterService;
      case ServiceKind.maintenancePompe:
        return l10n.pumpService;
      case ServiceKind.peinture:
        return l10n.paintingService;
      case ServiceKind.installationTampon:
        return l10n.tamponService;
    }
  }

  IconData _serviceIcon(ServiceKind kind) {
    switch (kind) {
      case ServiceKind.nettoyage:
        return Icons.auto_awesome_outlined;
      case ServiceKind.installationFiltre:
        return Icons.filter_alt_outlined;
      case ServiceKind.maintenancePompe:
        return Icons.build_outlined;
      case ServiceKind.peinture:
        return Icons.format_paint_outlined;
      case ServiceKind.installationTampon:
        return Icons.build_outlined;
    }
  }

  static String _formatPrice(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ' ',
    );
  }

  String _mapTankTypeToBackend(TankType type) {
    return type == TankType.citerne ? 'CITERNE' : 'BACHE_A_EAU';
  }

  String _mapOrientationToBackend(TankOrientation orientation) {
    return orientation == TankOrientation.verticale
        ? 'VERTICALE'
        : 'HORIZONTALE';
  }

  String? _mapFilterTypeToBackend(FilterType? type) {
    if (type == null) return null;
    switch (type) {
      case FilterType.simple:
        return 'SIMPLE';
      case FilterType.double:
        return 'DOUBLE';
      case FilterType.triple:
        return 'TRIPLE';
    }
  }

  Future<void> _confirmReservation() async {
    if (_isSubmitting) return;

    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _isSubmitting = true;
      _submittingStatus = widget.selectedPhotos.isNotEmpty
          ? l10n.summaryUploadingPhotos
          : '';
    });

    try {
      // Get access token
      final tokens = await _tokenStorage.readTokens();
      if (tokens == null) {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
            _submittingStatus = '';
          });
          _showErrorDialog(l10n.errorSessionExpired);
        }
        return;
      }

      // Upload photos first (if any). If any upload fails, abort
      // before we ever call POST /reservations.
      final photoRefs = <CreateReservationPhotoRef>[];
      for (var i = 0; i < widget.selectedPhotos.length; i++) {
        final file = widget.selectedPhotos[i];
        if (mounted) {
          setState(() {
            _submittingStatus = l10n.summaryUploadingPhotosProgress(
              i + 1,
              widget.selectedPhotos.length,
            );
          });
        }

        final bytes = await file.readAsBytes();
        final contentType = _contentTypeFor(file);
        final filename = _safeFilenameFor(file, i);

        final storageKey = await _reservationApi.uploadPhoto(
          fileBytes: bytes,
          filename: filename,
          contentType: contentType,
          accessToken: tokens.accessToken,
        );
        photoRefs.add(CreateReservationPhotoRef(storageKey: storageKey));
      }

      // Fetch services to resolve IDs
      final services = await _reservationApi.getServices();

      // Resolve service IDs
      final serviceIds = CleaningServiceMapper.resolveServiceIds(
        widget.selectedServices,
        services,
      );

      if (serviceIds.isEmpty) {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
            _submittingStatus = '';
          });
          _showErrorDialog(l10n.errorServicesUnavailable);
        }
        return;
      }

      // Create request
      final request = CreateReservationRequest(
        address: widget.location.address,
        tankType: _mapTankTypeToBackend(widget.tankType),
        tankOrientation: widget.tankType == TankType.citerne
            ? _mapOrientationToBackend(widget.orientation)
            : null,
        capacityLabel: widget.capacity,
        serviceIds: serviceIds,
        filterType: _mapFilterTypeToBackend(widget.filterType),
        paintLength: widget.paintLength,
        paintWidth: widget.paintWidth,
        paintHeight: widget.paintHeight,
        additionalInfo: widget.additionalInfo.isEmpty
            ? null
            : widget.additionalInfo,
        photos: photoRefs,
        latitude: widget.location.latitude,
        longitude: widget.location.longitude,
        locationSource: widget.location.source.toBackend(),
      );

      if (mounted) {
        setState(() => _submittingStatus = l10n.summaryConfirming);
      }

      // Submit reservation
      final createdReservation = await _reservationApi.createReservation(
        request: request,
        accessToken: tokens.accessToken,
      );

      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _submittingStatus = '';
        });

        // Navigate to confirmation
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => BookingConfirmationScreen(
              reservationId: createdReservation.id,
              finalPrice: createdReservation.price,
            ),
          ),
        );
      }
    } on ReservationApiException catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _submittingStatus = '';
        });
        if (e.statusCode == 401) {
          _showErrorDialog(l10n.errorSessionExpired);
        } else {
          _showErrorDialog(l10n.errorCreateReservation);
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _submittingStatus = '';
        });
        _showErrorDialog(l10n.errorUnexpectedConnection);
      }
    }
  }

  /// Best-effort MIME-type guess from a file path. Falls back to
  /// `image/jpeg` which the backend will accept; if the file is not
  /// actually a supported image the backend will reject it with 400.
  String _contentTypeFor(File file) {
    final path = file.path.toLowerCase();
    if (path.endsWith('.png')) return 'image/png';
    if (path.endsWith('.webp') || path.endsWith('.webm')) return 'image/webp';
    return 'image/jpeg';
  }

  /// The backend never trusts the client filename, but we still want to
  /// send something plausible. Falls back to a generated name when the
  /// local path has no recognizable extension.
  String _safeFilenameFor(File file, int index) {
    final path = file.path;
    final lastSlash = path.lastIndexOf(Platform.pathSeparator);
    final name = lastSlash >= 0 ? path.substring(lastSlash + 1) : path;
    if (name.isEmpty) return 'photo-$index.jpg';
    return name;
  }

  void _showErrorDialog(String message) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.errorDialogTitle),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.commonOk),
          ),
        ],
      ),
    );
  }

  // ── build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppHeader(title: l10n.summaryTitle),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SummaryCard(
                    title: l10n.addressLabel,
                    icon: Icons.location_on_outlined,
                    children: [
                      _InfoRow(
                        label: l10n.addressLabel,
                        value: widget.location.address,
                      ),
                      _InfoRow(
                        label: l10n.summaryCoordinatesRow,
                        value: '${widget.location.latitude.toStringAsFixed(5)}, '
                            '${widget.location.longitude.toStringAsFixed(5)}',
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _SummaryCard(
                    title: l10n.summaryTankCardTitle,
                    icon: Icons.water_drop_outlined,
                    children: [
                      _InfoRow(
                        label: l10n.tankTypeLabel,
                        value: _tankTypeLabel(l10n),
                      ),
                      if (widget.tankType == TankType.citerne)
                        _InfoRow(
                          label: l10n.summaryOrientationRow,
                          value: _orientationLabel(l10n),
                        ),
                      _InfoRow(
                        label: l10n.capacityLabel,
                        value: widget.capacity,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _SummaryCard(
                    title: l10n.summaryServicesCardTitle,
                    icon: Icons.build_outlined,
                    children: widget.selectedServices
                        .map(
                          (service) => Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Icon(
                                    _serviceIcon(service),
                                    size: 20,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    _serviceLabel(service, l10n),
                                    style: AppTextStyles.inputText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  if (widget.additionalInfo.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    _SummaryCard(
                      title: l10n.summaryAdditionalInfoCardTitle,
                      icon: Icons.info_outline,
                      children: [
                        Text(
                          widget.additionalInfo,
                          style: AppTextStyles.inputText,
                        ),
                      ],
                    ),
                  ],
                  if (widget.selectedPhotos.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    _SummaryCard(
                      title: l10n.summaryPhotosCardTitle,
                      icon: Icons.photo_library_outlined,
                      children: [
                        SizedBox(
                          height: 92,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: widget.selectedPhotos.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: AppSpacing.sm),
                            itemBuilder: (context, index) {
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  AppRadii.md,
                                ),
                                child: Image.file(
                                  widget.selectedPhotos[index],
                                  width: 92,
                                  height: 92,
                                  fit: BoxFit.cover,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primary),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.estimatedPriceLabel,
                          style: AppTextStyles.sectionTitle.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          '${_formatPrice(widget.totalPrice)} DA',
                          style: AppTextStyles.priceValue.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.summaryFinalPriceNote,
                    style: AppTextStyles.helperHint.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_isSubmitting && _submittingStatus.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text(
                        _submittingStatus,
                        style: AppTextStyles.helperHint.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ElevatedButton(
                    onPressed: _isSubmitting ? null : _confirmReservation,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.border,
                      disabledForegroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            l10n.summaryConfirmButton,
                            style: AppTextStyles.continueButtonLabel,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SummaryCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: AppSpacing.sm),
              Text(title, style: AppTextStyles.sectionTitle),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: AppTextStyles.inputPlaceholder,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: AppTextStyles.inputText,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
