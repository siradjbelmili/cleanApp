import 'package:geolocator/geolocator.dart';

/// Result of asking the OS for location permission. Encodes the three
/// outcomes we care about for the location picker so the UI does not
/// have to interpret the raw `LocationPermission` enum.
enum LocationPermissionState {
  /// Permission is granted (or `whenInUse` / `always` / `limited`).
  granted,

  /// The user just denied permission once. The app may ask again
  /// later.
  denied,

  /// The user picked "Don't ask again" or the OS blocks re-prompts.
  /// Recovery requires the user to open the OS settings app.
  permanentlyDenied,
}

/// Minimal Geolocator surface used by the location picker. Lets unit
/// tests swap in a fake without depending on the platform plugin.
abstract class GeolocatorAdapter {
  Future<bool> isLocationServiceEnabled();

  Future<LocationPermissionState> checkPermission();

  /// Shows the OS permission prompt exactly once. Returns the resulting
  /// state; never throws — the picker uses the state to drive the UI.
  Future<LocationPermissionState> requestPermission();

  Future<Position> getCurrentPosition();
}

/// Default adapter that delegates to the static `Geolocator` API.
class PlatformGeolocatorAdapter implements GeolocatorAdapter {
  const PlatformGeolocatorAdapter();

  @override
  Future<bool> isLocationServiceEnabled() =>
      Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermissionState> checkPermission() async {
    final permission = await Geolocator.checkPermission();
    return _toState(permission);
  }

  @override
  Future<LocationPermissionState> requestPermission() async {
    final permission = await Geolocator.requestPermission();
    return _toState(permission);
  }

  @override
  Future<Position> getCurrentPosition() => Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
}

LocationPermissionState _toState(LocationPermission permission) {
  switch (permission) {
    case LocationPermission.always:
    case LocationPermission.whileInUse:
    case LocationPermission.unableToDetermine:
      return LocationPermissionState.granted;
    case LocationPermission.denied:
    case LocationPermission.deniedForever:
      return permission == LocationPermission.deniedForever
          ? LocationPermissionState.permanentlyDenied
          : LocationPermissionState.denied;
  }
}
