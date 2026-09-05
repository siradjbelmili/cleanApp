import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:start/l10n/app_localizations.dart';
import 'package:start/models/reservation.dart';
import 'package:start/models/reservation_detail.dart';
import 'package:start/screens/reservation/booking_confirmation_screen.dart';
import 'package:start/screens/reservation/reservation_details_screen.dart';
import 'package:start/screens/reservation/reservation_history_screen.dart';
import 'package:start/services/auth_api_service.dart';
import 'package:start/services/reservation_api_service.dart';
import 'package:start/services/token_storage.dart';
import 'package:start/widgets/reservation/reservation_card.dart';
import 'package:start/widgets/reservation/reservation_tracking_stepper.dart';

class _FakeTokenStorage implements TokenStorage {
  _FakeTokenStorage({required this.accessToken});

  final String accessToken;

  @override
  Future<AuthTokens?> readTokens() async => AuthTokens(
        accessToken: accessToken,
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
  Future<void> clear() async {}
}

Future<void> _pumpDetails(
  WidgetTester tester,
  ReservationDetail detail, {
  Size? surfaceSize,
}) async {
  if (surfaceSize != null) {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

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
      home: ReservationDetailsScreen(
        reservationId: detail.id,
        detail: detail,
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    const channel =
        MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);
  });

  testWidgets('searching status renders summary, tracking and cancel', (
    tester,
  ) async {
    await _pumpDetails(tester, ReservationDetail.searchingPreview);

    expect(find.text('Détails de la réservation'), findsOneWidget);
    expect(find.text('En recherche'), findsWidgets);
    expect(find.text('Bâche à eau'), findsOneWidget);
    expect(find.text('5000 L'), findsOneWidget);
    expect(find.text('Sétif, Algérie'), findsOneWidget);
    expect(find.text('6 500 DA'), findsOneWidget);
    expect(find.text('Annuler la réservation'), findsOneWidget);
    expect(find.text('Votre prestataire'), findsNothing);
    expect(find.text('Recherche d\'un prestataire'), findsOneWidget);
    expect(
      find.text('Nous recherchons actuellement un prestataire disponible.'),
      findsOneWidget,
    );
  });

  testWidgets('confirmed status shows provider and assigned tracking step', (
    tester,
  ) async {
    await _pumpDetails(tester, ReservationDetail.confirmedPreview);

    expect(find.text('Confirmée'), findsOneWidget);
    expect(find.text('Ahmed Benali'), findsOneWidget);
    expect(find.text('VOTRE PRESTATAIRE'), findsOneWidget);
    expect(find.text('Prestataire attribué'), findsOneWidget);
    expect(find.text('En cours'), findsOneWidget);
    expect(find.text('Appeler'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('Nettoyage et désinfection'), findsOneWidget);
  });

  testWidgets('completed status hides cancel and shows completed badge', (
    tester,
  ) async {
    await _pumpDetails(tester, ReservationDetail.completedPreview);

    expect(find.text('Terminée'), findsOneWidget);
    expect(find.text('Annuler la réservation'), findsNothing);
    expect(
      ReservationTrackingStepper.activeIndexFor(ReservationStatus.completed),
      ReservationTrackingStepper.steps.length,
    );
  });

  testWidgets('cancelled status hides cancel button', (tester) async {
    await _pumpDetails(tester, ReservationDetail.cancelledPreview);

    expect(find.text('Annulée'), findsOneWidget);
    expect(find.text('Annuler la réservation'), findsNothing);
    expect(find.text('Votre prestataire'), findsNothing);
  });

  testWidgets('renders without overflow on a small phone', (tester) async {
    await _pumpDetails(
      tester,
      ReservationDetail.confirmedPreview,
      surfaceSize: const Size(320, 568),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(ReservationDetailsScreen), findsOneWidget);
  });

  testWidgets('cancel sheet opens and confirm stays disabled until a reason', (
    tester,
  ) async {
    await _pumpDetails(tester, ReservationDetail.searchingPreview);

    await tester.tap(find.byKey(const ValueKey('cancel-reservation-button')));
    await tester.pumpAndSettle();

    expect(find.text('Annuler cette réservation ?'), findsOneWidget);
    expect(find.text('Je me suis trompé'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('confirm-cancellation-button')));
    await tester.pumpAndSettle();
    expect(find.text('Annuler cette réservation ?'), findsOneWidget);

    await tester.tap(find.text('Je me suis trompé'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-cancellation-button')));
    await tester.pumpAndSettle();

    expect(find.text('Annuler cette réservation ?'), findsNothing);
    expect(find.text('Annulée'), findsOneWidget);
  });

  testWidgets('confirmation track button opens details with reservation id', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: [Locale('fr'), Locale('en'), Locale('ar')],
        locale: Locale('fr'),
        home: BookingConfirmationScreen(
          reservationId: 'res-123',
          finalPrice: 6500,
        ),
      ),
    );

    await tester.tap(find.text('Suivre ma réservation'));
    await tester.pumpAndSettle();

    expect(find.byType(ReservationDetailsScreen), findsOneWidget);
    expect(find.text('Détails de la réservation'), findsOneWidget);
    expect(find.text('6 500 DA'), findsOneWidget);
  });

  testWidgets('tapping a history card opens the details screen', (
    tester,
  ) async {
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
        home: ReservationHistoryScreen(
          api: ReservationApiService(
            client: client,
            baseUrl: 'http://localhost',
          ),
          tokenStorage: _FakeTokenStorage(accessToken: 'token'),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byType(ReservationCard), findsOneWidget);

    await tester.tap(find.byType(ReservationCard));
    await tester.pumpAndSettle();

    expect(find.byType(ReservationDetailsScreen), findsOneWidget);
    expect(find.text('Rue A, Alger'), findsWidgets);
    expect(find.text('Citerne'), findsOneWidget);
    expect(find.text('Nettoyage'), findsWidgets);
  });
}
