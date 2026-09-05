import 'auth_api_service.dart';
import 'token_storage.dart';

class AuthSession {
  const AuthSession({
    required this.tokens,
    this.fullName,
  });

  final AuthTokens tokens;
  final String? fullName;
}

class AuthState {
  AuthState({
    required this._tokenStorage,
    required this._apiService,
  });

  final TokenStorage _tokenStorage;
  final AuthApiService _apiService;

  Future<AuthSession?> restoreSession() async {
    final tokens = await _tokenStorage.readTokens();
    if (tokens == null) {
      return null;
    }

    if (_isAccessTokenExpired(tokens.accessTokenExpiresAt)) {
      final refreshed = await _tryRefreshTokens(tokens.refreshToken);
      if (refreshed == null) {
        await _tokenStorage.clear();
        return null;
      }

      await _tokenStorage.saveTokens(
        refreshed,
        fullName: await _tokenStorage.readFullName(),
      );
      return AuthSession(
        tokens: refreshed,
        fullName: await _tokenStorage.readFullName(),
      );
    }

    return AuthSession(
      tokens: tokens,
      fullName: await _tokenStorage.readFullName(),
    );
  }

  bool _isAccessTokenExpired(String expiresAt) {
    final expiry = DateTime.tryParse(expiresAt);
    if (expiry == null) return true;
    return DateTime.now().isAfter(expiry);
  }

  Future<AuthTokens?> _tryRefreshTokens(String refreshToken) async {
    try {
      return await _apiService.refreshTokens(refreshToken: refreshToken);
    } on AuthApiException {
      return null;
    } catch (_) {
      return null;
    }
  }
}
