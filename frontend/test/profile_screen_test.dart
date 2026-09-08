import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:start/l10n/app_localizations.dart';
import 'package:start/screens/profile/help_screen.dart';
import 'package:start/screens/profile/language_selection_screen.dart';
import 'package:start/screens/profile/personal_information_screen.dart';
import 'package:start/screens/profile/profile_screen.dart';
import 'package:start/screens/profile/settings_screen.dart';
import 'package:start/screens/reservation/reservation_history_screen.dart';
import 'package:start/screens/welcome_screen.dart';
import 'package:start/services/auth_api_service.dart';
import 'package:start/services/avatar_service.dart';

/// In-memory avatar service for widget tests: returns a preset path and
/// records saves/removals without touching the file system.
class _FakeAvatarService implements AvatarService {
  _FakeAvatarService({this.storedPath});

  String? storedPath;
  bool removeCalled = false;
  int saveCount = 0;
  Uint8List? lastSavedBytes;

  @override
  Future<File?> loadAvatar(String accountKey) async {
    final path = storedPath;
    return path == null ? null : File(path);
  }

  @override
  Future<String> saveAvatar(String accountKey, Uint8List bytes) async {
    saveCount++;
    lastSavedBytes = bytes;
    storedPath = 'avatar.jpg';
    return storedPath!;
  }

  @override
  Future<void> deleteAvatar(String accountKey) async {
    removeCalled = true;
    storedPath = null;
  }
}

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

/// A second, different image payload (same length, different bytes).
final Uint8List _otherBytes = Uint8List.fromList(
  List<int>.generate(_pngBytes.length, (i) => _pngBytes[i] ^ 0x55),
);

/// Returns the raw bytes of the first [Image] widget that uses a
/// [MemoryImage], or null when none is present.
Uint8List? _memoryImageBytes(WidgetTester tester) {
  final images = tester.widgetList<Image>(find.byType(Image));
  for (final image in images) {
    final provider = image.image;
    if (provider is MemoryImage) return provider.bytes;
  }
  return null;
}

Widget _app({ProfileScreen? profile, Widget? home}) {
  return MaterialApp(
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('fr'), Locale('en'), Locale('ar')],
    locale: const Locale('fr'),
    home: home ?? profile!,
  );
}

