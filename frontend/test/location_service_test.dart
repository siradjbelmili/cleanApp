import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'package:start/services/location/geocoding_service.dart';
import 'package:start/services/location/geolocator_adapter.dart';
import 'package:start/services/location/location_service.dart';

class _FakeGeolocator implements GeolocatorAdapter {
  _FakeGeolocator({
    required this.serviceEnabled,
    required this.permission,
    this._position,
  });

  bool serviceEnabled;
  LocationPermissionState permission;
  final Position? _position;
  int requestPermissionCalls = 0;
  int getCurrentPositionCalls = 0;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermissionState> checkPermission() async => permission;

  @override
  Future<LocationPermissionState> requestPermission() async {
    requestPermissionCalls++;
    permission = LocationPermissionState.granted;
    return permission;
  }

  @override
  Future<Position> getCurrentPosition() async {
    getCurrentPositionCalls++;
    final p = _position;
    if (p == null) {
      throw StateError('no position configured');
    }
    return p;
  }
}

class _FakeGeocoding implements GeocodingService {
  int reverseCalls = 0;
  int searchCalls = 0;
  final List<LatLng> reverseSeen = [];
  final List<String> searchSeen = [];

  GeocodingResult<ResolvedAddress> reverseResult =
      const GeocodingResult.success(
    ResolvedAddress(displayName: 'Fake Address', point: LatLng(0, 0)),
  );

  GeocodingResult<List<PlaceSuggestion>> searchResult =
      const GeocodingResult.success(<PlaceSuggestion>[]);

  @override
  Future<GeocodingResult<ResolvedAddress>> reverseGeocode(LatLng point) async {
    reverseCalls++;
    reverseSeen.add(point);
    return reverseResult;
  }

  @override
  Future<GeocodingResult<List<PlaceSuggestion>>> searchPlaces(
    String query,
  ) async {
    searchCalls++;
    searchSeen.add(query);
    return searchResult;
  }
}

void main() {
  group('LocationService.ensurePermission', () {
    test('returns granted without prompting when already granted', () async {
      final geo = _FakeGeolocator(
        serviceEnabled: true,
        permission: LocationPermissionState.granted,
      );
      final svc = LocationService(geolocator: geo);

      final outcome = await svc.ensurePermission();

      expect(outcome.state, LocationPermissionState.granted);
      expect(outcome.error, isNull);
      expect(geo.requestPermissionCalls, 0);
    });

    test('prompts once when permission is denied, then returns granted',
        () async {
      final geo = _FakeGeolocator(
        serviceEnabled: true,
        permission: LocationPermissionState.denied,
      );
      final svc = LocationService(geolocator: geo);

      final outcome = await svc.ensurePermission();

      expect(outcome.state, LocationPermissionState.granted);
      expect(geo.requestPermissionCalls, 1);
    });

    test('reports permanentlyDenied without prompting again', () async {
      final geo = _FakeGeolocator(
        serviceEnabled: true,
        permission: LocationPermissionState.permanentlyDenied,
      );
      final svc = LocationService(geolocator: geo);

      final outcome = await svc.ensurePermission();

      expect(outcome.state, LocationPermissionState.permanentlyDenied);
      expect(outcome.error, isNotNull);
      expect(geo.requestPermissionCalls, 0);
    });
  });

  group('LocationService.useCurrentLocation', () {
    test('returns serviceDisabled when the device toggle is off', () async {
      final geo = _FakeGeolocator(
        serviceEnabled: false,
        permission: LocationPermissionState.granted,
      );
      final svc = LocationService(geolocator: geo, geocoding: _FakeGeocoding());

      final result = await svc.useCurrentLocation();

      expect(result.state, CurrentLocationState.serviceDisabled);
      expect(result.error, isNotNull);
      expect(result.point, isNull);
    });

    test('on granted: reads GPS, reverse-geocodes, returns address + point',
        () async {
      final geo = _FakeGeolocator(
        serviceEnabled: true,
        permission: LocationPermissionState.granted,
        position: Position(
          longitude: 3.05,
          latitude: 36.75,
          timestamp: DateTime(2026, 1, 1),
          accuracy: 5,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        ),
      );
      final geocoding = _FakeGeocoding();
      geocoding.reverseResult = const GeocodingResult.success(
        ResolvedAddress(
          displayName: 'Hydra, Alger',
          point: LatLng(36.75, 3.05),
        ),
      );
      final svc = LocationService(geolocator: geo, geocoding: geocoding);

      final result = await svc.useCurrentLocation();

      expect(result.state, CurrentLocationState.granted);
      expect(result.point, const LatLng(36.75, 3.05));
      expect(result.address, 'Hydra, Alger');
      expect(geocoding.reverseCalls, 1);
    });

    test('on denied: prompts once and returns denied if still denied',
        () async {
      final geo = _StillDeniedGeolocator(serviceEnabled: true);
      final svc = LocationService(geolocator: geo, geocoding: _FakeGeocoding());

      final result = await svc.useCurrentLocation();

      expect(result.state, CurrentLocationState.denied);
      expect(result.error, isNotNull);
      expect(geo.requestPermissionCalls, 1);
    });
  });

  group('LocationService reverse-geocode debounce', () {
    test('exposes a debounce window the caller can honour', () {
      final svc = LocationService(
        geolocator: _FakeGeolocator(
          serviceEnabled: true,
          permission: LocationPermissionState.granted,
        ),
        geocoding: _FakeGeocoding(),
        reverseGeocodeDebounce: const Duration(milliseconds: 750),
      );

      expect(svc.reverseGeocodeDebounce, const Duration(milliseconds: 750));
    });
  });

  group('LocationService.searchPlaces', () {
    test('forwards the query to the underlying geocoding service', () async {
      final geocoding = _FakeGeocoding();
      geocoding.searchResult = const GeocodingResult.success([
        PlaceSuggestion(
          displayName: 'Didouche Mourad, Alger',
          latitude: 36.7,
          longitude: 3.0,
        ),
      ]);
      final svc = LocationService(
        geolocator: _FakeGeolocator(
          serviceEnabled: true,
          permission: LocationPermissionState.granted,
        ),
        geocoding: geocoding,
      );

      final result = await svc.searchPlaces('Didouche');

      expect(result.success, isTrue);
      expect(result.data, hasLength(1));
      expect(geocoding.searchCalls, 1);
      expect(geocoding.searchSeen, ['Didouche']);
    });
  });
}

/// Variant of [_FakeGeolocator] whose `requestPermission` keeps the
/// state as `denied` — simulates the user tapping "Don't allow" on
/// the OS prompt.
class _StillDeniedGeolocator implements GeolocatorAdapter {
  _StillDeniedGeolocator({required this.serviceEnabled});

  final bool serviceEnabled;
  int requestPermissionCalls = 0;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermissionState> checkPermission() async =>
      LocationPermissionState.denied;

  @override
  Future<LocationPermissionState> requestPermission() async {
    requestPermissionCalls++;
    return LocationPermissionState.denied;
  }

  @override
  Future<Position> getCurrentPosition() => throw StateError('not used');
}
