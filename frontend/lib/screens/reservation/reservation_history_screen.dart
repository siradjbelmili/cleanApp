import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';
import '../../models/reservation.dart';
import '../../services/reservation_api_service.dart';
import '../../services/token_storage.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/reservation/reservation_card.dart';
import '../../widgets/reservation/reservation_filter_bar.dart';
import 'reservation_details_screen.dart';

/// "Mes réservations" screen — blue header with a count badge, horizontally
/// scrollable filter chips, and a list of reservation cards.
///
/// Backed by `GET /reservations`. The client ID is taken from the access
/// token, not from any client-supplied parameter.
class ReservationHistoryScreen extends StatefulWidget {
  const ReservationHistoryScreen({
    super.key,
    this.api,
    this.tokenStorage,
  });

  /// Test seam: lets widget tests inject a fake [ReservationApiService]
  /// (typically backed by `MockClient`). Production code never sets
  /// this; the default constructor builds a real one.
  final ReservationApiService? api;

  /// Test seam: lets widget tests inject a fake token store. Production
  /// code never sets this; the default constructor uses
  /// [SecureTokenStorage].
  final TokenStorage? tokenStorage;

  @override
  State<ReservationHistoryScreen> createState() =>
      _ReservationHistoryScreenState();
}

class _ReservationHistoryScreenState extends State<ReservationHistoryScreen> {
  _ReservationHistoryScreenState();

  late final ReservationApiService _api =
      widget.api ?? ReservationApiService();
  late final TokenStorage _tokenStorage =
      widget.tokenStorage ?? SecureTokenStorage();

  List<Reservation> _reservations = const [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _isSessionExpired = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _refreshReservation(String reservationId) async {
    if (!mounted) return;
    try {
      final tokens = await _tokenStorage.readTokens();
      if (tokens == null) return;

      final reservations = await _api.getReservations(
        accessToken: tokens.accessToken,
      );
      if (!mounted) return;

      final index = reservations.indexWhere((r) => r.id == reservationId);
      if (index != -1) {
        setState(() {
          _reservations = List.from(_reservations)..[index] = reservations[index];
        });
      }
    } catch (_) {
      // Silently ignore refresh failures; the user can pull to refresh.
    }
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
        setState(() {
          _isLoading = false;
          _isSessionExpired = true;
          _errorMessage = 'Session expirée. Veuillez vous reconnecter.';
          _reservations = const [];
        });
        return;
      }

      final reservations = await _api.getReservations(
        accessToken: tokens.accessToken,
      );
      if (!mounted) return;
      setState(() {
        _reservations = reservations;
        _isLoading = false;
        _errorMessage = null;
        _isSessionExpired = false;
      });
    } on ReservationApiException catch (e) {
      if (!mounted) return;
      final expired = e.statusCode == 401;
      setState(() {
        _reservations = const [];
        _isLoading = false;
        _isSessionExpired = expired;
        _errorMessage = expired
            ? 'Session expirée. Veuillez vous reconnecter.'
            : (e.message.isNotEmpty
                ? e.message
                : 'Impossible de charger vos réservations.');
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _reservations = const [];
        _isLoading = false;
        _errorMessage =
            'Impossible de charger vos réservations. Vérifiez votre connexion.';
      });
    }
  }

  ReservationStatus? _selectedFilter;

  List<Reservation> get _filtered {
    if (_selectedFilter == null) return _reservations;
    return _reservations
        .where((reservation) => reservation.status == _selectedFilter)
        .toList();
  }

  Map<ReservationStatus?, String> _filters(AppLocalizations l10n) => {
        null: l10n.reservationFilterToutes,
        ReservationStatus.searching: l10n.reservationFilterEnRecherche,
        ReservationStatus.confirmed: l10n.reservationFilterConfirmees,
        ReservationStatus.completed: l10n.reservationFilterTerminees,
        ReservationStatus.cancelled: l10n.reservationFilterAnnulees,
      };

  String _statusLabel(AppLocalizations l10n, ReservationStatus status) {
    return switch (status) {
      ReservationStatus.searching => l10n.reservationStatusSearching,
      ReservationStatus.confirmed => l10n.reservationStatusConfirmed,
      ReservationStatus.completed => l10n.reservationStatusCompleted,
      ReservationStatus.cancelled => l10n.reservationStatusCancelled,
    };
  }

  /// Returns the localized date label + date/time values to render for a
  /// reservation, which depend on its status. EN RECHERCHE and ANNULÉE
  /// return nothing (no date is shown).
  ({String? label, String? date, String? time}) _dateInfo(
    AppLocalizations l10n,
    Reservation reservation,
  ) {
    return switch (reservation.status) {
      ReservationStatus.confirmed => (
        label: l10n.reservationScheduledCleaning,
        date: reservation.scheduledDate,
        time: reservation.scheduledTime,
      ),
      ReservationStatus.completed => (
        label: l10n.reservationCleanedOn,
        date: reservation.completedDate,
        time: null,
      ),
      ReservationStatus.searching ||
      ReservationStatus.cancelled => (label: null, date: null, time: null),
    };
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
        body: Column(
          children: [
            _BlueHeader(
              count: _reservations.length,
              showCount: !_isLoading && !_isSessionExpired,
            ),
            if (_isLoading)
              const Expanded(
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_errorMessage != null)
              Expanded(
                child: _ErrorState(
                  message: _errorMessage!,
                  isSessionExpired: _isSessionExpired,
                  onRetry: _load,
                ),
              )
            else
              Expanded(
                child: Column(
                  children: [
                    const SizedBox(height: AppSpacing.lg),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                      ),
                      child: ReservationFilterBar(
                        filters: _filters(l10n),
                        selected: _selectedFilter,
                        onChanged: (value) =>
                            setState(() => _selectedFilter = value),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Expanded(child: _buildList(context, l10n)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(BuildContext context, AppLocalizations l10n) {
    final filtered = _filtered;
    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(
            l10n.reservationFilterToutes,
            textAlign: TextAlign.center,
            style: AppTextStyles.authSubtitle,
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      itemCount: filtered.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        final reservation = filtered[index];
        final dateInfo = _dateInfo(l10n, reservation);
        return ReservationCard(
          reservation: reservation,
          statusLabel: _statusLabel(l10n, reservation.status),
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
                _refreshReservation(reservation.id);
              }
            });
          },
        );
      },
    );
  }
}

/// Blue header that extends behind the Android status bar, matching the
/// existing "Réserver un nettoyement" screen. The status bar icons render
/// white over the blue and there is no gap between the status bar and
/// the header.
class _BlueHeader extends StatelessWidget {
  final int count;
  final bool showCount;

  const _BlueHeader({required this.count, required this.showCount});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      width: double.infinity,
      color: AppColors.primary,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.md,
            bottom: AppSpacing.lg,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.reservationsTitle,
                style: AppTextStyles.screenHeaderTitle,
              ),
              if (showCount)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.heroOverlay,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    l10n.reservationsCount(count),
                    style: AppTextStyles.chipText.copyWith(
                      color: AppColors.onPrimary,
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
                  'Réessayer',
                  style: AppTextStyles.ctaButton,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
