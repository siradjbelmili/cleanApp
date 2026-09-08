import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';
import '../../models/reservation.dart';
import '../../models/reservation_detail.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../services/reservation_api_service.dart';
import '../../services/token_storage.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/reservation_formatters.dart';
import '../../widgets/app_header.dart';
import '../../widgets/reservation/cancel_reservation_sheet.dart';
import '../../widgets/reservation/reservation_tracking_stepper.dart';

/// Reservation details / tracking screen.
///
/// Loads the reservation from `GET /reservations/:id` using
/// [reservationId] and renders the server data. The price, status, and
/// all other fields come from the backend — nothing is trusted from the
/// navigation caller.
class ReservationDetailsScreen extends StatefulWidget {
  final String reservationId;

  /// Test seam: lets widget tests inject a fake [ReservationApiService]
  /// (typically backed by `MockClient`). Production code never sets
  /// this; the default constructor builds a real one.
  final ReservationApiService? api;

  /// Test seam: lets widget tests inject a fake token store. Production
  /// code never sets this; the default constructor uses
  /// [SecureTokenStorage].
  final TokenStorage? tokenStorage;

  const ReservationDetailsScreen({
    super.key,
    required this.reservationId,
    this.api,
    this.tokenStorage,
  });

  @override
  State<ReservationDetailsScreen> createState() =>
      _ReservationDetailsScreenState();
}

class _ReservationDetailsScreenState extends State<ReservationDetailsScreen> {
  late final ReservationApiService _api =
      widget.api ?? ReservationApiService();
  late final TokenStorage _tokenStorage =
      widget.tokenStorage ?? SecureTokenStorage();

