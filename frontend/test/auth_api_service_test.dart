import 'dart:convert';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:start/services/auth_api_service.dart';

void main() {
  group('AuthApiService', () {
    test('requestOtp returns challengeId on success', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'challengeId': 'abc-123',
            'resendCooldownSeconds': 60,
          }),
          200,
        );
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      final result = await service.requestOtp('+213555123456');

      expect(result.challengeId, 'abc-123');
      expect(result.resendCooldownSeconds, 60);
    });

    test('requestOtp sends the backend request contract', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.toString(), 'http://localhost/auth/otp/request');
        expect(request.headers['content-type'], 'application/json');
        expect(jsonDecode(request.body), {'phone': '+213555123456'});
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'challengeId': 'abc-123',
            'resendCooldownSeconds': 60,
          }),
          200,
        );
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      await service.requestOtp('+213555123456');
    });

    test('requestOtp times out when the network never responds', () async {
      final client = MockClient((_) => Completer<http.Response>().future);
      final service = AuthApiService(
        client: client,
        baseUrl: 'http://localhost',
        requestTimeout: const Duration(milliseconds: 10),
      );

      expect(
        () => service.requestOtp('+213555123456'),
        throwsA(
          isA<AuthApiException>().having(
            (e) => e.statusCode,
            'statusCode',
            408,
          ),
        ),
      );
    });

    test('requestOtp falls back to default cooldown when not provided',
        () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'ok', 'challengeId': 'abc-123'}),
          200,
        );
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      final result = await service.requestOtp('+213555123456');

      expect(result.challengeId, 'abc-123');
      expect(result.resendCooldownSeconds,
          AuthApiService.defaultResendCooldownSeconds);
    });

    test('requestOtp throws AuthApiException on non-200 response', () async {
      final client = MockClient((request) async {
        return http.Response('Internal Server Error', 500);
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      expect(
        () => service.requestOtp('+213555123456'),
        throwsA(isA<AuthApiException>()),
      );
    });

    test('requestOtp throws AuthApiException when challengeId is missing',
        () async {
      final client = MockClient((request) async {
        return http.Response(jsonEncode({'status': 'ok'}), 200);
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      expect(
        () => service.requestOtp('+213555123456'),
        throwsA(isA<AuthApiException>()),
      );
    });

    test('requestOtp throws AuthApiException when status is not ok', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'error', 'message': 'Rate limited'}),
          429,
        );
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      expect(
        () => service.requestOtp('+213555123456'),
        throwsA(isA<AuthApiException>()),
      );
    });

    test('verifyOtp returns authenticated result for existing user', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'accessToken': 'access-123',
            'refreshToken': 'refresh-123',
            'accessTokenExpiresAt': '2026-01-01T01:00:00.000Z',
            'fullName': 'Jean Dupont',
          }),
          200,
        );
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      final result = await service.verifyOtp(
        phone: '+213555123456',
        challengeId: 'challenge-123',
        code: '123456',
      );

      expect(result, isA<VerifyOtpAuthenticated>());
      final authenticated = result as VerifyOtpAuthenticated;
      expect(authenticated.tokens.accessToken, 'access-123');
      expect(authenticated.tokens.refreshToken, 'refresh-123');
      expect(
        authenticated.tokens.accessTokenExpiresAt,
        '2026-01-01T01:00:00.000Z',
      );
      expect(authenticated.userName, 'Jean Dupont');
    });

    test('verifyOtp returns authenticated result without name when absent',
        () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'accessToken': 'access-123',
            'refreshToken': 'refresh-123',
            'accessTokenExpiresAt': '2026-01-01T01:00:00.000Z',
          }),
          200,
        );
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      final result = await service.verifyOtp(
        phone: '+213555123456',
        challengeId: 'challenge-123',
        code: '123456',
      );

      expect(result, isA<VerifyOtpAuthenticated>());
      final authenticated = result as VerifyOtpAuthenticated;
      expect(authenticated.userName, isNull);
    });

    test('verifyOtp returns needs-registration result for new user', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'registrationProof': 'proof-123',
            'registrationExpiresAt': '2026-01-01T04:00:00.000Z',
          }),
          200,
        );
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      final result = await service.verifyOtp(
        phone: '+213555123456',
        challengeId: 'challenge-123',
        code: '123456',
      );

      expect(result, isA<VerifyOtpNeedsRegistration>());
      final registration = result as VerifyOtpNeedsRegistration;
      expect(registration.registrationProof, 'proof-123');
      expect(registration.registrationExpiresAt, '2026-01-01T04:00:00.000Z');
    });

    test('verifyOtp throws AuthApiException on non-200 response', () async {
      final client = MockClient((request) async {
        return http.Response('Internal Server Error', 500);
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      expect(
        () => service.verifyOtp(
          phone: '+213555123456',
          challengeId: 'challenge-123',
          code: '123456',
        ),
        throwsA(isA<AuthApiException>()),
      );
    });

    test('verifyOtp throws incorrect-code message on 401 response', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'error', 'message': 'Authentication failed'}),
          401,
        );
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      expect(
        () => service.verifyOtp(
          phone: '+213555123456',
          challengeId: 'challenge-123',
          code: '123456',
        ),
        throwsA(
          isA<AuthApiException>().having(
            (error) => error.message,
            'message',
            AuthApiService.incorrectCodeMessage,
          ),
        ),
      );
    });

    test('verifyOtp throws AuthApiException when status is not ok', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'error', 'message': 'Authentication failed'}),
          401,
        );
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      expect(
        () => service.verifyOtp(
          phone: '+213555123456',
          challengeId: 'challenge-123',
          code: '123456',
        ),
        throwsA(isA<AuthApiException>()),
      );
    });

    test('verifyOtp throws AuthApiException when payload is missing both '
        'tokens and registration proof', () async {
      final client = MockClient((request) async {
        return http.Response(jsonEncode({'status': 'ok'}), 200);
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      expect(
        () => service.verifyOtp(
          phone: '+213555123456',
          challengeId: 'challenge-123',
          code: '123456',
        ),
        throwsA(isA<AuthApiException>()),
      );
    });

    test('refreshTokens returns rotated tokens on success', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'accessToken': 'access-rotated',
            'refreshToken': 'refresh-rotated',
            'accessTokenExpiresAt': '2026-01-01T02:00:00.000Z',
          }),
          200,
        );
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      final tokens = await service.refreshTokens(
        refreshToken: 'old-refresh-123',
      );

      expect(tokens.accessToken, 'access-rotated');
      expect(tokens.refreshToken, 'refresh-rotated');
      expect(tokens.accessTokenExpiresAt, '2026-01-01T02:00:00.000Z');
    });

    test('refreshTokens throws AuthApiException on non-200 response', () async {
      final client = MockClient((request) async {
        return http.Response('Authentication failed', 401);
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      expect(
        () => service.refreshTokens(refreshToken: 'old-refresh-123'),
        throwsA(isA<AuthApiException>()),
      );
    });

    test('refreshTokens throws AuthApiException when status is not ok', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'error', 'message': 'Invalid refresh token'}),
          401,
        );
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      expect(
        () => service.refreshTokens(refreshToken: 'old-refresh-123'),
        throwsA(isA<AuthApiException>()),
      );
    });

    test('refreshTokens throws AuthApiException when tokens are missing',
        () async {
      final client = MockClient((request) async {
        return http.Response(jsonEncode({'status': 'ok'}), 200);
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      expect(
        () => service.refreshTokens(refreshToken: 'old-refresh-123'),
        throwsA(isA<AuthApiException>()),
      );
    });

    test('register returns tokens on success', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'accessToken': 'access-new',
            'refreshToken': 'refresh-new',
            'accessTokenExpiresAt': '2026-01-01T03:00:00.000Z',
          }),
          200,
        );
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      final tokens = await service.register(
        registrationProof: 'proof-123',
        fullName: 'New Client',
      );

      expect(tokens.accessToken, 'access-new');
      expect(tokens.refreshToken, 'refresh-new');
      expect(tokens.accessTokenExpiresAt, '2026-01-01T03:00:00.000Z');
    });

    test('register throws AuthApiException on non-200 response', () async {
      final client = MockClient((request) async {
        return http.Response('Authentication failed', 401);
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      expect(
        () => service.register(
          registrationProof: 'proof-123',
          fullName: 'New Client',
        ),
        throwsA(isA<AuthApiException>()),
      );
    });

    test('register throws AuthApiException when status is not ok', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'error', 'message': 'Invalid proof'}),
          401,
        );
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      expect(
        () => service.register(
          registrationProof: 'proof-123',
          fullName: 'New Client',
        ),
        throwsA(isA<AuthApiException>()),
      );
    });

    test('register throws AuthApiException when tokens are missing', () async {
      final client = MockClient((request) async {
        return http.Response(jsonEncode({'status': 'ok'}), 200);
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      expect(
        () => service.register(
          registrationProof: 'proof-123',
          fullName: 'New Client',
        ),
        throwsA(isA<AuthApiException>()),
      );
    });

    test('logout succeeds on 200 ok response', () async {
      final client = MockClient((request) async {
        return http.Response(jsonEncode({'status': 'ok'}), 200);
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      await service.logout('access-123');
    });

    test('logout throws AuthApiException on non-200 response', () async {
      final client = MockClient((request) async {
        return http.Response('Unauthorized', 401);
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      expect(
        () => service.logout('access-123'),
        throwsA(isA<AuthApiException>()),
      );
    });

    test('logout throws AuthApiException when status is not ok', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'error', 'message': 'Server error'}),
          500,
        );
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      expect(
        () => service.logout('access-123'),
        throwsA(isA<AuthApiException>()),
      );
    });

    test('logout sends Authorization header with access token', () async {
      String? capturedAuthorization;

      final client = MockClient((request) async {
        capturedAuthorization = request.headers['Authorization'];
        return http.Response(jsonEncode({'status': 'ok'}), 200);
      });
      final service = AuthApiService(client: client, baseUrl: 'http://localhost');

      await service.logout('my-access-token');

      expect(capturedAuthorization, 'Bearer my-access-token');
    });
  });
}
