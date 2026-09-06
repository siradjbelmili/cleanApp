import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../services/reservation_api_service.dart';
import '../../services/token_storage.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../home/home_screen.dart';
import 'reservation_details_screen.dart';

/// Booking confirmation screen — shown after the user confirms a reservation.
///
/// This is a terminal screen in the reservation flow. "Suivre ma réservation"
/// opens the frontend tracking screen with the created reservation id.
/// "Retour à l'accueil" clears the entire navigation stack back to [HomeScreen].
class BookingConfirmationScreen extends StatelessWidget {
  final String reservationId;
  final int finalPrice;

  /// Test seam: forwarded to [ReservationDetailsScreen] so widget tests
  /// can inject a fake [ReservationApiService]. Production code never
  /// sets this; the details screen builds a real one.
  final ReservationApiService? api;

  /// Test seam: forwarded to [ReservationDetailsScreen]. Production code
  /// never sets this; the details screen uses [SecureTokenStorage].
  final TokenStorage? tokenStorage;

  const BookingConfirmationScreen({
    super.key,
    required this.reservationId,
    required this.finalPrice,
    this.api,
    this.tokenStorage,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Column(
            children: [
              const Spacer(flex: 3),

              // ── Success icon ──────────────────────────────────────────
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: AppColors.onPrimary,
                      size: 28,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.section),

              // ── Title ─────────────────────────────────────────────────
              Text(
                l10n.confirmationTitle,
                textAlign: TextAlign.center,
                style: AppTextStyles.welcomeHeading,
              ),
              const SizedBox(height: AppSpacing.lg),

              // ── Body paragraphs ───────────────────────────────────────
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Text(
                  l10n.confirmationBodyLine1,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.authSubtitle,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Text(
                  l10n.confirmationBodyLine2,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.authSubtitle,
                ),
              ),

              const Spacer(flex: 2),

              // ── Primary button: track reservation ─────────────────────
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ReservationDetailsScreen(
                          reservationId: reservationId,
                          api: api,
                          tokenStorage: tokenStorage,
                        ),
                      ),
                    );
                  },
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
                          l10n.confirmationTrackButton,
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

              // ── Secondary button: back to home ────────────────────────
              Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                child: InkWell(
                  onTap: () async {
                    final tokens = await SecureTokenStorage().readTokens();
                    if (!context.mounted) return;

                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (context) => HomeScreen(
                          userName: 'Client',
                          accessToken: tokens?.accessToken ?? '',
                        ),
                      ),
                      (route) => false,
                    );
                  },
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
                          Icons.home_outlined,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          l10n.confirmationHomeButton,
                          style: AppTextStyles.ctaButton,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.section),
            ],
          ),
        ),
      ),
    );
  }
}
