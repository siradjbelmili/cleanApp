import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../l10n/app_localizations.dart';
import '../../models/reservation.dart';
import '../../services/reservation_api_service.dart';
import '../../services/token_storage.dart';
import '../reservation/reservation_screen.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/reservation_formatters.dart';
import '../../widgets/home/app_bottom_nav.dart';
import '../../widgets/home/promo_banner.dart';
import '../../widgets/home/section_header.dart';
import '../../widgets/home/support_card.dart';
import '../../widgets/home/trust_badge_row.dart';
import '../../widgets/reservation/reservation_card.dart';
import '../reservation/reservation_details_screen.dart';
import '../reservation/reservation_history_screen.dart';
import '../profile/help_screen.dart';
import '../profile/profile_screen.dart';
import 'notifications_screen.dart';

/// TempClean Home screen.
///
/// Lays widgets out and wires up the real reservation flow: the recent
/// booking card and the Réservations tab are backed by
/// `GET /reservations`, tapping the card opens Reservation Details, and
/// the support card opens the Help screen.
class HomeScreen extends StatefulWidget {
  final String userName;
  final String accessToken;

  /// Test seam: lets widget tests inject a fake [ReservationApiService]
  /// (typically backed by `MockClient`). Production code never sets
  /// this; the default constructor builds a real one.
  final ReservationApiService? api;

  /// Test seam: lets widget tests inject a fake token store. Production
  /// code never sets this; the default constructor uses
  /// [SecureTokenStorage].
  final TokenStorage? tokenStorage;

  const HomeScreen({
    super.key,
    required this.userName,
    required this.accessToken,
    this.api,
    this.tokenStorage,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ReservationApiService _api =
      widget.api ?? ReservationApiService();
  late final TokenStorage _tokenStorage =
      widget.tokenStorage ?? SecureTokenStorage();

  int _navIndex = 0;

  /// Tabs are mounted lazily: the Reservations and Profile tabs only
  /// start their (network-backed) initState work the first time the
  /// user opens them. Once visited they stay alive in the IndexedStack
  /// so tab switching never refetches or loses state.
  final List<bool> _visitedTabs = [true, false, false];

  List<Reservation> _recent = const [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRecent();
  }

  Future<void> _loadRecent() async {
    try {
      final tokens = await _tokenStorage.readTokens();
      if (tokens == null) {
        if (!mounted) return;
        setState(() {
          _recent = const [];
          _isLoading = false;
        });
        return;
      }
      final reservations = await _api.getReservations(
        accessToken: tokens.accessToken,
      );
      if (!mounted) return;
      setState(() {
        _recent = reservations;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _recent = const [];
        _isLoading = false;
      });
    }
  }

  void _openBookNow(BuildContext context) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 340),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const ReservationScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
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
  }

  Widget _buildRecentCard(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_recent.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(color: AppColors.border, width: 1.5),
        ),
        child: Text(
          l10n.homeNoReservations,
          textAlign: TextAlign.center,
          style: AppTextStyles.metaTextMuted,
        ),
      );
    }

    final reservation = _recent.first;
    final dateInfo = reservationDateInfo(l10n, reservation);
    return ReservationCard(
      reservation: reservation,
      statusLabel: reservationStatusLabel(l10n, reservation.status),
      dateLabel: dateInfo.label,
      dateValue: dateInfo.date,
      timeValue: dateInfo.time,
      onTap: () {
        Navigator.of(context).push<bool>(
          MaterialPageRoute<bool>(
            builder: (_) => ReservationDetailsScreen(
              reservationId: reservation.id,
              api: _api,
              tokenStorage: _tokenStorage,
            ),
          ),
        ).then((cancelled) {
          if (cancelled == true) {
            _loadRecent();
          }
        });
      },
    );
  }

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
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationsScreen(),
                ),
              );
            },
            onBookNowTap: () => _openBookNow(context),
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
                  onActionTap: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => ReservationHistoryScreen(
                          api: _api,
                          tokenStorage: _tokenStorage,
                        ),
                      ),
                    );
                    // A cancellation may have happened inside the
                    // history flow; refresh the recent card so it never
                    // shows a stale status when the user returns.
                    if (mounted) _loadRecent();
                  },
                ),
                const SizedBox(height: AppSpacing.grouped),
                _buildRecentCard(context),
                const SizedBox(height: AppSpacing.section),
                Text(l10n.needHelpTitle, style: AppTextStyles.helpHeading),
                const SizedBox(height: AppSpacing.grouped),
                SupportCard(
                  onContactTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const HelpScreen(),
                      ),
                    );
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

  Widget _buildReservationsTab(BuildContext context) {
    return ReservationHistoryScreen(api: _api, tokenStorage: _tokenStorage);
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
            _visitedTabs[1]
                ? _buildReservationsTab(context)
                : const SizedBox.shrink(),
            _visitedTabs[2]
                ? ProfileScreen(
                    userName: widget.userName,
                    accessToken: widget.accessToken,
                  )
                : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: AppBottomNav(
          currentIndex: _navIndex,
          onTap: (index) {
            if (index < _visitedTabs.length) _visitedTabs[index] = true;
            setState(() => _navIndex = index);
          },
        ),
      ),
    );
  }
}