import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:start/models/app_language.dart';
import 'package:start/services/auth_api_service.dart';
import 'package:start/services/language_preference_service.dart';
import 'package:start/services/language_state.dart';
import 'package:start/services/token_storage.dart';

class FakeTokenStorage implements TokenStorage {
  FakeTokenStorage() : _store = {};

  final Map<String, String> _store;

  void seedSession() {
    _store['auth_access_token'] = 'access-1';
    _store['auth_refresh_token'] = 'refresh-1';
    _store['auth_access_token_expires_at'] = '2099-01-01T00:00:00.000Z';
  }

  @override
  Future<void> saveTokens(AuthTokens tokens, {String? fullName}) async {
    _store['auth_access_token'] = tokens.accessToken;
    _store['auth_refresh_token'] = tokens.refreshToken;
    _store['auth_access_token_expires_at'] = tokens.accessTokenExpiresAt;
    if (fullName != null) {
      _store['auth_full_name'] = fullName;
    }
  }

  @override
  Future<AuthTokens?> readTokens() async {
    final accessToken = _store['auth_access_token'];
    final refreshToken = _store['auth_refresh_token'];
    final accessTokenExpiresAt = _store['auth_access_token_expires_at'];

    if (accessToken == null ||
        refreshToken == null ||
        accessTokenExpiresAt == null) {
      return null;
    }

    return AuthTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
      accessTokenExpiresAt: accessTokenExpiresAt,
    );
  }

  @override
  Future<String?> readFullName() async => _store['auth_full_name'];

  @override
  Future<void> saveFullName(String fullName) async => _store['auth_full_name'] = fullName;

  @override
  Future<void> savePhone(String phone) async => _store['auth_phone'] = phone;

  @override
  Future<String?> readPhone() async => _store['auth_phone'];

  @override
  Future<void> savePreferredLanguage(String language) async =>
      _store['user_preferred_language'] = language;

  @override
  Future<String?> readPreferredLanguage() async => _store['user_preferred_language'];

  @override
  Future<void> saveNotificationsEnabled(bool enabled) async =>
      _store['user_notifications_enabled'] = enabled ? 'true' : 'false';

  @override
  Future<bool?> readNotificationsEnabled() async {
    final value = _store['user_notifications_enabled'];
    if (value == null) return null;
    return value == 'true';
  }

  @override
  Future<void> clear() async => _store.clear();
}

