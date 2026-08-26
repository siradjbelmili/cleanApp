import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../models/reservation_options.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_header.dart';
import 'booking_confirmation_screen.dart';

/// Summary / recap screen shown after filling the reservation form.
///
/// Receives all form values from [ReservationScreen] and displays them
/// in read-only cards before the user confirms. Navigation: back goes
/// to the form (pop), "Confirmer" pushes to [BookingConfirmationScreen].
class ReservationSummaryScreen extends StatelessWidget {
  final String address;
  final TankType tankType;
  final TankOrientation orientation;
  final String capacity;
  final Set<ServiceKind> selectedServices;
  final String additionalInfo;
  final int totalPrice;

  const ReservationSummaryScreen({
    super.key,
    required this.address,
    required this.tankType,
    required this.orientation,
    required this.capacity,
    required this.selectedServices,
    required this.additionalInfo,
    required this.totalPrice,
  });

  // ── helpers ────────────────────────────────────────────────────────────

  String _tankTypeLabel(AppLocalizations l10n) => tankType == TankType.citerne
      ? l10n.tankTypeCiterne
      : l10n.tankTypeBacheAEau;

  String _orientationLabel(AppLocalizations l10n) =>
      orientation == TankOrientation.verticale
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
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.section,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Address card ──────────────────────────────────────
                  _SummaryCard(
                    icon: Icons.location_on_outlined,
                    iconColor: AppColors.primary,
                    label: l10n.addressLabel.toUpperCase(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          address.isEmpty ? l10n.summaryNoAddress : address,
                          style: AppTextStyles.cardTitle,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // ── Reservoir card ────────────────────────────────────
                  _SummaryCard(
                    icon: Icons.water_drop_outlined,
                    iconColor: const Color(0xFF06B6D4),
                    label: l10n.summaryReservoirLabel,
                    child: Column(
                      children: [
                        _InfoRow(
                          label: l10n.summaryTypeRow,
                          value: _tankTypeLabel(l10n),
                        ),
                        if (tankType == TankType.citerne) ...[
                          const SizedBox(height: AppSpacing.sm),
                          _InfoRow(
                            label: l10n.summaryOrientationRow,
                            value: _orientationLabel(l10n),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        _InfoRow(
                          label: l10n.summaryCapacityRow,
                          value: capacity,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // ── Selected services card ────────────────────────────
                  _SummaryCard(
                    icon: Icons.bolt_outlined,
                    iconColor: const Color(0xFF8B5CF6),
                    label: l10n.summaryServicesLabel,
                    child: Column(
                      children: selectedServices.map((kind) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryBg,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.sm,
                                  ),
                                ),
                                child: Icon(
                                  _serviceIcon(kind),
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(
                                  _serviceLabel(kind, l10n),
                                  style: AppTextStyles.serviceCardTitle,
                                ),
                              ),
                              Container(
                                width: 22,
                                height: 22,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check,
                                  size: 12,
                                  color: AppColors.onPrimary,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // ── Photos card ───────────────────────────────────────
                  _SummaryCard(
                    icon: Icons.camera_alt_outlined,
                    iconColor: const Color(0xFFF59E0B),
                    label: l10n.photosLabel.toUpperCase(),
                    child: Text(
                      l10n.summaryNoPhotos,
                      style: AppTextStyles.sectionHelperText,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // ── Additional info card ──────────────────────────────
                  _SummaryCard(
                    icon: Icons.description_outlined,
                    iconColor: AppColors.textSecondary,
                    label: l10n.additionalInfoLabel.toUpperCase(),
                    child: Text(
                      additionalInfo.isEmpty
                          ? l10n.summaryNoNotes
                          : additionalInfo,
                      style: additionalInfo.isEmpty
                          ? AppTextStyles.sectionHelperText
                          : AppTextStyles.inputText,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Bottom bar ────────────────────────────────────────────────
          _SummaryBottomBar(
            totalPrice: totalPrice,
            onConfirm: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const BookingConfirmationScreen(),
                ),
              );
            },
            onEdit: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

// ── Private reusable widgets ────────────────────────────────────────────────

/// A white rounded card used for each summary section.
class _SummaryCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final Widget child;

  const _SummaryCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: AppSpacing.sm),
              Text(label, style: AppTextStyles.priceLabel),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

/// One key-value row inside the reservoir card.
class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.sectionHelperText),
        Text(value, style: AppTextStyles.serviceCardTitle),
      ],
    );
  }
}

/// Sticky footer with the price summary and two action buttons.
class _SummaryBottomBar extends StatelessWidget {
  final int totalPrice;
  final VoidCallback onConfirm;
  final VoidCallback onEdit;

  const _SummaryBottomBar({
    required this.totalPrice,
    required this.onConfirm,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.section,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border, width: 1)),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Price row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.estimatedPriceLabel.toUpperCase(),
                      style: AppTextStyles.priceLabel,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          ReservationSummaryScreen._formatPrice(totalPrice),
                          style: AppTextStyles.priceValue,
                        ),
                        const SizedBox(width: 4),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text('DA', style: AppTextStyles.priceCurrency),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.statusConfirmed,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      l10n.paymentAfterService,
                      style: AppTextStyles.paymentTag,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // Confirm button
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onConfirm,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                child: Container(
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.primary, AppColors.primaryDark],
                    ),
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryGlow,
                        blurRadius: 7,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        l10n.summaryConfirmButton,
                        style: AppTextStyles.continueButtonLabel,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: AppColors.onPrimary,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Edit button (outlined)
            Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.lg),
              child: InkWell(
                onTap: onEdit,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    border: Border.all(color: AppColors.border, width: 1.5),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.edit_outlined,
                        size: 15,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        l10n.summaryEditButton,
                        style: AppTextStyles.ctaButton,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
