import '../l10n/app_localizations.dart';
import '../models/reservation.dart';
import '../models/reservation_detail.dart';

/// Canonical, localized label for a cleaning-service backend key — the
/// SAME full names shown in the reservation service-selection screen
/// (e.g. "Nettoyage et désinfection" for `NETTOYAGE`). Returns null for
/// unknown/legacy keys so callers can fall back to the stored name.
///
/// This is the single client-side map from service key to display name;
/// the card, the details list, and any future widget all go through it.
String? canonicalServiceName(AppLocalizations l10n, String key) {
  return switch (key) {
    'NETTOYAGE' => l10n.cleaningService,
    'FILTRE' => l10n.filterService,
    'POMPE' => l10n.pumpService,
    'PEINTURE' => l10n.paintingService,
    'TAMPON' => l10n.tamponService,
    _ => null,
  };
}

/// Localized title for a single reservation service entry.
///
/// Prefers the canonical localized name when the backend key is known;
/// otherwise falls back to the name the backend stored (covers legacy
/// rows, previews and hand-built fixtures).
String reservationServiceLabel(
  AppLocalizations l10n, {
  required String key,
  required String name,
}) {
  return canonicalServiceName(l10n, key) ?? name;
}

/// Card/list main title: canonical localized name of the primary
/// (first) selected service, with ` +N` appended when other services
/// were also selected (mirrors [Reservation.serviceSummary] but uses the
/// canonical localized names). Falls back to the stored service name
/// when no key/name data is available.
String reservationCardTitle(AppLocalizations l10n, Reservation reservation) {
  final services = reservation.services;
  final keys = reservation.serviceKeys;
  if (services.isEmpty) {
    // A reservation without individual service data falls back to the
    // backend `serviceName` — except when that value is merely the raw
    // tank-type code (CITERNE / BACHE_A_EAU), which is never a real
    // service title. In that case the localized tank label is a clearer
    // main title than an uppercase internal code.
    final raw = reservation.serviceName.trim().toUpperCase();
    if (raw == 'CITERNE' || raw == 'BACHE_A_EAU') {
      return reservation.reservoirType;
    }
    return reservation.serviceName;
  }

  final primaryKey = keys.isNotEmpty ? keys.first : '';
  final primaryLabel =
      reservationServiceLabel(l10n, key: primaryKey, name: services.first);
  final extra = services.length - 1;
  return extra > 0 ? '$primaryLabel  +$extra' : primaryLabel;
}

/// Canonical localized labels for a details screen's service list.
List<String> reservationDetailServiceLabels(
  AppLocalizations l10n,
  ReservationDetail detail,
) {
  return [
    for (var i = 0; i < detail.services.length; i++)
      reservationServiceLabel(
        l10n,
        key: i < detail.serviceKeys.length ? detail.serviceKeys[i] : '',
        name: detail.services[i],
      ),
  ];
}

/// Localized status badge label for a reservation, shared by the Home
/// recent-reservation card and the history list.
String reservationStatusLabel(
  AppLocalizations l10n,
  ReservationStatus status,
) {
  return switch (status) {
    ReservationStatus.searching => l10n.reservationStatusSearching,
    ReservationStatus.confirmed => l10n.reservationStatusConfirmed,
    ReservationStatus.completed => l10n.reservationStatusCompleted,
    ReservationStatus.cancelled => l10n.reservationStatusCancelled,
  };
}

/// Date info to render on a reservation card, depending on its status:
/// * EN RECHERCHE / ANNULÉE — nothing (no date is shown).
/// * CONFIRMÉE — a single composed line: `Prévu le 12 sept. 2026 à 10:00`.
/// * TERMINÉE — actual completion date only (no time, no `Prévu le`).
///
/// The backend now records a real `completedAt` server-side when the
/// reservation becomes TERMINEE and exposes it as `completedDate`.
/// TERMINÉE reservations without one (older rows) still render no date
/// rather than inventing it.
({String? label, String? date, String? time}) reservationDateInfo(
  AppLocalizations l10n,
  Reservation reservation,
) {
  return switch (reservation.status) {
    ReservationStatus.confirmed
        when reservation.scheduledDate != null &&
            reservation.scheduledTime != null => (
      label: null,
      date: l10n.reservationScheduledAt(
        reservation.scheduledDate!,
        reservation.scheduledTime!,
      ),
      time: null,
    ),
    ReservationStatus.confirmed => (
      label: null,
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