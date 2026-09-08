import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../l10n/app_localizations.dart';
import '../../models/selected_location.dart';
import '../../services/location/geocoding_service.dart';
import '../../services/location/location_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_header.dart';

/// Interactive map-based location picker used by the reservation form.
///
/// Lets the user:
///  * use the device's current location (GPS) — requested once on
///    screen open and again from the "current location" button;
///  * search for a place by name (Nominatim, only on explicit submit —
///    never on a keystroke);
///  * drag the map / move the centered pin to adjust the exact
///    position; reverse-geocoding runs on a 1 s debounce so the
///    upstream Nominatim service stays under its usage limits;
///  * confirm the location and return a [SelectedLocation] (address,
///    lat, lng, source) to the caller.
class LocationPickerScreen extends StatefulWidget {
  const LocationPickerScreen({super.key, this.initialLocation, this.service});

  /// Optional pre-fill (e.g. when the user is editing an existing
  /// reservation). When null, the screen opens on a default center
  /// (Algiers) and an empty address.
  final SelectedLocation? initialLocation;

  /// Test seam: lets widget tests inject a [LocationService] backed
  /// by fake `Geolocator` + HTTP clients. Production code never sets
  /// this.
  final LocationService? service;

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  static const LatLng _defaultCenter = LatLng(36.7538, 3.0588); // Algiers

  late final LocationService _service;
  late final MapController _mapController;
  late LatLng _selectedPoint;
  String? _selectedAddress;
  bool _isResolvingAddress = false;
  bool _isLocating = false;
  bool _isSearching = false;
  String? _bannerMessage;
  LocationPermissionState _permission = LocationPermissionState.denied;
  bool _didAutoLocate = false;

  // Debounce: we only call reverse-geocode when the user has been
  // "still" for at least this long, to stay under Nominatim's
  // ~1 req/sec usage policy.
  Timer? _reverseDebounce;
  int _reverseGeocodeSeq = 0;

