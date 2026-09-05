import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'geocoding_service.dart';

/// Public Nominatim HTTP implementation. Kept narrow on purpose: only
/// the two operations the picker uses, both gated by explicit user
/// intent (reverse after a stable map position, search on submit).
class NominatimGeocodingService implements GeocodingService {
  NominatimGeocodingService({
    http.Client? client,
    this._baseUrl = 'https://nominatim.openstreetmap.org',
    this._userAgent = 'TempClean/1.0 (contact@tempclean.example)',
    this._acceptLanguage = 'fr',
  })  : _client = client ?? http.Client();

  final http.Client _client;
  final String _baseUrl;
  final String _userAgent;
  final String _acceptLanguage;

  static const Duration _timeout = Duration(seconds: 8);

  @override
  Future<GeocodingResult<ResolvedAddress>> reverseGeocode(
    LatLng point,
  ) async {
    final uri = Uri.parse(
      '$_baseUrl/reverse?format=jsonv2&lat=${point.latitude}'
      '&lon=${point.longitude}&zoom=18'
      '&accept-language=$_acceptLanguage',
    );
    try {
      final response = await _client
          .get(uri, headers: _headers())
          .timeout(_timeout);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body is Map<String, dynamic>) {
          final displayName = (body['display_name'] as String?)?.trim();
          return GeocodingResult.success(
            ResolvedAddress(
              displayName:
                  displayName != null && displayName.isNotEmpty
                      ? displayName
                      : null,
              point: point,
            ),
          );
        }
      }
      return const GeocodingResult.failure('Adresse indisponible');
    } catch (_) {
      return const GeocodingResult.failure('Adresse indisponible (hors ligne)');
    }
  }

  @override
  Future<GeocodingResult<List<PlaceSuggestion>>> searchPlaces(
    String query,
  ) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const GeocodingResult.success(<PlaceSuggestion>[]);
    }
    final uri = Uri.parse(
      '$_baseUrl/search?format=jsonv2'
      '&q=${Uri.encodeQueryComponent(trimmed)}'
      '&limit=5'
      '&accept-language=$_acceptLanguage'
      '&addressdetails=0',
    );
    try {
      final response = await _client
          .get(uri, headers: _headers())
          .timeout(_timeout);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body is List) {
          final results = body
              .whereType<Map<String, dynamic>>()
              .map(_PlaceSuggestion.fromJson)
              .where((s) => s.displayName.isNotEmpty)
              .map((s) => PlaceSuggestion(
                displayName: s.displayName,
                latitude: s.lat,
                longitude: s.lon,
              ))
              .toList();
          return GeocodingResult.success(results);
        }
      }
      return const GeocodingResult.failure('Recherche indisponible');
    } catch (_) {
      return const GeocodingResult.failure('Recherche indisponible (hors ligne)');
    }
  }

  Map<String, String> _headers() => {
        'User-Agent': _userAgent,
        'Accept-Language': _acceptLanguage,
      };
}

class _PlaceSuggestion {
  const _PlaceSuggestion({
    required this.displayName,
    required this.lat,
    required this.lon,
  });

  final String displayName;
  final double lat;
  final double lon;

  factory _PlaceSuggestion.fromJson(Map<String, dynamic> json) {
    return _PlaceSuggestion(
      displayName: (json['display_name'] as String?) ?? '',
      lat: double.tryParse((json['lat'] as String?) ?? '') ?? 0.0,
      lon: double.tryParse((json['lon'] as String?) ?? '') ?? 0.0,
    );
  }
}
