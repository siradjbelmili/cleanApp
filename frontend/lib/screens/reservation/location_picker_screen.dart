import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../l10n/app_localizations.dart';
import '../../models/selected_location.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_header.dart';

/// Interactive map-based location picker used by the reservation form.
///
/// Lets the user:
///  * search for a place by name (forward-geocode via Nominatim);
///  * use the device's current location (GPS);
///  * drag the map / move the centered pin to adjust the exact position;
///  * reverse-geocode the selected coordinates into a human-readable
///    address that is shown in the bottom card.
///
/// Returns a [SelectedLocation] (or null if the user dismisses the
/// screen) which the caller then forwards to the summary screen and the
/// `POST /reservations` request.
class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key, this.initialLocation});

  /// Optional pre-fill (e.g. when the user is editing an existing
  /// reservation). When null, the screen opens on a default center
  /// (Algiers) and an empty address.
  final SelectedLocation? initialLocation;

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  static const LatLng _defaultCenter = LatLng(36.7538, 3.0588); // Algiers
  static const String _nominatimBase = 'https://nominatim.openstreetmap.org';

  late final MapController _mapController;
  late LatLng _selectedPoint;
  String _selectedAddress = '';
  bool _isResolvingAddress = false;
  bool _isLocating = false;
  bool _isSearching = false;
  String? _errorMessage;

  late final TextEditingController _searchController;
  Timer? _searchDebounce;
  List<_PlaceSuggestion> _suggestions = [];
  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    final initial = widget.initialLocation;
    if (initial != null) {
      _selectedPoint = LatLng(initial.latitude, initial.longitude);
      _selectedAddress = initial.address;
    } else {
      _selectedPoint = _defaultCenter;
      _selectedAddress = '';
    }
    _searchController = TextEditingController(text: _selectedAddress);

    // If we already have a point, reverse-geocode on first frame.
    if (widget.initialLocation != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.move(_selectedPoint, 15);
        _reverseGeocode(_selectedPoint);
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.move(_selectedPoint, 12);
      });
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  // ── map movement ───────────────────────────────────────────────────────

  void _onMapMoved(LatLng point) {
    _selectedPoint = point;
    _reverseGeocode(point);
  }

  Future<void> _reverseGeocode(LatLng point) async {
    setState(() {
      _isResolvingAddress = true;
      _errorMessage = null;
    });
    try {
      final uri = Uri.parse(
        '$_nominatimBase/reverse?format=jsonv2&lat=${point.latitude}'
        '&lon=${point.longitude}&zoom=18&accept-language=fr',
      );
      final response = await _httpClient.get(uri, headers: {
        'User-Agent': 'TempClean/1.0 (location-picker)',
      });
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final displayName = (body['display_name'] as String?)?.trim();
        if (!mounted) return;
        setState(() {
          _selectedAddress = (displayName != null && displayName.isNotEmpty)
              ? displayName
              : 'Position sélectionnée';
          _isResolvingAddress = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _selectedAddress = 'Position sélectionnée';
          _isResolvingAddress = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _selectedAddress = 'Position sélectionnée';
        _isResolvingAddress = false;
        _errorMessage = 'Adresse indisponible (hors ligne)';
      });
    }
  }

  // ── search / forward-geocoding ────────────────────────────────────────

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    if (value.trim().isEmpty) {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
      });
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _runSearch(value.trim());
    });
  }

  Future<void> _runSearch(String query) async {
    if (query.isEmpty) return;
    setState(() {
      _isSearching = true;
      _showSuggestions = true;
    });
    try {
      final uri = Uri.parse(
        '$_nominatimBase/search?format=jsonv2&q=${Uri.encodeQueryComponent(query)}'
        '&limit=5&accept-language=fr&addressdetails=1',
      );
      final response = await _httpClient.get(uri, headers: {
        'User-Agent': 'TempClean/1.0 (location-picker)',
      });
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as List<dynamic>;
        final results = body
            .whereType<Map<String, dynamic>>()
            .map(_PlaceSuggestion.fromJson)
            .toList();
        if (!mounted) return;
        setState(() {
          _suggestions = results;
          _isSearching = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _suggestions = [];
          _isSearching = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _suggestions = [];
        _isSearching = false;
      });
    }
  }

  void _selectSuggestion(_PlaceSuggestion s) {
    final point = LatLng(s.lat, s.lon);
    setState(() {
      _selectedPoint = point;
      _selectedAddress = s.displayName;
      _searchController.text = s.displayName;
      _suggestions = [];
      _showSuggestions = false;
    });
    _mapController.move(point, 16);
  }

  void _onSearchSubmitted(String value) {
    if (_suggestions.isNotEmpty) {
      _selectSuggestion(_suggestions.first);
    }
  }

  // ── current location ──────────────────────────────────────────────────

  Future<void> _useCurrentLocation() async {
    setState(() {
      _isLocating = true;
      _errorMessage = null;
    });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _isLocating = false;
          _errorMessage = 'Activez la géolocalisation de votre appareil';
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _isLocating = false;
          _errorMessage = 'Permission de localisation refusée';
        });
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      final point = LatLng(position.latitude, position.longitude);
      if (!mounted) return;
      setState(() {
        _selectedPoint = point;
        _searchController.text = '';
        _suggestions = [];
        _showSuggestions = false;
      });
      _mapController.move(point, 16);
      await _reverseGeocode(point);
      if (!mounted) return;
      setState(() => _isLocating = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLocating = false;
        _errorMessage = 'Impossible de récupérer votre position';
      });
    }
  }

  // ── confirm ────────────────────────────────────────────────────────────

  void _confirm() {
    final result = SelectedLocation(
      address: _selectedAddress.isEmpty
          ? 'Position sélectionnée'
          : _selectedAddress,
      latitude: _selectedPoint.latitude,
      longitude: _selectedPoint.longitude,
      source: _searchController.text.trim().isEmpty
          ? LocationSource.mapPin
          : LocationSource.mapPin,
    );
    Navigator.of(context).pop(result);
  }

  // ── build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Où se trouve votre réservoir d’eau ?',
              onBackTap: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: _selectedPoint,
                        initialZoom: 14,
                        minZoom: 3,
                        maxZoom: 19,
                        onMapEvent: (event) {
                          if (event is MapEventMoveEnd) {
                            _onMapMoved(event.camera.center);
                          }
                        },
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.tempclean.app',
                        ),
                        // Centered pin: drawn via Marker at the selected
                        // point. The "drag the map" gesture is handled by
                        // onMapEvent (MapEventMoveEnd) above.
                        IgnorePointer(
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.only(
                                bottom: 36,
                              ),
                              child: Icon(
                                Icons.location_on,
                                size: 40,
                                color: AppColors.primary,
                                shadows: const [
                                  Shadow(
                                    color: Colors.black26,
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: AppSpacing.md,
                    left: AppSpacing.lg,
                    right: AppSpacing.lg,
                    child: Column(
                      children: [
                        Material(
                          elevation: 2,
                          borderRadius:
                              BorderRadius.circular(AppRadii.lg),
                          child: TextField(
                            controller: _searchController,
                            onChanged: _onSearchChanged,
                            onSubmitted: _onSearchSubmitted,
                            style: AppTextStyles.inputText,
                            decoration: InputDecoration(
                              hintText: 'Rechercher une adresse',
                              hintStyle: AppTextStyles.inputPlaceholder,
                              prefixIcon: const Icon(
                                Icons.search,
                                color: AppColors.textSecondary,
                              ),
                              suffixIcon: _searchController.text.isEmpty
                                  ? null
                                  : IconButton(
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {
                                          _suggestions = [];
                                          _showSuggestions = false;
                                        });
                                      },
                                      icon: const Icon(Icons.close),
                                      tooltip: 'Effacer',
                                    ),
                              filled: true,
                              fillColor: AppColors.surface,
                              border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadii.lg),
                                borderSide: BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.circular(AppRadii.lg),
                                borderSide: BorderSide(
                                  color: AppColors.primary,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (_showSuggestions &&
                            (_isSearching || _suggestions.isNotEmpty))
                          _SuggestionsPanel(
                            isSearching: _isSearching,
                            suggestions: _suggestions,
                            onTap: _selectSuggestion,
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    right: AppSpacing.lg,
                    bottom: AppSpacing.xl + 80,
                    child: _CurrentLocationButton(
                      onTap: _useCurrentLocation,
                      isLoading: _isLocating,
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _BottomConfirmCard(
                      address: _selectedAddress,
                      latitude: _selectedPoint.latitude,
                      longitude: _selectedPoint.longitude,
                      isResolving: _isResolvingAddress,
                      errorMessage: _errorMessage,
                      onConfirm: _confirm,
                      confirmLabel: l10n.confirmButton,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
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
    final display = (json['display_name'] as String?) ?? '';
    final lat = double.tryParse((json['lat'] as String?) ?? '') ?? 0.0;
    final lon = double.tryParse((json['lon'] as String?) ?? '') ?? 0.0;
    return _PlaceSuggestion(displayName: display, lat: lat, lon: lon);
  }
}

class _SuggestionsPanel extends StatelessWidget {
  const _SuggestionsPanel({
    required this.isSearching,
    required this.suggestions,
    required this.onTap,
  });

  final bool isSearching;
  final List<_PlaceSuggestion> suggestions;
  final void Function(_PlaceSuggestion) onTap;

  @override
  Widget build(BuildContext context) {
    if (isSearching && suggestions.isEmpty) {
      return Container(
        margin: const EdgeInsets.only(top: AppSpacing.sm),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 6),
          ],
        ),
        child: Row(
          children: const [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: AppSpacing.sm),
            Text('Recherche…'),
          ],
        ),
      );
    }
    if (suggestions.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: suggestions
            .map(
              (s) => InkWell(
                onTap: () => onTap(s),
                borderRadius: BorderRadius.circular(AppRadii.lg),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          s.displayName,
                          style: AppTextStyles.inputText,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _CurrentLocationButton extends StatelessWidget {
  const _CurrentLocationButton({required this.onTap, required this.isLoading});

  final VoidCallback onTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 3,
      shape: const CircleBorder(),
      color: AppColors.surface,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(
                    Icons.my_location,
                    color: AppColors.primary,
                  ),
          ),
        ),
      ),
    );
  }
}

class _BottomConfirmCard extends StatelessWidget {
  const _BottomConfirmCard({
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.isResolving,
    required this.errorMessage,
    required this.onConfirm,
    required this.confirmLabel,
  });

  final String address;
  final double latitude;
  final double longitude;
  final bool isResolving;
  final String? errorMessage;
  final VoidCallback onConfirm;
  final String confirmLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadii.lg),
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, -2)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isResolving)
                      Text(
                        'Recherche de l’adresse…',
                        style: AppTextStyles.sectionHelperText,
                      )
                    else
                      Text(
                        address,
                        style: AppTextStyles.inputText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: 2),
                    Text(
                      '${latitude.toStringAsFixed(5)}, '
                      '${longitude.toStringAsFixed(5)}',
                      style: AppTextStyles.uploadHint,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (errorMessage != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              errorMessage!,
              style: AppTextStyles.sectionHelperText.copyWith(
                color: AppColors.statusCancelled,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          ElevatedButton(
            onPressed: isResolving ? null : onConfirm,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.disabledPrimary,
              disabledForegroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.lg),
              ),
            ),
            child: Text(
              'Confirmer l’emplacement',
              style: AppTextStyles.continueButtonLabel,
            ),
          ),
        ],
      ),
    );
  }
}

/// HTTP client used by the Nominatim calls. Kept as a single point of
/// indirection so widget tests can override it if needed.
http.Client _httpClient = http.Client();

@visibleForTesting
void debugSetLocationPickerHttpClient(http.Client client) {
  _httpClient = client;
}