void main() {
  group('LanguageState', () {
    group('loadLocal', () {
      test('applies locally persisted language', () async {
        final storage = FakeTokenStorage();
        await storage.savePreferredLanguage('EN');
        final state = LanguageState.forTesting(
          preferenceService: LanguagePreferenceService(
            tokenStorage: storage,
            apiService: _neverCalledApi(),
          ),
        );

        await state.loadLocal();

        expect(state.value, AppLanguage.english);
      });

      test('keeps current value when nothing is stored', () async {
        final storage = FakeTokenStorage();
        final state = LanguageState.forTesting(
          preferenceService: LanguagePreferenceService(
            tokenStorage: storage,
            apiService: _neverCalledApi(),
          ),
        );

        await state.loadLocal();

        // Default is French.
        expect(state.value, AppLanguage.french);
      });
    });

    group('changeLanguage', () {
      test('updates ValueNotifier immediately before persistence', () async {
        final storage = FakeTokenStorage();
        final state = LanguageState.forTesting(
          preferenceService: LanguagePreferenceService(
            tokenStorage: storage,
            apiService: _neverCalledApi(),
          ),
        );

        expect(state.value, AppLanguage.french);

        final status = await state.changeLanguage(AppLanguage.arabic);

        // Value is updated synchronously before the await.
        expect(state.value, AppLanguage.arabic);
        expect(status, LanguageSyncStatus.notAuthenticated);
        expect(await storage.readPreferredLanguage(), 'AR');
      });

      test('does not change when selecting the same language', () async {
        final storage = FakeTokenStorage();
        await storage.savePreferredLanguage('FR');
        final state = LanguageState.forTesting(
          preferenceService: LanguagePreferenceService(
            tokenStorage: storage,
            apiService: _neverCalledApi(),
          ),
        );
        state.value = AppLanguage.french;

        final status = await state.changeLanguage(AppLanguage.french);

        expect(status, LanguageSyncStatus.notAuthenticated);
        // Storage still has FR (no overwrite needed).
        expect(await storage.readPreferredLanguage(), 'FR');
      });
    });

    group('reconcileOnStartup', () {
      test('sets the reconciled language when backend differs from local', () async {
        final storage = FakeTokenStorage()..seedSession();
        await storage.savePreferredLanguage('EN');
        final body = {
          'status': 'ok',
          'user': {
            'id': 'user-1',
            'phone': '+213555000111',
            'fullName': 'Test User',
            'role': 'CLIENT',
            'isActive': true,
            'preferredLanguage': 'AR',
          },
        };
        final state = LanguageState.forTesting(
          preferenceService: LanguagePreferenceService(
            tokenStorage: storage,
            apiService: AuthApiService(
              client: MockClient((request) async => http.Response(
                  jsonEncode(body), 200,
                  headers: {'content-type': 'application/json'})),
              baseUrl: 'http://localhost',
            ),
          ),
        );
        state.value = AppLanguage.english; // local was EN

        await state.reconcileOnStartup();

        // Local EN wins over backend AR.
        expect(state.value, AppLanguage.english);
        // And the local choice was pushed to the backend.
        expect(await storage.readPreferredLanguage(), 'EN');
      });

      test('applies backend preference when no local preference exists', () async {
        final storage = FakeTokenStorage()..seedSession();
        final body = {
          'status': 'ok',
          'user': {
            'id': 'user-1',
            'phone': '+213555000111',
            'fullName': 'Test User',
            'role': 'CLIENT',
            'isActive': true,
            'preferredLanguage': 'AR',
          },
        };
        final state = LanguageState.forTesting(
          preferenceService: LanguagePreferenceService(
            tokenStorage: storage,
            apiService: AuthApiService(
              client: MockClient((request) async => http.Response(
                  jsonEncode(body), 200,
                  headers: {'content-type': 'application/json'})),
              baseUrl: 'http://localhost',
            ),
          ),
        );

        await state.reconcileOnStartup();

        expect(state.value, AppLanguage.arabic);
        expect(await storage.readPreferredLanguage(), 'AR');
      });

      test('falls back to local value on 401 during reconciliation', () async {
        final storage = FakeTokenStorage()..seedSession();
        await storage.savePreferredLanguage('FR');
        final state = LanguageState.forTesting(
          preferenceService: LanguagePreferenceService(
            tokenStorage: storage,
            apiService: AuthApiService(
              client: MockClient((request) async => http.Response(
                  jsonEncode({'status': 'error', 'message': 'Unauthorized'}),
                  401,
                  headers: {'content-type': 'application/json'})),
              baseUrl: 'http://localhost',
            ),
          ),
        );
        // Simulate startup: loadLocal sets value to FR from storage.
        await state.loadLocal();

        await state.reconcileOnStartup();

        // On 401, local value is kept (FR from storage).
        expect(state.value, AppLanguage.french);
      });

      test('falls back to local value on network error during reconciliation', () async {
        final storage = FakeTokenStorage()..seedSession();
        await storage.savePreferredLanguage('FR');
        final state = LanguageState.forTesting(
          preferenceService: LanguagePreferenceService(
            tokenStorage: storage,
            apiService: AuthApiService(
              client: MockClient((request) async =>
                  throw Exception('SocketException: offline')),
              baseUrl: 'http://localhost',
            ),
          ),
        );
        // Simulate startup: loadLocal sets value to FR from storage.
        await state.loadLocal();

        await state.reconcileOnStartup();

        // On network error, local value is kept (FR from storage).
        expect(state.value, AppLanguage.french);
      });

      test('does not change value when reconciliation returns null', () async {
        final storage = FakeTokenStorage();
        final state = LanguageState.forTesting(
          preferenceService: LanguagePreferenceService(
            tokenStorage: storage,
            apiService: _neverCalledApi(),
          ),
        );
        state.value = AppLanguage.arabic;

        await state.reconcileOnStartup();

        // No local, no session — reconciliation returns null.
        expect(state.value, AppLanguage.arabic);
      });
    });
  });
}

AuthApiService _neverCalledApi() => AuthApiService(
      client: MockClient((request) async =>
          throw Exception('No HTTP call expected in this test')),
      baseUrl: 'http://localhost',
    );
