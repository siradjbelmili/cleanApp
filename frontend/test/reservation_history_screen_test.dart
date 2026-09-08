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
import 'package:start/screens/reservation/reservation_details_screen.dart';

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

  setUpAll(() {
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding
        .instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);
  });

  setUpAll(() {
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

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.byType(ReservationCard), findsOneWidget);
      expect(find.text('Rue A, Alger'), findsOneWidget);
      expect(find.text('1500 - 5000 L'), findsOneWidget);
      expect(find.text('Citerne'), findsOneWidget);

      expect(find.text('Karim B.'), findsNothing);
      expect(find.text('Mourad L.'), findsNothing);
      expect(find.text('01 Août 2026'), findsNothing);
    },
  );

  testWidgets(
    'confirmed reservation card renders "Prévu le {date} à {time}"',
    (tester) async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'reservations': [
              {
                'id': 'res-confirmed',
                'status': 'CONFIRMEE',
                'price': 7500,
                'createdAt': '2026-08-30T10:00:00.000Z',
                'address': 'Rue A',
                'wilayaName': 'Alger',
                'location': 'Rue A, Alger',
                'tankType': 'CITERNE',
                'tankOrientation': 'VERTICALE',
                'capacityLabel': '1500 - 5000 L',
                'services': [
                  {'key': 'NETTOYAGE', 'name': 'Nettoyage et désinfection'},
                ],
                'serviceName': 'Nettoyage et désinfection',
                'scheduledDate': '12 sept. 2026',
                'scheduledTime': '10:00',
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
      await tester.pumpAndSettle();

      expect(find.byType(ReservationCard), findsOneWidget);
      expect(find.text('Prévu le 12 sept. 2026 à 10:00'), findsOneWidget);
      // No raw backend enum or joined service names on the card.
      expect(find.textContaining('CONFIRMEE'), findsNothing);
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

  testWidgets(
    'tapping a card opens details with the reservation ID and refreshes on cancellation',
    (tester) async {
      const reservationId = 'res-123';
      const cancelledId = 'res-456';
      const reasonText = 'Je me suis trompé';

      var listCallCount = 0;
      final client = MockClient((request) async {
        if (request.url.path == '/reservations') {
          if (request.method == 'GET') {
            listCallCount++;
            if (listCallCount == 2) {
              return http.Response(
                jsonEncode({
                  'status': 'ok',
                  'reservations': [
                    {
                      'id': 'res-123',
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
                    {
                      'id': cancelledId,
                      'status': 'ANNULEE',
                      'price': 6500,
                      'createdAt': '2026-08-29T10:00:00.000Z',
                      'address': 'Rue B',
                      'wilayaName': 'Oran',
                      'location': 'Rue B, Oran',
                      'tankType': 'BACHE_A_EAU',
                      'capacityLabel': '2000 L',
                      'services': [
                        {'key': 'FILTRE', 'name': 'Filtre'},
                      ],
                      'serviceName': 'Filtre',
                    },
                  ],
                }),
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            return http.Response(
              jsonEncode({
                'status': 'ok',
                'reservations': [
                  {
                    'id': 'res-123',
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
                  {
                    'id': cancelledId,
                    'status': 'EN_RECHERCHE',
                    'price': 6500,
                    'createdAt': '2026-08-29T10:00:00.000Z',
                    'address': 'Rue B',
                    'wilayaName': 'Oran',
                    'location': 'Rue B, Oran',
                    'tankType': 'BACHE_A_EAU',
                    'capacityLabel': '2000 L',
                    'services': [
                      {'key': 'FILTRE', 'name': 'Filtre'},
                    ],
                    'serviceName': 'Filtre',
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
        }

        if (request.url.path == '/reservations/$reservationId') {
          return http.Response(
            jsonEncode({
              'status': 'ok',
              'reservation': {
                'id': reservationId,
                'status': 'EN_RECHERCHE',
                'price': 7500,
                'createdAt': '2026-08-30T10:00:00.000Z',
                'createdAtLabel': '30 août 2026',
                'address': 'Rue A',
                'wilayaName': 'Alger',
                'location': 'Rue A, Alger',
                'tankType': 'CITERNE',
                'tankOrientation': 'VERTICALE',
                'capacityLabel': '1500 - 5000 L',
                'additionalInfo': null,
                'photoCount': 0,
                'services': [
                  {'key': 'NETTOYAGE', 'name': 'Nettoyage et désinfection'},
                ],
                'serviceName': 'Nettoyage et désinfection',
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        if (request.url.path == '/reservations/$cancelledId') {
          return http.Response(
            jsonEncode({
              'status': 'ok',
              'reservation': {
                'id': cancelledId,
                'status': 'EN_RECHERCHE',
                'price': 6500,
                'createdAt': '2026-08-29T10:00:00.000Z',
                'createdAtLabel': '29 août 2026',
                'address': 'Rue B',
                'wilayaName': 'Oran',
                'location': 'Rue B, Oran',
                'tankType': 'BACHE_A_EAU',
                'capacityLabel': '2000 L',
                'additionalInfo': null,
                'photoCount': 0,
                'services': [
                  {'key': 'FILTRE', 'name': 'Filtre'},
                ],
                'serviceName': 'Filtre',
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        if (request.method == 'POST' && request.url.path.endsWith('/cancel')) {
          return http.Response(
            jsonEncode({
              'status': 'ok',
              'reservation': {
                'id': cancelledId,
                'status': 'ANNULEE',
                'cancelReason': reasonText,
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        return http.Response('not found', 404);
      });

      await _pumpWithLocalizations(
        tester,
        ReservationHistoryScreen(
          api: _serviceWith(client),
          tokenStorage: _FakeTokenStorage(accessToken: 'token'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ReservationCard), findsNWidgets(2));
      expect(find.text('En recherche'), findsNWidgets(3));

      final cards = find.byType(ReservationCard);
      await tester.tap(cards.at(1));
      await tester.pumpAndSettle();

      final detailsFinder = find.byType(ReservationDetailsScreen);
      expect(detailsFinder, findsOneWidget);

      await tester.pumpAndSettle();
      await pumpUntilFound(tester, find.byKey(const ValueKey('cancel-reservation-button')));

      final cancelButton = find.byKey(const ValueKey('cancel-reservation-button'));
      expect(cancelButton, findsOneWidget);
      await tester.tap(cancelButton);
      await tester.pumpAndSettle();

      await tester.tap(find.text(reasonText));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('confirm-cancellation-button')));
      await tester.pumpAndSettle();

      expect(find.byType(ReservationDetailsScreen), findsNothing);

      expect(find.byType(ReservationCard), findsNWidgets(2));
      expect(find.text('Annulée'), findsOneWidget);
      // 1 filter chip + 1 card = 2 "En recherche" texts
      expect(find.text('En recherche'), findsNWidgets(2));
    },
  );

  testWidgets(
    'returning from details with false does not refresh the reservation',
    (tester) async {
      final client = MockClient((request) async {
        if (request.url.path == '/reservations') {
          return http.Response(
            jsonEncode({
              'status': 'ok',
              'reservations': [
                {
                  'id': 'res-123',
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
        }

        if (request.url.path == '/reservations/res-123') {
          return http.Response(
            jsonEncode({
              'status': 'ok',
              'reservation': {
                'id': 'res-123',
                'status': 'EN_RECHERCHE',
                'price': 7500,
                'createdAt': '2026-08-30T10:00:00.000Z',
                'createdAtLabel': '30 août 2026',
                'address': 'Rue A',
                'wilayaName': 'Alger',
                'location': 'Rue A, Alger',
                'tankType': 'CITERNE',
                'tankOrientation': 'VERTICALE',
                'capacityLabel': '1500 - 5000 L',
                'additionalInfo': null,
                'photoCount': 0,
                'services': [
                  {'key': 'NETTOYAGE', 'name': 'Nettoyage et désinfection'},
                ],
                'serviceName': 'Nettoyage et désinfection',
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        return http.Response('not found', 404);
      });

      await _pumpWithLocalizations(
        tester,
        ReservationHistoryScreen(
          api: _serviceWith(client),
          tokenStorage: _FakeTokenStorage(accessToken: 'token'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ReservationCard), findsOneWidget);
      expect(find.text('En recherche'), findsNWidgets(2));

      await tester.tap(find.byType(ReservationCard));
      await tester.pumpAndSettle();

      expect(find.byType(ReservationDetailsScreen), findsOneWidget);

      final detailsScreen = tester.widgetList(find.byType(ReservationDetailsScreen));
      if (detailsScreen.isNotEmpty) {
        final nav = Navigator.of(tester.element(find.byType(ReservationDetailsScreen)),
            rootNavigator: true);
        nav.pop<bool>(false);
        await tester.pumpAndSettle();
      }

      expect(find.byType(ReservationCard), findsOneWidget);
      expect(find.text('En recherche'), findsNWidgets(2));
    },
  );
}

/// Pumps frames until [finder] matches at least one widget, then does one
/// more pumpAndSettle so any in-flight navigation finishes.
Future<void> pumpUntilFound(WidgetTester tester, Finder finder) async {
  await tester.pumpAndSettle();
  for (var i = 0; i < 50; i++) {
    if (finder.evaluate().isNotEmpty) {
      await tester.pumpAndSettle();
      return;
    }
    await tester.pump();
  }
  // Final check: if it still isn't found, report the failure through the
  // normal expect machinery on the caller instead of a custom exception type.
  if (finder.evaluate().isEmpty) {
    throw FlutterError(
      'Expected to find: $finder\n'
      'But it was still not present after pumping up to 50 frames.',
    );
  }
}
