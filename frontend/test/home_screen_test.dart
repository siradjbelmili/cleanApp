import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:start/l10n/app_localizations.dart';
import 'package:start/screens/home/home_screen.dart';
import 'package:start/screens/home/notifications_screen.dart';
import 'package:start/screens/profile/help_screen.dart';
import 'package:start/screens/profile/profile_screen.dart';
import 'package:start/screens/reservation/reservation_details_screen.dart';
import 'package:start/screens/reservation/reservation_history_screen.dart';
import 'package:start/services/auth_api_service.dart';
import 'package:start/services/reservation_api_service.dart';
import 'package:start/services/token_storage.dart';
import 'package:start/widgets/reservation/reservation_card.dart';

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
  Future<void> savePreferredLanguage(String language) async {}

  @override
  Future<String?> readPreferredLanguage() async => null;

  @override
  Future<void> saveNotificationsEnabled(bool enabled) async {}

  @override
  Future<bool?> readNotificationsEnabled() async => null;

  @override
  Future<void> clear() async {}
}

ReservationApiService _serviceWith(MockClient client) =>
    ReservationApiService(client: client, baseUrl: 'http://localhost');

http.Response _json(Map<String, dynamic> body, [int status = 200]) =>
    http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

Map<String, dynamic> _reservationJson({
  required String id,
  String status = 'EN_RECHERCHE',
  List<String> serviceNames = const ['Nettoyage et désinfection'],
}) {
  return {
    'id': id,
    'status': status,
    'price': 7500,
    'createdAt': '2026-08-30T10:00:00.000Z',
    'address': 'Rue A',
    'wilayaName': 'Alger',
    'location': 'Rue A, Alger',
    'tankType': 'CITERNE',
    'tankOrientation': 'VERTICALE',
    'capacityLabel': '1500 - 5000 L',
    'services': [
      for (final name in serviceNames) {'key': name.toUpperCase(), 'name': name},
    ],
    'serviceName': serviceNames.join(' + '),
  };
}

Map<String, dynamic> _detailJson({
  required String id,
  String status = 'EN_RECHERCHE',
  List<String> serviceNames = const ['Nettoyage et désinfection'],
}) {
  return {
    ..._reservationJson(id: id, status: status, serviceNames: serviceNames),
    'createdAtLabel': '30 août 2026',
    'additionalInfo': null,
    'photoCount': 0,
  };
}

