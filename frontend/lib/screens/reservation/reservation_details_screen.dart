import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';
import '../../models/reservation.dart';
import '../../models/reservation_detail.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_header.dart';
import '../../widgets/reservation/cancel_reservation_sheet.dart';
import '../../widgets/reservation/reservation_tracking_stepper.dart';

/// Reservation details / tracking screen.
///
/// Renders from a local [ReservationDetail]. No reservation-detail API is
/// called — pass [detail] from confirmation (id + price preview) or from
/// history ([ReservationDetail.fromReservation]).
class ReservationDetailsScreen extends StatefulWidget {
  final String reservationId;
  final ReservationDetail? detail;

  const ReservationDetailsScreen({
    super.key,
    required this.reservationId,
    this.detail,
  });

  @override
  State<ReservationDetailsScreen> createState() =>
      _ReservationDetailsScreenState();
}

class _ReservationDetailsScreenState extends State<ReservationDetailsScreen> {
  late ReservationDetail _detail;

  @override
  void initState() {
    super.initState();
    _detail = widget.detail ??
        ReservationDetail.searchingPreview.copyWith(id: widget.reservationId);
  }

  String _statusLabel(AppLocalizations l10n) {
    return switch (_detail.status) {
      ReservationStatus.searching => l10n.reservationStatusSearching,
      ReservationStatus.confirmed => l10n.reservationStatusConfirmed,
      ReservationStatus.completed => l10n.reservationStatusCompleted,
      ReservationStatus.cancelled => l10n.reservationStatusCancelled,
    };
  }

  Future<void> _onCancelTap() async {
    final reason = await showCancelReservationSheet(context);
    if (!mounted || reason == null) return;
    // Frontend-only: reflect cancellation in this screen. No API call.
    setState(() {
      _detail = _detail.copyWith(
        status: ReservationStatus.cancelled,
        clearProvider: true,
      );
    });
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
          trailing: _HeaderStatusPill(
            status: _detail.status,
            label: _statusLabel(l10n),
          ),
        ),
        body: Column(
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
                    if (_detail.showProviderCard) ...[
                      _ProviderCard(provider: _detail.provider!),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    _SectionCard(
                      title: l10n.reservationSummarySection,
                      child: _SummaryBody(detail: _detail),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _SectionCard(
                      title: l10n.reservationTrackingSection,
                      child: ReservationTrackingStepper(status: _detail.status),
                    ),
                    if (_detail.services.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      _SectionCard(
                        title: l10n.summaryServicesLabel,
                        child: _ServicesList(services: _detail.services),
                      ),
                    ],
                    if (_detail.photoCount > 0) ...[
                      const SizedBox(height: AppSpacing.md),
                      _SectionCard(
                        title: l10n.photosLabel,
                        child: _PhotoStrip(photoCount: _detail.photoCount),
                      ),
                    ],
                    if (_detail.additionalInfo != null &&
                        _detail.additionalInfo!.isNotEmpty) ...[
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
                                _detail.additionalInfo!,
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
            if (_detail.price != null || _detail.canCancel)
              _DetailsFooter(
                price: _detail.price,
                showCancel: _detail.canCancel,
                onCancel: _onCancelTap,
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
  final List<String> services;

  const _ServicesList({required this.services});

  IconData _iconFor(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('filtre')) return Icons.filter_alt_outlined;
    if (lower.contains('pompe') || lower.contains('maintenance')) {
      return Icons.build_outlined;
    }
    if (lower.contains('peinture')) return Icons.format_paint_outlined;
    if (lower.contains('tampon')) return Icons.radio_button_checked;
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
              Icon(_iconFor(services[i]), size: 18, color: AppColors.primary),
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

class _PhotoStrip extends StatelessWidget {
  final int photoCount;

  const _PhotoStrip({required this.photoCount});

  static const _placeholderColors = [
    Color(0xFF93C5FD),
    Color(0xFF86EFAC),
    Color(0xFFCBD5E1),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final visible = photoCount < 3 ? photoCount : 3;
    final extra = photoCount - visible;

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
                      ColoredBox(
                        color: _placeholderColors[i % _placeholderColors.length],
                        child: const Icon(
                          Icons.photo_outlined,
                          color: AppColors.white,
                          size: 28,
                        ),
                      ),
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
  final VoidCallback onCancel;

  const _DetailsFooter({
    required this.price,
    required this.showCancel,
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
                          const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.statusCancelled,
                          ),
                          const SizedBox(width: AppSpacing.sm),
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
