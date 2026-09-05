import 'dart:convert';
import 'package:http/http.dart' as http;

class AuthApiException implements Exception {
  AuthApiException({required this.message, this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => 'AuthApiException: $message';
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
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? _defaultBaseUrl;

  static const String _defaultBaseUrl = 'http://192.168.1.16:3000';

  final http.Client _client;
  final String _baseUrl;

  Future<OtpRequestResult> requestOtp(String phone) async {
    final uri = Uri.parse('$_baseUrl/auth/otp/request');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'phone': phone}),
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

    final challengeId = payload['challengeId'] as String?;
    if (challengeId == null || challengeId.isEmpty) {
      throw AuthApiException(message: _genericErrorMessage);
    }

    final resendCooldownSeconds = payload['resendCooldownSeconds'] as int?;

    return OtpRequestResult(
      challengeId: challengeId,
      resendCooldownSeconds: resendCooldownSeconds ?? defaultResendCooldownSeconds,
    );
  }

  Future<VerifyOtpResult> verifyOtp({
    required String phone,
    required String challengeId,
    required String code,
  }) async {
    final uri = Uri.parse('$_baseUrl/auth/otp/verify');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'phone': phone,
        'challengeId': challengeId,
        'code': code,
      }),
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
    final registrationExpiresAt =
        payload['registrationExpiresAt'] as String?;

    if (registrationProof != null && registrationExpiresAt != null) {
      return VerifyOtpNeedsRegistration(
        registrationProof: registrationProof,
        registrationExpiresAt: registrationExpiresAt,
      );
    }

    throw AuthApiException(message: _genericErrorMessage);
  }

  Future<AuthTokens> refreshTokens({
    required String refreshToken,
  }) async {
    final uri = Uri.parse('$_baseUrl/auth/refresh');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'refreshToken': refreshToken}),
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
    final uri = Uri.parse('$_baseUrl/auth/register');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'registrationProof': registrationProof,
        'fullName': fullName,
      }),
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
    final uri = Uri.parse('$_baseUrl/auth/logout');
    final response = await _client.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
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

  static const String _genericErrorMessage =
      'Impossible d\'envoyer le code. Veuillez réessayer.';

  static const String incorrectCodeMessage =
      'Le code que vous avez saisi est incorrect.';

  static const int defaultResendCooldownSeconds = 60;
}
