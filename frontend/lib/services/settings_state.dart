import 'settings_service.dart';

/// App-wide settings state.
///
/// A simple holder for the settings service, consistent with the existing
/// architecture. Used by the Settings screen to read and update preferences.
class SettingsState {
  SettingsState(this.settingsService);

  final SettingsService settingsService;

  /// The singleton instance, shared across the app.
  static SettingsState get instance => SettingsState._(
        SettingsService(),
      );

  /// Creates an isolated instance for tests.
  factory SettingsState.forTesting({required SettingsService settingsService}) =>
      SettingsState(settingsService);

  SettingsState._(this.settingsService);
}
