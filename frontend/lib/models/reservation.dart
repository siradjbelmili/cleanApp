import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Reservation status shown as a colored badge.
enum ReservationStatus { searching, confirmed, completed, cancelled }

/// Extension carrying the badge colors for each status.
extension ReservationStatusDetails on ReservationStatus {
  /// Dot + badge text color for the status.
  Color get color => switch (this) {
    ReservationStatus.searching => AppColors.statusSearching,
    ReservationStatus.confirmed => AppColors.statusConfirmed,
    ReservationStatus.completed => AppColors.infoAccent,
    ReservationStatus.cancelled => AppColors.statusCancelled,
  };

  Color get background => switch (this) {
    ReservationStatus.searching => AppColors.statusSearchingBg,
    ReservationStatus.confirmed => AppColors.statusConfirmedBg,
    ReservationStatus.completed => AppColors.infoAccentBg,
    ReservationStatus.cancelled => AppColors.statusCancelledBg,
  };

  /// Parse the backend `ReservationStatus` enum value into the local UI
  /// enum. Unknown values fall back to [ReservationStatus.searching] so
  /// the UI never crashes on a new server-side status.
  static ReservationStatus fromBackend(String? raw) {
    return switch (raw) {
      'EN_RECHERCHE' => ReservationStatus.searching,
      'CONFIRMEE' => ReservationStatus.confirmed,
      'TERMINEE' => ReservationStatus.completed,
      'ANNULEE' => ReservationStatus.cancelled,
      _ => ReservationStatus.searching,
    };
  }
}

/// A single reservation shown on the "Mes réservations" screen.
///
/// Date fields are status-specific so their meaning is never ambiguous:
/// * [scheduledDate] / [scheduledTime] — the agreed cleaning appointment
///   (used by CONFIRMÉE reservations).
/// * [completedDate] — when the cleaning was actually carried out
///   (used by TERMINÉE reservations).
/// * EN RECHERCHE and ANNULÉE reservations carry no date.
class Reservation {
  final String id;
  final ReservationStatus status;
  final String serviceName;

  /// Individual selected services (names returned by the backend),
  /// used to render the card title as "primary service + N". The full
  /// list stays visible on the Reservation Details screen.
  final List<String> services;

  /// Backend service keys (`NETTOYAGE`, `FILTRE`, ...) aligned with
  /// [services]. Used to resolve the canonical localized service label
  /// on cards/details. Empty for legacy/manually-built reservations.
  final List<String> serviceKeys;

  final String reservoirType;
  final String capacity;
  final String location;
  final String? scheduledDate;
  final String? scheduledTime;
  final String? completedDate;
  final String? worker;

  const Reservation({
    required this.id,
    required this.status,
    required this.serviceName,
    this.services = const [],
    this.serviceKeys = const [],
    required this.reservoirType,
    required this.capacity,
    required this.location,
    this.scheduledDate,
    this.scheduledTime,
    this.completedDate,
    this.worker,
  });

  /// Card title: the first/primary selected service, with ` +N` appended
  /// when additional services were selected (e.g. `Nettoyage et
  /// désinfection  +2`). Falls back to [serviceName] when the individual
  /// service list is empty.
  String get serviceSummary {
    if (services.isEmpty) return serviceName;
    final extra = services.length - 1;
    return extra > 0 ? '${services.first}  +$extra' : services.first;
  }

  /// Build a [Reservation] from a `GET /reservations` JSON entry. The
  /// backend response carries:
  ///   id, status, price, createdAt, address, wilayaName, location,
  ///   tankType, tankOrientation, capacityLabel, services, serviceName,
  ///   scheduledDate?, scheduledTime?, completedDate?
  /// Unknown fields are ignored. Missing required fields throw.
  factory Reservation.fromJson(Map<String, dynamic> json) {
    final entries = (json['services'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((s) => (
              key: (s['key'] as String?) ?? '',
              name: (s['name'] as String?) ?? '',
            ))
        .where((e) => e.name.isNotEmpty)
        .toList();
    final services = [for (final e in entries) e.name];
    final serviceKeys = [for (final e in entries) e.key];

    final serviceName = (json['serviceName'] as String?) ??
        (services.isNotEmpty ? services.join(' + ') : '');

    return Reservation(
      id: json['id'] as String,
      status: ReservationStatusDetails.fromBackend(
        json['status'] as String?,
      ),
      serviceName: serviceName,
      services: services,
      serviceKeys: serviceKeys,
      reservoirType: _tankTypeLabel(json['tankType'] as String?),
      capacity: (json['capacityLabel'] as String?) ?? '',
      location: (json['location'] as String?) ??
          ([
            json['address'] as String?,
            json['wilayaName'] as String?,
          ].whereType<String>().join(', ')),
      scheduledDate: json['scheduledDate'] as String?,
      scheduledTime: json['scheduledTime'] as String?,
      // Real completion date, server-recorded when the reservation
      // became TERMINEE (backend provides it as a pre-formatted French
      // short date). Null for every other status — never derived or
      // faked client-side.
      completedDate: json['completedDate'] as String?,
      worker: null,
    );
  }

  /// Mock data standing in for the development/UI-design phase. The
  /// history screen no longer reads this; it is kept so that
  /// component-level previews and existing tests still have something
  /// to display.
  static List<Reservation> get mockData => [
    const Reservation(
      id: '1',
      status: ReservationStatus.searching,
      serviceName: 'Nettoyage + maintenance',
      reservoirType: 'Bache a eau',
      capacity: '5000L',
      location: 'Constantine, Ain Smara',
    ),
    const Reservation(
      id: '2',
      status: ReservationStatus.confirmed,
      serviceName: 'Nettoyage et désinfection',
      reservoirType: 'Citerne',
      capacity: '10 000L',
      location: 'Alger, Hydra',
      scheduledDate: '01 Août 2026',
      scheduledTime: '09:00',
      worker: 'Karim B.',
    ),
    const Reservation(
      id: '3',
      status: ReservationStatus.completed,
      serviceName: 'Installation d\'un filtre',
      reservoirType: 'Citerne',
      capacity: '1500 - 5000L',
      location: 'Oran, Bir El Djir',
      completedDate: '15 Juil 2026',
      worker: 'Mourad L.',
    ),
    const Reservation(
      id: '4',
      status: ReservationStatus.cancelled,
      serviceName: 'Peinture résine',
      reservoirType: 'Bâche à eau',
      capacity: '2000L',
      location: 'Blida, Boufarik',
    ),
    const Reservation(
      id: '5',
      status: ReservationStatus.confirmed,
      serviceName: 'Maintenance de la pompe',
      reservoirType: 'Citerne',
      capacity: '6000 - 10 000L',
      location: 'Sétif, El Eulma',
      scheduledDate: '05 Août 2026',
      scheduledTime: '14:00',
    ),
  ];
}

String _tankTypeLabel(String? raw) {
  return switch (raw) {
    'CITERNE' => 'Citerne',
    'BACHE_A_EAU' => 'Bâche à eau',
    _ => raw ?? '',
  };
}
