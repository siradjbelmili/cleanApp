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
        child: LayoutBuilder(
          builder: (context, viewport) {
            // Vertically center the content when the screen is tall
            // enough, and let it scroll on small screens instead of
            // overflowing. Buttons stay full-width and shrink-to-fit.
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.lg,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: viewport.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: AppSpacing.section),

                    // ── Success icon ──────────────────────────────────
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

                    // ── Title ─────────────────────────────────────────
                    Text(
                      l10n.confirmationTitle,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.welcomeHeading,
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // ── Body paragraphs ───────────────────────────────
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

                    const SizedBox(height: AppSpacing.section),

                    // ── Primary button: track reservation ─────────────
                    SizedBox(
                      width: double.infinity,
                      child: _ConfirmationButton(
                        height: 54,
                        filled: true,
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
                        child: _ButtonLabel(
                          icon: Icons.arrow_forward_rounded,
                          iconColor: AppColors.onPrimary,
                          label: l10n.confirmationTrackButton,
                          style: AppTextStyles.continueButtonLabel.copyWith(
                            color: AppColors.onPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // ── Secondary button: back to home ────────────────
                    SizedBox(
                      width: double.infinity,
                      child: _ConfirmationButton(
                        height: 50,
                        filled: false,
                        onTap: () async {
                          final tokens = await SecureTokenStorage()
                              .readTokens();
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
                        child: _ButtonLabel(
                          icon: Icons.home_outlined,
                          iconColor: AppColors.primary,
                          label: l10n.confirmationHomeButton,
                          style: AppTextStyles.ctaButton,
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.section),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Full-width rounded button surface used by the confirmation screen.
class _ConfirmationButton extends StatelessWidget {
  final double height;
  final bool filled;
  final VoidCallback onTap;
  final Widget child;

  const _ConfirmationButton({
    required this.height,
    required this.filled,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? Colors.transparent : AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Container(
          height: height,
          decoration: BoxDecoration(
            gradient: filled
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.primaryDark],
                  )
                : null,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: filled
                ? null
                : Border.all(color: AppColors.border, width: 1.5),
            boxShadow: filled
                ? [
                    BoxShadow(
                      color: AppColors.primaryGlow,
                      blurRadius: 7,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Label with optional icon. The text may wrap or ellipsize instead of
/// overflowing the button on narrow screens or long translations.
class _ButtonLabel extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final TextStyle style;

  const _ButtonLabel({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    // RTL locales flip the arrow automatically through Directionality.
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: style,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Icon(icon, size: 16, color: iconColor),
      ],
    );
  }
}
