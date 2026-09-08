import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' show MediaType;
import '../models/reservation.dart';
import '../models/reservation_detail.dart';
import '../models/reservation_options.dart';

class ReservationApiException implements Exception {
  ReservationApiException({required this.message, this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => 'ReservationApiException: $message';
}

/// Response from POST /reservations
class CreatedReservation {
  const CreatedReservation({
    required this.id,
    required this.clientId,
    required this.status,
    required this.price,
    required this.createdAt,
  });

  final String id;
  final String clientId;
  final String status;
  final int price;
  final String createdAt;

  factory CreatedReservation.fromJson(Map<String, dynamic> json) {
    return CreatedReservation(
      id: json['id'] as String,
      clientId: json['clientId'] as String,
      status: json['status'] as String,
      price: json['price'] as int,
      createdAt: json['createdAt'] as String,
    );
  }
}

/// Response of POST /reservations/:id/cancel — the minimal shape the
/// backend's cancel endpoint returns.
class CancelledReservation {
  const CancelledReservation({
    required this.id,
    required this.status,
    this.cancelReason,
  });

  final String id;
  final String status;
  final String? cancelReason;

  factory CancelledReservation.fromJson(Map<String, dynamic> json) {
    return CancelledReservation(
      id: json['id'] as String,
      status: json['status'] as String,
      cancelReason: json['cancelReason'] as String?,
    );
  }
}

/// Represents a cleaning service from the backend.
class CleaningService {
  const CleaningService({
    required this.id,
    required this.key,
    required this.name,
  });

  final String id;
  final String key;
  final String name;

  factory CleaningService.fromJson(Map<String, dynamic> json) {
    return CleaningService(
      id: json['id'] as String,
      key: json['key'] as String,
      name: json['name'] as String,
    );
  }
}

/// Request payload for creating a reservation.
/// Maps Flutter state to the backend's expected format.
class CreateReservationRequest {
  const CreateReservationRequest({
    required this.address,
    required this.tankType,
    this.tankOrientation,
    required this.capacityLabel,
    required this.serviceIds,
    this.filterType,
    this.paintLength,
    this.paintWidth,
    this.paintHeight,
    this.additionalInfo,
    required this.photos,
    this.wilayaId,
    this.latitude,
    this.longitude,
    this.locationSource,
  });

  final String address;
  final String tankType;
  final String? tankOrientation;
  final String capacityLabel;
  final List<String> serviceIds;
  final String? filterType;
  final double? paintLength;
  final double? paintWidth;
  final double? paintHeight;
  final String? additionalInfo;

  /// Server-generated opaque storage keys, one per previously uploaded
  /// photo. The reservation create endpoint enforces 2 ≤ count ≤ 5.
  final List<CreateReservationPhotoRef> photos;

  /// Optional client-supplied wilaya ID. Today the client UI does not
  /// collect it; the backend accepts it for the rare case where the
  /// caller has already resolved a Wilaya (e.g. a worker assignment
  /// flow). When null, the backend leaves `Reservation.wilayaId` NULL
  /// and a future worker-assignment phase will resolve and populate it.
  final int? wilayaId;

  /// GPS coordinates captured by the location picker. Stored as
  /// Decimal(9, 6) on the server. The backend will eventually use them
  /// to resolve a Wilaya server-side; the client never invents one.
  final double? latitude;
  final double? longitude;

  /// `MAP_PIN` or `CURRENT_LOCATION` — matches the backend's
  /// `LocationSource` enum. Tells the future server-side wilaya
  /// resolution which UI flow produced these coordinates.
  final String? locationSource;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'address': address,
      'tankType': tankType,
      'capacityLabel': capacityLabel,
      'serviceIds': serviceIds,
      'photos': photos.map((p) => p.toJson()).toList(),
    };

    if (tankOrientation != null) {
      map['tankOrientation'] = tankOrientation;
    }
    if (filterType != null) {
      map['filterType'] = filterType;
    }
    if (paintLength != null) {
      map['paintLength'] = paintLength;
    }
    if (paintWidth != null) {
      map['paintWidth'] = paintWidth;
    }
    if (paintHeight != null) {
      map['paintHeight'] = paintHeight;
    }
    if (additionalInfo != null && additionalInfo!.isNotEmpty) {
      map['additionalInfo'] = additionalInfo;
    }
    if (wilayaId != null) {
      map['wilayaId'] = wilayaId;
    }
    if (latitude != null) {
      map['latitude'] = latitude;
    }
    if (longitude != null) {
      map['longitude'] = longitude;
    }
    if (locationSource != null) {
      map['locationSource'] = locationSource;
    }

    return map;
  }
}

