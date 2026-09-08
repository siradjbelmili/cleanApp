import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:start/services/auth_api_service.dart';

/// A tiny valid 1x1 transparent PNG.
final Uint8List _pngBytes = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, //
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, //
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, //
  0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, //
  0x54, 0x78, 0x9C, 0x62, 0x00, 0x01, 0x00, 0x00, //
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, //
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, //
  0x42, 0x60, 0x82,
]);

http.Response _json(Map<String, dynamic> body, [int status = 200]) =>
    http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

void main() {
  group('AuthApiService.uploadAvatar', () {
    test('sends an authenticated multipart request with field "file" '
        'and no user identity', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return _json({'status': 'ok', 'avatarUrl': '/uploads/avatar/avatar/k.png'}, 201);
      });

      final api = AuthApiService(client: client, baseUrl: 'http://api.test');
      final url = await api.uploadAvatar(
        fileBytes: _pngBytes,
        filename: 'avatar.png',
        contentType: 'image/png',
        accessToken: 'tok-123',
      );

      expect(url, '/uploads/avatar/avatar/k.png');
      expect(captured.method, 'POST');
      expect(captured.url.toString(), 'http://api.test/uploads/avatar');
      expect(captured.headers['Authorization'], 'Bearer tok-123');
      expect(captured.headers['content-type'], startsWith('multipart/form-data'));
      // Decode as latin1: the multipart headers are ASCII and the PNG
      // payload is binary, so UTF-8 decoding would throw.
      final body = String.fromCharCodes(captured.bodyBytes);
      // The multipart body carries the image file under the "file" field.
      expect(body, contains('name="file"'));
      expect(body, contains('filename="avatar.png"'));
      // No user identity is ever sent with the request.
      expect(body, isNot(contains('userId')));
      expect(body, isNot(contains('phone')));
    });

    test('parses the avatar URL on 201', () async {
      final client = MockClient((request) async => _json(
            {'status': 'ok', 'avatarUrl': '/uploads/avatar/avatar/new.png'},
            201,
          ));
      final api = AuthApiService(client: client, baseUrl: 'http://api.test');

      final url = await api.uploadAvatar(
        fileBytes: _pngBytes,
        filename: 'a.png',
        contentType: 'image/png',
        accessToken: 'tok',
      );

      expect(url, '/uploads/avatar/avatar/new.png');
    });

    test('throws with statusCode 401 on session expiry', () async {
      final client = MockClient(
        (request) async => _json({'status': 'error', 'message': 'unauthorized'}, 401),
      );
      final api = AuthApiService(client: client, baseUrl: 'http://api.test');

      await expectLater(
        api.uploadAvatar(
          fileBytes: _pngBytes,
          filename: 'a.png',
          contentType: 'image/png',
          accessToken: 'tok',
        ),
        throwsA(isA<AuthApiException>()
            .having((e) => e.statusCode, 'statusCode', 401)),
      );
    });

    test('throws with the server message on rejection (400/413/415)',
        () async {
      final client = MockClient(
        (request) async => _json(
          {'status': 'error', 'message': 'Avatar exceeds maximum size'},
          413,
        ),
      );
      final api = AuthApiService(client: client, baseUrl: 'http://api.test');

      await expectLater(
        api.uploadAvatar(
          fileBytes: _pngBytes,
          filename: 'a.png',
          contentType: 'image/png',
          accessToken: 'tok',
        ),
        throwsA(isA<AuthApiException>()
            .having((e) => e.statusCode, 'statusCode', 413)
            .having(
              (e) => e.message,
              'message',
              'Avatar exceeds maximum size',
            )),
      );
    });

    test('throws a friendly error when the server body is not JSON',
        () async {
      final client = MockClient(
        (request) async => http.Response('gateway timeout', 500),
      );
      final api = AuthApiService(client: client, baseUrl: 'http://api.test');

      await expectLater(
        api.uploadAvatar(
          fileBytes: _pngBytes,
          filename: 'a.png',
          contentType: 'image/png',
          accessToken: 'tok',
        ),
        throwsA(isA<AuthApiException>()
            .having((e) => e.statusCode, 'statusCode', 500)),
      );
    });
  });

  group('AuthApiService.deleteAvatar', () {
    test('sends an authenticated DELETE to /uploads/avatar', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return _json({'status': 'ok', 'removed': true});
      });
      final api = AuthApiService(client: client, baseUrl: 'http://api.test');

      await api.deleteAvatar(accessToken: 'tok-123');

      expect(captured.method, 'DELETE');
      expect(captured.url.toString(), 'http://api.test/uploads/avatar');
      expect(captured.headers['Authorization'], 'Bearer tok-123');
      expect(String.fromCharCodes(captured.bodyBytes),
          isNot(contains('userId')));
    });

    test('succeeds when the server says ok', () async {
      final client = MockClient(
        (request) async => _json({'status': 'ok', 'removed': true}),
      );
      final api = AuthApiService(client: client, baseUrl: 'http://api.test');

      await expectLater(
        api.deleteAvatar(accessToken: 'tok'),
        completes,
      );
    });

    test('throws on failure (500)', () async {
      final client = MockClient(
        (request) async => _json({'status': 'error', 'message': 'boom'}, 500),
      );
      final api = AuthApiService(client: client, baseUrl: 'http://api.test');

      await expectLater(
        api.deleteAvatar(accessToken: 'tok'),
        throwsA(isA<AuthApiException>()
            .having((e) => e.statusCode, 'statusCode', 500)),
      );
    });

    test('throws with statusCode 401 on session expiry', () async {
      final client = MockClient(
        (request) async => _json({'status': 'error', 'message': 'unauthorized'}, 401),
      );
      final api = AuthApiService(client: client, baseUrl: 'http://api.test');

      await expectLater(
        api.deleteAvatar(accessToken: 'tok'),
        throwsA(isA<AuthApiException>()
            .having((e) => e.statusCode, 'statusCode', 401)),
      );
    });
  });

  group('AuthApiService.fetchAvatarBytes', () {
    test('resolves the relative avatar URL against the base URL and '
        'sends the Bearer token', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response.bytes(_pngBytes, 200,
            headers: {'content-type': 'image/png'});
      });
      final api = AuthApiService(client: client, baseUrl: 'http://api.test:3000');

      final bytes = await api.fetchAvatarBytes(
        avatarUrl: '/uploads/avatar/avatar/key.png',
        accessToken: 'tok-123',
      );

      expect(bytes, _pngBytes);
      expect(captured.url.toString(),
          'http://api.test:3000/uploads/avatar/avatar/key.png');
      expect(captured.headers['Authorization'], 'Bearer tok-123');
      // The token is never placed in the URL.
      expect(captured.url.toString(), isNot(contains('tok-123')));
    });

    test('passes absolute avatar URLs through untouched', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response.bytes(_pngBytes, 200);
      });
      final api = AuthApiService(client: client, baseUrl: 'http://api.test');

      await api.fetchAvatarBytes(
        avatarUrl: 'https://cdn.example.com/avatars/key.png',
        accessToken: 'tok',
      );

      expect(captured.url.toString(), 'https://cdn.example.com/avatars/key.png');
    });

    test('never produces a doubled /api/api/ style path', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response.bytes(_pngBytes, 200);
      });
      final api = AuthApiService(
        client: client,
        baseUrl: 'http://api.test:3000/api',
      );

      await api.fetchAvatarBytes(
        avatarUrl: '/uploads/avatar/avatar/key.png',
        accessToken: 'tok',
      );

      expect(captured.url.toString(),
          'http://api.test:3000/api/uploads/avatar/avatar/key.png');
      expect(captured.url.path, isNot(contains('api/api')));
    });

    test('throws on 401', () async {
      final client = MockClient(
        (request) async => _json({'status': 'error', 'message': 'unauthorized'}, 401),
      );
      final api = AuthApiService(client: client, baseUrl: 'http://api.test');

      await expectLater(
        api.fetchAvatarBytes(
          avatarUrl: '/uploads/avatar/avatar/key.png',
          accessToken: 'tok',
        ),
        throwsA(isA<AuthApiException>()
            .having((e) => e.statusCode, 'statusCode', 401)),
      );
    });

    test('throws on 404 (owner-protected avatar missing)', () async {
      final client = MockClient(
        (request) async => _json({'status': 'error', 'message': 'Avatar not found'}, 404),
      );
      final api = AuthApiService(client: client, baseUrl: 'http://api.test');

      await expectLater(
        api.fetchAvatarBytes(
          avatarUrl: '/uploads/avatar/avatar/other.png',
          accessToken: 'tok',
        ),
        throwsA(isA<AuthApiException>()
            .having((e) => e.statusCode, 'statusCode', 404)),
      );
    });
  });
}