Future<void> _pumpProfile(WidgetTester tester) async {
  await tester.pumpWidget(
    _app(
      home: const ProfileScreen(
        userName: 'Siradj Benali',
        accessToken: 'token',
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Map<String, dynamic> _userJson({String? fullName = 'Siradj Benali'}) => {
      'id': 'u1',
      'phone': '+213555123456',
      'fullName': fullName,
      'role': 'CLIENT',
      'isActive': true,
    };

http.Response _json(Map<String, dynamic> body, [int status = 200]) =>
    http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const mockPhone = '+213 55 12 34 56';

  setUpAll(() {
    const channel =
        MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding
        .instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'read' &&
          call.arguments is Map &&
          (call.arguments as Map)['key'] == 'auth_phone') {
        return mockPhone;
      }
      return null;
    });
  });

  testWidgets('profile header shows the user name, phone, initials and menu',
      (tester) async {
    await _pumpProfile(tester);

    expect(find.text('Siradj Benali'), findsOneWidget);
    expect(find.text(mockPhone), findsOneWidget);
    expect(find.text('SB'), findsOneWidget);
    expect(find.text('Mon compte'), findsOneWidget);

    expect(find.text('Informations personnelles'), findsOneWidget);
    expect(find.text('Langue'), findsOneWidget);
    expect(find.text('Mes réservations'), findsOneWidget);
    expect(find.text('Paramètres'), findsOneWidget);
    expect(find.text('Aide'), findsOneWidget);
    expect(find.text('Déconnexion'), findsOneWidget);
  });

  testWidgets('profile header falls back to a placeholder when name is empty',
      (tester) async {
    await tester.pumpWidget(
      _app(
        home: const ProfileScreen(userName: '', accessToken: 'token'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Utilisateur'), findsOneWidget);
    expect(find.byIcon(Icons.person_rounded), findsOneWidget);
    expect(find.text('SB'), findsNothing);
  });

  testWidgets('navigates to personal information', (tester) async {
    await _pumpProfile(tester);

    await tester.tap(find.text('Informations personnelles'));
    await tester.pumpAndSettle();

    expect(find.byType(PersonalInformationScreen), findsOneWidget);
  });

  testWidgets('navigates to language selection', (tester) async {
    await _pumpProfile(tester);

    await tester.tap(find.text('Langue'));
    await tester.pumpAndSettle();

    expect(find.byType(LanguageSelectionScreen), findsOneWidget);
  });

  testWidgets('navigates to reservations history', (tester) async {
    await _pumpProfile(tester);

    await tester.tap(find.text('Mes réservations'));
    await tester.pumpAndSettle();

    expect(find.byType(ReservationHistoryScreen), findsOneWidget);
    expect(find.text('Mes réservations'), findsWidgets);
  });

  testWidgets('navigates to settings', (tester) async {
    await _pumpProfile(tester);

    await tester.ensureVisible(find.text('Paramètres'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paramètres'));
    await tester.pumpAndSettle();

    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('navigates to help', (tester) async {
    await _pumpProfile(tester);

    await tester.ensureVisible(find.text('Aide'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aide'));
    await tester.pumpAndSettle();

    expect(find.byType(HelpScreen), findsOneWidget);
    expect(find.text('Questions fréquentes'), findsOneWidget);
  });

  testWidgets('logout clears the session and returns to the welcome screen',
      (tester) async {
    await _pumpProfile(tester);

    await tester.tap(find.text('Déconnexion'));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(ProfileScreen), findsNothing);
  });

  testWidgets(
      'updated profile name appears after returning from personal information',
      (tester) async {
    final client = MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/users/me') {
        return _json({'status': 'ok', 'user': _userJson()});
      }
      if (request.method == 'PATCH' && request.url.path == '/users/me') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return _json({
          'status': 'ok',
          'user': _userJson(fullName: body['fullName'] as String),
        });
      }
      return http.Response('not found', 404);
    });

    await tester.pumpWidget(
      _app(
        home: ProfileScreen(
          userName: 'Siradj Benali',
          accessToken: 'token',
          api: AuthApiService(client: client, baseUrl: 'http://localhost'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Informations personnelles'));
    await tester.pumpAndSettle();
    expect(find.byType(PersonalInformationScreen), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('first-name-field')),
      'Karim',
    );
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('Karim Benali'), findsOneWidget);
    expect(find.text('Siradj Benali'), findsNothing);
  });

  testWidgets('avatar edit control exists and opens the action sheet',
      (tester) async {
    await _pumpProfile(tester);

    expect(find.byIcon(Icons.photo_camera_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.photo_camera_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Choisir depuis la galerie'), findsOneWidget);
    expect(find.text('Annuler'), findsOneWidget);
    // No avatar yet: the remove action is hidden.
    expect(find.text('Retirer la photo'), findsNothing);
  });

  testWidgets('cancelling the avatar sheet keeps the initials fallback',
      (tester) async {
    await _pumpProfile(tester);

    await tester.tap(find.byIcon(Icons.photo_camera_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsNothing);
    expect(find.text('SB'), findsOneWidget);
  });

  testWidgets('stored avatar photo is shown and removing it restores initials',
      (tester) async {
    final fakeService = _FakeAvatarService(storedPath: 'avatar.jpg');

    await tester.pumpWidget(
      _app(
        home: ProfileScreen(
          userName: 'Siradj Benali',
          accessToken: 'token',
          avatarService: fakeService,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Avatar photo widget is shown instead of initials.
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('SB'), findsNothing);

    // Sheet now offers the remove action.
    await tester.tap(find.byIcon(Icons.photo_camera_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Retirer la photo'), findsOneWidget);

    await tester.tap(find.text('Retirer la photo'));
    await tester.pumpAndSettle();

    expect(fakeService.removeCalled, isTrue);
    expect(find.text('SB'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets(
      'server avatar bytes are fetched, displayed and cached when the '
      'backend provides an avatarUrl', (tester) async {
    final fakeService = _FakeAvatarService();
    final client = MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/users/me') {
        return _json({
          'status': 'ok',
          'user': {
            ..._userJson(),
            'avatarUrl': '/uploads/avatar/avatar/k1.png',
          },
        });
      }
      if (request.method == 'GET' &&
          request.url.path == '/uploads/avatar/avatar/k1.png') {
        return http.Response.bytes(_pngBytes, 200,
            headers: {'content-type': 'image/png'});
      }
      return http.Response('not found', 404);
    });

    await tester.pumpWidget(
      _app(
        home: ProfileScreen(
          userName: 'Siradj Benali',
          accessToken: 'token',
          api: AuthApiService(client: client, baseUrl: 'http://localhost'),
          avatarService: fakeService,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(_memoryImageBytes(tester), _pngBytes);
    expect(find.text('SB'), findsNothing);
    // The fetched server image is cached per account.
    expect(fakeService.saveCount, 1);
    expect(fakeService.lastSavedBytes, _pngBytes);
  });

  testWidgets(
      'a stale locally stored avatar is not shown when the server '
      'authoritatively has no avatar', (tester) async {
    final fakeService = _FakeAvatarService(storedPath: 'avatar.jpg');
    final client = MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/users/me') {
        return _json({'status': 'ok', 'user': _userJson()}); // avatarUrl null
      }
      return http.Response('not found', 404);
    });

    await tester.pumpWidget(
      _app(
        home: ProfileScreen(
          userName: 'Siradj Benali',
          accessToken: 'token',
          api: AuthApiService(client: client, baseUrl: 'http://localhost'),
          avatarService: fakeService,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SB'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('a successful upload updates the displayed avatar',
      (tester) async {
    final fakeService = _FakeAvatarService();
    final client = MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/users/me') {
        return _json({'status': 'ok', 'user': _userJson()});
      }
      if (request.method == 'POST' &&
          request.url.path == '/uploads/avatar') {
        return _json(
          {'status': 'ok', 'avatarUrl': '/uploads/avatar/avatar/new.png'},
          201,
        );
      }
      return http.Response('not found', 404);
    });

    await tester.pumpWidget(
      _app(
        home: ProfileScreen(
          userName: 'Siradj Benali',
          accessToken: 'token',
          api: AuthApiService(client: client, baseUrl: 'http://localhost'),
          avatarService: fakeService,
          avatarPicker: () async => XFile.fromData(
            _pngBytes,
            name: 'avatar.png',
            mimeType: 'image/png',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.photo_camera_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choisir depuis la galerie'));
    await tester.pumpAndSettle();

    expect(_memoryImageBytes(tester), _pngBytes);
    expect(fakeService.saveCount, 1);
    expect(fakeService.lastSavedBytes, _pngBytes);
    expect(find.text('Photo de profil mise à jour'), findsOneWidget);
  });

  testWidgets('a failed upload keeps the previous server avatar',
      (tester) async {
    final fakeService = _FakeAvatarService();
    final client = MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/users/me') {
        return _json({
          'status': 'ok',
          'user': {
            ..._userJson(),
            'avatarUrl': '/uploads/avatar/avatar/k1.png',
          },
        });
      }
      if (request.method == 'GET' &&
          request.url.path == '/uploads/avatar/avatar/k1.png') {
        return http.Response.bytes(_pngBytes, 200,
            headers: {'content-type': 'image/png'});
      }
      if (request.method == 'POST' &&
          request.url.path == '/uploads/avatar') {
        return _json({'status': 'error', 'message': 'boom'}, 500);
      }
      return http.Response('not found', 404);
    });

    await tester.pumpWidget(
      _app(
        home: ProfileScreen(
          userName: 'Siradj Benali',
          accessToken: 'token',
          api: AuthApiService(client: client, baseUrl: 'http://localhost'),
          avatarService: fakeService,
          avatarPicker: () async => XFile.fromData(
            _otherBytes,
            name: 'other.png',
            mimeType: 'image/png',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Previous server avatar is displayed before the attempt.
    expect(_memoryImageBytes(tester), _pngBytes);

    await tester.tap(find.byIcon(Icons.photo_camera_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choisir depuis la galerie'));
    await tester.pumpAndSettle();

    // The previous avatar remains, and an error is shown.
    expect(_memoryImageBytes(tester), _pngBytes);
    expect(_memoryImageBytes(tester), isNot(_otherBytes));
    expect(find.text('Impossible de charger cette photo. Veuillez réessayer.'),
        findsOneWidget);
  });

  testWidgets('removing the avatar calls the backend and restores initials',
      (tester) async {
    final fakeService = _FakeAvatarService();
    final client = MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/users/me') {
        return _json({
          'status': 'ok',
          'user': {
            ..._userJson(),
            'avatarUrl': '/uploads/avatar/avatar/k1.png',
          },
        });
      }
      if (request.method == 'GET' &&
          request.url.path == '/uploads/avatar/avatar/k1.png') {
        return http.Response.bytes(_pngBytes, 200,
            headers: {'content-type': 'image/png'});
      }
      if (request.method == 'DELETE' &&
          request.url.path == '/uploads/avatar') {
        return _json({'status': 'ok', 'removed': true});
      }
      return http.Response('not found', 404);
    });

    await tester.pumpWidget(
      _app(
        home: ProfileScreen(
          userName: 'Siradj Benali',
          accessToken: 'token',
          api: AuthApiService(client: client, baseUrl: 'http://localhost'),
          avatarService: fakeService,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(_memoryImageBytes(tester), _pngBytes);

    await tester.tap(find.byIcon(Icons.photo_camera_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Retirer la photo'), findsOneWidget);
    await tester.tap(find.text('Retirer la photo'));
    await tester.pumpAndSettle();

    expect(fakeService.removeCalled, isTrue);
    expect(find.text('SB'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(find.text('Photo de profil retirée'), findsOneWidget);
  });

  testWidgets('a failed removal keeps the current avatar', (tester) async {
    final fakeService = _FakeAvatarService();
    final client = MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/users/me') {
        return _json({
          'status': 'ok',
          'user': {
            ..._userJson(),
            'avatarUrl': '/uploads/avatar/avatar/k1.png',
          },
        });
      }
      if (request.method == 'GET' &&
          request.url.path == '/uploads/avatar/avatar/k1.png') {
        return http.Response.bytes(_pngBytes, 200,
            headers: {'content-type': 'image/png'});
      }
      if (request.method == 'DELETE' &&
          request.url.path == '/uploads/avatar') {
        return _json({'status': 'error', 'message': 'boom'}, 500);
      }
      return http.Response('not found', 404);
    });

    await tester.pumpWidget(
      _app(
        home: ProfileScreen(
          userName: 'Siradj Benali',
          accessToken: 'token',
          api: AuthApiService(client: client, baseUrl: 'http://localhost'),
          avatarService: fakeService,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(_memoryImageBytes(tester), _pngBytes);

    await tester.tap(find.byIcon(Icons.photo_camera_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retirer la photo'));
    await tester.pumpAndSettle();

    // Avatar kept and an error snackbar is shown.
    expect(_memoryImageBytes(tester), _pngBytes);
    expect(fakeService.removeCalled, isFalse);
    expect(find.text('Impossible de retirer la photo. Veuillez réessayer.'),
        findsOneWidget);
  });
}