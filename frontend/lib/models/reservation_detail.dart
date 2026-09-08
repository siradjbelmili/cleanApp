import 'reservation.dart';

/// Optional provider snapshot shown on the details screen when a worker
/// has been assigned. This is UI-only for now — call / WhatsApp actions
/// are not wired, and there is no worker backend.
class ReservationProviderPreview {
  final String name;
  final double? rating;
  final int? reviewCount;

  const ReservationProviderPreview({
    required this.name,
    this.rating,
    this.reviewCount,
  });
}

/// Frontend reservation-detail object used by the tracking screen.
///
/// Shaped so a future `GET /reservations/:id` payload can populate it
/// without changing the screen layout. Until that endpoint exists, the
/// screen renders from a locally provided instance or [previewFromCreated].
class ReservationDetail {
  final String id;
  final ReservationStatus status;
  final String? createdAtLabel;
  final List<String> services;

  /// Backend service keys aligned with [services], used to resolve the
  /// canonical localized label in the details UI. Empty for previews.
  final List<String> serviceKeys;

  /// Opaque ids of the reservation photos (server-authoritative), each
  /// fetchable through the authenticated photo endpoint. Empty when the
  /// backend response predates photo ids or for local previews.
  final List<String> photoIds;

  final String tankType;
  final String capacity;
  final String address;
  final String? addressLine2;
  final int? price;
  final String? scheduledDate;
  final String? scheduledTime;
  final String? additionalInfo;
  final int photoCount;
  final ReservationProviderPreview? provider;

  const ReservationDetail({
    required this.id,
    required this.status,
    this.createdAtLabel,
    this.services = const [],
    this.serviceKeys = const [],
    this.photoIds = const [],
    required this.tankType,
    required this.capacity,
    required this.address,
    this.addressLine2,
    this.price,
    this.scheduledDate,
    this.scheduledTime,
    this.additionalInfo,
    this.photoCount = 0,
    this.provider,
  });

  bool get canCancel =>
      status == ReservationStatus.searching ||
      status == ReservationStatus.confirmed;

  bool get showProviderCard =>
      provider != null &&
      (status == ReservationStatus.confirmed ||
          status == ReservationStatus.completed);

  ReservationDetail copyWith({
    String? id,
    ReservationStatus? status,
    String? createdAtLabel,
    List<String>? services,
    String? tankType,
    String? capacity,
    String? address,
    String? addressLine2,
    int? price,
    String? scheduledDate,
    String? scheduledTime,
    String? additionalInfo,
    int? photoCount,
    ReservationProviderPreview? provider,
    bool clearProvider = false,
  }) {
    return ReservationDetail(
      id: id ?? this.id,
      status: status ?? this.status,
      createdAtLabel: createdAtLabel ?? this.createdAtLabel,
      services: services ?? this.services,
      tankType: tankType ?? this.tankType,
      capacity: capacity ?? this.capacity,
      address: address ?? this.address,
      addressLine2: addressLine2 ?? this.addressLine2,
      price: price ?? this.price,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      additionalInfo: additionalInfo ?? this.additionalInfo,
      photoCount: photoCount ?? this.photoCount,
      provider: clearProvider ? null : (provider ?? this.provider),
    );
  }

