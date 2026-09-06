import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:start/models/app_language.dart';
import 'package:start/services/auth_api_service.dart';
import 'package:start/services/language_preference_service.dart';
import 'package:start/services/token_storage.dart';

/// Map-backed [TokenStorage] double mirroring the real key names.
class FakeTokenStorage implements TokenStorage {
  FakeTokenStorage();

  final Map<String, String> store = {};

  void seedSession() {
    store['auth_access_token'] = 'access-1';
    store['auth_refresh_token'] = 'refresh-1';
    store['auth_access_token_expires_at'] = '2099-01-01T00:00:00.000Z';
  }

  @override
  Future<void> saveTokens(AuthTokens tokens, {String? fullName}) async {
    store['auth_access_token'] = tokens.accessToken;
    store['auth_refresh_token'] = tokens.refreshToken;
    store['auth_access_token_expires_at'] = tokens.accessTokenExpiresAt;
    if (fullName != null) {
      store['auth_full_name'] = fullName;
    }
  }

  @override
  Future<AuthTokens?> readTokens() async {
    final accessToken = store['auth_access_token'];
    final refreshToken = store['auth_refresh_token'];
    final accessTokenExpiresAt = store['auth_access_token_expires_at'];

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
  Future<String?> readFullName() async => store['auth_full_name'];

  @override
  Future<void> saveFullName(String fullName) async =>
      store['auth_full_name'] = fullName;

  @override
  Future<void> savePhone(String phone) async => store['auth_phone'] = phone;

  @override
  Future<String?> readPhone() async => store['auth_phone'];

  @override
  Future<void> savePreferredLanguage(String language) async =>
      store['user_preferred_language'] = language;

  @override
  Future<String?> readPreferredLanguage() async =>
      store['user_preferred_language'];

  @override
  Future<void> saveNotificationsEnabled(bool enabled) async =>
      store['user_notifications_enabled'] = enabled ? 'true' : 'false';

  @override
  Future<bool?> readNotificationsEnabled() async {
    final value = store['user_notifications_enabled'];
    if (value == null) return null;
    return value == 'true';
  }

  @override
  Future<void> clear() async => store.clear();
}

void main() {
  const usersMeBody = {
    'status': 'ok',
    'user': {
      'id': 'user-1',
      'phone': '+213555000111',
      'fullName': 'Test User',
      'role': 'CLIENT',
      'isActive': true,
      'preferredLanguage': 'FR',
    },
  };

  group('AppLanguage', () {
    test('parses backend values FR, EN, AR', () {
      expect(AppLanguage.tryParse('FR'), AppLanguage.french);
      expect(AppLanguage.tryParse('EN'), AppLanguage.english);
      expect(AppLanguage.tryParse('AR'), AppLanguage.arabic);
    });

    test('rejects lowercase, long names and invalid values', () {
      expect(AppLanguage.tryParse('fr'), isNull);
      expect(AppLanguage.tryParse('French'), isNull);
      expect(AppLanguage.tryParse('whatever'), isNull);
      expect(AppLanguage.tryParse(null), isNull);
      expect(AppLanguage.tryParse(''), isNull);
    });

    test('locales map to the right language codes', () {
      expect(AppLanguage.french.locale.languageCode, 'fr');
      expect(AppLanguage.english.locale.languageCode, 'en');
      expect(AppLanguage.arabic.locale.languageCode, 'ar');
    });
  });

  group('LanguagePreferenceService.save', () {
    test('persists locally even without any session', () async {
      final storage = FakeTokenStorage();
      final service = LanguagePreferenceService(
        tokenStorage: storage,
        apiService: _neverCalledApi(),
      );

      final status = await service.save(AppLanguage.arabic);

      expect(status, LanguageSyncStatus.notAuthenticated);
      expect(await service.readLocal(), AppLanguage.arabic);
      expect(storage.store['user_preferred_language'], 'AR');
    });

    test('persists locally first, then syncs to PATCH /users/me', () async {
      final storage = FakeTokenStorage()..seedSession();
      late http.Request captured;
      final service = LanguagePreferenceService(
        tokenStorage: storage,
        apiService: AuthApiService(
          client: MockClient((request) async {
            captured = request;
            return http.Response(jsonEncode(usersMeBody), 200,
                headers: {'content-type': 'application/json'});
          }),
          baseUrl: 'http://localhost',
        ),
      );

      final status = await service.save(AppLanguage.english);

      expect(status, LanguageSyncStatus.synced);
      // Local persistence happened regardless of the API result.
      expect(await service.readLocal(), AppLanguage.english);

      expect(captured.method, 'PATCH');
      expect(captured.url.path, '/users/me');
      expect(captured.headers['Authorization'], 'Bearer access-1');
      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(body, {'preferredLanguage': 'EN'});
      expect(body.containsKey('id'), isFalse);
      expect(body.containsKey('userId'), isFalse);
      expect(body.containsKey('phone'), isFalse);
      expect(body.containsKey('role'), isFalse);
    });
  });

  group('LanguagePreferenceService offline / API failure', () {
    test('offline sync keeps the local choice and reports failure',
        () async {
      final storage = FakeTokenStorage()..seedSession();
      final service = LanguagePreferenceService(
        tokenStorage: storage,
        apiService: AuthApiService(
          client: MockClient((request) async =>
              throw Exception('SocketException: network unreachable')),
          baseUrl: 'http://localhost',
        ),
      );

      final status = await service.save(AppLanguage.arabic);

      expect(status, LanguageSyncStatus.failed);
      // The UI is NOT reverted: the local choice persists.
      expect(await service.readLocal(), AppLanguage.arabic);
    });

    test('a 500 keeps the local choice and allows a later retry', () async {
      final storage = FakeTokenStorage()..seedSession();
      var fail = true;
      late http.Request retryRequest;
      final service = LanguagePreferenceService(
        tokenStorage: storage,
        apiService: AuthApiService(
          client: MockClient((request) async {
            if (fail) {
              return http.Response(
                  jsonEncode({'status': 'error', 'message': 'boom'}), 500,
                  headers: {'content-type': 'application/json'});
            }
            retryRequest = request;
            return http.Response(jsonEncode(usersMeBody), 200,
                headers: {'content-type': 'application/json'});
          }),
          baseUrl: 'http://localhost',
        ),
      );

      expect(await service.save(AppLanguage.arabic),
          LanguageSyncStatus.failed);
      expect(await service.readLocal(), AppLanguage.arabic);

      // Later retry succeeds.
      fail = false;
      final retry =
          await service.syncPendingToBackend(AppLanguage.arabic);
      expect(retry, LanguageSyncStatus.synced);
      expect(retryRequest.method, 'PATCH');
      expect(
        jsonDecode(retryRequest.body),
        {'preferredLanguage': 'AR'},
      );
    });
  });

  group('LanguagePreferenceService 401 handling', () {
    test('401 on save keeps the local choice and reports unauthorized',
        () async {
      final storage = FakeTokenStorage()..seedSession();
      final service = LanguagePreferenceService(
        tokenStorage: storage,
        apiService: AuthApiService(
          client: MockClient((request) async => http.Response(
              jsonEncode({'status': 'error', 'message': 'Unauthorized'}), 401,
              headers: {'content-type': 'application/json'})),
          baseUrl: 'http://localhost',
        ),
      );

      final status = await service.save(AppLanguage.english);

      expect(status, LanguageSyncStatus.unauthorized);
      expect(await service.readLocal(), AppLanguage.english);
    });
  });

  group('LanguagePreferenceService.reconcileOnStartup', () {
    test('not authenticated: local preference is the only truth', () async {
      final storage = FakeTokenStorage();
      await storage.savePreferredLanguage('EN');
      final service = LanguagePreferenceService(
        tokenStorage: storage,
        apiService: _neverCalledApi(),
      );

      final language = await service.reconcileOnStartup();

      expect(language, AppLanguage.english);
    });

    test(
        'authenticated: applies the backend preference and stores it locally',
        () async {
      final storage = FakeTokenStorage()..seedSession();
      final service = LanguagePreferenceService(
        tokenStorage: storage,
        apiService: AuthApiService(
          client: MockClient((request) async => http.Response(
              jsonEncode(usersMeBody), 200,
              headers: {'content-type': 'application/json'})),
          baseUrl: 'http://localhost',
        ),
      );

      final language = await service.reconcileOnStartup();

      expect(language, AppLanguage.french);
      expect(await service.readLocal(), AppLanguage.french);
    });

    test('backend value wins when no local preference exists', () async {
      final storage = FakeTokenStorage()..seedSession();
      final body = {
        'status': 'ok',
        'user': {
          ...(usersMeBody['user'] as Map<String, dynamic>),
          'preferredLanguage': 'AR',
        },
      };
      final service = LanguagePreferenceService(
        tokenStorage: storage,
        apiService: AuthApiService(
          client: MockClient((request) async => http.Response(
              jsonEncode(body), 200,
              headers: {'content-type': 'application/json'})),
          baseUrl: 'http://localhost',
        ),
      );

      final language = await service.reconcileOnStartup();

      expect(language, AppLanguage.arabic);
      expect(await service.readLocal(), AppLanguage.arabic);
    });

    test(
        'local choice wins over a different backend preference and is re-synced',
        () async {
      final storage = FakeTokenStorage()..seedSession();
      await storage.savePreferredLanguage('EN');
      late http.Request syncRequest;
      final service = LanguagePreferenceService(
        tokenStorage: storage,
        apiService: AuthApiService(
          client: MockClient((request) async {
            syncRequest = request;
            return http.Response(jsonEncode(usersMeBody), 200,
                headers: {'content-type': 'application/json'});
          }),
          baseUrl: 'http://localhost',
        ),
      );

      final language = await service.reconcileOnStartup();

      // Local EN kept (backend said FR).
      expect(language, AppLanguage.english);
      expect(await service.readLocal(), AppLanguage.english);
      // And the pending local choice was pushed to the backend.
      expect(syncRequest.method, 'PATCH');
      expect(
        jsonDecode(syncRequest.body),
        {'preferredLanguage': 'EN'},
      );
    });

    test('offline reconciliation falls back to the local preference',
        () async {
      final storage = FakeTokenStorage()..seedSession();
      await storage.savePreferredLanguage('AR');
      final service = LanguagePreferenceService(
        tokenStorage: storage,
        apiService: AuthApiService(
          client: MockClient(
              (request) async => throw Exception('offline')),
          baseUrl: 'http://localhost',
        ),
      );

      final language = await service.reconcileOnStartup();

      expect(language, AppLanguage.arabic);
    });

    test('expired session (401 on GET) falls back to the local preference',
        () async {
      final storage = FakeTokenStorage()..seedSession();
      await storage.savePreferredLanguage('FR');
      final service = LanguagePreferenceService(
        tokenStorage: storage,
        apiService: AuthApiService(
          client: MockClient((request) async => http.Response(
              jsonEncode({'status': 'error', 'message': 'Unauthorized'}), 401,
              headers: {'content-type': 'application/json'})),
          baseUrl: 'http://localhost',
        ),
      );

      final language = await service.reconcileOnStartup();

      expect(language, AppLanguage.french);
    });

    test(
        'invalid backend language value is ignored and not stored locally',
        () async {
      final storage = FakeTokenStorage()..seedSession();
      final body = {
        'status': 'ok',
        'user': {
          ...(usersMeBody['user'] as Map<String, dynamic>),
          'preferredLanguage': 'fr', // lowercase — invalid
        },
      };
      final service = LanguagePreferenceService(
        tokenStorage: storage,
        apiService: AuthApiService(
          client: MockClient((request) async => http.Response(
              jsonEncode(body), 200,
              headers: {'content-type': 'application/json'})),
          baseUrl: 'http://localhost',
        ),
      );

      final language = await service.reconcileOnStartup();

      expect(language, isNull);
      expect(await service.readLocal(), isNull);
    });
  });
}

AuthApiService _neverCalledApi() => AuthApiService(
      client: MockClient((request) async =>
          throw Exception('No HTTP call expected in this test')),
      baseUrl: 'http://localhost',
    );
