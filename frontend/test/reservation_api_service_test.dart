import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:start/models/reservation.dart';
import 'package:start/models/reservation_options.dart';
import 'package:start/services/reservation_api_service.dart';

void main() {
  group('CreateReservationRequest', () {
    test('produces correct JSON body', () {
      final request = CreateReservationRequest(
        address: 'Rue Didouche Mourad',
        tankType: 'CITERNE',
        tankOrientation: 'VERTICALE',
        capacityLabel: '1500 - 5000 L',
        serviceIds: ['uuid-1', 'uuid-2'],
        additionalInfo: 'Étage 2',
        photos: [
          const CreateReservationPhotoRef(storageKey: 'k1'),
          const CreateReservationPhotoRef(storageKey: 'k2'),
        ],
        latitude: 36.7538,
        longitude: 3.0588,
        locationSource: 'MAP_PIN',
      );

      final json = request.toJson();

      expect(json['address'], 'Rue Didouche Mourad');
      expect(json['tankType'], 'CITERNE');
      expect(json['tankOrientation'], 'VERTICALE');
      expect(json['capacityLabel'], '1500 - 5000 L');
      expect(json['serviceIds'], ['uuid-1', 'uuid-2']);
      expect(json['additionalInfo'], 'Étage 2');
      expect(json['latitude'], 36.7538);
      expect(json['longitude'], 3.0588);
      expect(json['locationSource'], 'MAP_PIN');
      expect(
        json['photos'],
        [
          {'storageKey': 'k1'},
          {'storageKey': 'k2'},
        ],
      );
    });

    test('does NOT include clientId, userId, price, or capacityLiters', () {
      final request = CreateReservationRequest(
        address: 'Rue X',
        tankType: 'BACHE_A_EAU',
        capacityLabel: '1 000 L',
        serviceIds: ['uuid'],
        photos: const [
          CreateReservationPhotoRef(storageKey: 'k1'),
          CreateReservationPhotoRef(storageKey: 'k2'),
        ],
      );

      final json = request.toJson();

      expect(json.containsKey('clientId'), isFalse);
      expect(json.containsKey('userId'), isFalse);
      expect(json.containsKey('price'), isFalse);
      expect(json.containsKey('capacityLiters'), isFalse);
      expect(json.containsKey('wilayaId'), isFalse);
    });

    test('omits optional fields when null or empty', () {
      final request = CreateReservationRequest(
        address: 'Rue Y',
        tankType: 'CITERNE',
        capacityLabel: '1 500 L',
        serviceIds: ['uuid'],
        additionalInfo: '',
        photos: const [
          CreateReservationPhotoRef(storageKey: 'k1'),
          CreateReservationPhotoRef(storageKey: 'k2'),
        ],
      );

      final json = request.toJson();

      expect(json.containsKey('tankOrientation'), isFalse);
      expect(json.containsKey('filterType'), isFalse);
      expect(json.containsKey('paintLength'), isFalse);
      expect(json.containsKey('additionalInfo'), isFalse);
      expect(json.containsKey('wilayaId'), isFalse);
      expect(json.containsKey('latitude'), isFalse);
      expect(json.containsKey('longitude'), isFalse);
      expect(json.containsKey('locationSource'), isFalse);
    });

    test('includes filter type and paint dimensions when provided', () {
      final request = CreateReservationRequest(
        address: 'Rue Z',
        tankType: 'BACHE_A_EAU',
        capacityLabel: '1 000 L',
        serviceIds: ['uuid'],
        filterType: 'DOUBLE',
        paintLength: 2.5,
        paintWidth: 1.0,
        paintHeight: 1.5,
        photos: const [
          CreateReservationPhotoRef(storageKey: 'k1'),
          CreateReservationPhotoRef(storageKey: 'k2'),
        ],
      );

      final json = request.toJson();

      expect(json['filterType'], 'DOUBLE');
      expect(json['paintLength'], 2.5);
      expect(json['paintWidth'], 1.0);
      expect(json['paintHeight'], 1.5);
    });
  });

  group('CleaningServiceMapper', () {
    test('maps ServiceKinds to backend keys', () {
      final keys = CleaningServiceMapper.mapServiceKindsToKeys({
        ServiceKind.nettoyage,
        ServiceKind.peinture,
        ServiceKind.installationFiltre,
      });

      expect(keys, contains('NETTOYAGE'));
      expect(keys, contains('PEINTURE'));
      expect(keys, contains('FILTRE'));
    });

    test('resolves service IDs from fetched services', () {
      final services = [
        CleaningService(id: 'svc-1', key: 'NETTOYAGE', name: 'Nettoyage'),
        CleaningService(id: 'svc-2', key: 'FILTRE', name: 'Filtre'),
        CleaningService(id: 'svc-4', key: 'PEINTURE', name: 'Peinture'),
      ];

      final ids = CleaningServiceMapper.resolveServiceIds(
        {ServiceKind.nettoyage, ServiceKind.peinture},
        services,
      );

      expect(ids, ['svc-1', 'svc-4']);
    });

    test('returns empty when no services match', () {
      final services = [
        CleaningService(id: 'svc-1', key: 'NETTOYAGE', name: 'Nettoyage'),
      ];

      final ids = CleaningServiceMapper.resolveServiceIds(
        {ServiceKind.installationTampon},
        services,
      );

      expect(ids, isEmpty);
    });
  });

  group('ReservationApiService', () {
    test('sends authenticated POST request to /reservations', () async {
      late http.Request capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'reservation': {
              'id': 'res-1',
              'clientId': 'client-1',
              'status': 'CONFIRMED',
              'price': 7500,
              'createdAt': '2026-08-29T10:00:00.000Z',
            },
          }),
          201,
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      await service.createReservation(
        request: const CreateReservationRequest(
          address: 'Rue X',
          tankType: 'CITERNE',
          capacityLabel: '1 500 L',
          serviceIds: ['svc-1'],
          photos: [
            CreateReservationPhotoRef(storageKey: 'k1'),
            CreateReservationPhotoRef(storageKey: 'k2'),
          ],
        ),
        accessToken: 'my-access-token',
      );

      expect(capturedRequest.method, 'POST');
      expect(capturedRequest.url.path, '/reservations');
      expect(capturedRequest.headers['Authorization'], 'Bearer my-access-token');
      expect(capturedRequest.headers['Content-Type'], contains('application/json'));
    });

    test('sends no clientId or userId in the request body', () async {
      http.Request? capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'reservation': {
              'id': 'res-1',
              'clientId': 'client-1',
              'status': 'CONFIRMED',
              'price': 7500,
              'createdAt': '2026-08-29T10:00:00.000Z',
            },
          }),
          201,
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      await service.createReservation(
        request: const CreateReservationRequest(
          address: 'Rue X',
          tankType: 'CITERNE',
          capacityLabel: '1 500 L',
          serviceIds: ['svc-1'],
          photos: [
            CreateReservationPhotoRef(storageKey: 'k1'),
            CreateReservationPhotoRef(storageKey: 'k2'),
          ],
        ),
        accessToken: 'token',
      );

      final body = jsonDecode(capturedRequest!.body) as Map<String, dynamic>;
      expect(body.containsKey('clientId'), isFalse);
      expect(body.containsKey('userId'), isFalse);
      expect(body.containsKey('price'), isFalse);
      expect(body.containsKey('capacityLiters'), isFalse);
    });

    test('parses success response correctly', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'reservation': {
              'id': 'res-123',
              'clientId': 'client-9',
              'status': 'CONFIRMED',
              'price': 18500,
              'createdAt': '2026-08-29T10:00:00.000Z',
            },
          }),
          201,
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      final result = await service.createReservation(
        request: const CreateReservationRequest(
          address: 'Rue X',
          tankType: 'BACHE_A_EAU',
          capacityLabel: '1 000 L',
          serviceIds: ['svc-1'],
          photos: [
            CreateReservationPhotoRef(storageKey: 'k1'),
            CreateReservationPhotoRef(storageKey: 'k2'),
          ],
        ),
        accessToken: 'token',
      );

      expect(result.id, 'res-123');
      expect(result.clientId, 'client-9');
      expect(result.status, 'CONFIRMED');
      expect(result.price, 18500);
    });

    test('non-200 response throws generic ReservationApiException',
        () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'error', 'message': 'Invalid service'}),
          400,
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      await expectLater(
        service.createReservation(
          request: const CreateReservationRequest(
            address: 'Rue X',
            tankType: 'CITERNE',
            capacityLabel: '1 500 L',
            serviceIds: ['bad-id'],
            photos: [
              CreateReservationPhotoRef(storageKey: 'k1'),
              CreateReservationPhotoRef(storageKey: 'k2'),
            ],
          ),
          accessToken: 'token',
        ),
        throwsA(
          isA<ReservationApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.message, 'message', 'Invalid service'),
        ),
      );
    });

    test('non-200 response without json body throws generic error', () async {
      final client = MockClient((request) async {
        return http.Response('Internal Server Error', 500);
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      await expectLater(
        service.createReservation(
          request: const CreateReservationRequest(
            address: 'Rue X',
            tankType: 'CITERNE',
            capacityLabel: '1 500 L',
            serviceIds: ['svc-1'],
            photos: [
              CreateReservationPhotoRef(storageKey: 'k1'),
              CreateReservationPhotoRef(storageKey: 'k2'),
            ],
          ),
          accessToken: 'token',
        ),
        throwsA(isA<ReservationApiException>()),
      );
    });

    test('missing reservation in response is handled safely', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'ok'}),
          201,
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      await expectLater(
        service.createReservation(
          request: const CreateReservationRequest(
            address: 'Rue X',
            tankType: 'CITERNE',
            capacityLabel: '1 500 L',
            serviceIds: ['svc-1'],
            photos: [
              CreateReservationPhotoRef(storageKey: 'k1'),
              CreateReservationPhotoRef(storageKey: 'k2'),
            ],
          ),
          accessToken: 'token',
        ),
        throwsA(isA<ReservationApiException>()),
      );
    });

    test('malformed JSON is handled safely', () async {
      final client = MockClient((request) async {
        return http.Response('not-json', 201);
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      await expectLater(
        service.createReservation(
          request: const CreateReservationRequest(
            address: 'Rue X',
            tankType: 'CITERNE',
            capacityLabel: '1 500 L',
            serviceIds: ['svc-1'],
            photos: [
              CreateReservationPhotoRef(storageKey: 'k1'),
              CreateReservationPhotoRef(storageKey: 'k2'),
            ],
          ),
          accessToken: 'token',
        ),
        throwsA(isA<ReservationApiException>()),
      );
    });

    group('getServices', () {
      test('fetches active services from /services', () async {
        final client = MockClient((request) async {
          return http.Response(
            jsonEncode({
              'status': 'ok',
              'services': [
                {
                  'id': 'svc-1',
                  'key': 'NETTOYAGE',
                  'name': 'Nettoyage',
                  'sortOrder': 1,
                },
                {
                  'id': 'svc-2',
                  'key': 'FILTRE',
                  'name': 'Filtre',
                  'sortOrder': 2,
                },
              ],
            }),
            200,
          );
        });
        final service =
            ReservationApiService(client: client, baseUrl: 'http://localhost');

        final services = await service.getServices();

        expect(services.length, 2);
        expect(services.first.key, 'NETTOYAGE');
        expect(services.first.id, 'svc-1');
      });

      test('throws when /services returns non-200', () async {
        final client = MockClient((request) async {
          return http.Response('error', 500);
        });
        final service =
            ReservationApiService(client: client, baseUrl: 'http://localhost');

        await expectLater(
          service.getServices(),
          throwsA(isA<ReservationApiException>()),
        );
      });
    });

    group('uploadPhoto', () {
      test('sends authenticated multipart POST to /uploads/reservation-photo',
          () async {
        String? capturedMethod;
        Uri? capturedUrl;
        String? capturedAuth;
        String? capturedContentType;
        int? capturedFileCount;
        String? capturedFileField;
        String? capturedFileName;

        // `MockClient` (non-streaming) wraps every request in a plain
        // `Request`, so the original `MultipartRequest` type is lost.
        // Use the streaming constructor which forwards the original
        // BaseRequest (and its MultipartRequest subclass) unchanged.
        final client = MockClient.streaming((request, bodyStream) async {
          final req = request;
          capturedMethod = req.method;
          capturedUrl = req.url;
          capturedAuth = req.headers['Authorization'];
          capturedContentType = req.headers['Content-Type'];
          if (req is http.MultipartRequest) {
            final files = req.files;
            capturedFileCount = files.length;
            if (files.isNotEmpty) {
              capturedFileField = files.first.field;
              capturedFileName = files.first.filename;
            }
          }
          // Drain the body so the request can complete cleanly.
          await bodyStream.toBytes();
          return http.StreamedResponse(
            Stream.value(
              utf8.encode(
                jsonEncode({
                  'status': 'ok',
                  'storageKey': 'reservation/abc.jpg',
                }),
              ),
            ),
            201,
            headers: {'content-type': 'application/json'},
          );
        });
        final service =
            ReservationApiService(client: client, baseUrl: 'http://localhost');

        final key = await service.uploadPhoto(
          fileBytes: [1, 2, 3, 4],
          filename: 'photo.jpg',
          contentType: 'image/jpeg',
          accessToken: 'my-access-token',
        );

        expect(key, 'reservation/abc.jpg');
        expect(capturedMethod, 'POST');
        expect(capturedUrl?.path, '/uploads/reservation-photo');
        expect(capturedAuth, 'Bearer my-access-token');
        expect(capturedContentType, isNotNull);
        expect(
          capturedContentType!.toLowerCase().contains('multipart/form-data'),
          isTrue,
          reason: 'Content-Type should advertise multipart/form-data',
        );
        expect(capturedFileCount, 1);
        expect(capturedFileField, 'file');
        expect(capturedFileName, 'photo.jpg');
      });

      test('returns the server-generated opaque storageKey', () async {
        final client = MockClient((request) async {
          return http.Response(
            jsonEncode({
              'status': 'ok',
              'storageKey': 'reservation/0e7c-uuid.png',
            }),
            201,
            headers: {'content-type': 'application/json'},
          );
        });
        final service =
            ReservationApiService(client: client, baseUrl: 'http://localhost');

        final key = await service.uploadPhoto(
          fileBytes: [0, 1, 2],
          filename: 'attempted-name.png',
          contentType: 'image/png',
          accessToken: 'token',
        );

        expect(key, 'reservation/0e7c-uuid.png');
        expect(key.contains('attempted-name'), isFalse);
      });

      test('throws ReservationApiException with statusCode on non-201',
          () async {
        final client = MockClient((request) async {
          return http.Response(
            jsonEncode({'status': 'error', 'message': 'Too large'}),
            413,
            headers: {'content-type': 'application/json'},
          );
        });
        final service =
            ReservationApiService(client: client, baseUrl: 'http://localhost');

        await expectLater(
          service.uploadPhoto(
            fileBytes: [1],
            filename: 'big.jpg',
            contentType: 'image/jpeg',
            accessToken: 'token',
          ),
          throwsA(
            isA<ReservationApiException>()
                .having((e) => e.statusCode, 'statusCode', 413)
                .having((e) => e.message, 'message', 'Too large'),
          ),
        );
      });

      test('throws when response is missing the storageKey', () async {
        final client = MockClient((request) async {
          return http.Response(
            jsonEncode({'status': 'ok'}),
            201,
            headers: {'content-type': 'application/json'},
          );
        });
        final service =
            ReservationApiService(client: client, baseUrl: 'http://localhost');

        await expectLater(
          service.uploadPhoto(
            fileBytes: [1],
            filename: 'a.jpg',
            contentType: 'image/jpeg',
            accessToken: 'token',
          ),
          throwsA(isA<ReservationApiException>()),
        );
      });
    });
  });

  group('CreateReservationRequest with photos', () {
    test('serializes two photo storage keys as the photos array', () {
      const request = CreateReservationRequest(
        address: 'Rue X',
        tankType: 'CITERNE',
        capacityLabel: '1500 - 5000 L',
        serviceIds: ['uuid'],
        photos: [
          CreateReservationPhotoRef(storageKey: 'reservation/a.jpg'),
          CreateReservationPhotoRef(storageKey: 'reservation/b.png'),
        ],
      );

      final json = request.toJson();

      expect(json['photos'], [
        {'storageKey': 'reservation/a.jpg'},
        {'storageKey': 'reservation/b.png'},
      ]);
    });

    test('serializes the full 5-photo maximum', () {
      const request = CreateReservationRequest(
        address: 'Rue X',
        tankType: 'CITERNE',
        capacityLabel: '1500 - 5000 L',
        serviceIds: ['uuid'],
        photos: [
          CreateReservationPhotoRef(storageKey: 'k1'),
          CreateReservationPhotoRef(storageKey: 'k2'),
          CreateReservationPhotoRef(storageKey: 'k3'),
          CreateReservationPhotoRef(storageKey: 'k4'),
          CreateReservationPhotoRef(storageKey: 'k5'),
        ],
      );

      final json = request.toJson();

      expect((json['photos'] as List).length, 5);
    });

    test('does not invent clientId, price, or wilayaId', () {
      const request = CreateReservationRequest(
        address: 'Rue X',
        tankType: 'CITERNE',
        capacityLabel: '1500 - 5000 L',
        serviceIds: ['uuid'],
        photos: [
          CreateReservationPhotoRef(storageKey: 'k1'),
          CreateReservationPhotoRef(storageKey: 'k2'),
        ],
      );

      final json = request.toJson();

      expect(json.containsKey('clientId'), isFalse);
      expect(json.containsKey('price'), isFalse);
      expect(json.containsKey('wilayaId'), isFalse);
      expect(json['photos'], isA<List<dynamic>>());
    });
  });

  group('Reservation.fromJson', () {
    test('parses an EN_RECHERCHE reservation without scheduled fields', () {
      final reservation = Reservation.fromJson({
        'id': 'res-1',
        'status': 'EN_RECHERCHE',
        'price': 7500,
        'createdAt': '2026-08-30T10:00:00.000Z',
        'address': 'Cité 1500 Logts',
        'wilayaName': 'Alger',
        'location': 'Cité 1500 Logts, Alger',
        'tankType': 'CITERNE',
        'tankOrientation': 'VERTICALE',
        'capacityLabel': '1500 - 5000 L',
        'services': [
          {'key': 'NETTOYAGE', 'name': 'Nettoyage'},
          {'key': 'FILTRE', 'name': 'Filtre'},
        ],
        'serviceName': 'Nettoyage + Filtre',
      });

      expect(reservation.id, 'res-1');
      expect(reservation.status, ReservationStatus.searching);
      expect(reservation.reservoirType, 'Citerne');
      expect(reservation.capacity, '1500 - 5000 L');
      expect(reservation.location, 'Cité 1500 Logts, Alger');
      expect(reservation.serviceName, 'Nettoyage + Filtre');
      expect(reservation.scheduledDate, isNull);
      expect(reservation.scheduledTime, isNull);
      expect(reservation.completedDate, isNull);
      expect(reservation.worker, isNull);
    });

    test('parses a CONFIRMEE reservation with scheduled date/time', () {
      final reservation = Reservation.fromJson({
        'id': 'res-2',
        'status': 'CONFIRMEE',
        'price': 12000,
        'createdAt': '2026-08-25T08:30:00.000Z',
        'address': 'Hydra',
        'wilayaName': 'Alger',
        'location': 'Hydra, Alger',
        'tankType': 'BACHE_A_EAU',
        'tankOrientation': null,
        'capacityLabel': '2000',
        'services': [
          {'key': 'NETTOYAGE', 'name': 'Nettoyage'},
        ],
        'serviceName': 'Nettoyage',
        'scheduledAt': '2026-09-01T09:00:00.000Z',
        'scheduledDate': '01 sept. 2026',
        'scheduledTime': '09:00',
      });

      expect(reservation.status, ReservationStatus.confirmed);
      expect(reservation.reservoirType, 'Bâche à eau');
      expect(reservation.scheduledDate, '01 sept. 2026');
      expect(reservation.scheduledTime, '09:00');
    });

    test('falls back to joining service names when serviceName is missing',
        () {
      final reservation = Reservation.fromJson({
        'id': 'res-3',
        'status': 'EN_RECHERCHE',
        'price': 5000,
        'createdAt': '2026-08-30T10:00:00.000Z',
        'address': 'X',
        'wilayaName': 'Oran',
        'location': 'X, Oran',
        'tankType': 'CITERNE',
        'tankOrientation': 'HORIZONTALE',
        'capacityLabel': '1500 - 5000 L',
        'services': [
          {'key': 'POMPE', 'name': 'Pompe'},
          {'key': 'TAMPON', 'name': 'Tampon'},
        ],
      });

      expect(reservation.serviceName, 'Pompe + Tampon');
    });

    test('unknown status falls back to searching', () {
      final reservation = Reservation.fromJson({
        'id': 'res-4',
        'status': 'SOMETHING_NEW',
        'price': 0,
        'createdAt': '2026-08-30T10:00:00.000Z',
        'address': 'X',
        'wilayaName': 'Oran',
        'location': 'X, Oran',
        'tankType': 'CITERNE',
        'tankOrientation': 'VERTICALE',
        'capacityLabel': '1500 - 5000 L',
        'services': [],
      });

      expect(reservation.status, ReservationStatus.searching);
    });
  });

  group('ReservationApiService.getReservations', () {
    test('sends authenticated GET to /reservations and parses a list',
        () async {
      late http.Request capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'reservations': [
              {
                'id': 'res-1',
                'status': 'EN_RECHERCHE',
                'price': 7500,
                'createdAt': '2026-08-30T10:00:00.000Z',
                'address': 'A',
                'wilayaName': 'Alger',
                'location': 'A, Alger',
                'tankType': 'CITERNE',
                'tankOrientation': 'VERTICALE',
                'capacityLabel': '1500 - 5000 L',
                'services': [
                  {'key': 'NETTOYAGE', 'name': 'Nettoyage'},
                ],
                'serviceName': 'Nettoyage',
              },
              {
                'id': 'res-2',
                'status': 'CONFIRMEE',
                'price': 12000,
                'createdAt': '2026-08-29T10:00:00.000Z',
                'address': 'B',
                'wilayaName': 'Alger',
                'location': 'B, Alger',
                'tankType': 'BACHE_A_EAU',
                'tankOrientation': null,
                'capacityLabel': '2000',
                'services': [
                  {'key': 'NETTOYAGE', 'name': 'Nettoyage'},
                ],
                'serviceName': 'Nettoyage',
                'scheduledAt': '2026-09-01T09:00:00.000Z',
                'scheduledDate': '01 sept. 2026',
                'scheduledTime': '09:00',
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      final reservations = await service.getReservations(
        accessToken: 'my-access-token',
      );

      expect(reservations, hasLength(2));
      expect(reservations[0].id, 'res-1');
      expect(reservations[0].status, ReservationStatus.searching);
      expect(reservations[1].status, ReservationStatus.confirmed);
      expect(reservations[1].scheduledDate, '01 sept. 2026');

      expect(capturedRequest.method, 'GET');
      expect(capturedRequest.url.path, '/reservations');
      expect(capturedRequest.headers['Authorization'], 'Bearer my-access-token');
    });

    test('returns an empty list when the response contains no reservations',
        () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'ok', 'reservations': []}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      final reservations = await service.getReservations(
        accessToken: 'token',
      );

      expect(reservations, isEmpty);
    });

    test('throws ReservationApiException with 401 on session expiration',
        () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'error', 'message': 'Authentication required'}),
          401,
          headers: {'content-type': 'application/json'},
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      await expectLater(
        service.getReservations(accessToken: 'expired'),
        throwsA(
          isA<ReservationApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having(
                (e) => e.message,
                'message',
                'Authentication required',
              ),
        ),
      );
    });

    test('throws on non-200 with a generic message when body is not JSON',
        () async {
      final client = MockClient((request) async {
        return http.Response('Internal Server Error', 500);
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      await expectLater(
        service.getReservations(accessToken: 'token'),
        throwsA(isA<ReservationApiException>()),
      );
    });

    test('throws on a 200 with a malformed payload (no reservations array)',
        () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'ok'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      await expectLater(
        service.getReservations(accessToken: 'token'),
        throwsA(isA<ReservationApiException>()),
      );
    });
  });

  group('ReservationApiService.getReservationById', () {
    test('sends authenticated GET to /reservations/:id and parses the detail',
        () async {
      late http.Request capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'reservation': {
              'id': 'res-1',
              'status': 'CONFIRMEE',
              'price': 12000,
              'createdAt': '2026-08-25T08:30:00.000Z',
              'createdAtLabel': '25 août 2026',
              'address': 'Hydra',
              'wilayaName': 'Alger',
              'location': 'Hydra, Alger',
              'tankType': 'BACHE_A_EAU',
              'tankOrientation': null,
              'capacityLabel': '2000',
              'additionalInfo': 'Sous-sol',
              'photoCount': 3,
              'services': [
                {'key': 'NETTOYAGE', 'name': 'Nettoyage'},
              ],
              'serviceName': 'Nettoyage',
              'scheduledAt': '2026-09-01T09:00:00.000Z',
              'scheduledDate': '01 sept. 2026',
              'scheduledTime': '09:00',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      final detail = await service.getReservationById(
        id: 'res-1',
        accessToken: 'my-access-token',
      );

      expect(detail.id, 'res-1');
      expect(detail.status, ReservationStatus.confirmed);
      expect(detail.price, 12000);
      expect(detail.createdAtLabel, '25 août 2026');
      expect(detail.tankType, 'Bâche à eau');
      expect(detail.capacity, '2000');
      expect(detail.address, 'Hydra, Alger');
      expect(detail.addressLine2, 'Alger');
      expect(detail.services, ['Nettoyage']);
      expect(detail.photoCount, 3);
      expect(detail.additionalInfo, 'Sous-sol');
      expect(detail.scheduledDate, '01 sept. 2026');
      expect(detail.scheduledTime, '09:00');

      expect(capturedRequest.method, 'GET');
      expect(capturedRequest.url.path, '/reservations/res-1');
      expect(
        capturedRequest.headers['Authorization'],
        'Bearer my-access-token',
      );
    });

    test('throws ReservationApiException with 404 and the server message',
        () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'error', 'message': 'Reservation not found'}),
          404,
          headers: {'content-type': 'application/json'},
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      await expectLater(
        service.getReservationById(id: 'missing', accessToken: 'token'),
        throwsA(
          isA<ReservationApiException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having((e) => e.message, 'message', 'Reservation not found'),
        ),
      );
    });

    test('throws on a 200 with a malformed payload (no reservation object)',
        () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'ok'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      await expectLater(
        service.getReservationById(id: 'res-1', accessToken: 'token'),
        throwsA(isA<ReservationApiException>()),
      );
    });
  });

  group('ReservationApiService.cancelReservation', () {
    test('sends authenticated POST to /reservations/:id/cancel with the reason',
        () async {
      late http.Request capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'reservation': {
              'id': 'res-1',
              'status': 'ANNULEE',
              'cancelReason': 'Je me suis trompé',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      final cancelled = await service.cancelReservation(
        id: 'res-1',
        reason: 'Je me suis trompé',
        accessToken: 'my-access-token',
      );

      expect(cancelled.id, 'res-1');
      expect(cancelled.status, 'ANNULEE');
      expect(cancelled.cancelReason, 'Je me suis trompé');

      expect(capturedRequest.method, 'POST');
      expect(capturedRequest.url.path, '/reservations/res-1/cancel');
      expect(
        capturedRequest.headers['Authorization'],
        'Bearer my-access-token',
      );
      expect(capturedRequest.headers['Content-Type'], contains('application/json'));
      expect(jsonDecode(capturedRequest.body), {
        'reason': 'Je me suis trompé',
      });
    });

    test('parses a null cancelReason from the server response', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'reservation': {'id': 'res-1', 'status': 'ANNULEE'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      final cancelled = await service.cancelReservation(
        id: 'res-1',
        reason: 'ok',
        accessToken: 'token',
      );

      expect(cancelled.cancelReason, isNull);
    });

    test('throws ReservationApiException with 409 and the server message',
        () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'error',
            'message': 'Reservation cannot be cancelled in its current status',
          }),
          409,
          headers: {'content-type': 'application/json'},
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      await expectLater(
        service.cancelReservation(id: 'res-1', reason: 'late', accessToken: 't'),
        throwsA(
          isA<ReservationApiException>()
              .having((e) => e.statusCode, 'statusCode', 409)
              .having(
                (e) => e.message,
                'message',
                'Reservation cannot be cancelled in its current status',
              ),
        ),
      );
    });

    test('throws ReservationApiException with 404 for another client\'s reservation',
        () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'error', 'message': 'Reservation not found'}),
          404,
          headers: {'content-type': 'application/json'},
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      await expectLater(
        service.cancelReservation(id: 'res-1', reason: 'x', accessToken: 't'),
        throwsA(
          isA<ReservationApiException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having((e) => e.message, 'message', 'Reservation not found'),
        ),
      );
    });

    test('throws ReservationApiException with 400 for an invalid reason',
        () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'error', 'message': 'Invalid request'}),
          400,
          headers: {'content-type': 'application/json'},
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      await expectLater(
        service.cancelReservation(id: 'res-1', reason: 'x', accessToken: 't'),
        throwsA(
          isA<ReservationApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.message, 'message', 'Invalid request'),
        ),
      );
    });

    test('throws a generic exception on transport failure', () async {
      final client = MockClient((request) async {
        throw Exception('network down');
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      await expectLater(
        service.cancelReservation(id: 'res-1', reason: 'x', accessToken: 't'),
        throwsA(isNot(isA<ReservationApiException>())),
      );
    });

    test('fetchReservationPhotoBytes GETs the owner-protected photo '
        'endpoint with the Bearer token', () async {
      late http.Request capturedRequest;
      final bytes = Uint8List.fromList([1, 2, 3, 4]);
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response.bytes(bytes, 200);
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      final result = await service.fetchReservationPhotoBytes(
        reservationId: 'res-1',
        photoId: 'photo-1',
        accessToken: 'token-1',
      );

      expect(capturedRequest.method, 'GET');
      expect(
        capturedRequest.url.path,
        '/reservations/res-1/photos/photo-1',
      );
      expect(capturedRequest.headers['Authorization'], 'Bearer token-1');
      expect(result, bytes);
    });

    test('fetchReservationPhotoBytes throws on a non-200 response', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'status': 'error', 'message': 'Photo not found'}),
          404,
        );
      });
      final service =
          ReservationApiService(client: client, baseUrl: 'http://localhost');

      await expectLater(
        service.fetchReservationPhotoBytes(
          reservationId: 'res-1',
          photoId: 'photo-1',
          accessToken: 'token-1',
        ),
        throwsA(
          isA<ReservationApiException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having((e) => e.message, 'message', 'Photo not found'),
        ),
      );
    });
  });
}