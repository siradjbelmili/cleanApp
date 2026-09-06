import 'package:flutter_test/flutter_test.dart';
import 'package:start/services/auth_api_service.dart';
import 'package:start/services/token_storage.dart';

class FakeTokenStorage implements TokenStorage {
  FakeTokenStorage(this._store);

  final Map<String, String> _store;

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
  Future<String?> readFullName() async {
    return _store['auth_full_name'];
  }

  @override
  Future<void> saveFullName(String fullName) async {
    _store['auth_full_name'] = fullName;
  }

  @override
  Future<void> savePhone(String phone) async {
    _store['auth_phone'] = phone;
  }

  @override
  Future<String?> readPhone() async {
    return _store['auth_phone'];
  }

  @override
  Future<void> savePreferredLanguage(String language) async {
    _store['user_preferred_language'] = language;
  }

  @override
  Future<String?> readPreferredLanguage() async {
    return _store['user_preferred_language'];
  }

  @override
  Future<void> saveNotificationsEnabled(bool enabled) async {
    _store['user_notifications_enabled'] = enabled ? 'true' : 'false';
  }

  @override
  Future<bool?> readNotificationsEnabled() async {
    final value = _store['user_notifications_enabled'];
    if (value == null) return null;
    return value == 'true';
  }

  @override
  Future<void> clear() async {
    _store.clear();
  }
}

void main() {
  group('TokenStorage', () {
    test('saveTokens persists all fields', () async {
      final storage = FakeTokenStorage({});
      final tokens = const AuthTokens(
        accessToken: 'access-123',
        refreshToken: 'refresh-123',
        accessTokenExpiresAt: '2026-01-01T01:00:00.000Z',
      );

      await storage.saveTokens(tokens);

      final stored = await storage.readTokens();
      expect(stored?.accessToken, tokens.accessToken);
      expect(stored?.refreshToken, tokens.refreshToken);
      expect(stored?.accessTokenExpiresAt, tokens.accessTokenExpiresAt);
    });

    test('readTokens returns null when empty', () async {
      final storage = FakeTokenStorage({});

      final tokens = await storage.readTokens();

      expect(tokens, isNull);
    });

    test('clear removes stored tokens', () async {
      final storage = FakeTokenStorage({});
      final tokens = const AuthTokens(
        accessToken: 'access-123',
        refreshToken: 'refresh-123',
        accessTokenExpiresAt: '2026-01-01T01:00:00.000Z',
      );

      await storage.saveTokens(tokens);
      await storage.clear();

      final stored = await storage.readTokens();
      expect(stored, isNull);
    });

    test('saveFullName persists and readFullName retrieves name', () async {
      final storage = FakeTokenStorage({});

      await storage.saveFullName('Jean Dupont');

      final name = await storage.readFullName();
      expect(name, 'Jean Dupont');
    });

    group('preferred language', () {
      test('savePreferredLanguage persists and readPreferredLanguage retrieves it', () async {
        final storage = FakeTokenStorage({});

        await storage.savePreferredLanguage('FR');

        final language = await storage.readPreferredLanguage();
        expect(language, 'FR');
      });

      test('readPreferredLanguage returns null when never saved', () async {
        final storage = FakeTokenStorage({});

        final language = await storage.readPreferredLanguage();
        expect(language, isNull);
      });

      test('savePreferredLanguage overwrites previous value', () async {
        final storage = FakeTokenStorage({});

        await storage.savePreferredLanguage('FR');
        await storage.savePreferredLanguage('AR');

        final language = await storage.readPreferredLanguage();
        expect(language, 'AR');
      });

      test('clear removes preferred language', () async {
        final storage = FakeTokenStorage({});

        await storage.savePreferredLanguage('EN');
        await storage.clear();

        final language = await storage.readPreferredLanguage();
        expect(language, isNull);
      });

      test('savePreferredLanguage preserves other session data', () async {
        final storage = FakeTokenStorage({});

        await storage.saveTokens(
          const AuthTokens(
            accessToken: 'access-123',
            refreshToken: 'refresh-123',
            accessTokenExpiresAt: '2026-01-01T01:00:00.000Z',
          ),
        );
        await storage.savePreferredLanguage('AR');

        final tokens = await storage.readTokens();
        expect(tokens?.accessToken, 'access-123');
        expect(await storage.readPreferredLanguage(), 'AR');
      });
    });
  });
}
