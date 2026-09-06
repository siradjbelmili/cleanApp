import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:start/services/auth_api_service.dart';
import 'package:start/services/settings_service.dart';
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
  Future<void> saveFullName(String fullName) async =>
      _store['auth_full_name'] = fullName;

  @override
  Future<void> savePhone(String phone) async => _store['auth_phone'] = phone;

  @override
  Future<String?> readPhone() async => _store['auth_phone'];

  @override
  Future<void> savePreferredLanguage(String language) async =>
      _store['user_preferred_language'] = language;

  @override
  Future<String?> readPreferredLanguage() async =>
      _store['user_preferred_language'];

  @override
  Future<void> saveNotificationsEnabled(bool enabled) async =>
      _store['user_notifications_enabled'] =
          enabled ? 'true' : 'false';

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
  group('SettingsService', () {
    group('areNotificationsEnabled', () {
      test('returns true by default when nothing is stored', () async {
        final storage = FakeTokenStorage();
        final service = SettingsService(tokenStorage: storage);

        final enabled = await service.areNotificationsEnabled();

        expect(enabled, true);
      });

      test('returns stored value when present', () async {
        final storage = FakeTokenStorage();
        await storage.saveNotificationsEnabled(false);
        final service = SettingsService(tokenStorage: storage);

        final enabled = await service.areNotificationsEnabled();

        expect(enabled, false);
      });

      test('returns true when stored value is true', () async {
        final storage = FakeTokenStorage();
        await storage.saveNotificationsEnabled(true);
        final service = SettingsService(tokenStorage: storage);

        final enabled = await service.areNotificationsEnabled();

        expect(enabled, true);
      });
    });

    group('setNotificationsEnabled', () {
      test('persists true when enabling notifications', () async {
        final storage = FakeTokenStorage();
        final service = SettingsService(tokenStorage: storage);

        final status = await service.setNotificationsEnabled(true);

        expect(status, SettingsSyncStatus.saved);
        expect(await storage.readNotificationsEnabled(), true);
      });

      test('persists false when disabling notifications', () async {
        final storage = FakeTokenStorage();
        final service = SettingsService(tokenStorage: storage);

        final status = await service.setNotificationsEnabled(false);

        expect(status, SettingsSyncStatus.saved);
        expect(await storage.readNotificationsEnabled(), false);
      });

      test('returns unchanged when already set to the requested value', () async {
        final storage = FakeTokenStorage();
        await storage.saveNotificationsEnabled(true);
        final service = SettingsService(tokenStorage: storage);

        final status = await service.setNotificationsEnabled(true);

        expect(status, SettingsSyncStatus.unchanged);
      });

      test('persists the value regardless of session state', () async {
        final storage = FakeTokenStorage()..seedSession();
        final service = SettingsService(tokenStorage: storage);

        final status = await service.setNotificationsEnabled(false);

        expect(status, SettingsSyncStatus.saved);
        expect(await storage.readNotificationsEnabled(), false);
      });

      test('preserves other session data when saving notification preference',
          () async {
        final storage = FakeTokenStorage()..seedSession();
        await storage.savePreferredLanguage('FR');
        final service = SettingsService(tokenStorage: storage);

        await service.setNotificationsEnabled(false);

        expect(await storage.readPreferredLanguage(), 'FR');
        expect(await storage.readNotificationsEnabled(), false);
      });
    });
  });
}
