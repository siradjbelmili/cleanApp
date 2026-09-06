import 'package:flutter/foundation.dart';

import '../models/app_language.dart';
import 'language_preference_service.dart';

/// App-wide language state.
///
/// A plain [ValueNotifier] — the root widget listens to it and rebuilds
/// `MaterialApp` with the new locale. This intentionally avoids any
/// third-party state-management dependency.
///
/// Flow:
///  * [loadLocal] applies the locally persisted language (offline-safe,
///    called at startup before anything else).
///  * [changeLanguage] updates the UI immediately, persists locally,
///    then syncs to the backend. Sync failures never revert the UI.
///  * [reconcileOnStartup] reconciles with the backend preference for
///    authenticated users (local choice wins when they differ).
class LanguageState extends ValueNotifier<AppLanguage> {
  LanguageState._(this._preferenceService)
    : // French is the app's current primary language and the backend
      // default; it is replaced at startup by the persisted preference.
      super(AppLanguage.french);

  static LanguageState? _instance;

  /// The app-wide instance, shared by every screen. Created lazily with
  /// the default service implementations.
  static LanguageState get instance =>
      _instance ??= LanguageState._(LanguagePreferenceService());

  /// Creates an isolated instance for tests, backed by the given
  /// [preferenceService] (fake storage / mocked API).
  factory LanguageState.forTesting({
    required LanguagePreferenceService preferenceService,
  }) => LanguageState._(preferenceService);

  final LanguagePreferenceService _preferenceService;

  /// Applies the locally persisted language. Safe offline; resolves to
  /// the current value when nothing is stored yet.
  Future<void> loadLocal() async {
    final local = await _preferenceService.readLocal();
    if (local != null) {
      value = local;
    }
  }

  /// Changes the app language: updates the UI immediately, persists the
  /// choice locally, then syncs it to the backend.
  ///
  /// Returns the sync outcome. The UI is never reverted on failure —
  /// the local choice is authoritative until the backend accepts it.
  Future<LanguageSyncStatus> changeLanguage(AppLanguage language) async {
    value = language; // immediate UI update, before any await
    return _preferenceService.save(language);
  }

  /// Reconciles the local preference with the authenticated user's
  /// backend preference (Phase 3A). See
  /// [LanguagePreferenceService.reconcileOnStartup] for the rules.
  Future<void> reconcileOnStartup() async {
    final reconciled = await _preferenceService.reconcileOnStartup();
    if (reconciled != null) {
      value = reconciled;
    }
  }
}
