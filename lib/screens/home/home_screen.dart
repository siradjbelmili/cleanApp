import 'package:flutter/material.dart';
import '../../models/booking.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/home/app_bottom_nav.dart';
import '../../widgets/home/booking_card.dart';
import '../../widgets/home/promo_banner.dart';
import '../../widgets/home/section_header.dart';
import '../../widgets/home/support_card.dart';
import '../../widgets/home/trust_badge_row.dart';

/// TempClean Home screen.
///
/// This screen only lays widgets out and wires up mock data — all the
/// visual styling lives in `theme/` and `widgets/` so this file stays easy
/// to read and change.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _navIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // A scroll view + Column keeps the layout responsive: content
      // reflows naturally on different screen heights/widths instead of
      // relying on fixed absolute positions from the Figma canvas.
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PromoBanner(
                userName: 'Siradj',
                onNotificationTap: () {
                  // TODO: hook up notifications screen/backend later.
                },
                onBookNowTap: () {
                  // TODO: hook up booking flow later.
                },
              ),
              const SizedBox(height: AppSpacing.xxl),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionHeader(
                      title: 'Réservations récentes',
                      actionLabel: 'Voir tout',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    BookingCard(booking: Booking.mock),
                    const SizedBox(height: AppSpacing.xxl),
                    Text("Besoin d'aide ?", style: AppTextStyles.helpHeading),
                    const SizedBox(height: AppSpacing.lg),
                    SupportCard(
                      onContactTap: () {
                        // TODO: hook up support contact flow later.
                      },
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    const TrustBadgeRow(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _navIndex,
        onTap: (index) => setState(() => _navIndex = index),
      ),
    );
  }
}