  /// Build a [ReservationDetail] from the `reservation` object returned
  /// by `GET /reservations/:id`. Reuses [Reservation.fromJson] for the
  /// fields the history list already parses (status, services, tank,
  /// capacity, location, schedule) and adds the detail-only fields:
  /// `createdAtLabel`, `wilayaName` (as [addressLine2]), `additionalInfo`
  /// and `photoCount`. Unknown fields are ignored.
  factory ReservationDetail.fromJson(Map<String, dynamic> json) {
    final base = Reservation.fromJson(json);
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
    final photoIds = (json['photoIds'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toList();

    return ReservationDetail(
      id: base.id,
      status: base.status,
      createdAtLabel: json['createdAtLabel'] as String?,
      services: services.isEmpty ? [base.serviceName] : services,
      serviceKeys:
          services.isEmpty ? const <String>[] : serviceKeys,
      photoIds: photoIds,
      tankType: base.reservoirType,
      capacity: base.capacity,
      address: base.location,
      addressLine2: json['wilayaName'] as String?,
      price: json['price'] as int?,
      scheduledDate: base.scheduledDate,
      scheduledTime: base.scheduledTime,
      additionalInfo: json['additionalInfo'] as String?,
      photoCount: (json['photoCount'] as int?) ?? 0,
    );
  }

  /// Map a history-list [Reservation] into a details object. Populates
  /// realistic preview data for photos, price, and notes for UI testing.
  factory ReservationDetail.fromReservation(Reservation reservation) {
    final services = reservation.serviceName
        .split(RegExp(r'\s*\+\s*'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    return ReservationDetail(
      id: reservation.id,
      status: reservation.status,
      services: services.isEmpty ? [reservation.serviceName] : services,
      tankType: reservation.reservoirType,
      capacity: reservation.capacity,
      address: reservation.location,
      scheduledDate: reservation.scheduledDate,
      scheduledTime: reservation.scheduledTime,
      provider: reservation.worker == null || reservation.worker!.isEmpty
          ? null
          : ReservationProviderPreview(name: reservation.worker!),
      price: 6500,
      photoCount: 3,
      additionalInfo: 'Le réservoir est situé au sous-sol. Accès par la porte latérale.',
    );
  }

  /// Local preview used after booking confirmation, when only the new
  /// reservation id and price are known. Does not call any API.
  factory ReservationDetail.previewFromCreated({
    required String id,
    required int price,
  }) {
    return searchingPreview.copyWith(id: id, price: price);
  }

  /// Searching-state preview matching the Figma tracking screen.
  static const ReservationDetail searchingPreview = ReservationDetail(
    id: 'preview-searching',
    status: ReservationStatus.searching,
    createdAtLabel: '29 juillet 2024',
    services: [
      'Nettoyage et désinfection',
      'Installation d\'un filtre',
      'Maintenance de la pompe',
    ],
    tankType: 'Bâche à eau',
    capacity: '5000 L',
    address: 'Sétif, Algérie',
    addressLine2: 'Cité El Hidhab, Bâtiment C3',
    price: 6500,
    additionalInfo:
        'Le réservoir est situé au sous-sol. Accès par la porte latérale.',
    photoCount: 5,
  );

  /// Confirmed-state preview matching the Figma tracking screen.
  static const ReservationDetail confirmedPreview = ReservationDetail(
    id: 'preview-confirmed',
    status: ReservationStatus.confirmed,
    createdAtLabel: '29 juillet 2024',
    services: [
      'Nettoyage et désinfection',
      'Installation d\'un filtre',
      'Maintenance de la pompe',
    ],
    tankType: 'Bâche à eau',
    capacity: '5000 L',
    address: 'Sétif, Algérie',
    addressLine2: 'Cité El Hidhab, Bâtiment C3',
    price: 6500,
    scheduledDate: '29 juillet 2024',
    additionalInfo:
        'Le réservoir est situé au sous-sol. Accès par la porte latérale.',
    photoCount: 5,
    provider: ReservationProviderPreview(
      name: 'Ahmed Benali',
      rating: 4.8,
      reviewCount: 122,
    ),
  );

  static const ReservationDetail completedPreview = ReservationDetail(
    id: 'preview-completed',
    status: ReservationStatus.completed,
    createdAtLabel: '29 juillet 2024',
    services: ['Nettoyage et désinfection'],
    tankType: 'Bâche à eau',
    capacity: '5000 L',
    address: 'Sétif, Algérie',
    addressLine2: 'Cité El Hidhab, Bâtiment C3',
    price: 6500,
    photoCount: 3,
    provider: ReservationProviderPreview(
      name: 'Ahmed Benali',
      rating: 4.8,
      reviewCount: 122,
    ),
  );

  static const ReservationDetail cancelledPreview = ReservationDetail(
    id: 'preview-cancelled',
    status: ReservationStatus.cancelled,
    createdAtLabel: '29 juillet 2024',
    services: ['Nettoyage et désinfection'],
    tankType: 'Bâche à eau',
    capacity: '5000 L',
    address: 'Sétif, Algérie',
    price: 6500,
  );
}
