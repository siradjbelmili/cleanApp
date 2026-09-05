import 'package:latlong2/latlong.dart';

/// A single Nominatim search result, distilled to the fields the
/// location picker UI needs.
class PlaceSuggestion {
  const PlaceSuggestion({
    required this.displayName,
    required this.latitude,
    required this.longitude,
  });

  final String displayName;
  final double latitude;
  final double longitude;
}

/// Reverse-geocoded address for a coordinate. Carries the display name
/// (or `null` if the upstream provider returned nothing useful) and the
/// original coordinates so the caller can keep the map in sync.
class ResolvedAddress {
  const ResolvedAddress({required this.displayName, required this.point});

  final String? displayName;
  final LatLng point;
}

/// Thin wrapper around the public Nominatim HTTP API. The public
/// Nominatim service MUST NOT be used for live keystroke autocomplete;
/// the picker only calls [searchPlaces] from an explicit user action
/// (search button / keyboard submit).
///
/// Reverse-geocoding is debounced by the caller (the picker layer) to
/// stay within the provider's usage policy (≤ 1 req/sec with a
/// descriptive `User-Agent`).
abstract class GeocodingService {
  /// Reverse-geocodes a coordinate. Returns a `displayName` suitable for
  /// showing in the address card. Never throws — network/parse errors
  /// are returned as a [GeocodingResult] with `success: false` so the
  /// caller can show "Address unavailable" without an error popup.
  Future<GeocodingResult<ResolvedAddress>> reverseGeocode(LatLng point);

  /// Forward-geocodes a free-text query. Only called from an explicit
  /// user action — never on every keystroke. Returns up to 5 results.
  Future<GeocodingResult<List<PlaceSuggestion>>> searchPlaces(String query);
}

class GeocodingResult<T> {
  const GeocodingResult.success(this.data)
      : success = true,
        error = null;

  const GeocodingResult.failure(this.error)
      : success = false,
        data = null;

  final bool success;
  final T? data;
  final String? error;
}
