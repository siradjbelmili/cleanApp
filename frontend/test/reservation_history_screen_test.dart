import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:start/l10n/app_localizations.dart';
import 'package:start/screens/reservation/reservation_history_screen.dart';
import 'package:start/services/auth_api_service.dart';
import 'package:start/services/reservation_api_service.dart';
import 'package:start/services/token_storage.dart';
import 'package:start/widgets/app_header.dart';
import 'package:start/widgets/reservation/reservation_card.dart';
import 'package:start/widgets/reservation/reservation_filter_bar.dart';
import 'package:start/widgets/reservation/reservation_status_badge.dart';

class _FakeTokenStorage implements TokenStorage {
  _FakeTokenStorage({required this.accessToken});

  final String accessToken;

  AuthTokens build() => AuthTokens(
        accessToken: accessToken,
        refreshToken: 'refresh',
        accessTokenExpiresAt: '2099-01-01T00:00:00.000Z',
      );

  @override
  Future<AuthTokens?> readTokens() async => build();

  @override
  Future<void> saveTokens(AuthTokens tokens, {String? fullName}) async {}

  @override
  Future<String?> readFullName() async => null;

  @override
  Future<void> saveFullName(String fullName) async {}

  @override
  Future<String?> readPhone() async => null;

  @override
  Future<void> savePhone(String phone) async {}

  @override
  Future<void> clear() async {}
}

ReservationApiService _serviceWith(MockClient client) =>
    ReservationApiService(client: client, baseUrl: 'http://localhost');

Future<void> _pumpWithLocalizations(
  WidgetTester tester,
  Widget child,
) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('fr'), Locale('en'), Locale('ar')],
      locale: const Locale('fr'),
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The `flutter_secure_storage` plugin uses a method channel to talk
  // to native code. In the unit-test runner there is no native side,
  // so we install a catch-all handler that returns null for any call
  // — SecureTokenStorage is only constructed as the default fallback
  // in the screen's _tokenStorage field; the tests inject a
  // TokenStorage directly so the plugin is never actually called.
  setUpAll(() {
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding
        .instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);
  });

  setUpAll(() {
    // The screen uses these widget types but they are not directly
    // pumped by the tests below; importing them here ensures the test
    // fails loudly if a future change removes them from the
    // reservation history module.
    AppHeader;
    ReservationCard;
    ReservationFilterBar;
    ReservationStatusBadge;
  });

  testWidgets(
    'history screen shows reservations from the API, not mockData',
    (tester) async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'reservations': [
              {
                'id': 'api-1',
                'status': 'EN_RECHERCHE',
                'price': 7500,
                'createdAt': '2026-08-30T10:00:00.000Z',
                'address': 'Rue A',
                'wilayaName': 'Alger',
                'location': 'Rue A, Alger',
                'tankType': 'CITERNE',
                'tankOrientation': 'VERTICALE',
                'capacityLabel': '1500 - 5000 L',
                'services': [
                  {'key': 'NETTOYAGE', 'name': 'Nettoyage'},
                ],
                'serviceName': 'Nettoyage',
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      await _pumpWithLocalizations(
        tester,
        ReservationHistoryScreen(
          api: _serviceWith(client),
          tokenStorage: _FakeTokenStorage(accessToken: 'token'),
        ),
      );

      // Initial: shows the loading spinner.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Wait for the API call to complete and the frame to settle.
      await tester.pumpAndSettle();

      // The API response is rendered as a ReservationCard. The
      // mockData IDs ('1'..'5') are not rendered.
      expect(find.byType(ReservationCard), findsOneWidget);
      expect(find.text('Rue A, Alger'), findsOneWidget);
      expect(find.text('1500 - 5000 L'), findsOneWidget);
      expect(find.text('Citerne'), findsOneWidget);

      // The hardcoded mockData labels (e.g. the worker names from
      // mock data) must NOT be rendered.
      expect(find.text('Karim B.'), findsNothing);
      expect(find.text('Mourad L.'), findsNothing);
      expect(find.text('01 Août 2026'), findsNothing);
    },
  );

  testWidgets(
    'history screen shows an empty state when the API returns no reservations',
    (tester) async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'ok', 'reservations': []}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      await _pumpWithLocalizations(
        tester,
        ReservationHistoryScreen(
          api: _serviceWith(client),
          tokenStorage: _FakeTokenStorage(accessToken: 'token'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ReservationCard), findsNothing);
    },
  );

  testWidgets(
    'history screen surfaces a session-expired message on 401',
    (tester) async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'error', 'message': 'Authentication required'}),
          401,
          headers: {'content-type': 'application/json'},
        );
      });

      await _pumpWithLocalizations(
        tester,
        ReservationHistoryScreen(
          api: _serviceWith(client),
          tokenStorage: _FakeTokenStorage(accessToken: 'expired'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Session expirée. Veuillez vous reconnecter.'),
        findsOneWidget,
      );
      // No retry button when the session is expired.
      expect(find.text('Réessayer'), findsNothing);
    },
  );

  testWidgets(
    'history screen surfaces a generic error and shows a retry button on 500',
    (tester) async {
      final client = MockClient((request) async {
        return http.Response('boom', 500);
      });

      await _pumpWithLocalizations(
        tester,
        ReservationHistoryScreen(
          api: _serviceWith(client),
          tokenStorage: _FakeTokenStorage(accessToken: 'token'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Réessayer'), findsOneWidget);
    },
  );
}
