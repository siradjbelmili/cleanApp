import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// The blue hero section at the top of the Home screen: greeting + bell
/// icon, headline, CTA button, and the water-tank illustration.
///
/// NOTE on assets:
/// - The water tank illustration in Figma is a custom raster image
///   (node "ChatGPT Image Jul 5, 2026, 07_46_22 PM 1"). Export it from
///   Figma as a PNG and place it at `assets/images/water_tank.png`
///   (see pubspec_additions.md). Until that file exists, this widget
///   shows a placeholder icon so the app still runs.
/// - The wavy divider at the bottom of the banner is a custom SVG vector
///   in Figma. It's approximated here with a rounded bottom corner. If
///   you want the exact wave shape, export that "Vector" node as an SVG
///   and swap in flutter_svg + a ClipPath, or ask me to build a
///   CustomPainter for it.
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: AppSpacing.lg),
            _TopBar(userName: userName, onNotificationTap: onNotificationTap),
            const SizedBox(height: AppSpacing.lg),
            Stack(
              clipBehavior: Clip.none,
              children: [
                // Illustration, positioned similarly to the Figma layout.
                Positioned(
                  right: -24,
                  top: 20,
                  child: _WaterTankIllustration(),
                ),
                Padding(
                  // Leave room on the right so text doesn't run under the
                  // illustration, matching the Figma proportions.
                  padding: const EdgeInsets.only(right: 90),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Besoin de nettoyer votre réservoir d'eau ?",
                        style: AppTextStyles.promoHeading,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Réservez un nettoyage professionnel en quelques clics.',
                        style: AppTextStyles.promoBody,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _BookNowButton(onTap: onBookNowTap),
                    ],
                  ),
                ),
              ],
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
        Text('Bonjour, $userName 👋', style: AppTextStyles.greeting),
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
      color: Colors.white.withValues(alpha: 0.15),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: const Padding(
          padding: EdgeInsets.all(11),
          child: Icon(
            Icons.notifications_none_rounded,
            color: Colors.white,
            size: 18,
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
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.lg,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Réserver maintenant', style: AppTextStyles.ctaButton),
              const SizedBox(width: AppSpacing.md),
              const Icon(
                Icons.arrow_forward_rounded,
                color: AppColors.primary,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Placeholder for the exported Figma illustration.
///
/// Replace this widget's `Icon` fallback with:
/// `Image.asset('assets/images/water_tank.png', width: 160, height: 160)`
/// once the asset has been added to the project.
class _WaterTankIllustration extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const assetPath = 'assets/images/water_tank.png';
    return SizedBox(
      width: 160,
      height: 160,
      child: Image.asset(
        assetPath,
        errorBuilder: (context, error, stackTrace) {
          // Shown until water_tank.png is added to the project.
          return Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.water_drop_rounded,
              color: Colors.white,
              size: 64,
            ),
          );
        },
      ),
    );
  }
}
