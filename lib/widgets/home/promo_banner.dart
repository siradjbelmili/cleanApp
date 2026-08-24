import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// The blue hero section at the top of the Home screen: greeting + bell
/// icon, headline, CTA button, and the water-tank illustration.
///
/// Renders behind the status bar (the status bar is made transparent with
/// white icons in `home_screen.dart`) and carries a soft shadow on its
/// own bottom edge so it reads as slightly elevated above the page.
///
/// NOTE on assets:
/// - The water tank illustration in Figma is a custom raster image.
///   Export it from Figma as a PNG and place it at
///   `assets/images/water_tank.png` (see SETUP_NOTES.md). Until that file
///   exists, this widget shows a placeholder icon so the app still runs.
class PromoBanner extends StatelessWidget {
  final String userName;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onBookNowTap;

  const PromoBanner({
    super.key,
    required this.userName,
    this.onNotificationTap,
    this.onBookNowTap,
  });

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(bottom: AppSpacing.section),
      decoration: BoxDecoration(
        // Linear gradient: #2563EB -> #1D4ED8, top-left to bottom-right.
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          // Layered shadow under the hero only, so it looks slightly
          // elevated above the page — a tighter close shadow plus a
          // softer, more spread one for natural-looking depth.
          BoxShadow(
            color: AppColors.heroShadow,
            blurRadius: 16,
            offset: const Offset(0, 6),
            spreadRadius: 0,
          ),
          BoxShadow(
            color: AppColors.heroShadow2,
            blurRadius: 28,
            offset: const Offset(0, 12),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Room for the (now transparent) status bar so content starts
            // right below it, keeping the hero's own top padding compact.
            SizedBox(height: topInset + AppSpacing.sm),
            _TopBar(userName: userName, onNotificationTap: onNotificationTap),
            const SizedBox(height: AppSpacing.section), // was AppSpacing.lg
            LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 340;
                final illustrationWidth = compact ? 124.0 : 150.0;
                final contentRightPadding = compact ? 112.0 : 142.0;

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      right: compact ? -18 : -24,
                      top: compact ? 34 : 25,
                      child: _WaterTankIllustration(size: illustrationWidth),
                    ),
                    Padding(
                      padding: EdgeInsets.only(right: contentRightPadding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppLocalizations.of(context)!.heroHeadline,
                            style: AppTextStyles.promoHeading,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            AppLocalizations.of(context)!.heroSubtitle,
                            style: AppTextStyles.promoBody,
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          _BookNowButton(onTap: onBookNowTap),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String userName;
  final VoidCallback? onNotificationTap;

  const _TopBar({required this.userName, this.onNotificationTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          AppLocalizations.of(context)!.heroGreeting(userName),
          style: AppTextStyles.greeting,
        ),
        _NotificationButton(onTap: onNotificationTap),
      ],
    );
  }
}

class _NotificationButton extends StatelessWidget {
  final VoidCallback? onTap;

  const _NotificationButton({this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      // Subtle circular container, same as before.
      color: AppColors.heroOverlay,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(
            Icons.notifications_none_rounded,
            color: AppColors.onPrimary,
            size: 17,
          ),
        ),
      ),
    );
  }
}

class _BookNowButton extends StatelessWidget {
  final VoidCallback? onTap;

  const _BookNowButton({this.onTap});

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.md,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppLocalizations.of(context)!.heroCta,
                  style: AppTextStyles.ctaButton,
                ),
                const SizedBox(width: AppSpacing.sm),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.primary,
                  size: 15,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Placeholder for the exported Figma illustration.
///
/// Replace this widget's fallback `Icon` with:
/// `Image.asset('assets/images/water_tank.png', width: 150, height: 150)`
/// once the asset has been added to the project.
class _WaterTankIllustration extends StatelessWidget {
  final double size;

  const _WaterTankIllustration({this.size = 150});

  @override
  Widget build(BuildContext context) {
    const assetPath = 'assets/images/water_tank.png';
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        assetPath,
        errorBuilder: (context, error, stackTrace) {
          // Shown until water_tank.png is added to the project.
          return Container(
            decoration: BoxDecoration(
              color: AppColors.onPrimaryMuted.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.water_drop_rounded,
              color: AppColors.onPrimary,
              size: size * 0.4,
            ),
          );
        },
      ),
    );
  }
}
