import 'token_storage.dart';

/// Result of toggling the notifications preference.
enum SettingsSyncStatus {
  /// Saved locally (notifications preference is client-side only for now).
  saved,

  /// Nothing to do — the preference is already set to the requested value.
  unchanged,
}

/// Persists client-side app settings locally (secure storage).
///
/// Settings are stored alongside session data so they survive app restarts.
/// Currently client-side only — no backend endpoint is required for the MVP.
class SettingsService {
  SettingsService({TokenStorage? tokenStorage})
      : _tokenStorage = tokenStorage ?? SecureTokenStorage();

  final TokenStorage _tokenStorage;

  /// Reads the locally persisted notifications preference.
  ///
  /// Returns `true` by default — notifications are enabled unless the user
  /// has explicitly turned them off.
  Future<bool> areNotificationsEnabled() async {
    final value = await _tokenStorage.readNotificationsEnabled();
    return value ?? true;
  }

  /// Sets the notifications preference.
  ///
  /// Always persists locally immediately. Returns the sync status so callers
  /// can react appropriately (e.g. show a confirmation message).
  Future<SettingsSyncStatus> setNotificationsEnabled(bool enabled) async {
    final current = await _tokenStorage.readNotificationsEnabled();
    // Default is true, but if nothing was stored, consider it a change.
    final isCurrentlyEnabled = current ?? true;
    if (isCurrentlyEnabled == enabled && current != null) {
      return SettingsSyncStatus.unchanged;
    }

    await _tokenStorage.saveNotificationsEnabled(enabled);
    return SettingsSyncStatus.saved;
  }
}
