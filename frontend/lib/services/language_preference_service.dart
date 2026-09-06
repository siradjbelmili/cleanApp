import '../models/app_language.dart';
import 'auth_api_service.dart';
import 'token_storage.dart';

/// Result of syncing the local language choice to the backend.
enum LanguageSyncStatus {
  /// PATCH /users/me succeeded — backend now stores the language.
  synced,

  /// No session on this device — nothing to sync. The local choice
  /// is kept and will be synced after a future login.
  notAuthenticated,

  /// The session is no longer valid (401). The local choice is kept;
  /// the caller decides whether to show a session-expired message.
  unauthorized,

  /// Offline / server unreachable / any other failure. The local
  /// choice is kept and the sync can be retried later.
  failed,
}

/// Persists the app language locally (secure storage, like the rest of
/// the session data) and keeps the backend preference in sync via
/// PATCH /users/me.
///
/// Offline-first rules:
///  * [save] always updates local storage first and never throws — the
///    UI updates immediately regardless of connectivity.
///  * A failed sync keeps the local choice; a later [save] or
///    [syncPendingToBackend] retries it.
///  * On 401 the local choice is also kept; the session-expired path is
///    the caller's existing auth flow.
class LanguagePreferenceService {
  LanguagePreferenceService({
    TokenStorage? tokenStorage,
    AuthApiService? apiService,
  }) : _tokenStorage = tokenStorage ?? SecureTokenStorage(),
       _apiService = apiService ?? AuthApiService();

  final TokenStorage _tokenStorage;
  final AuthApiService _apiService;

  /// Reads the locally persisted language, or null when nothing was
  /// saved yet (first launch).
  Future<AppLanguage?> readLocal() async {
    final value = await _tokenStorage.readPreferredLanguage();
    return AppLanguage.tryParse(value);
  }

  /// Saves [language] locally immediately and, when authenticated,
  /// syncs it to the backend. Never throws.
  ///
  /// Returns the sync outcome so callers can surface a session-expired
  /// hint if they want. The UI must update regardless of the result —
  /// local persistence already happened before the API call.
  Future<LanguageSyncStatus> save(AppLanguage language) async {
    // 1. Local persistence first — the language change is effective
    //    offline no matter what happens below.
    await _tokenStorage.savePreferredLanguage(language.apiValue);

    return _syncToBackend(language);
  }

  /// Retries syncing [language] (typically the locally-persisted one)
  /// to the backend. Never throws.
  Future<LanguageSyncStatus> syncPendingToBackend(AppLanguage language) =>
      _syncToBackend(language);

  /// Reconciles the locally persisted language with the backend's
  /// stored preference for the authenticated user.
  ///
  /// The local choice wins when the two differ: the user may have
  /// changed the language offline, and pushing the pending change to
  /// the backend is retried from here.
  ///
  /// Returns the reconciled language, or null when there is nothing to
  /// apply (no local value and no session / unreachable backend).
  Future<AppLanguage?> reconcileOnStartup() async {
    final local = await readLocal();

    final tokens = await _tokenStorage.readTokens();
    if (tokens == null) {
      // Not authenticated — local preference is the only source of truth.
      return local;
    }

    try {
      final profile = await _apiService.getCurrentUserProfile(
        accessToken: tokens.accessToken,
      );
      final backendLanguage = AppLanguage.tryParse(profile.preferredLanguage);

      if (backendLanguage == null) {
        // Backend has no usable value (older response shape). Push the
        // local one up if we have it.
        if (local != null) {
          await _syncToBackend(local);
        }
        return local;
      }

      if (local != null && local != backendLanguage) {
        // The user changed the language offline (or the backend is
        // stale) — the local choice wins and is re-synced.
        await _syncToBackend(local);
        return local;
      }

      // Backend agrees (or local unset) — persist backend value locally
      // so it applies even when logged out or offline next launch.
      if (local == null) {
        await _tokenStorage.savePreferredLanguage(
          backendLanguage.apiValue,
        );
      }
      return backendLanguage;
    } on AuthApiException catch (e) {
      if (e.statusCode == 401) {
        // Session expired — keep the local choice, let the existing
        // auth/refresh flow handle re-authentication.
        return local;
      }
      // Offline / server error — keep the local choice.
      return local;
    } catch (_) {
      // Unexpected (SocketException etc.) — keep the local choice.
      return local;
    }
  }

  Future<LanguageSyncStatus> _syncToBackend(AppLanguage language) async {
    final tokens = await _tokenStorage.readTokens();
    if (tokens == null) {
      return LanguageSyncStatus.notAuthenticated;
    }

    try {
      await _apiService.updateCurrentUserProfile(
        accessToken: tokens.accessToken,
        preferredLanguage: language.apiValue,
      );
      return LanguageSyncStatus.synced;
    } on AuthApiException catch (e) {
      if (e.statusCode == 401) {
        return LanguageSyncStatus.unauthorized;
      }
      return LanguageSyncStatus.failed;
    } catch (_) {
      // SocketException / FormatException / anything else.
      return LanguageSyncStatus.failed;
    }
  }
}
