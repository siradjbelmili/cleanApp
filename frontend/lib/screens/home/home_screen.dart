import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../l10n/app_localizations.dart';
import '../../models/booking.dart';
import '../reservation/reservation_screen.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/home/app_bottom_nav.dart';
import '../../widgets/home/booking_card.dart';
import '../../widgets/home/promo_banner.dart';
import '../../widgets/home/section_header.dart';
import '../../widgets/home/support_card.dart';
import '../../widgets/home/trust_badge_row.dart';
import '../reservation/reservation_history_screen.dart';
import '../profile/profile_screen.dart';

/// TempClean Home screen.
///
/// This screen only lays widgets out and wires up mock data — all the
/// visual styling lives in `theme/` and `widgets/` so this file stays easy
/// to read and change.
class HomeScreen extends StatefulWidget {
  final String userName;
  final String accessToken;

  const HomeScreen({
    super.key,
    required this.userName,
    required this.accessToken,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _navIndex = 0;

  Widget _buildHomeContent(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppSpacing.section),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PromoBanner(
            userName: widget.userName,
            onNotificationTap: () {
              // TODO: hook up notifications screen/backend later.
            },
            onBookNowTap: () {
              Navigator.of(context).push(
                PageRouteBuilder<void>(
                  opaque: false,
                  transitionDuration: const Duration(milliseconds: 420),
                  reverseTransitionDuration: const Duration(milliseconds: 340),
                  pageBuilder: (context, animation, secondaryAnimation) =>
                      const ReservationScreen(),
                  transitionsBuilder:
                      (context, animation, secondaryAnimation, child) {
                        final slideAnimation = CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutCubic,
                        );
                        return SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(1, 0),
                            end: Offset.zero,
                          ).animate(slideAnimation),
                          child: child,
                        );
                      },
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.section),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(
                  title: l10n.recentBookingsTitle,
                  actionLabel: l10n.seeAll,
                ),
                const SizedBox(height: AppSpacing.grouped),
                const BookingCard(booking: Booking.mock),
                const SizedBox(height: AppSpacing.section),
                Text(l10n.needHelpTitle, style: AppTextStyles.helpHeading),
                const SizedBox(height: AppSpacing.grouped),
                SupportCard(
                  onContactTap: () {
                    // TODO: hook up support contact flow later.
                  },
                ),
                const SizedBox(height: AppSpacing.section),
                const TrustBadgeRow(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReservationsPlaceholder(BuildContext context) {
    return const ReservationHistoryScreen();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Makes the status bar transparent with white icons/text so the
      // hero's gradient reads as one continuous piece with the status bar
      // instead of looking separated from it.
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light, // Android
        statusBarBrightness: Brightness.dark, // iOS
      ),
      child: Scaffold(
        extendBodyBehindAppBar: true,
        body: IndexedStack(
          index: _navIndex,
          children: [
            _buildHomeContent(context),
            _buildReservationsPlaceholder(context),
            ProfileScreen(
              userName: widget.userName,
              accessToken: widget.accessToken,
            ),
          ],
        ),
        bottomNavigationBar: AppBottomNav(
          currentIndex: _navIndex,
          onTap: (index) => setState(() => _navIndex = index),
        ),
      ),
    );
  }
}
