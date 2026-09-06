import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:start/l10n/app_localizations.dart';
import 'package:start/models/user_profile.dart';
import 'package:start/screens/profile/personal_information_screen.dart';
import 'package:start/services/auth_api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PersonalInformationScreen', () {
    testWidgets('displays title in AppBar', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('fr')],
          locale: const Locale('fr'),
          home: const PersonalInformationScreen(accessToken: 'test-token'),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Informations personnelles'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    });

    testWidgets('has back button that pops the screen', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('fr')],
          locale: const Locale('fr'),
          home: const PersonalInformationScreen(accessToken: 'test-token'),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      // The screen should be popped
      expect(find.byType(PersonalInformationScreen), findsNothing);
    });

    testWidgets('displays save button', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('fr')],
          locale: const Locale('fr'),
          home: const PersonalInformationScreen(accessToken: 'test-token'),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Enregistrer'), findsOneWidget);
    });

    group('GET /users/me integration (unit tests)', () {
      test('getCurrentUserProfile sends authenticated request', () async {
        late http.Request capturedRequest;
        final client = MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({
              'status': 'ok',
              'user': {
                'id': 'user-123',
                'phone': '+213555123456',
                'fullName': 'Test User',
                'role': 'CLIENT',
                'isActive': true,
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final service = AuthApiService(
          client: client,
          baseUrl: 'http://localhost',
        );
        final profile = await service.getCurrentUserProfile(
          accessToken: 'test-token',
        );

        expect(capturedRequest.method, 'GET');
        expect(capturedRequest.url.path, '/users/me');
        expect(capturedRequest.headers['Authorization'], 'Bearer test-token');

        expect(profile.id, 'user-123');
        expect(profile.phone, '+213555123456');
        expect(profile.fullName, 'Test User');
        expect(profile.role, 'CLIENT');
        expect(profile.isActive, isTrue);
      });

      test('getCurrentUserProfile throws on 401', () async {
        final client = MockClient((request) async {
          return http.Response(
            jsonEncode({'status': 'error', 'message': 'Unauthorized'}),
            401,
            headers: {'content-type': 'application/json'},
          );
        });

        final service = AuthApiService(
          client: client,
          baseUrl: 'http://localhost',
        );

        await expectLater(
          service.getCurrentUserProfile(accessToken: 'expired-token'),
          throwsA(
            isA<AuthApiException>()
                .having((e) => e.statusCode, 'statusCode', 401)
                .having((e) => e.message, 'message', 'Unauthorized'),
          ),
        );
      });

      test('getCurrentUserProfile throws on 404', () async {
        final client = MockClient((request) async {
          return http.Response(
            jsonEncode({'status': 'error', 'message': 'Not found'}),
            404,
            headers: {'content-type': 'application/json'},
          );
        });

        final service = AuthApiService(
          client: client,
          baseUrl: 'http://localhost',
        );

        await expectLater(
          service.getCurrentUserProfile(accessToken: 'test-token'),
          throwsA(
            isA<AuthApiException>()
                .having((e) => e.statusCode, 'statusCode', 404)
                .having((e) => e.message, 'message', 'Not found'),
          ),
        );
      });

      test('getCurrentUserProfile parses UserProfile correctly', () async {
        final client = MockClient((request) async {
          return http.Response(
            jsonEncode({
              'status': 'ok',
              'user': {
                'id': 'user-456',
                'phone': '+213555987654',
                'fullName': 'John Doe',
                'role': 'CLIENT',
                'isActive': true,
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final service = AuthApiService(
          client: client,
          baseUrl: 'http://localhost',
        );
        final profile = await service.getCurrentUserProfile(
          accessToken: 'token',
        );

        expect(profile, isA<UserProfile>());
        expect(profile.id, 'user-456');
        expect(profile.phone, '+213555987654');
        expect(profile.fullName, 'John Doe');
      });
    });

    group('PATCH /users/me integration (unit tests)', () {
      test('updateCurrentUserProfile sends PATCH with only fullName', () async {
        late http.Request capturedRequest;
        final client = MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({
              'status': 'ok',
              'user': {
                'id': 'user-123',
                'phone': '+213555123456',
                'fullName': 'Updated Name',
                'role': 'CLIENT',
                'isActive': true,
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final service = AuthApiService(
          client: client,
          baseUrl: 'http://localhost',
        );
        final profile = await service.updateCurrentUserProfile(
          accessToken: 'test-token',
          fullName: 'Updated Name',
        );

        expect(capturedRequest.method, 'PATCH');
        expect(capturedRequest.url.path, '/users/me');
        expect(capturedRequest.headers['Authorization'], 'Bearer test-token');
        expect(
          capturedRequest.headers['Content-Type'],
          contains('application/json'),
        );

        final body = jsonDecode(capturedRequest.body) as Map<String, dynamic>;
        expect(body, {'fullName': 'Updated Name'});
        expect(body.containsKey('id'), isFalse);
        expect(body.containsKey('userId'), isFalse);
        expect(body.containsKey('phone'), isFalse);
        expect(body.containsKey('role'), isFalse);
        expect(body.containsKey('isActive'), isFalse);
        expect(body.containsKey('clientId'), isFalse);

        expect(profile.fullName, 'Updated Name');
      });

      test('updateCurrentUserProfile throws on 401', () async {
        final client = MockClient((request) async {
          return http.Response(
            jsonEncode({'status': 'error', 'message': 'Session expired'}),
            401,
            headers: {'content-type': 'application/json'},
          );
        });

        final service = AuthApiService(
          client: client,
          baseUrl: 'http://localhost',
        );

        await expectLater(
          service.updateCurrentUserProfile(
            accessToken: 'expired-token',
            fullName: 'New Name',
          ),
          throwsA(
            isA<AuthApiException>()
                .having((e) => e.statusCode, 'statusCode', 401)
                .having((e) => e.message, 'message', 'Session expired'),
          ),
        );
      });

      test('updateCurrentUserProfile throws on 500', () async {
        final client = MockClient((request) async {
          return http.Response(
            jsonEncode({'status': 'error', 'message': 'Server error'}),
            500,
            headers: {'content-type': 'application/json'},
          );
        });

        final service = AuthApiService(
          client: client,
          baseUrl: 'http://localhost',
        );

        await expectLater(
          service.updateCurrentUserProfile(
            accessToken: 'test-token',
            fullName: 'New Name',
          ),
          throwsA(
            isA<AuthApiException>()
                .having((e) => e.statusCode, 'statusCode', 500)
                .having((e) => e.message, 'message', 'Server error'),
          ),
        );
      });

      test('updateCurrentUserProfile updates fullName', () async {
        final client = MockClient((request) async {
          return http.Response(
            jsonEncode({
              'status': 'ok',
              'user': {
                'id': 'user-123',
                'phone': '+213555123456',
                'fullName': 'New Full Name',
                'role': 'CLIENT',
                'isActive': true,
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final service = AuthApiService(
          client: client,
          baseUrl: 'http://localhost',
        );
        final profile = await service.updateCurrentUserProfile(
          accessToken: 'token',
          fullName: 'New Full Name',
        );

        expect(profile.fullName, 'New Full Name');
      });
    });

    group('UserProfile model', () {
      test('fromJson parses all fields correctly', () {
        final json = {
          'id': 'user-123',
          'phone': '+213555123456',
          'fullName': 'Test User',
          'role': 'CLIENT',
          'isActive': true,
        };

        final profile = UserProfile.fromJson(json);

        expect(profile.id, 'user-123');
        expect(profile.phone, '+213555123456');
        expect(profile.fullName, 'Test User');
        expect(profile.role, 'CLIENT');
        expect(profile.isActive, isTrue);
      });

      test('fromJson handles null fullName', () {
        final json = {
          'id': 'user-123',
          'phone': '+213555123456',
          'fullName': null,
          'role': 'CLIENT',
          'isActive': true,
        };

        final profile = UserProfile.fromJson(json);

        expect(profile.fullName, isNull);
      });
    });
  });
}
