import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' show MediaType;

import '../models/user_profile.dart';

class AuthApiException implements Exception {
  AuthApiException({required this.message, this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => 'AuthApiException: $message';
}

/// Internal helper to apply a timeout to an HTTP request returning Response.
Future<http.Response> _withTimeout(
  Future<http.Response> Function() request,
  Duration timeout,
) async {
  try {
    return await request().timeout(timeout);
  } on TimeoutException {
    throw AuthApiException(
      message: 'Request timed out. Please check your connection.',
      statusCode: 408,
    );
  } on Exception catch (e) {
    throw AuthApiException(
      message: 'Network error: $e',
      statusCode: null,
    );
  }
}

/// Internal helper to apply a timeout to an HTTP request returning StreamedResponse.
Future<http.StreamedResponse> _withTimeoutStreamed(
  Future<http.StreamedResponse> Function() request,
  Duration timeout,
) async {
  try {
    return await request().timeout(timeout);
  } on TimeoutException {
    throw AuthApiException(
      message: 'Request timed out. Please check your connection.',
      statusCode: 408,
    );
  } on Exception catch (e) {
    throw AuthApiException(
      message: 'Network error: $e',
      statusCode: null,
    );
  }
}

class OtpRequestResult {
  const OtpRequestResult({
    required this.challengeId,
    required this.resendCooldownSeconds,
  });

  final String challengeId;
  final int resendCooldownSeconds;
}

class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.accessTokenExpiresAt,
  });

  final String accessToken;
  final String refreshToken;
  final String accessTokenExpiresAt;
}

sealed class VerifyOtpResult {
  const VerifyOtpResult();
}

class VerifyOtpAuthenticated extends VerifyOtpResult {
  const VerifyOtpAuthenticated(this.tokens, {this.userName});

  final AuthTokens tokens;

  final String? userName;
}

class VerifyOtpNeedsRegistration extends VerifyOtpResult {
  const VerifyOtpNeedsRegistration({
    required this.registrationProof,
    required this.registrationExpiresAt,
  });

  final String registrationProof;
  final String registrationExpiresAt;
}

class AuthApiService {
  AuthApiService({
    http.Client? client,
    String? baseUrl,
    Duration? requestTimeout,
  }) : _client = client ?? http.Client(),
       _baseUrl = baseUrl ?? _defaultBaseUrl,
       _requestTimeout = requestTimeout ?? const Duration(seconds: 15) {
    _logDevelopment('API base URL: $_baseUrl');
  }

  static String get _defaultBaseUrl {
    const configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
    if (configuredBaseUrl.isNotEmpty) return configuredBaseUrl;

    if (kIsWeb) {
      return 'http://127.0.0.1:3000';
    }
    // For Android (emulator or physical), require explicit configuration via
    // --dart-define=API_BASE_URL. The emulator alias (10.0.2.2) does not work
    // on physical devices, and the LAN IP varies per network.
    return 'http://UNCONFIGURED_API_BASE_URL:3000';
  }

  final http.Client _client;
  final String _baseUrl;
  final Duration _requestTimeout;

  /// Validates that the base URL is properly configured. Throws if using
  /// the UNCONFIGURED placeholder, which indicates the required
  // --dart-define=API_BASE_URL was not provided for Android.
  void _validateBaseUrl() {
    if (_baseUrl.contains('UNCONFIGURED')) {
      throw AuthApiException(
        message: 'API_BASE_URL not configured. Pass --dart-define=API_BASE_URL=http://<your-lan-ip>:3000 when running on physical Android device.',
        statusCode: 0,
      );
    }
  }

