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
  });
}
