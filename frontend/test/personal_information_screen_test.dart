import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:start/l10n/app_localizations.dart';
import 'package:start/models/user_profile.dart';
import 'package:start/screens/profile/personal_information_screen.dart';
import 'package:start/services/auth_api_service.dart';

Map<String, dynamic> _userJson({String? fullName = 'Siradj Benali'}) => {
      'id': 'u1',
      'phone': '+213555123456',
      'fullName': fullName,
      'role': 'CLIENT',
      'isActive': true,
    };

http.Response _okJson(Map<String, dynamic> body) => http.Response(
      jsonEncode(body),
      200,
      headers: {'content-type': 'application/json'},
    );

Future<void> _pumpWithApi(
  WidgetTester tester,
  MockClient client, {
  Locale locale = const Locale('fr'),
}) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('fr'), Locale('en'), Locale('ar')],
      locale: locale,
      home: PersonalInformationScreen(
        accessToken: 't',
        api: AuthApiService(client: client, baseUrl: 'http://localhost'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

MockClient _profileClient({
  String? fullName = 'Siradj Benali',
  List<Map<String, dynamic>>? patchedBodies,
}) {
  return MockClient((request) async {
    if (request.method == 'GET' && request.url.path == '/users/me') {
      return _okJson({'status': 'ok', 'user': _userJson(fullName: fullName)});
    }
    if (request.method == 'PATCH' && request.url.path == '/users/me') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      patchedBodies?.add(body);
      final combined = (body['fullName'] as String?) ?? '';
      return _okJson({
        'status': 'ok',
        'user': _userJson(fullName: combined),
      });
    }
    return http.Response('not found', 404);
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding
        .instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);
  });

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

    group('PersonalInformationScreen fields (mocked API)', () {
      testWidgets('shows first name, last name and read-only phone fields',
          (tester) async {
        await _pumpWithApi(tester, _profileClient());

        expect(find.text('Prénom'), findsOneWidget);
        expect(find.text('Nom'), findsOneWidget);
        expect(find.text('Numéro de téléphone'), findsOneWidget);
        expect(
          find.text('Le numéro de téléphone ne peut pas être modifié.'),
          findsOneWidget,
        );
        expect(find.text('Enregistrer'), findsOneWidget);

        final firstName = tester.widget<TextFormField>(
          find.byKey(const ValueKey('first-name-field')),
        );
        expect(firstName.controller!.text, 'Siradj');

        final lastName = tester.widget<TextFormField>(
          find.byKey(const ValueKey('last-name-field')),
        );
        expect(lastName.controller!.text, 'Benali');

        final phone = tester.widget<TextFormField>(
          find.byKey(const ValueKey('phone-field')),
        );
        expect(phone.enabled, isFalse);
      });

      testWidgets('populates fields from a single-token fullName',
          (tester) async {
        await _pumpWithApi(
          tester,
          _profileClient(fullName: 'Siradj'),
        );

        final firstName = tester.widget<TextFormField>(
          find.byKey(const ValueKey('first-name-field')),
        );
        expect(firstName.controller!.text, 'Siradj');

        final lastName = tester.widget<TextFormField>(
          find.byKey(const ValueKey('last-name-field')),
        );
        expect(lastName.controller!.text, '');
      });

      testWidgets('handles a null fullName with empty fields',
          (tester) async {
        await _pumpWithApi(
          tester,
          _profileClient(fullName: null),
        );

        final firstName = tester.widget<TextFormField>(
          find.byKey(const ValueKey('first-name-field')),
        );
        expect(firstName.controller!.text, '');

        final lastName = tester.widget<TextFormField>(
          find.byKey(const ValueKey('last-name-field')),
        );
        expect(lastName.controller!.text, '');
      });

      testWidgets('saving combines first and last name into fullName',
          (tester) async {
        final patchedBodies = <Map<String, dynamic>>[];
        await _pumpWithApi(
          tester,
          _profileClient(patchedBodies: patchedBodies),
        );

        await tester.enterText(
          find.byKey(const ValueKey('first-name-field')),
          '  Karim  ',
        );
        await tester.enterText(
          find.byKey(const ValueKey('last-name-field')),
          '  Benz  ',
        );
        await tester.tap(find.text('Enregistrer'));
        await tester.pumpAndSettle();

        expect(patchedBodies, hasLength(1));
        expect(patchedBodies.single['fullName'], 'Karim Benz');
      });

      testWidgets('saving with only a first name sends just that name',
          (tester) async {
        final patchedBodies = <Map<String, dynamic>>[];
        await _pumpWithApi(
          tester,
          _profileClient(patchedBodies: patchedBodies),
        );

        await tester.enterText(
          find.byKey(const ValueKey('first-name-field')),
          'Karim',
        );
        await tester.enterText(
          find.byKey(const ValueKey('last-name-field')),
          '',
        );
        await tester.tap(find.text('Enregistrer'));
        await tester.pumpAndSettle();

        expect(patchedBodies, hasLength(1));
        expect(patchedBodies.single['fullName'], 'Karim');
      });

      testWidgets('validates that the first name is required and sends no PATCH',
          (tester) async {
        final patchedBodies = <Map<String, dynamic>>[];
        await _pumpWithApi(
          tester,
          _profileClient(patchedBodies: patchedBodies),
        );

        await tester.enterText(
          find.byKey(const ValueKey('first-name-field')),
          '',
        );
        await tester.tap(find.text('Enregistrer'));
        await tester.pumpAndSettle();

        expect(find.text('Le prénom est obligatoire.'), findsOneWidget);
        expect(patchedBodies, isEmpty);
      });

      testWidgets('labels are localized', (tester) async {
        await _pumpWithApi(
          tester,
          _profileClient(fullName: 'John Doe'),
          locale: const Locale('en'),
        );

        expect(find.text('First name'), findsOneWidget);
        expect(find.text('Last name'), findsOneWidget);
        expect(find.text('Phone number'), findsOneWidget);
        expect(find.text('Save'), findsOneWidget);
        expect(find.text('Phone number cannot be changed.'), findsOneWidget);
      });

      testWidgets('multi-word fullName keeps remaining tokens as last name',
          (tester) async {
        await _pumpWithApi(
          tester,
          _profileClient(fullName: 'Abdel Karim Ben Ali'),
        );

        final firstName = tester.widget<TextFormField>(
          find.byKey(const ValueKey('first-name-field')),
        );
        expect(firstName.controller!.text, 'Abdel');

        final lastName = tester.widget<TextFormField>(
          find.byKey(const ValueKey('last-name-field')),
        );
        expect(lastName.controller!.text, 'Karim Ben Ali');
      });

      testWidgets('phone field is full width like the editable fields',
          (tester) async {
        await _pumpWithApi(tester, _profileClient());

        final phoneSize = tester.getSize(find.byKey(const ValueKey('phone-field')));
        final firstNameSize =
            tester.getSize(find.byKey(const ValueKey('first-name-field')));

        expect(phoneSize.width, closeTo(firstNameSize.width, 1.0));
        expect(phoneSize.width, greaterThan(300));
      });

      testWidgets('name fields use sensible keyboard configuration',
          (tester) async {
        await _pumpWithApi(tester, _profileClient());

        TextField fieldByKey(Key key) => tester.widget<TextField>(
              find.descendant(
                of: find.byKey(key),
                matching: find.byType(TextField),
              ),
            );

        final firstName = fieldByKey(const ValueKey('first-name-field'));
        expect(firstName.keyboardType, TextInputType.name);
        expect(firstName.textCapitalization, TextCapitalization.words);
        expect(firstName.textInputAction, TextInputAction.next);

        final lastName = fieldByKey(const ValueKey('last-name-field'));
        expect(lastName.textInputAction, TextInputAction.done);
      });

      testWidgets('saving returns the updated profile when popping',
          (tester) async {
        UserProfile? captured;
        final client = _profileClient();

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
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () async {
                      captured = await Navigator.of(context).push<UserProfile>(
                        MaterialPageRoute(
                          builder: (_) => PersonalInformationScreen(
                            accessToken: 't',
                            api: AuthApiService(
                              client: client,
                              baseUrl: 'http://localhost',
                            ),
                          ),
                        ),
                      );
                    },
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('first-name-field')),
          'Karim',
        );
        await tester.tap(find.text('Enregistrer'));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        expect(captured, isNotNull);
        expect(captured!.fullName, 'Karim Benali');
      });

      testWidgets('failed save keeps the screen and returns no profile',
          (tester) async {
        UserProfile? captured;
        final client = MockClient((request) async {
          if (request.method == 'GET' && request.url.path == '/users/me') {
            return _okJson({'status': 'ok', 'user': _userJson()});
          }
          if (request.method == 'PATCH' && request.url.path == '/users/me') {
            return http.Response('boom', 500);
          }
          return http.Response('not found', 404);
        });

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
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () async {
                      captured = await Navigator.of(context).push<UserProfile>(
                        MaterialPageRoute(
                          builder: (_) => PersonalInformationScreen(
                            accessToken: 't',
                            api: AuthApiService(
                              client: client,
                              baseUrl: 'http://localhost',
                            ),
                          ),
                        ),
                      );
                    },
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('first-name-field')),
          'Karim',
        );
        await tester.tap(find.text('Enregistrer'));
        await tester.pumpAndSettle();

        // Error state replaces the form; the screen is not popped.
        expect(find.byType(PersonalInformationScreen), findsOneWidget);

        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        expect(captured, isNull);
      });
    });

    group('ProfileName helpers', () {
      test('split handles null and empty names', () {
        expect(ProfileName.split(null), (first: '', last: ''));
        expect(ProfileName.split(''), (first: '', last: ''));
        expect(ProfileName.split('   '), (first: '', last: ''));
      });

      test('split handles one-word names', () {
        expect(ProfileName.split('Siradj'), (first: 'Siradj', last: ''));
      });

      test('split handles two-word names', () {
        expect(
          ProfileName.split('Siradj Belmili'),
          (first: 'Siradj', last: 'Belmili'),
        );
      });

      test('split preserves multi-word last names', () {
        expect(
          ProfileName.split('Abdel Karim Ben Ali'),
          (first: 'Abdel', last: 'Karim Ben Ali'),
        );
      });

      test('split collapses extra whitespace', () {
        expect(
          ProfileName.split('  Siradj   Belmili  '),
          (first: 'Siradj', last: 'Belmili'),
        );
      });

      test('combine trims and avoids double spaces', () {
        expect(
          ProfileName.combine(first: '  Karim  ', last: '  Benz  '),
          'Karim Benz',
        );
      });

      test('combine handles a missing first or last name', () {
        expect(ProfileName.combine(first: ' Karim ', last: ''), 'Karim');
        expect(ProfileName.combine(first: '', last: ' Benz '), 'Benz');
        expect(ProfileName.combine(first: '', last: ''), '');
      });

      test('combine never exceeds the backend 120-char limit when split', () {
        // A round-trip through split + combine keeps the same name.
        final long = 'A' * 120;
        final parts = ProfileName.split(long);
        expect(ProfileName.combine(first: parts.first, last: parts.last).length, 120);
      });
    });
  });
}
