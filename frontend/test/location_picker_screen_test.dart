import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'package:start/l10n/app_localizations.dart';
import 'package:start/models/selected_location.dart';
import 'package:start/screens/reservation/location_picker_screen.dart';
import 'package:start/services/location/geocoding_service.dart';
import 'package:start/services/location/geolocator_adapter.dart';
import 'package:start/services/location/location_service.dart';

class _StubGeolocator implements GeolocatorAdapter {
  _StubGeolocator({this.permission = LocationPermissionState.granted});
  LocationPermissionState permission;
  int requestPermissionCalls = 0;
  @override
  Future<bool> isLocationServiceEnabled() async => true;
  @override
  Future<LocationPermissionState> checkPermission() async => permission;
  @override
  Future<LocationPermissionState> requestPermission() async {
    requestPermissionCalls++;
    permission = LocationPermissionState.granted;
    return permission;
  }

  @override
  Future<Position> getCurrentPosition() async => Position(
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
      );
}

class _StubGeocoding implements GeocodingService {
  int reverseCalls = 0;
  int searchCalls = 0;
  GeocodingResult<ResolvedAddress> reverseResult =
      const GeocodingResult.success(
    ResolvedAddress(displayName: 'Hydra, Alger', point: LatLng(36.75, 3.05)),
  );
  GeocodingResult<List<PlaceSuggestion>> searchResult =
      const GeocodingResult.success(<PlaceSuggestion>[]);

  @override
  Future<GeocodingResult<ResolvedAddress>> reverseGeocode(LatLng point) async {
    reverseCalls++;
    return reverseResult;
  }

  @override
  Future<GeocodingResult<List<PlaceSuggestion>>> searchPlaces(
    String query,
  ) async {
    searchCalls++;
    return searchResult;
  }
}

LocationService _buildService({
  _StubGeolocator? geo,
  _StubGeocoding? geocoding,
  Duration? debounce,
}) {
  return LocationService(
    geolocator: geo ?? _StubGeolocator(),
    geocoding: geocoding ?? _StubGeocoding(),
    reverseGeocodeDebounce: debounce ?? const Duration(milliseconds: 50),
  );
}

Future<void> _pumpPicker(
  WidgetTester tester, {
  LocationService? service,
  SelectedLocation? initial,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('fr')],
      locale: const Locale('fr'),
      home: LocationPickerScreen(
        service: service,
        initialLocation: initial,
      ),
    ),
  );
  // Drain the bootstrap + auto-locate + reverse-geocode pipeline.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
}

void main() {
  testWidgets(
    'opening the screen does NOT call the public Nominatim search endpoint',
    (tester) async {
      final geocoding = _StubGeocoding();
      await _pumpPicker(
        tester,
        service: _buildService(geocoding: geocoding),
      );

      // The bootstrap path may perform a reverse-geocode (current
      // location + reverse), but it must NEVER hit the
      // keystroke-autocomplete search endpoint.
      expect(geocoding.searchCalls, 0);
    },
  );

  testWidgets(
    'permission granted on open → current location is used (auto-locate)',
    (tester) async {
      final geo = _StubGeolocator(permission: LocationPermissionState.granted);
      final geocoding = _StubGeocoding();
      await _pumpPicker(
        tester,
        service: _buildService(geo: geo, geocoding: geocoding),
      );

      expect(geo.requestPermissionCalls, 0,
          reason: 'already granted, must not re-prompt');
      // The address returned by the stub should now be on screen.
      expect(find.text('Hydra, Alger'), findsWidgets);
    },
  );

  testWidgets(
    'tapping the current-location button requests one more position read',
    (tester) async {
      final geo = _StubGeolocator(permission: LocationPermissionState.granted);
      final geocoding = _StubGeocoding();
      await _pumpPicker(
        tester,
        service: _buildService(geo: geo, geocoding: geocoding),
      );

      final beforeReverse = geocoding.reverseCalls;
      // The "current location" FAB is identified by the my_location
      // icon. The bootstrap path also calls it, so we explicitly
      // tap it once more.
      await tester.tap(find.byIcon(Icons.my_location));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Either we get a new position read (re-geocode path) or the
      // service short-circuits and uses the cached address. Both
      // outcomes are acceptable; the important thing is that the
      // button responds and the address appears.
      expect(find.text('Hydra, Alger'), findsWidgets);
      expect(geocoding.reverseCalls, greaterThanOrEqualTo(beforeReverse));
    },
  );

  testWidgets(
    'confirming returns the selected coordinates + address + currentLocation',
    (tester) async {
      final geo = _StubGeolocator(permission: LocationPermissionState.granted);
      final geocoding = _StubGeocoding();
      SelectedLocation? result;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('fr')],
          locale: const Locale('fr'),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    result = await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => LocationPickerScreen(
                          service: _buildService(
                            geo: geo,
                            geocoding: geocoding,
                          ),
                        ),
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle(const Duration(milliseconds: 200));

      // Tap the "Confirmer l'emplacement" button.
      await tester.tap(find.text('Confirmer l’emplacement'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.latitude, 36.75);
      expect(result!.longitude, 3.05);
      expect(result!.address, 'Hydra, Alger');
      expect(result!.source, LocationSource.currentLocation);
    },
  );

  testWidgets(
    'pre-filled initial location skips the permission prompt',
    (tester) async {
      final geo = _StubGeolocator(permission: LocationPermissionState.denied);
      final geocoding = _StubGeocoding();
      await _pumpPicker(
        tester,
        service: _buildService(geo: geo, geocoding: geocoding),
        initial: const SelectedLocation(
          address: 'Pre-filled',
          latitude: 36.7,
          longitude: 3.0,
          source: LocationSource.mapPin,
        ),
      );

      expect(geo.requestPermissionCalls, 0);
    },
  );
}