  ReservationDetail? _detail;
  bool _isLoading = true;
  bool _isCancelling = false;
  String? _errorMessage;
  bool _isSessionExpired = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _isSessionExpired = false;
    });

    try {
      final tokens = await _tokenStorage.readTokens();
      if (tokens == null) {
        if (!mounted) return;
        final l10n = AppLocalizations.of(context)!;
        setState(() {
          _isLoading = false;
          _isSessionExpired = true;
          _errorMessage = l10n.errorSessionExpired;
        });
        return;
      }

      final detail = await _api.getReservationById(
        id: widget.reservationId,
        accessToken: tokens.accessToken,
      );
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _isLoading = false;
        _errorMessage = null;
        _isSessionExpired = false;
      });
    } on ReservationApiException catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      final expired = e.statusCode == 401;
      setState(() {
        _isLoading = false;
        _isSessionExpired = expired;
        _errorMessage = expired
            ? l10n.errorSessionExpired
            : (e.message.isNotEmpty ? e.message : l10n.errorLoadDetails);
      });
    } catch (_) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      setState(() {
        _isLoading = false;
        _errorMessage = l10n.errorLoadDetailsConnection;
      });
    }
  }

  /// Maps the cancel-sheet enum to the user-visible reason text. The
  /// backend stores this string as-is (`cancelReason`, max 500 chars),
  /// so we send exactly what the user picked.
  String _cancelReasonText(AppLocalizations l10n, CancelReservationReason reason) {
    return switch (reason) {
      CancelReservationReason.wrong => l10n.cancelReasonWrong,
      CancelReservationReason.noNeed => l10n.cancelReasonNoNeed,
      CancelReservationReason.otherProvider => l10n.cancelReasonOtherProvider,
      CancelReservationReason.other => l10n.cancelReasonOther,
    };
  }

  String _statusLabel(AppLocalizations l10n) {
    return switch (_detail!.status) {
      ReservationStatus.searching => l10n.reservationStatusSearching,
      ReservationStatus.confirmed => l10n.reservationStatusConfirmed,
      ReservationStatus.completed => l10n.reservationStatusCompleted,
      ReservationStatus.cancelled => l10n.reservationStatusCancelled,
    };
  }

  Future<bool> _onCancelTap() async {
    final reason = await showCancelReservationSheet(context);
    if (!mounted || reason == null) return false;

    final l10n = AppLocalizations.of(context)!;

    setState(() => _isCancelling = true);

    try {
      final tokens = await _tokenStorage.readTokens();
      if (tokens == null) {
        if (!mounted) return false;
        setState(() {
          _isCancelling = false;
          _isSessionExpired = true;
          _errorMessage = l10n.errorSessionExpired;
        });
        return false;
      }

      await _api.cancelReservation(
        id: widget.reservationId,
        reason: _cancelReasonText(l10n, reason),
        accessToken: tokens.accessToken,
      );

      if (!mounted) return false;
      setState(() {
        _isCancelling = false;
        // Reflect the server-confirmed cancellation locally.
        _detail = _detail!.copyWith(
          status: ReservationStatus.cancelled,
          clearProvider: true,
        );
      });
      return true;
    } on ReservationApiException catch (e) {
      if (!mounted) return false;
      final expired = e.statusCode == 401;
      setState(() {
        _isCancelling = false;
        _isSessionExpired = expired;
        _errorMessage = expired
            ? l10n.errorSessionExpired
            : (e.message.isNotEmpty
                ? e.message
                : l10n.errorCancelConnection);
      });
      return false;
    } catch (_) {
      if (!mounted) return false;
      setState(() {
        _isCancelling = false;
        _errorMessage = l10n.errorCancelConnection;
      });
      return false;
    }
  }

  void _handleCancel(BuildContext context) async {
    final cancelled = await _onCancelTap();
    if (cancelled && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppHeader(
          title: l10n.reservationDetailsTitle,
          trailing: _detail == null
              ? null
              : _HeaderStatusPill(
                  status: _detail!.status,
                  label: _statusLabel(l10n),
                ),
        ),
        body: _buildBody(l10n),
      ),
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return _ErrorState(
        message: _errorMessage!,
        isSessionExpired: _isSessionExpired,
        onRetry: _load,
      );
    }

    final detail = _detail!;
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (detail.showProviderCard) ...[
                  _ProviderCard(provider: detail.provider!),
                  const SizedBox(height: AppSpacing.md),
                ],
                _SectionCard(
                  title: l10n.reservationSummarySection,
                  child: _SummaryBody(detail: detail),
                ),
                const SizedBox(height: AppSpacing.md),
                _SectionCard(
                  title: l10n.reservationTrackingSection,
                  child: ReservationTrackingStepper(status: detail.status),
                ),
                if (detail.services.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  _SectionCard(
                    title: l10n.summaryServicesLabel,
                    child: _ServicesList(
                      services: reservationDetailServiceLabels(l10n, detail),
                      keys: detail.serviceKeys,
                    ),
                  ),
                ],
                if (detail.photoCount > 0) ...[
                  const SizedBox(height: AppSpacing.md),
                  _SectionCard(
                    title: l10n.photosLabel,
                    child: _PhotoStrip(
                      reservationId: detail.id,
                      photoIds: detail.photoIds,
                      photoCount: detail.photoCount,
                      api: _api,
                      tokenStorage: _tokenStorage,
                    ),
                  ),
                ],
                if (detail.additionalInfo != null &&
                    detail.additionalInfo!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  _SectionCard(
                    title: l10n.reservationAdditionalInfoSection,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.sticky_note_2_outlined,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            detail.additionalInfo!,
                            style: AppTextStyles.authSubtitle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (detail.price != null || detail.canCancel)
          _DetailsFooter(
            price: detail.price,
            showCancel: detail.canCancel,
            isCancelling: _isCancelling,
            onCancel: _isCancelling ? () {} : () => _handleCancel(context),
          ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final bool isSessionExpired;
  final Future<void> Function() onRetry;

  const _ErrorState({
    required this.message,
    required this.isSessionExpired,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.authSubtitle,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (!isSessionExpired)
              ElevatedButton(
                onPressed: () => onRetry(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(180, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  l10n.commonRetry,
                  style: AppTextStyles.ctaButton,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HeaderStatusPill extends StatelessWidget {
  final ReservationStatus status;
  final String label;

  const _HeaderStatusPill({required this.status, required this.label});

  @override
  Widget build(BuildContext context) {
    final Color background = switch (status) {
      ReservationStatus.searching => AppColors.statusSearching,
      ReservationStatus.confirmed => AppColors.statusConfirmed,
      ReservationStatus.completed => AppColors.infoAccent,
      ReservationStatus.cancelled => AppColors.statusCancelled,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        label,
        style: AppTextStyles.badgeText.copyWith(color: AppColors.onPrimary),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title.toUpperCase(),
            style: AppTextStyles.priceLabel.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class _SummaryBody extends StatelessWidget {
  final ReservationDetail detail;

  const _SummaryBody({required this.detail});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      children: [
        _SummaryRow(
          icon: Icons.water_drop_outlined,
          iconColor: AppColors.statusConfirmed,
          label: l10n.summaryTypeRow,
          value: detail.tankType,
        ),
        const SizedBox(height: AppSpacing.md),
        _SummaryRow(
          icon: Icons.straighten_outlined,
          iconColor: AppColors.primary,
          label: l10n.summaryCapacityRow,
          value: detail.capacity,
        ),
        const SizedBox(height: AppSpacing.md),
        _SummaryRow(
          icon: Icons.location_on_outlined,
          iconColor: AppColors.textSecondary,
          label: l10n.addressLabel,
          value: detail.address,
          subtitle: detail.addressLine2,
        ),
        if (detail.createdAtLabel != null &&
            detail.createdAtLabel!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _SummaryRow(
            icon: Icons.schedule_outlined,
            iconColor: AppColors.textSecondary,
            label: l10n.reservationCreatedDate,
            value: detail.createdAtLabel!,
          ),
        ],
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String? subtitle;

  const _SummaryRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadii.sm),
          ),
          child: Icon(icon, size: 16, color: iconColor),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.helperHint),
              const SizedBox(height: 2),
              Text(value, style: AppTextStyles.metaTextDark),
              if (subtitle != null && subtitle!.isNotEmpty)
                Text(subtitle!, style: AppTextStyles.metaTextMuted),
            ],
          ),
        ),
      ],
    );
  }
}

class _ServicesList extends StatelessWidget {
  /// Canonical localized service labels (already resolved via
  /// `reservationDetailServiceLabels`).
  final List<String> services;

  /// Backend service keys aligned with [services] when available, used
  /// for stable icon selection in every locale.
  final List<String> keys;

  const _ServicesList({required this.services, this.keys = const []});

  IconData _iconFor(int index) {
    final key = index < keys.length ? keys[index] : '';
    return switch (key) {
      'FILTRE' => Icons.filter_alt_outlined,
      'POMPE' => Icons.build_outlined,
      'PEINTURE' => Icons.format_paint_outlined,
      'TAMPON' => Icons.radio_button_checked,
      'NETTOYAGE' => Icons.auto_awesome_outlined,
      // Legacy/unknown key: best-effort from the label words.
      _ => _iconFromLabel(index < services.length ? services[index] : ''),
    };
  }

  IconData _iconFromLabel(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('filtre') || lower.contains('filter')) {
      return Icons.filter_alt_outlined;
    }
    if (lower.contains('pompe') ||
        lower.contains('maintenance') ||
        lower.contains('pump')) {
      return Icons.build_outlined;
    }
    if (lower.contains('peinture') || lower.contains('paint')) {
      return Icons.format_paint_outlined;
    }
    if (lower.contains('tampon') || lower.contains('seal')) {
      return Icons.radio_button_checked;
    }
    return Icons.auto_awesome_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < services.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Icon(_iconFor(i), size: 18, color: AppColors.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(services[i], style: AppTextStyles.inputText),
              ),
              const Icon(
                Icons.check_circle,
                size: 18,
                color: AppColors.primary,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Reservation photo thumbnails.
///
/// When the detail response carries opaque [photoIds], each image is
/// fetched through the authenticated reservation-photo endpoint and
/// rendered with `Image.memory` (the endpoint is not public, so plain
/// `Image.network` cannot be used — same rule as the profile avatar).
/// Until the bytes arrive (or when a photo fails to load) a subtle
/// placeholder is shown so the strip never looks broken; a failed photo
/// never crashes the screen. When [photoIds] is empty (legacy payloads
/// and local previews), colored placeholders are shown as before.
class _PhotoStrip extends StatefulWidget {
  final String reservationId;
  final List<String> photoIds;
  final int photoCount;
  final ReservationApiService api;
  final TokenStorage tokenStorage;

  const _PhotoStrip({
    required this.reservationId,
    required this.photoIds,
    required this.photoCount,
    required this.api,
    required this.tokenStorage,
  });

  @override
  State<_PhotoStrip> createState() => _PhotoStripState();
}

class _PhotoStripState extends State<_PhotoStrip> {
  final Map<String, Uint8List> _loaded = {};
  final Set<String> _failed = {};
  bool _started = false;

  @override
  void didUpdateWidget(covariant _PhotoStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoIds != widget.photoIds) {
      _loaded.clear();
      _failed.clear();
      _started = false;
      _load();
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.photoIds.isEmpty || _started) return;
    _started = true;

    final tokens = await widget.tokenStorage.readTokens();
    if (!mounted || tokens == null) return;

    // Load every id so the strip can also serve as a real preview list;
    // errors are isolated per photo and never crash the screen.
    for (final id in widget.photoIds) {
      if (!mounted) return;
      try {
        final bytes = await widget.api.fetchReservationPhotoBytes(
          reservationId: widget.reservationId,
          photoId: id,
          accessToken: tokens.accessToken,
        );
        if (!mounted) return;
        setState(() => _loaded[id] = bytes);
      } catch (_) {
        if (!mounted) return;
        setState(() => _failed.add(id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final photoIds = widget.photoIds;
    final placeholderMode = photoIds.isEmpty;
    final total = placeholderMode ? widget.photoCount : photoIds.length;
    final visible = total < 3 ? total : 3;
    final extra = widget.photoCount - visible;

    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = AppSpacing.sm;
        final size = (constraints.maxWidth - gap * (visible - 1)) / visible;

        return Row(
          children: [
            for (var i = 0; i < visible; i++) ...[
              if (i > 0) SizedBox(width: gap),
              SizedBox(
                width: size,
                height: size.clamp(64, 110),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (placeholderMode)
                        _placeholderTile(i)
                      else
                        _photoTile(photoIds[i]),
                      if (i == visible - 1 && extra > 0)
                        ColoredBox(
                          color: AppColors.textPrimary.withValues(alpha: 0.45),
                          child: Center(
                            child: Text(
                              l10n.reservationPhotosMore(extra),
                              style: AppTextStyles.sectionTitle.copyWith(
                                color: AppColors.onPrimary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _placeholderTile(int index) {
    return ColoredBox(
      color: _placeholderColors[index % _placeholderColors.length],
      child: const Icon(
        Icons.photo_outlined,
        color: AppColors.white,
        size: 28,
      ),
    );
  }

  Widget _photoTile(String id) {
    final bytes = _loaded[id];
    if (bytes != null) {
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _photoErrorTile(),
      );
    }
    if (_failed.contains(id)) return _photoErrorTile();
    return Container(
      color: AppColors.border,
      alignment: Alignment.center,
      child: const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }

  Widget _photoErrorTile() {
    return Container(
      color: AppColors.border,
      alignment: Alignment.center,
      child: const Icon(
        Icons.broken_image_outlined,
        color: AppColors.textSecondary,
        size: 22,
      ),
    );
  }

  static const _placeholderColors = [
    Color(0xFF93C5FD),
    Color(0xFF86EFAC),
    Color(0xFFCBD5E1),
  ];
}

class _ProviderCard extends StatelessWidget {
  final ReservationProviderPreview provider;

  const _ProviderCard({required this.provider});

  String get _initials {
    final parts = provider.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.reservationYourProvider.toUpperCase(),
            style: AppTextStyles.priceLabel.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primary,
                child: Text(
                  _initials,
                  style: AppTextStyles.ctaButton.copyWith(
                    color: AppColors.onPrimary,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(provider.name, style: AppTextStyles.cardTitle),
                    if (provider.rating != null) ...[
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: AppColors.statusSearching,
                          ),
                          Text(
                            provider.rating!.toStringAsFixed(1),
                            style: AppTextStyles.metaTextDark,
                          ),
                          if (provider.reviewCount != null)
                            Text(
                              '•  ${l10n.reservationVerifiedReviews(provider.reviewCount!)}',
                              style: AppTextStyles.metaTextMuted,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _ContactButton(
                  label: l10n.reservationCall,
                  icon: Icons.phone_outlined,
                  filled: false,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _ContactButton(
                  label: l10n.reservationWhatsApp,
                  icon: Icons.chat_rounded,
                  filled: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ContactButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool filled;

  const _ContactButton({
    required this.label,
    required this.icon,
    required this.filled,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = filled ? AppColors.onPrimary : AppColors.primary;
    final background = filled ? AppColors.whatsapp : AppColors.surface;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: InkWell(
        onTap: () {
          // Provider contact is intentionally not wired.
        },
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: filled
                ? null
                : Border.all(color: AppColors.primary, width: 1.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: foreground),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.outlineButtonLabel.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailsFooter extends StatelessWidget {
  final int? price;
  final bool showCancel;
  final bool isCancelling;
  final VoidCallback onCancel;

  const _DetailsFooter({
    required this.price,
    required this.showCancel,
    required this.isCancelling,
    required this.onCancel,
  });

  static String _formatPrice(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ' ',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 24,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (price != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.textPrimary,
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.estimatedPriceLabel.toUpperCase(),
                              style: AppTextStyles.priceLabel.copyWith(
                                color: AppColors.onPrimaryMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.paymentAfterService,
                              style: AppTextStyles.helperHint.copyWith(
                                color: AppColors.onPrimaryMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: Text(
                          '${_formatPrice(price!)} DA',
                          textAlign: TextAlign.end,
                          style: AppTextStyles.priceValue.copyWith(
                            color: AppColors.onPrimary,
                            fontSize: 22,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (showCancel) ...[
                const SizedBox(height: AppSpacing.sm),
                Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                  child: InkWell(
                    key: const ValueKey('cancel-reservation-button'),
                    onTap: onCancel,
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    child: Container(
                      height: 50,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        border: Border.all(
                          color: AppColors.statusCancelled,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (isCancelling)
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.statusCancelled,
                              ),
                            )
                          else ...[
                            const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.statusCancelled,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                          ],
                          Flexible(
                            child: Text(
                              l10n.cancelReservation,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.ctaButton.copyWith(
                                color: AppColors.statusCancelled,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
