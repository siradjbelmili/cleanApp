import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'auth_api_service.dart';

abstract class TokenStorage {
  Future<void> saveTokens(AuthTokens tokens, {String? fullName});
  Future<AuthTokens?> readTokens();
  Future<String?> readFullName();
  Future<void> saveFullName(String fullName);
  Future<void> savePhone(String phone);
  Future<String?> readPhone();

  /// Persists the preferred UI language ("FR" | "EN" | "AR"). Stored
  /// alongside the session data so it survives restarts and works
  /// offline.
  Future<void> savePreferredLanguage(String language);

  /// Reads the preferred UI language, or null when never saved.
  Future<String?> readPreferredLanguage();

  /// Persists the notifications preference.
  Future<void> saveNotificationsEnabled(bool enabled);

  /// Reads the notifications preference, or null when never saved.
  Future<bool?> readNotificationsEnabled();

  Future<void> clear();
}

class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? secureStorage})
    : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const _accessTokenKey = 'auth_access_token';
  static const _refreshTokenKey = 'auth_refresh_token';
  static const _accessTokenExpiresAtKey = 'auth_access_token_expires_at';
  static const _fullNameKey = 'auth_full_name';
  static const _phoneKey = 'auth_phone';
  static const _preferredLanguageKey = 'user_preferred_language';
  static const _notificationsKey = 'user_notifications_enabled';

  final FlutterSecureStorage _secureStorage;

  @override
  Future<void> saveTokens(AuthTokens tokens, {String? fullName}) async {
    await _secureStorage.write(key: _accessTokenKey, value: tokens.accessToken);
    await _secureStorage.write(
      key: _refreshTokenKey,
      value: tokens.refreshToken,
    );
    await _secureStorage.write(
      key: _accessTokenExpiresAtKey,
      value: tokens.accessTokenExpiresAt,
    );

    if (fullName != null) {
      await _secureStorage.write(key: _fullNameKey, value: fullName);
    }
  }

  @override
  Future<AuthTokens?> readTokens() async {
    final accessToken = await _secureStorage.read(key: _accessTokenKey);
    final refreshToken = await _secureStorage.read(key: _refreshTokenKey);
    final accessTokenExpiresAt = await _secureStorage.read(
      key: _accessTokenExpiresAtKey,
    );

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
    return _secureStorage.read(key: _fullNameKey);
  }

  @override
  Future<void> saveFullName(String fullName) async {
    await _secureStorage.write(key: _fullNameKey, value: fullName);
  }

  @override
  Future<void> savePhone(String phone) async {
    await _secureStorage.write(key: _phoneKey, value: phone);
  }

  @override
  Future<String?> readPhone() async {
    return _secureStorage.read(key: _phoneKey);
  }

  @override
  Future<void> savePreferredLanguage(String language) async {
    await _secureStorage.write(key: _preferredLanguageKey, value: language);
  }

  @override
  Future<String?> readPreferredLanguage() async {
    return _secureStorage.read(key: _preferredLanguageKey);
  }

  @override
  Future<void> saveNotificationsEnabled(bool enabled) async {
    await _secureStorage.write(key: _notificationsKey, value: enabled ? 'true' : 'false');
  }

  @override
  Future<bool?> readNotificationsEnabled() async {
    final value = await _secureStorage.read(key: _notificationsKey);
    if (value == null) return null;
    return value == 'true';
  }

  @override
  Future<void> clear() async {
    await _secureStorage.delete(key: _accessTokenKey);
    await _secureStorage.delete(key: _refreshTokenKey);
    await _secureStorage.delete(key: _accessTokenExpiresAtKey);
    await _secureStorage.delete(key: _fullNameKey);
    await _secureStorage.delete(key: _phoneKey);
    await _secureStorage.delete(key: _preferredLanguageKey);
    await _secureStorage.delete(key: _notificationsKey);
  }
}