  Future<OtpRequestResult> requestOtp(String phone) async {
    _validateBaseUrl();
    final uri = Uri.parse('$_baseUrl/auth/otp/request');
    _logDevelopment('OTP endpoint: $uri');
    _logDevelopment('OTP request sent');

    final response = await _withTimeout(
      () => _client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'phone': phone}),
      ),
      _requestTimeout,
    );

    _logDevelopment('OTP response received: HTTP ${response.statusCode}');

    if (response.statusCode != 200) {
      throw AuthApiException(
        message: _genericErrorMessage,
        statusCode: response.statusCode,
      );
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    if (payload['status'] != 'ok') {
      throw AuthApiException(message: _genericErrorMessage);
    }

    final challengeId = payload['challengeId'] as String?;
    if (challengeId == null || challengeId.isEmpty) {
      throw AuthApiException(message: _genericErrorMessage);
    }

    final resendCooldownSeconds = payload['resendCooldownSeconds'] as int?;

    return OtpRequestResult(
      challengeId: challengeId,
      resendCooldownSeconds:
          resendCooldownSeconds ?? defaultResendCooldownSeconds,
    );
  }

  Future<VerifyOtpResult> verifyOtp({
    required String phone,
    required String challengeId,
    required String code,
  }) async {
    _validateBaseUrl();
    final uri = Uri.parse('$_baseUrl/auth/otp/verify');
    final response = await _withTimeout(
      () => _client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phone': phone,
          'challengeId': challengeId,
          'code': code,
        }),
      ),
      _requestTimeout,
    );

    if (response.statusCode == 401) {
      throw AuthApiException(
        message: incorrectCodeMessage,
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode != 200) {
      throw AuthApiException(
        message: _genericErrorMessage,
        statusCode: response.statusCode,
      );
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    if (payload['status'] != 'ok') {
      throw AuthApiException(message: _genericErrorMessage);
    }

    final accessToken = payload['accessToken'] as String?;
    final refreshToken = payload['refreshToken'] as String?;
    final accessTokenExpiresAt = payload['accessTokenExpiresAt'] as String?;

    if (accessToken != null &&
        refreshToken != null &&
        accessTokenExpiresAt != null) {
      final fullName = payload['fullName'] as String?;
      return VerifyOtpAuthenticated(
        AuthTokens(
          accessToken: accessToken,
          refreshToken: refreshToken,
          accessTokenExpiresAt: accessTokenExpiresAt,
        ),
        userName: fullName,
      );
    }

    final registrationProof = payload['registrationProof'] as String?;
    final registrationExpiresAt = payload['registrationExpiresAt'] as String?;

    if (registrationProof != null && registrationExpiresAt != null) {
      return VerifyOtpNeedsRegistration(
        registrationProof: registrationProof,
        registrationExpiresAt: registrationExpiresAt,
      );
    }

    throw AuthApiException(message: _genericErrorMessage);
  }

  Future<AuthTokens> refreshTokens({required String refreshToken}) async {
    _validateBaseUrl();
    final uri = Uri.parse('$_baseUrl/auth/refresh');
    final response = await _withTimeout(
      () => _client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refreshToken': refreshToken}),
      ),
      _requestTimeout,
    );

    if (response.statusCode != 200) {
      throw AuthApiException(
        message: _genericErrorMessage,
        statusCode: response.statusCode,
      );
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    if (payload['status'] != 'ok') {
      throw AuthApiException(message: _genericErrorMessage);
    }

    final accessToken = payload['accessToken'] as String?;
    final newRefreshToken = payload['refreshToken'] as String?;
    final accessTokenExpiresAt = payload['accessTokenExpiresAt'] as String?;

    if (accessToken == null ||
        newRefreshToken == null ||
        accessTokenExpiresAt == null) {
      throw AuthApiException(message: _genericErrorMessage);
    }

    return AuthTokens(
      accessToken: accessToken,
      refreshToken: newRefreshToken,
      accessTokenExpiresAt: accessTokenExpiresAt,
    );
  }

  Future<AuthTokens> register({
    required String registrationProof,
    required String fullName,
  }) async {
    _validateBaseUrl();
    final uri = Uri.parse('$_baseUrl/auth/register');
    final response = await _withTimeout(
      () => _client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'registrationProof': registrationProof,
          'fullName': fullName,
        }),
      ),
      _requestTimeout,
    );

    if (response.statusCode != 200) {
      throw AuthApiException(
        message: _genericErrorMessage,
        statusCode: response.statusCode,
      );
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    if (payload['status'] != 'ok') {
      throw AuthApiException(message: _genericErrorMessage);
    }

    final accessToken = payload['accessToken'] as String?;
    final refreshToken = payload['refreshToken'] as String?;
    final accessTokenExpiresAt = payload['accessTokenExpiresAt'] as String?;

    if (accessToken == null ||
        refreshToken == null ||
        accessTokenExpiresAt == null) {
      throw AuthApiException(message: _genericErrorMessage);
    }

    return AuthTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
      accessTokenExpiresAt: accessTokenExpiresAt,
    );
  }

  Future<void> logout(String accessToken) async {
    _validateBaseUrl();
    final uri = Uri.parse('$_baseUrl/auth/logout');
    final response = await _withTimeout(
      () => _client.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
      ),
      _requestTimeout,
    );

    if (response.statusCode != 200) {
      throw AuthApiException(
        message: _genericErrorMessage,
        statusCode: response.statusCode,
      );
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    if (payload['status'] != 'ok') {
      throw AuthApiException(message: _genericErrorMessage);
    }
  }

  /// Resolves a server-returned relative API path (e.g.
  /// `/uploads/avatar/<opaque key>`) against the configured base URL.
  /// Absolute URLs pass through untouched, so a future production
  /// CDN/signed URL works without client changes. No token is ever
  /// embedded in the returned URL.
  String _resolveApiPath(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    return path.startsWith('/') ? '$_baseUrl$path' : '$_baseUrl/$path';
  }

  /// Uploads a new profile avatar via `POST /uploads/avatar`.
  ///
  /// The image is sent as a single multipart/form-data field named
  /// `file`. The server derives the user identity exclusively from the
  /// Bearer access token — no userId or phone is ever sent. The server
  /// validates the MIME type, magic bytes and the 5 MiB size limit and
  /// generates its own opaque storage key.
  ///
  /// Returns the server's avatar reference (a relative API path such as
  /// `/uploads/avatar/avatar/<opaque key>`). Throws [AuthApiException]
  /// with the server's message and status code (401 = session expired).
  Future<String> uploadAvatar({
    required List<int> fileBytes,
    required String filename,
    required String contentType,
    required String accessToken,
  }) async {
    _validateBaseUrl();
    final uri = Uri.parse('$_baseUrl/uploads/avatar');

    final mediaType = _mediaTypeOrNull(contentType);
    final multipart = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $accessToken'
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          fileBytes,
          filename: filename,
          contentType: mediaType,
        ),
      );

    final streamed = await _withTimeoutStreamed(
      () => _client.send(multipart),
      _requestTimeout,
    );
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode == 201) {
      try {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final avatarUrl = json['avatarUrl'];
        if (json['status'] != 'ok' ||
            avatarUrl is! String ||
            avatarUrl.isEmpty) {
          throw AuthApiException(
            message: 'Invalid server response',
            statusCode: response.statusCode,
          );
        }
        return avatarUrl;
      } on AuthApiException {
        rethrow;
      } catch (_) {
        throw AuthApiException(
          message: 'Invalid server response',
          statusCode: response.statusCode,
        );
      }
    }

    throw AuthApiException(
      message: _errorMessageFrom(response.body, _avatarUploadFailedMessage),
      statusCode: response.statusCode,
    );
  }

  /// Removes the authenticated user's avatar via `DELETE /uploads/avatar`.
  /// Idempotent server-side: removing when no avatar exists is a 200.
  Future<void> deleteAvatar({required String accessToken}) async {
    _validateBaseUrl();
    final uri = Uri.parse('$_baseUrl/uploads/avatar');

    final response = await _withTimeout(
      () => _client.delete(
        uri,
        headers: {'Authorization': 'Bearer $accessToken'},
      ),
      _requestTimeout,
    );

    if (response.statusCode == 200) {
      try {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['status'] == 'ok') return;
      } catch (_) {
        // Fall through to the generic failure below.
      }
    }

    throw AuthApiException(
      message: _errorMessageFrom(response.body, _avatarRemoveFailedMessage),
      statusCode: response.statusCode,
    );
  }

  /// Fetches the authenticated user's own avatar image as raw bytes via
  /// `GET <avatarUrl>` (resolved against the API base URL).
  ///
  /// The avatar endpoint requires the Bearer token, which plain
  /// `Image.network` cannot attach, so the bytes are fetched through the
  /// existing authenticated HTTP client and displayed with `Image.memory`.
  /// The token is never placed in the URL.
  Future<Uint8List> fetchAvatarBytes({
    required String avatarUrl,
    required String accessToken,
  }) async {
    _validateBaseUrl();
    final uri = Uri.parse(_resolveApiPath(avatarUrl));

    final response = await _withTimeout(
      () => _client.get(
        uri,
        headers: {'Authorization': 'Bearer $accessToken'},
      ),
      _requestTimeout,
    );

    if (response.statusCode == 200) return response.bodyBytes;

    throw AuthApiException(
      message: _errorMessageFrom(response.body, _avatarLoadFailedMessage),
      statusCode: response.statusCode,
    );
  }

  static String _errorMessageFrom(String body, String fallback) {
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      final message = json['message'] as String?;
      if (message != null && message.isNotEmpty) return message;
    } catch (_) {
      // Not JSON: use the fallback.
    }
    return fallback;
  }

  static MediaType? _mediaTypeOrNull(String contentType) {
    final parts = contentType.split('/');
    if (parts.length != 2) return null;
    return MediaType(parts[0].trim(), parts[1].trim());
  }

  static void _logDevelopment(String message) {
    if (kDebugMode) debugPrint('[AuthApiService] $message');
  }

  static const String _avatarUploadFailedMessage =
      'Impossible d\'envoyer la photo. Veuillez réessayer.';

  static const String _avatarRemoveFailedMessage =
      'Impossible de retirer la photo. Veuillez réessayer.';

  static const String _avatarLoadFailedMessage =
      'Impossible de charger la photo de profil.';

  static const String _genericErrorMessage =
      'Impossible d\'envoyer le code. Veuillez réessayer.';

  static const String incorrectCodeMessage =
      'Le code que vous avez saisi est incorrect.';

  static const int defaultResendCooldownSeconds = 60;

  /// Fetches the authenticated user's profile from GET /users/me.
  /// The server determines the user from the Bearer access token —
  /// no user ID is ever sent from the client.
  Future<UserProfile> getCurrentUserProfile({
    required String accessToken,
  }) async {
    _validateBaseUrl();
    final uri = Uri.parse('$_baseUrl/users/me');

    final response = await _withTimeout(
      () => _client.get(
        uri,
        headers: {'Authorization': 'Bearer $accessToken'},
      ),
      _requestTimeout,
    );

    if (response.statusCode == 200) {
      try {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['status'] == 'ok' && json['user'] is Map<String, dynamic>) {
          return UserProfile.fromJson(json['user'] as Map<String, dynamic>);
        }
        throw AuthApiException(
          message: 'Invalid server response',
          statusCode: response.statusCode,
        );
      } on AuthApiException {
        rethrow;
      } catch (_) {
        throw AuthApiException(
          message: 'Invalid server response',
          statusCode: response.statusCode,
        );
      }
    }

    try {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final message =
          json['message'] as String? ?? 'Impossible de charger le profil';
      throw AuthApiException(message: message, statusCode: response.statusCode);
    } catch (e) {
      if (e is AuthApiException) rethrow;
      throw AuthApiException(
        message: 'Impossible de charger le profil',
        statusCode: response.statusCode,
      );
    }
  }

  /// Updates the authenticated user's profile via PATCH /users/me.
  /// Supports [fullName] and/or [preferredLanguage] ("FR" | "EN" | "AR").
  /// The server determines the user from the Bearer access token.
  Future<UserProfile> updateCurrentUserProfile({
    required String accessToken,
    String? fullName,
    String? preferredLanguage,
  }) async {
    _validateBaseUrl();
    final uri = Uri.parse('$_baseUrl/users/me');

    final body = <String, dynamic>{};
    if (fullName != null) {
      body['fullName'] = fullName;
    }
    if (preferredLanguage != null) {
      body['preferredLanguage'] = preferredLanguage;
    }

    final response = await _withTimeout(
      () => _client.patch(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode(body),
      ),
      _requestTimeout,
    );

    if (response.statusCode == 200) {
      try {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['status'] == 'ok' && json['user'] is Map<String, dynamic>) {
          return UserProfile.fromJson(json['user'] as Map<String, dynamic>);
        }
        throw AuthApiException(
          message: 'Invalid server response',
          statusCode: response.statusCode,
        );
      } on AuthApiException {
        rethrow;
      } catch (_) {
        throw AuthApiException(
          message: 'Invalid server response',
          statusCode: response.statusCode,
        );
      }
    }

    try {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final message =
          json['message'] as String? ?? 'Impossible de mettre à jour le profil';
      throw AuthApiException(message: message, statusCode: response.statusCode);
    } catch (e) {
      if (e is AuthApiException) rethrow;
      throw AuthApiException(
        message: 'Impossible de mettre à jour le profil',
        statusCode: response.statusCode,
      );
    }
  }
}
