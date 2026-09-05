import 'package:latlong2/latlong.dart';

import 'geocoding_service.dart';
import 'geolocator_adapter.dart';
import 'nominatim_geocoding_service.dart';

export 'geolocator_adapter.dart' show LocationPermissionState;

/// Outcome of [LocationService.ensurePermission]. The picker uses this
/// to decide whether to auto-locate the user or show the
/// "enable location" banner.
class LocationPermissionOutcome {
  const LocationPermissionOutcome({required this.state, this.error});

  final LocationPermissionState state;

  /// Optional human-readable error (e.g. "Location services are off").
  final String? error;
}

/// Outcome of a single "get my current location" call.
class CurrentLocationResult {
  const CurrentLocationResult({
    required this.state,
    this.point,
    this.address,
    this.error,
  });

  /// `granted` when the picker should auto-center the map on the
  /// returned point. `denied` / `permanentlyDenied` when the user
  /// must opt in via the in-app banner. `serviceDisabled` when the
  /// device-wide location toggle is off.
  final CurrentLocationState state;
  final LatLng? point;
  final String? address;
  final String? error;
}

enum CurrentLocationState { granted, serviceDisabled, denied, error }

/// Orchestrates the location-picker side-effects: permission flow,
/// "use my current location" button, and reverse-geocoding.
///
/// The class is intentionally stateful: callers feed it a
/// [GeolocatorAdapter] + [GeocodingService] and a debounce window for
/// reverse-geocoding. It is fully unit-testable (no Flutter or platform
/// plugin dependencies at this layer).
class LocationService {
  LocationService({
    GeolocatorAdapter? geolocator,
    GeocodingService? geocoding,
    this._reverseGeocodeDebounce = const Duration(milliseconds: 1000),
  })  : _geolocator = geolocator ?? const PlatformGeolocatorAdapter(),
        _geocoding = geocoding ?? NominatimGeocodingService();

  final GeolocatorAdapter _geolocator;
  final GeocodingService _geocoding;
  final Duration _reverseGeocodeDebounce;

  /// Returns the current permission state without prompting.
  Future<LocationPermissionState> peekPermission() =>
      _geolocator.checkPermission();

  /// Called once when the picker opens. Prompts for permission only
  /// if the user has not yet decided (the OS handles the "don't ask
  /// again" case automatically). Never re-prompts across rebuilds —
  /// the picker calls this from `initState` and stores the result.
  Future<LocationPermissionOutcome> ensurePermission() async {
    final current = await _geolocator.checkPermission();
    if (current == LocationPermissionState.granted) {
      return const LocationPermissionOutcome(state: LocationPermissionState.granted);
    }
    if (current == LocationPermissionState.permanentlyDenied) {
      return const LocationPermissionOutcome(
        state: LocationPermissionState.permanentlyDenied,
        error:
            'La localisation est bloquée. Activez-la dans les paramètres de votre appareil.',
      );
    }
    final next = await _geolocator.requestPermission();
    if (next == LocationPermissionState.granted) {
      return const LocationPermissionOutcome(state: LocationPermissionState.granted);
    }
    if (next == LocationPermissionState.permanentlyDenied) {
      return const LocationPermissionOutcome(
        state: LocationPermissionState.permanentlyDenied,
        error:
            'La localisation est bloquée. Activez-la dans les paramètres de votre appareil.',
      );
    }
    return const LocationPermissionOutcome(state: LocationPermissionState.denied);
  }

  /// "Use my current location" handler. Re-checks permission (the user
  /// might have toggled it in settings between screens), then reads a
  /// single high-accuracy fix and reverse-geocodes it.
  Future<CurrentLocationResult> useCurrentLocation() async {
    final serviceEnabled = await _geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return const CurrentLocationResult(
        state: CurrentLocationState.serviceDisabled,
        error: 'Activez la géolocalisation de votre appareil',
      );
    }

    var permission = await _geolocator.checkPermission();
    if (permission == LocationPermissionState.denied) {
      permission = await _geolocator.requestPermission();
    }
    if (permission != LocationPermissionState.granted) {
      return CurrentLocationResult(
        state: permission == LocationPermissionState.permanentlyDenied
            ? CurrentLocationState.denied
            : CurrentLocationState.denied,
        error: permission == LocationPermissionState.permanentlyDenied
            ? 'La localisation est bloquée. Activez-la dans les paramètres.'
            : 'Permission de localisation refusée',
      );
    }

    try {
      final position = await _geolocator.getCurrentPosition();
      final point = LatLng(position.latitude, position.longitude);
      final resolved = await _geocoding.reverseGeocode(point);
      return CurrentLocationResult(
        state: CurrentLocationState.granted,
        point: point,
        address: resolved.data?.displayName,
        error: resolved.success ? null : resolved.error,
      );
    } catch (_) {
      return const CurrentLocationResult(
        state: CurrentLocationState.error,
        error: 'Impossible de récupérer votre position',
      );
    }
  }

  /// Returns the reverse-geocode debounce window. The picker uses it
  /// to delay [reverseGeocode] calls when the user is dragging the map
  /// — Nominatim's usage policy caps the service at ~1 request/sec.
  Duration get reverseGeocodeDebounce => _reverseGeocodeDebounce;

  /// Reverse-geocodes a single coordinate. Callers (the picker) wrap
  /// this in their own debounce / cancel-in-flight logic.
  Future<GeocodingResult<ResolvedAddress>> reverseGeocode(LatLng point) =>
      _geocoding.reverseGeocode(point);

  /// Forward-geocoding. Only called from an explicit user action in
  /// the picker (search button / keyboard submit). Never on a
  /// keystroke.
  Future<GeocodingResult<List<PlaceSuggestion>>> searchPlaces(String query) =>
      _geocoding.searchPlaces(query);
}