  // The search field is local UI state — typing never triggers any
  // network call. The user must tap the search button (or hit
  // enter on the keyboard) for a single, explicit search request.
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  List<PlaceSuggestion> _searchResults = const [];
  bool _showSearchSheet = false;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? LocationService();
    _mapController = MapController();
    final initial = widget.initialLocation;
    if (initial != null) {
      _selectedPoint = LatLng(initial.latitude, initial.longitude);
      _selectedAddress = initial.address;
    } else {
      _selectedPoint = _defaultCenter;
      _selectedAddress = null;
    }
    _searchController.text = _selectedAddress ?? '';

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      _mapController.move(_selectedPoint, 14);
      if (widget.initialLocation != null) {
        // Pre-filled: skip the permission prompt / auto-locate. Just
        // reverse-geocode the initial coordinates so the address is
        // fresh.
        _scheduleReverseGeocode(_selectedPoint);
      } else {
        // First-time open: ask once, then auto-locate if granted.
        await _bootstrapPermission();
      }
    });
  }

  @override
  void dispose() {
    _reverseDebounce?.cancel();
    _mapController.dispose();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  // ── permission bootstrap ──────────────────────────────────────────────

  Future<void> _bootstrapPermission() async {
    final outcome = await _service.ensurePermission();
    if (!mounted) return;
    setState(() {
      _permission = outcome.state;
      _bannerMessage = outcome.error;
    });
    if (outcome.state == LocationPermissionState.granted) {
      _useCurrentLocation(autoTriggered: true);
    }
  }

  // ── current location ──────────────────────────────────────────────────

  Future<void> _useCurrentLocation({bool autoTriggered = false}) async {
    if (_isLocating) return;
    setState(() {
      _isLocating = true;
      if (!autoTriggered) _bannerMessage = null;
    });
    final result = await _service.useCurrentLocation();
    if (!mounted) return;
    setState(() {
      _isLocating = false;
      _permission = result.state == CurrentLocationState.granted
          ? LocationPermissionState.granted
          : (result.state == CurrentLocationState.denied
              ? _permission
              : _permission);
      _bannerMessage = result.error;
    });
    if (result.state == CurrentLocationState.granted && result.point != null) {
      _selectedPoint = result.point!;
      _selectedAddress = result.address;
      _mapController.move(result.point!, 16);
      _searchController.text = result.address ?? '';
      _didAutoLocate = true;
      // No need to reverse-geocode: useCurrentLocation already did.
    }
  }

  // ── map movement → debounced reverse geocode ─────────────────────────

  void _onMapMoved(LatLng point) {
    setState(() => _selectedPoint = point);
    _scheduleReverseGeocode(point);
  }

  void _scheduleReverseGeocode(LatLng point) {
    _reverseDebounce?.cancel();
    _reverseDebounce = Timer(
      _service.reverseGeocodeDebounce,
      () => _runReverseGeocode(point),
    );
  }

  Future<void> _runReverseGeocode(LatLng point) async {
    final seq = ++_reverseGeocodeSeq;
    setState(() => _isResolvingAddress = true);
    final result = await _service.reverseGeocode(point);
    if (!mounted || seq != _reverseGeocodeSeq) return;
    setState(() {
      _isResolvingAddress = false;
      if (result.success) {
        _selectedAddress = result.data?.displayName;
        if (_selectedAddress != null) {
          _searchController.text = _selectedAddress!;
        }
      }
      if (!result.success && result.error != null) {
        _bannerMessage = result.error;
      }
    });
  }

  // ── search (explicit submit only) ───────────────────────────────────

  void _openSearchSheet() {
    setState(() {
      _showSearchSheet = true;
      _searchResults = const [];
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  void _closeSearchSheet() {
    setState(() {
      _showSearchSheet = false;
      _searchResults = const [];
      _searchController.clear();
    });
  }

  Future<void> _runSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      setState(() => _searchResults = const []);
      return;
    }
    setState(() => _isSearching = true);
    final result = await _service.searchPlaces(trimmed);
    if (!mounted) return;
    setState(() {
      _isSearching = false;
      if (result.success && result.data != null) {
        _searchResults = result.data!;
      } else {
        _searchResults = const [];
        _bannerMessage = result.error;
      }
    });
  }

  void _selectSearchResult(PlaceSuggestion s) {
    final point = LatLng(s.latitude, s.longitude);
    setState(() {
      _selectedPoint = point;
      _selectedAddress = s.displayName;
      _searchController.text = s.displayName;
      _showSearchSheet = false;
      _searchResults = const [];
    });
    _mapController.move(point, 16);
  }

  // ── confirm ──────────────────────────────────────────────────────────

  void _confirm() {
    final l10n = AppLocalizations.of(context)!;
    final address = (_selectedAddress?.trim().isNotEmpty ?? false)
        ? _selectedAddress!.trim()
        : l10n.locationSelectedPosition;
    final result = SelectedLocation(
      address: address,
      latitude: _selectedPoint.latitude,
      longitude: _selectedPoint.longitude,
      source: _didAutoLocate || _isLocating
          ? LocationSource.currentLocation
          : LocationSource.mapPin,
    );
    Navigator.of(context).pop(result);
  }

  // ── build ────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final hasAddress =
        _selectedAddress != null && _selectedAddress!.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: l10n.locationTitle,
              onBackTap: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(child: _buildMap()),
                  Positioned(
                    top: AppSpacing.md,
                    left: AppSpacing.lg,
                    right: AppSpacing.lg,
                    child: _SearchBarButton(onTap: _openSearchSheet),
                  ),
                  if (_permission != LocationPermissionState.granted ||
                      _bannerMessage != null)
                    Positioned(
                      top: AppSpacing.md + 56,
                      left: AppSpacing.lg,
                      right: AppSpacing.lg,
                      child: _PermissionBanner(
                        message: _bannerMessage,
                        onTap: _permission == LocationPermissionState.denied
                            ? () => _useCurrentLocation()
                            : () => _useCurrentLocation(),
                        actionLabel: _permission ==
                                LocationPermissionState.permanentlyDenied
                            ? l10n.locationOpenSettings
                            : l10n.locationEnableAction,
                      ),
                    ),
                  Positioned(
                    right: AppSpacing.lg,
                    bottom: AppSpacing.xl + 140,
                    child: _CurrentLocationButton(
                      onTap: () => _useCurrentLocation(),
                      isLoading: _isLocating,
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _BottomConfirmCard(
                      address: _selectedAddress,
                      isResolving: _isResolvingAddress,
                      onConfirm: _confirm,
                      onEditSearch: _openSearchSheet,
                      confirmLabel: l10n.confirmButton,
                      hasAddress: hasAddress,
                    ),
                  ),
                  if (_showSearchSheet)
                    _SearchSheet(
                      controller: _searchController,
                      focusNode: _searchFocus,
                      isLoading: _isSearching,
                      results: _searchResults,
                      onChanged: (_) {},
                      onSubmit: _runSearch,
                      onSelect: _selectSearchResult,
                      onClose: _closeSearchSheet,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMap() {
    return FlutterMap(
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
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.tempclean.app',
        ),
        // Always-on centered marker. The pin lives at the screen
        // center; the map itself moves underneath it, so a drag is
        // effectively "move the pin".
        MarkerLayer(
          markers: [
            Marker(
              point: _selectedPoint,
              width: 48,
              height: 48,
              alignment: Alignment.topCenter,
              child: const _CenterPin(),
            ),
          ],
        ),
      ],
    );
  }
}

// ── widgets ─────────────────────────────────────────────────────────────

/// A centered pin drawn above the map. Implemented as a `Stack` child
/// in the original; the marker layer is more reliable across zoom
/// levels and lets us color/position it precisely.
class _CenterPin extends StatelessWidget {
  const _CenterPin();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Icon(
        Icons.location_on,
        size: 40,
        color: AppColors.primary,
        shadows: const [
          Shadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
    );
  }
}

/// Search bar that opens a search sheet on tap. Tapping the field
/// directly does NOT trigger a network call — the user must type +
/// submit to search.
class _SearchBarButton extends StatelessWidget {
  const _SearchBarButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 2,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        onTap: onTap,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(Icons.search, color: AppColors.textSecondary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Rechercher une adresse',
                  style: AppTextStyles.inputPlaceholder,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionBanner extends StatelessWidget {
  const _PermissionBanner({
    required this.message,
    required this.onTap,
    required this.actionLabel,
  });

  final String? message;
  final VoidCallback onTap;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();
    return Material(
      elevation: 2,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      color: AppColors.surface,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              const Icon(
                Icons.location_off_outlined,
                size: 18,
                color: AppColors.statusCancelled,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  message!,
                  style: AppTextStyles.sectionHelperText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                actionLabel,
                style: AppTextStyles.ctaButton.copyWith(
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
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
          width: 52,
          height: 52,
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
    required this.isResolving,
    required this.onConfirm,
    required this.onEditSearch,
    required this.confirmLabel,
    required this.hasAddress,
  });

  final String? address;
  final bool isResolving;
  final VoidCallback onConfirm;
  final VoidCallback onEditSearch;
  final String confirmLabel;
  final bool hasAddress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg)),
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
              const Icon(Icons.location_on, color: AppColors.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: isResolving
                    ? Row(
                        children: [
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            l10n.locationResolvingAddress,
                            style: AppTextStyles.sectionHelperText,
                          ),
                        ],
                      )
                    : Text(
                        hasAddress
                            ? address!
                            : l10n.locationSelectedPosition,
                        style: AppTextStyles.inputText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
              ),
              IconButton(
                onPressed: onEditSearch,
                icon: const Icon(Icons.edit_outlined),
                color: AppColors.textSecondary,
                tooltip: l10n.locationEditAction,
              ),
            ],
          ),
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

class _SearchSheet extends StatelessWidget {
  const _SearchSheet({
    required this.controller,
    required this.focusNode,
    required this.isLoading,
    required this.results,
    required this.onChanged,
    required this.onSubmit,
    required this.onSelect,
    required this.onClose,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isLoading;
  final List<PlaceSuggestion> results;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmit;
  final void Function(PlaceSuggestion) onSelect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Positioned.fill(
      child: Material(
        color: AppColors.surface,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: onClose,
                      icon: const Icon(Icons.arrow_back),
                      color: AppColors.textPrimary,
                    ),
                    Expanded(
                      child: TextField(
                        controller: controller,
                        focusNode: focusNode,
                        textInputAction: TextInputAction.search,
                        onChanged: onChanged,
                        onSubmitted: onSubmit,
                        style: AppTextStyles.inputText,
                        decoration: InputDecoration(
                          hintText: 'Rechercher une adresse',
                          hintStyle: AppTextStyles.inputPlaceholder,
                          prefixIcon: const Icon(
                            Icons.search,
                            color: AppColors.textSecondary,
                          ),
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AppRadii.lg),
                            borderSide:
                                const BorderSide(color: AppColors.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AppRadii.lg),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    TextButton(
                      onPressed: () => onSubmit(controller.text),
                      child: Text(l10n.locationSearchButton),
                    ),
                  ],
                ),
              ),
              if (isLoading)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: CircularProgressIndicator(),
                )
              else if (results.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    l10n.locationSearchHint,
                    style: AppTextStyles.sectionHelperText,
                    textAlign: TextAlign.center,
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    itemCount: results.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final s = results[index];
                      return ListTile(
                        leading: const Icon(
                          Icons.location_on_outlined,
                          color: AppColors.textSecondary,
                        ),
                        title: Text(
                          s.displayName,
                          style: AppTextStyles.inputText,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => onSelect(s),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
