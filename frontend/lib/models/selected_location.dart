/// How the user captured the reservation's location. Mirrors the
/// backend `LocationSource` enum.
enum LocationSource {
  mapPin,
  currentLocation;

  /// String value used in the `POST /reservations` request body.
  String toBackend() {
    switch (this) {
      case LocationSource.mapPin:
        return 'MAP_PIN';
      case LocationSource.currentLocation:
        return 'CURRENT_LOCATION';
    }
  }
}

/// The user-selected location for a reservation. Returned by
/// [LocationPickerScreen] and forwarded through to the summary and the
/// API request. Carries the address text plus the underlying coordinates
/// so the backend can re-geocode / assign a worker later.
class SelectedLocation {
  const SelectedLocation({
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.source,
  });

  final String address;
  final double latitude;
  final double longitude;
  final LocationSource source;
}