/// A single previously-uploaded photo, referenced by its opaque
/// server-generated storage key.
class CreateReservationPhotoRef {
  const CreateReservationPhotoRef({required this.storageKey});

  final String storageKey;

  Map<String, dynamic> toJson() => {'storageKey': storageKey};
}

/// Maps CleaningService database keys to service IDs.
/// These keys match the backend seed data.
class CleaningServiceMapper {
  static const String nettoyageKey = 'NETTOYAGE';
  static const String filtreKey = 'FILTRE';
  static const String pompeKey = 'POMPE';
  static const String peintureKey = 'PEINTURE';
  static const String tamponKey = 'TAMPON';

  /// Resolves Flutter ServiceKind to backend CleaningService keys.
  static List<String> mapServiceKindsToKeys(Set<ServiceKind> kinds) {
    return kinds.map((kind) {
      switch (kind) {
        case ServiceKind.nettoyage:
          return nettoyageKey;
        case ServiceKind.installationFiltre:
          return filtreKey;
        case ServiceKind.maintenancePompe:
          return pompeKey;
        case ServiceKind.peinture:
          return peintureKey;
        case ServiceKind.installationTampon:
          return tamponKey;
      }
    }).toList();
  }

  /// Resolves backend service keys to UUIDs from fetched services.
  static List<String> resolveServiceIds(
    Set<ServiceKind> kinds,
    List<CleaningService> services,
  ) {
    final keys = mapServiceKindsToKeys(kinds);
    final ids = <String>[];

    for (final key in keys) {
      final service = services.cast<CleaningService?>().firstWhere(
            (s) => s?.key == key,
            orElse: () => null,
          );
      if (service != null) {
        ids.add(service.id);
      }
    }

    return ids;
  }
}

class ReservationApiService {
  ReservationApiService({
    http.Client? client,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? _defaultBaseUrl;

  static const String _defaultBaseUrl = 'http://192.168.1.16:3000';

  final http.Client _client;
  final String _baseUrl;

  /// Fetches active cleaning services from the backend.
  /// Returns a list of services with their IDs and keys.
  Future<List<CleaningService>> getServices() async {
    final uri = Uri.parse('$_baseUrl/services');

    final response = await _client.get(uri);

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      if (json['status'] == 'ok' && json['services'] != null) {
        final servicesList = json['services'] as List<dynamic>;
        return servicesList
            .map((s) => CleaningService.fromJson(s as Map<String, dynamic>))
            .toList();
      }
      throw ReservationApiException(
        message: 'Invalid server response',
        statusCode: response.statusCode,
      );
    }

    throw ReservationApiException(
      message: 'Failed to fetch services',
      statusCode: response.statusCode,
    );
  }

  /// Fetches the authenticated client's reservation history, newest
  /// first. The server determines the client from the access token —
  /// no client/user identifier is ever read from the request.
  Future<List<Reservation>> getReservations({
    required String accessToken,
  }) async {
    final uri = Uri.parse('$_baseUrl/reservations');

    final response = await _client.get(
      uri,
      headers: {
        'Authorization': 'Bearer $accessToken',
      },
    );

    if (response.statusCode == 200) {
      try {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['status'] == 'ok' && json['reservations'] is List) {
          final list = json['reservations'] as List<dynamic>;
          return list
              .whereType<Map<String, dynamic>>()
              .map(Reservation.fromJson)
              .toList();
        }
        throw ReservationApiException(
          message: 'Invalid server response',
          statusCode: response.statusCode,
        );
      } on ReservationApiException {
        rethrow;
      } catch (_) {
        throw ReservationApiException(
          message: 'Invalid server response',
          statusCode: response.statusCode,
        );
      }
    }

    try {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final message = json['message'] as String? ?? 'Failed to load history';
      throw ReservationApiException(
        message: message,
        statusCode: response.statusCode,
      );
    } catch (e) {
      if (e is ReservationApiException) rethrow;
      throw ReservationApiException(
        message: 'Failed to load history',
        statusCode: response.statusCode,
      );
    }
  }

