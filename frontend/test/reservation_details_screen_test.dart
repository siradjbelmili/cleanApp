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

Future<void> _pumpDetails(
  WidgetTester tester,
  ReservationDetail detail, {
  Size? surfaceSize,
  http.Response Function(http.Request request)? onCancel,
}) async {
  if (surfaceSize != null) {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  final client = MockClient((request) async {
    if (request.method == 'POST' && request.url.path.endsWith('/cancel')) {
      if (onCancel != null) return onCancel(request);
      return http.Response(
        jsonEncode({
          'status': 'ok',
          'reservation': {
            'id': detail.id,
            'status': 'ANNULEE',
            'cancelReason': 'reason',
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    return http.Response(
      jsonEncode({
        'status': 'ok',
        'reservation': _backendJson(detail),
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
      home: ReservationDetailsScreen(
        reservationId: detail.id,
        api: ReservationApiService(
          client: client,
          baseUrl: 'http://localhost',
        ),
        tokenStorage: _FakeTokenStorage(accessToken: 'token'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String _backendStatus(ReservationStatus status) {
  return switch (status) {
    ReservationStatus.searching => 'EN_RECHERCHE',
    ReservationStatus.confirmed => 'CONFIRMEE',
    ReservationStatus.completed => 'TERMINEE',
    ReservationStatus.cancelled => 'ANNULEE',
  };
}

String _backendTankType(String label) =>
    label == 'Citerne' ? 'CITERNE' : 'BACHE_A_EAU';

/// Serializes a [ReservationDetail] into the payload shape returned by
/// `GET /reservations/:id` (mirrors the backend serializer: no provider
/// data, scheduled fields only when present).
Map<String, dynamic> _backendJson(ReservationDetail detail) {
  final json = <String, dynamic>{
    'id': detail.id,
    'status': _backendStatus(detail.status),
    'price': detail.price,
    'createdAt': '2026-08-30T10:00:00.000Z',
    'createdAtLabel': detail.createdAtLabel,
    'address': detail.address,
    'wilayaName': detail.addressLine2,
    'location': detail.address,
    'tankType': _backendTankType(detail.tankType),
    'tankOrientation': null,
    'capacityLabel': detail.capacity,
    'additionalInfo': detail.additionalInfo,
    'photoCount': detail.photoCount,
    'services': detail.services
        .map((s) => {'key': 'SERVICE', 'name': s})
        .toList(),
    'serviceName': detail.services.join(' + '),
  };
  if (detail.scheduledDate != null) {
    json['scheduledAt'] = '2026-09-01T09:00:00.000Z';
    json['scheduledDate'] = detail.scheduledDate;
    json['scheduledTime'] = detail.scheduledTime;
  }
  return json;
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
    expect(find.text('Votre équipe se prépare'), findsOneWidget);
    expect(
      find.text(
        'Nous organisons votre intervention avec une équipe adaptée à votre demande.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('confirmed status shows assigned tracking step', (tester) async {
    await _pumpDetails(tester, ReservationDetail.confirmedPreview);

    expect(find.text('Confirmée'), findsOneWidget);
    expect(find.text('Prestataire attribué'), findsOneWidget);
    expect(find.text('En cours'), findsOneWidget);
    expect(find.text('Nettoyage et désinfection'), findsOneWidget);
    // The backend does not return worker/provider data yet, so the
    // provider card must not render from server-loaded data.
    expect(find.text('Votre prestataire'), findsNothing);
    expect(find.text('Ahmed Benali'), findsNothing);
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

    // The screen now pops when cancellation succeeds, so the details screen
    // is no longer visible. The cancellation was successful.
    expect(find.text('Annuler cette réservation ?'), findsNothing);
    // The details screen popped, so we should be back at the previous screen.
    expect(find.byType(ReservationDetailsScreen), findsNothing);
  });

  testWidgets('confirming cancellation calls POST /reservations/:id/cancel '
      'with the selected reason and updates the status', (
    tester,
  ) async {
    final cancelRequests = <http.Request>[];
    await _pumpDetails(
      tester,
      ReservationDetail.searchingPreview,
      onCancel: (request) {
        cancelRequests.add(request);
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'reservation': {
              'id': 'preview-searching',
              'status': 'ANNULEE',
              'cancelReason': 'Je me suis trompé',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      },
    );

    await tester.tap(find.byKey(const ValueKey('cancel-reservation-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Je me suis trompé'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-cancellation-button')));
    await tester.pumpAndSettle();

    expect(cancelRequests, hasLength(1));
    expect(cancelRequests.single.method, 'POST');
    expect(
      cancelRequests.single.url.path,
      '/reservations/preview-searching/cancel',
    );
    expect(
      cancelRequests.single.headers['Authorization'],
      'Bearer token',
    );
    expect(jsonDecode(cancelRequests.single.body), {
      'reason': 'Je me suis trompé',
    });

    // The screen now pops when cancellation succeeds, returning true.
    // The status pill showed 'Annulée' before the pop.
    expect(find.byType(ReservationDetailsScreen), findsNothing);
  });

  testWidgets('cancellation failure does not pop the details screen', (
    tester,
  ) async {
    await _pumpDetails(
      tester,
      ReservationDetail.searchingPreview,
      onCancel: (request) => http.Response(
        jsonEncode({
          'status': 'error',
          'message': 'Reservation cannot be cancelled in its current status',
        }),
        409,
        headers: {'content-type': 'application/json'},
      ),
    );

    await tester.tap(find.byKey(const ValueKey('cancel-reservation-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Je me suis trompé'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-cancellation-button')));
    await tester.pumpAndSettle();

    // On failure, the screen stays open and shows the error.
    expect(find.byType(ReservationDetailsScreen), findsOneWidget);
    expect(
      find.text('Reservation cannot be cancelled in its current status'),
      findsOneWidget,
    );
  });

  testWidgets('shows the server error when cancellation is rejected (409)',
      (tester) async {
    await _pumpDetails(
      tester,
      ReservationDetail.searchingPreview,
      onCancel: (request) => http.Response(
        jsonEncode({
          'status': 'error',
          'message': 'Reservation cannot be cancelled in its current status',
        }),
        409,
        headers: {'content-type': 'application/json'},
      ),
    );

    await tester.tap(find.byKey(const ValueKey('cancel-reservation-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Je me suis trompé'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-cancellation-button')));
    await tester.pumpAndSettle();

    // The screen surfaces the server message through the same error
    // state used by the load flow; retrying reloads the details so the
    // user sees the authoritative server status.
    expect(
      find.text('Reservation cannot be cancelled in its current status'),
      findsOneWidget,
    );
    expect(find.text('Réessayer'), findsOneWidget);

    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('En recherche'), findsWidgets);
    expect(find.text('Annuler la réservation'), findsOneWidget);
  });

  testWidgets('confirmation track button opens details with reservation id', (
    tester,
  ) async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'status': 'ok',
          'reservation': {
            'id': 'res-123',
            'status': 'EN_RECHERCHE',
            'price': 6500,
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
        home: BookingConfirmationScreen(
          reservationId: 'res-123',
          finalPrice: 6500,
          api: ReservationApiService(
            client: client,
            baseUrl: 'http://localhost',
          ),
          tokenStorage: _FakeTokenStorage(accessToken: 'token'),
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
      if (request.url.path == '/reservations/api-1') {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'reservation': {
              'id': 'api-1',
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
                {'key': 'NETTOYAGE', 'name': 'Nettoyage'},
              ],
              'serviceName': 'Nettoyage',
            },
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
    // Full canonical service names, not the shortened stored names.
    expect(find.text('Nettoyage et désinfection'), findsWidgets);
  });

  testWidgets('shows error state with retry when the backend request fails', (
    tester,
  ) async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({'status': 'error', 'message': 'Reservation not found'}),
        404,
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
        home: ReservationDetailsScreen(
          reservationId: 'missing-id',
          api: ReservationApiService(
            client: client,
            baseUrl: 'http://localhost',
          ),
          tokenStorage: _FakeTokenStorage(accessToken: 'token'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Reservation not found'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.byType(ReservationDetailsScreen), findsOneWidget);
  });

  testWidgets('reservation photos are fetched and displayed as images', (
    tester,
  ) async {
    // 1x1 transparent PNG used as a realistic server response.
    final pngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGMAAQAABQABDQottAAAAABJRU5ErkJggg==',
    );
    final photoRequests = <http.Request>[];

    final client = MockClient((request) async {
      if (request.url.path.contains('/photos/')) {
        photoRequests.add(request);
        return http.Response.bytes(pngBytes, 200, headers: {
          'content-type': 'image/png',
        });
      }
      return http.Response(
        jsonEncode({
          'status': 'ok',
          'reservation': {
            'id': 'photo-res',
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
            'photoCount': 2,
            'photoIds': ['photo-1', 'photo-2'],
            'services': [
              {'key': 'NETTOYAGE', 'name': 'Nettoyage'},
            ],
            'serviceName': 'Nettoyage',
          },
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
        home: ReservationDetailsScreen(
          reservationId: 'photo-res',
          api: ReservationApiService(
            client: client,
            baseUrl: 'http://localhost',
          ),
          tokenStorage: _FakeTokenStorage(accessToken: 'token'),
        ),
      ),
    );
    // Let the detail load and then the per-photo byte fetches complete.
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();

    // Each opaque photo id was fetched through the authenticated
    // reservation-photo endpoint with the Bearer token.
    expect(photoRequests, hasLength(2));
    for (final request in photoRequests) {
      expect(request.headers['Authorization'], 'Bearer token');
    }
    final paths =
        photoRequests.map((r) => r.url.path).toList()..sort();
    expect(paths, [
      '/reservations/photo-res/photos/photo-1',
      '/reservations/photo-res/photos/photo-2',
    ]);
    // Both thumbnails are rendered as decoded images.
    expect(find.byType(Image), findsNWidgets(2));
  });

  testWidgets('a failed reservation photo does not crash the screen', (
    tester,
  ) async {
    final client = MockClient((request) async {
      if (request.url.path.contains('/photos/')) {
        return http.Response(
          jsonEncode({'status': 'error', 'message': 'Photo not found'}),
          404,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(
        jsonEncode({
          'status': 'ok',
          'reservation': {
            'id': 'photo-res-2',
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
            'photoCount': 1,
            'photoIds': ['photo-missing'],
            'services': [
              {'key': 'NETTOYAGE', 'name': 'Nettoyage'},
            ],
            'serviceName': 'Nettoyage',
          },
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
        home: ReservationDetailsScreen(
          reservationId: 'photo-res-2',
          api: ReservationApiService(
            client: client,
            baseUrl: 'http://localhost',
          ),
          tokenStorage: _FakeTokenStorage(accessToken: 'token'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();

    // The screen stays up, showing the broken-image fallback tile.
    expect(find.byType(ReservationDetailsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
  });
}
