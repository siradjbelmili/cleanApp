import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:start/l10n/app_localizations.dart';
import 'package:start/screens/reservation/booking_confirmation_screen.dart';
import 'package:start/screens/reservation/reservation_details_screen.dart';
import 'package:start/screens/reservation/reservation_history_screen.dart';
import 'package:start/services/auth_api_service.dart';
import 'package:start/services/reservation_api_service.dart';
import 'package:start/services/token_storage.dart';

class _FakeTokenStorage implements TokenStorage {
  @override
  Future<AuthTokens?> readTokens() async => AuthTokens(
        accessToken: 'token',
        refreshToken: 'refresh',
        accessTokenExpiresAt: '2099-01-01T00:00:00.000Z',
      );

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

Future<void> _pumpAt(
  WidgetTester tester,
  Widget home,
  Locale locale,
) async {
  tester.view.physicalSize = const Size(320, 568);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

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
      home: home,
    ),
  );
}

/// A realistic long service list payload (every service selected) so the
/// details service rows and the history card title are stress-tested.
Map<String, dynamic> _fullReservationJson(String id, String status) => {
      'id': id,
      'status': status,
      'price': 25000,
      'createdAt': '2026-08-30T10:00:00.000Z',
      'createdAtLabel': '30 août 2026',
      'address': 'Cité El Hidhab, Bâtiment C3, 4ème étage, Constantine',
      'wilayaName': 'Constantine',
      'location': 'Cité El Hidhab, Bâtiment C3, 4ème étage, Constantine',
      'tankType': 'BACHE_A_EAU',
      'tankOrientation': 'HORIZONTALE',
      'capacityLabel': '6 000 - 10 000 L',
      'additionalInfo':
          'Le réservoir est situé dans une cave exiguë. Accès par une '
          'porte latérale étroite, merci de prévoir du matériel adapté.',
      'photoCount': 0,
      'services': const [
        {'key': 'NETTOYAGE', 'name': 'Nettoyage'},
        {'key': 'FILTRE', 'name': 'Filtre'},
        {'key': 'POMPE', 'name': 'Pompe'},
        {'key': 'TAMPON', 'name': 'Tampon'},
        {'key': 'PEINTURE', 'name': 'Peinture'},
      ],
      'serviceName': 'Nettoyage + Filtre + Pompe + Tampon + Peinture',
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    const channel =
        MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);
  });

  for (final locale in const [Locale('fr'), Locale('en'), Locale('ar')]) {
    testWidgets(
      'confirmation screen has no overflow on a small phone '
      '(${locale.languageCode})',
      (tester) async {
        await _pumpAt(
          tester,
          const BookingConfirmationScreen(
            reservationId: 'res-1',
            finalPrice: 7500,
          ),
          locale,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(BookingConfirmationScreen), findsOneWidget);
      },
    );

    testWidgets(
      'details screen with all services has no overflow on a small phone '
      '(${locale.languageCode})',
      (tester) async {
        final client = MockClient((request) async {
          return http.Response(
            jsonEncode({
              'status': 'ok',
              'reservation': _fullReservationJson('res-full', 'EN_RECHERCHE'),
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });
        await _pumpAt(
          tester,
          ReservationDetailsScreen(
            reservationId: 'res-full',
            api: ReservationApiService(
              client: client,
              baseUrl: 'http://localhost',
            ),
            tokenStorage: _FakeTokenStorage(),
          ),
          locale,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(ReservationDetailsScreen), findsOneWidget);
      },
    );

    testWidgets(
      'history card with a long service name has no overflow '
      '(${locale.languageCode})',
      (tester) async {
        final client = MockClient((request) async {
          return http.Response(
            jsonEncode({
              'status': 'ok',
              'reservations': [
                _fullReservationJson('res-list-1', 'CONFIRMEE'),
                _fullReservationJson('res-list-2', 'EN_RECHERCHE'),
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });
        await _pumpAt(
          tester,
          ReservationHistoryScreen(
            api: ReservationApiService(
              client: client,
              baseUrl: 'http://localhost',
            ),
            tokenStorage: _FakeTokenStorage(),
          ),
          locale,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(ReservationHistoryScreen), findsOneWidget);
      },
    );
  }
}
