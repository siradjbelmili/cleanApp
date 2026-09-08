import 'package:flutter_test/flutter_test.dart';
import 'package:start/models/reservation.dart';
import 'package:start/models/reservation_detail.dart';

void main() {
  group('Reservation.fromJson', () {
    test('parses a TERMINEE reservation with the server completion date', () {
      final r = Reservation.fromJson({
        'id': 'res-1',
        'status': 'TERMINEE',
        'serviceName': 'Nettoyage et désinfection',
        'services': [
          {'key': 'NETTOYAGE', 'name': 'Nettoyage et désinfection'},
        ],
        'tankType': 'CITERNE',
        'capacityLabel': '1500 - 5000 L',
        'location': 'Alger, Hydra',
        'completedAt': '2026-09-05T14:30:00.000Z',
        'completedDate': '05 sept. 2026',
      });

      expect(r.status, ReservationStatus.completed);
      expect(r.completedDate, '05 sept. 2026');
      expect(r.scheduledDate, isNull);
      expect(r.scheduledTime, isNull);
    });

    test('leaves completedDate null when the backend does not send it', () {
      final r = Reservation.fromJson({
        'id': 'res-2',
        'status': 'EN_RECHERCHE',
        'serviceName': 'Nettoyage',
        'services': [
          {'key': 'NETTOYAGE', 'name': 'Nettoyage'},
        ],
        'tankType': 'CITERNE',
        'capacityLabel': '1500 - 5000 L',
        'location': 'Oran',
      });

      expect(r.status, ReservationStatus.searching);
      expect(r.completedDate, isNull);
    });

    test('keeps scheduledDate/scheduledTime for CONFIRMEE and no completedDate', () {
      final r = Reservation.fromJson({
        'id': 'res-3',
        'status': 'CONFIRMEE',
        'serviceName': 'Nettoyage',
        'services': [
          {'key': 'NETTOYAGE', 'name': 'Nettoyage'},
        ],
        'tankType': 'CITERNE',
        'capacityLabel': '1500 - 5000 L',
        'location': 'Constantine',
        'scheduledAt': '2026-09-12T10:00:00.000Z',
        'scheduledDate': '12 sept. 2026',
        'scheduledTime': '10:00',
      });

      expect(r.status, ReservationStatus.confirmed);
      expect(r.scheduledDate, '12 sept. 2026');
      expect(r.scheduledTime, '10:00');
      expect(r.completedDate, isNull);
    });

    test('builds the +N service summary from the individual services list', () {
      final r = Reservation.fromJson({
        'id': 'res-4',
        'status': 'CONFIRMEE',
        'serviceName': 'A + B + C',
        'services': [
          {'key': 'NETTOYAGE', 'name': 'Nettoyage'},
          {'key': 'FILTRE', 'name': 'Filtre'},
          {'key': 'POMPE', 'name': 'Pompe'},
        ],
        'tankType': 'CITERNE',
        'capacityLabel': '1500 - 5000 L',
        'location': 'Blida',
      });

      expect(r.serviceSummary, 'Nettoyage  +2');
    });

    test('keeps the backend service keys alongside the names', () {
      final r = Reservation.fromJson({
        'id': 'res-5',
        'status': 'CONFIRMEE',
        'serviceName': 'Nettoyage + Filtre',
        'services': [
          {'key': 'NETTOYAGE', 'name': 'Nettoyage'},
          {'key': 'FILTRE', 'name': 'Filtre'},
        ],
        'tankType': 'CITERNE',
        'capacityLabel': '1500 - 5000 L',
        'location': 'Alger',
      });

      expect(r.serviceKeys, ['NETTOYAGE', 'FILTRE']);
      expect(r.services, ['Nettoyage', 'Filtre']);
    });
  });

  group('ReservationDetail.fromJson', () {
    test('parses photoIds and service keys from the detail payload', () {
      final d = ReservationDetail.fromJson({
        'id': 'det-1',
        'status': 'EN_RECHERCHE',
        'price': 7500,
        'createdAtLabel': '30 août 2026',
        'tankType': 'CITERNE',
        'capacityLabel': '1500 - 5000 L',
        'address': 'Rue A',
        'location': 'Rue A, Alger',
        'services': [
          {'key': 'NETTOYAGE', 'name': 'Nettoyage'},
          {'key': 'FILTRE', 'name': 'Filtre'},
        ],
        'serviceName': 'Nettoyage + Filtre',
        'photoCount': 2,
        'photoIds': ['photo-uuid-1', 'photo-uuid-2'],
      });

      expect(d.services, ['Nettoyage', 'Filtre']);
      expect(d.serviceKeys, ['NETTOYAGE', 'FILTRE']);
      expect(d.photoIds, ['photo-uuid-1', 'photo-uuid-2']);
      expect(d.photoCount, 2);
    });

    test('tolerates a detail payload without photo ids', () {
      final d = ReservationDetail.fromJson({
        'id': 'det-2',
        'status': 'EN_RECHERCHE',
        'price': 7500,
        'tankType': 'BACHE_A_EAU',
        'capacityLabel': '1000 L',
        'address': 'Rue B',
        'location': 'Rue B',
        'services': [
          {'key': 'NETTOYAGE', 'name': 'Nettoyage'},
        ],
        'serviceName': 'Nettoyage',
        'photoCount': 0,
      });

      expect(d.photoIds, isEmpty);
      expect(d.photoCount, 0);
    });
  });
}