  /// Fetches a single reservation's full details from
  /// `GET /reservations/:id`. The server determines ownership from the
  /// access token — the client only supplies the reservation id. Price,
  /// status, and all other fields come from the server response.
  Future<ReservationDetail> getReservationById({
    required String id,
    required String accessToken,
  }) async {
    final uri = Uri.parse('$_baseUrl/reservations/$id');

    final response = await _client.get(
      uri,
      headers: {
        'Authorization': 'Bearer $accessToken',
      },
    );

    if (response.statusCode == 200) {
      try {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['status'] == 'ok' &&
            json['reservation'] is Map<String, dynamic>) {
          return ReservationDetail.fromJson(
            json['reservation'] as Map<String, dynamic>,
          );
        }
        throw ReservationApiException(
          message: 'Invalid server response',
          statusCode: response.statusCode,
        );
      } on ReservationApiException {
        rethrow;
      } catch (_) {
        throw ReservationApiException(
          message: 'Invalid server response',
          statusCode: response.statusCode,
        );
      }
    }

    try {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final message =
          json['message'] as String? ?? 'Failed to load reservation';
      throw ReservationApiException(
        message: message,
        statusCode: response.statusCode,
      );
    } catch (e) {
      if (e is ReservationApiException) rethrow;
      throw ReservationApiException(
        message: 'Failed to load reservation',
        statusCode: response.statusCode,
      );
    }
  }

  /// Fetches a single reservation photo (raw image bytes) via the
  /// authenticated `GET /reservations/:id/photos/:photoId` endpoint.
  ///
  /// The endpoint is owner-protected: the server only serves photos
  /// belonging to a reservation owned by the access-token user, and
  /// never exposes storage keys or filesystem paths. Because it requires
  /// the Bearer token, the client fetches bytes here and renders them
  /// with `Image.memory` — plain `Image.network` cannot attach the
  /// Authorization header.
  Future<Uint8List> fetchReservationPhotoBytes({
    required String reservationId,
    required String photoId,
    required String accessToken,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/reservations/$reservationId/photos/$photoId',
    );

    final response = await _client.get(
      uri,
      headers: {
        'Authorization': 'Bearer $accessToken',
      },
    );

    if (response.statusCode == 200) return response.bodyBytes;

    try {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final message =
          json['message'] as String? ?? 'Failed to load photo';
      throw ReservationApiException(
        message: message,
        statusCode: response.statusCode,
      );
    } catch (e) {
      if (e is ReservationApiException) rethrow;
      throw ReservationApiException(
        message: 'Failed to load photo',
        statusCode: response.statusCode,
      );
    }
  }

  /// Cancels a reservation owned by the authenticated client via
  /// `POST /reservations/:id/cancel`. The server determines ownership
  /// from the access token — the client only supplies the reservation
  /// id and the cancellation reason.
  ///
  /// Throws a [ReservationApiException] when the server rejects the
  /// cancellation:
  ///  * 400 — invalid/missing reason (server-validated).
  ///  * 401 — session expired.
  ///  * 404 — reservation missing or not owned by this client.
  ///  * 409 — reservation no longer cancellable (TERMINEE / ANNULEE).
  Future<CancelledReservation> cancelReservation({
    required String id,
    required String reason,
    required String accessToken,
  }) async {
    final uri = Uri.parse('$_baseUrl/reservations/$id/cancel');

    final response = await _client.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode({'reason': reason}),
    );

    if (response.statusCode == 200) {
      try {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['status'] == 'ok' &&
            json['reservation'] is Map<String, dynamic>) {
          return CancelledReservation.fromJson(
            json['reservation'] as Map<String, dynamic>,
          );
        }
        throw ReservationApiException(
          message: 'Invalid server response',
          statusCode: response.statusCode,
        );
      } on ReservationApiException {
        rethrow;
      } catch (_) {
        throw ReservationApiException(
          message: 'Invalid server response',
          statusCode: response.statusCode,
        );
      }
    }

    try {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final message =
          json['message'] as String? ?? 'Failed to cancel reservation';
      throw ReservationApiException(
        message: message,
        statusCode: response.statusCode,
      );
    } catch (e) {
      if (e is ReservationApiException) rethrow;
      throw ReservationApiException(
        message: 'Failed to cancel reservation',
        statusCode: response.statusCode,
      );
    }
  }

  /// Creates a new reservation.
  /// Requires a valid access token for authentication.
  /// Returns the created reservation with server-calculated price.
  Future<CreatedReservation> createReservation({
    required CreateReservationRequest request,
    required String accessToken,
  }) async {
    final uri = Uri.parse('$_baseUrl/reservations');

    final response = await _client.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
      body: jsonEncode(request.toJson()),
    );

    if (response.statusCode == 201) {
      try {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['status'] == 'ok' && json['reservation'] != null) {
          return CreatedReservation.fromJson(
            json['reservation'] as Map<String, dynamic>,
          );
        }
        throw ReservationApiException(
          message: 'Invalid server response',
          statusCode: response.statusCode,
        );
      } on ReservationApiException {
        rethrow;
      } catch (_) {
        throw ReservationApiException(
          message: 'Invalid server response',
          statusCode: response.statusCode,
        );
      }
    }

    // Parse error message if available
    try {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final message = json['message'] as String? ?? 'Reservation failed';
      throw ReservationApiException(
        message: message,
        statusCode: response.statusCode,
      );
    } catch (e) {
      if (e is ReservationApiException) rethrow;
      throw ReservationApiException(
        message: 'Reservation failed',
        statusCode: response.statusCode,
      );
    }
  }

  /// Uploads a single reservation photo to the backend and returns the
  /// opaque server-generated [storageKey] that the reservation create
  /// endpoint expects.
  ///
  /// [fileBytes], [filename] and [contentType] are sent as a single
  /// multipart/form-data field named `file`. The server validates the
  /// MIME type, enforces a maximum size, and never trusts the
  /// client-provided filename as the storage key.
  Future<String> uploadPhoto({
    required List<int> fileBytes,
    required String filename,
    required String contentType,
    required String accessToken,
  }) async {
    final uri = Uri.parse('$_baseUrl/uploads/reservation-photo');

    final mediaType = _mediaTypeOrNull(contentType);
    final multipart = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $accessToken'
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          fileBytes,
          filename: filename,
          contentType: mediaType,
        ),
      );

    final streamed = await _client.send(multipart);
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode == 201) {
      try {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final key = json['storageKey'];
        if (json['status'] != 'ok' || key is! String || key.isEmpty) {
          throw ReservationApiException(
            message: 'Invalid server response',
            statusCode: response.statusCode,
          );
        }
        return key;
      } on ReservationApiException {
        rethrow;
      } catch (_) {
        throw ReservationApiException(
          message: 'Invalid server response',
          statusCode: response.statusCode,
        );
      }
    }

    try {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final message = json['message'] as String? ?? 'Photo upload failed';
      throw ReservationApiException(
        message: message,
        statusCode: response.statusCode,
      );
    } catch (e) {
      if (e is ReservationApiException) rethrow;
      throw ReservationApiException(
        message: 'Photo upload failed',
        statusCode: response.statusCode,
      );
    }
  }

  static MediaType? _mediaTypeOrNull(String contentType) {
    final parts = contentType.split('/');
    if (parts.length != 2) return null;
    return MediaType(parts[0].trim(), parts[1].trim());
  }
}
