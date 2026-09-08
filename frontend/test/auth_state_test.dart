import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:start/models/user_profile.dart';
import 'package:start/services/auth_api_service.dart';
import 'package:start/services/auth_state.dart';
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

class FakeApiService implements AuthApiService {
  FakeApiService({this.refreshResult, this.refreshError});

  final AuthTokens? refreshResult;
  final Exception? refreshError;

  @override
  Future<AuthTokens> refreshTokens({required String refreshToken}) async {
    if (refreshError != null) throw refreshError!;
    if (refreshResult == null) throw Exception('Unexpected refresh call');
    return refreshResult!;
  }

  @override
  Future<OtpRequestResult> requestOtp(String phone) async =>
      const OtpRequestResult(
        challengeId: 'challenge-123',
        resendCooldownSeconds: 60,
      );

  @override
  Future<VerifyOtpResult> verifyOtp({
    required String phone,
    required String challengeId,
    required String code,
  }) async => throw UnimplementedError();

  @override
  Future<AuthTokens> register({
    required String registrationProof,
    required String fullName,
  }) async => throw UnimplementedError();

  @override
  Future<void> logout(String accessToken) async {}

  @override
  Future<UserProfile> getCurrentUserProfile({required String accessToken}) async =>
      throw UnimplementedError();

  @override
  Future<UserProfile> updateCurrentUserProfile({
    required String accessToken,
    String? fullName,
    String? preferredLanguage,
  }) async => throw UnimplementedError();

  @override
  Future<String> uploadAvatar({
    required List<int> fileBytes,
    required String filename,
    required String contentType,
    required String accessToken,
  }) async => throw UnimplementedError();

  @override
  Future<void> deleteAvatar({required String accessToken}) async =>
      throw UnimplementedError();

  @override
  Future<Uint8List> fetchAvatarBytes({
    required String avatarUrl,
    required String accessToken,
  }) async => throw UnimplementedError();
}

void main() {
  group('AuthState', () {
    test('returns null when no tokens are stored', () async {
      final authState = AuthState(
        tokenStorage: FakeTokenStorage({}),
        apiService: FakeApiService(),
      );

      final session = await authState.restoreSession();

      expect(session, isNull);
    });

    test('returns session when valid tokens are stored', () async {
      final storage = FakeTokenStorage({});
      final authState = AuthState(
        tokenStorage: storage,
        apiService: FakeApiService(),
      );

      await storage.saveTokens(
        const AuthTokens(
          accessToken: 'access-123',
          refreshToken: 'refresh-123',
          accessTokenExpiresAt: '2099-01-01T00:00:00.000Z',
        ),
        fullName: 'Test User',
      );

      final session = await authState.restoreSession();

      expect(session, isNotNull);
      expect(session?.tokens.accessToken, 'access-123');
      expect(session?.fullName, 'Test User');
    });

    test('refreshes expired tokens and returns new session', () async {
      final storage = FakeTokenStorage({});
      final authState = AuthState(
        tokenStorage: storage,
        apiService: FakeApiService(
          refreshResult: const AuthTokens(
            accessToken: 'access-rotated',
            refreshToken: 'refresh-rotated',
            accessTokenExpiresAt: '2099-01-01T00:00:00.000Z',
          ),
        ),
      );

      await storage.saveTokens(
        const AuthTokens(
          accessToken: 'access-old',
          refreshToken: 'refresh-123',
          accessTokenExpiresAt: '2000-01-01T00:00:00.000Z',
        ),
        fullName: 'Test User',
      );

      final session = await authState.restoreSession();

      expect(session, isNotNull);
      expect(session?.tokens.accessToken, 'access-rotated');
      expect(session?.tokens.refreshToken, 'refresh-rotated');
      expect(session?.fullName, 'Test User');
    });

    test('clears storage and returns null when refresh fails', () async {
      final storage = FakeTokenStorage({});
      final authState = AuthState(
        tokenStorage: storage,
        apiService: FakeApiService(refreshError: Exception('Refresh failed')),
      );

      await storage.saveTokens(
        const AuthTokens(
          accessToken: 'access-old',
          refreshToken: 'refresh-123',
          accessTokenExpiresAt: '2000-01-01T00:00:00.000Z',
        ),
        fullName: 'Test User',
      );

      final session = await authState.restoreSession();

      expect(session, isNull);
      expect(await storage.readTokens(), isNull);
    });
  });
}