Future<void> _pumpHome(
  WidgetTester tester,
  MockClient client,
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
      home: HomeScreen(
        userName: 'Siradj',
        accessToken: 'token',
        api: _serviceWith(client),
        tokenStorage: _FakeTokenStorage(accessToken: 'token'),
      ),
    ),
  );
  await tester.pumpAndSettle();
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

  testWidgets('home shows the most recent reservation from the API', (tester) async {
    final client = MockClient((request) async {
      if (request.url.path == '/reservations') {
        return _json({
          'status': 'ok',
          'reservations': [
            _reservationJson(id: 'res-1'),
          ],
        });
      }
      return http.Response('not found', 404);
    });

    await _pumpHome(tester, client);

    expect(find.byType(ReservationCard), findsOneWidget);
    expect(find.text('Nettoyage et désinfection'), findsOneWidget);
    expect(find.text('En recherche'), findsWidgets);
    expect(find.text('Rue A, Alger'), findsOneWidget);
    expect(find.text('Citerne'), findsOneWidget);
    expect(find.text('1500 - 5000 L'), findsOneWidget);
  });

  testWidgets('recent card appends +N when additional services exist', (tester) async {
    final client = MockClient((request) async {
      if (request.url.path == '/reservations') {
        return _json({
          'status': 'ok',
          'reservations': [
            _reservationJson(
              id: 'res-1',
              serviceNames: const [
                'Nettoyage et désinfection',
                "Installation d'un filtre",
              ],
            ),
          ],
        });
      }
      return http.Response('not found', 404);
    });

    await _pumpHome(tester, client);

    expect(find.byType(ReservationCard), findsOneWidget);
    expect(find.text('Nettoyage et désinfection  +1'), findsOneWidget);
    expect(find.textContaining("Installation d'un filtre"), findsNothing);
  });

  testWidgets('bell icon opens the notifications screen', (tester) async {
    final client = MockClient((request) async {
      if (request.url.path == '/reservations') {
        return _json({
          'status': 'ok',
          'reservations': [_reservationJson(id: 'res-1')],
        });
      }
      return http.Response('not found', 404);
    });

    await _pumpHome(tester, client);

    await tester.tap(find.byIcon(Icons.notifications_none_rounded).first);
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(find.text('Aucune notification'), findsOneWidget);
  });

  testWidgets('"Voir tout" pushes the existing reservation history screen', (tester) async {
    final client = MockClient((request) async {
      if (request.url.path == '/reservations') {
        return _json({
          'status': 'ok',
          'reservations': [_reservationJson(id: 'res-1')],
        });
      }
      return http.Response('not found', 404);
    });

    await _pumpHome(tester, client);

    final historyBefore = find
        .byType(ReservationHistoryScreen)
        .evaluate()
        .length;

    await tester.tap(find.text('Voir tout'));
    await tester.pumpAndSettle();

    final historyAfter = find
        .byType(ReservationHistoryScreen)
        .evaluate()
        .length;
    expect(historyAfter, historyBefore + 1);
    expect(find.text('Mes réservations'), findsWidgets);
  });

  testWidgets('tapping the recent reservation card opens reservation details', (tester) async {
    final client = MockClient((request) async {
      if (request.url.path == '/reservations') {
        return _json({
          'status': 'ok',
          'reservations': [_reservationJson(id: 'res-1')],
        });
      }
      if (request.url.path == '/reservations/res-1') {
        return _json({
          'status': 'ok',
          'reservation': _detailJson(id: 'res-1'),
        });
      }
      return http.Response('not found', 404);
    });

    await _pumpHome(tester, client);

    await tester.tap(find.byType(ReservationCard));
    await tester.pumpAndSettle();

    expect(find.byType(ReservationDetailsScreen), findsOneWidget);
    expect(find.text('Détails de la réservation'), findsOneWidget);
  });

  testWidgets('"Contacter" opens the help screen', (tester) async {
    final client = MockClient((request) async {
      if (request.url.path == '/reservations') {
        return _json({
          'status': 'ok',
          'reservations': [_reservationJson(id: 'res-1')],
        });
      }
      return http.Response('not found', 404);
    });

    await _pumpHome(tester, client);

    await tester.scrollUntilVisible(
      find.text('Contacter'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Contacter'));
    await tester.pumpAndSettle();

    expect(find.byType(HelpScreen), findsOneWidget);
    expect(find.text('Questions fréquentes'), findsOneWidget);
  });

  testWidgets('bottom navigation switches to reservations and profile tabs', (tester) async {
    final client = MockClient((request) async {
      if (request.url.path == '/reservations') {
        return _json({
          'status': 'ok',
          'reservations': [_reservationJson(id: 'res-1')],
        });
      }
      return http.Response('not found', 404);
    });

    await _pumpHome(tester, client);

    // Reservations tab
    await tester.tap(find.text('Réservations'));
    await tester.pumpAndSettle();
    expect(find.text('Mes réservations'), findsOneWidget);

    // Profile tab
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('Siradj'), findsOneWidget);
    expect(find.text('Mon compte'), findsOneWidget);
  });

  testWidgets('home shows an empty state when the client has no reservations', (tester) async {
    final client = MockClient((request) async {
      if (request.url.path == '/reservations') {
        return _json({'status': 'ok', 'reservations': []});
      }
      return http.Response('not found', 404);
    });

    await _pumpHome(tester, client);

    expect(find.byType(ReservationCard), findsNothing);
    expect(find.text('Aucune réservation pour le moment'), findsOneWidget);
  });
}