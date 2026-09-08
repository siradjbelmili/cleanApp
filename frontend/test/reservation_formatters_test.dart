import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:start/l10n/app_localizations.dart';
import 'package:start/models/reservation.dart';
import 'package:start/models/reservation_detail.dart';
import 'package:start/utils/reservation_formatters.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppLocalizations fr;

  setUpAll(() {
    fr = lookupAppLocalizations(const Locale('fr'));
  });

  Reservation reservation({
    ReservationStatus status = ReservationStatus.searching,
    List<String> services = const [],
    String? scheduledDate,
    String? scheduledTime,
    String? completedDate,
  }) {
    return Reservation(
      id: 'r1',
      status: status,
      serviceName: services.isEmpty ? 'Nettoyage et désinfection' : services.join(' + '),
      services: services,
      reservoirType: 'Citerne',
      capacity: '5000 L',
      location: 'Alger, Hydra',
      scheduledDate: scheduledDate,
      scheduledTime: scheduledTime,
      completedDate: completedDate,
    );
  }

  group('Reservation.serviceSummary', () {
    test('shows the primary service alone when only one is selected', () {
      final r = reservation(services: const ['Nettoyage et désinfection']);
      expect(r.serviceSummary, 'Nettoyage et désinfection');
    });

    test('appends +1 when a second service is selected', () {
      final r = reservation(services: const [
        'Nettoyage et désinfection',
        'Installation d\'un filtre',
      ]);
      expect(r.serviceSummary, 'Nettoyage et désinfection  +1');
    });

    test('appends +2 when three services are selected', () {
      final r = reservation(services: const [
        'Nettoyage et désinfection',
        'Installation d\'un filtre',
        'Maintenance de la pompe',
      ]);
      expect(r.serviceSummary, 'Nettoyage et désinfection  +2');
    });

    test('falls back to serviceName when the service list is empty', () {
      final r = reservation();
      expect(r.serviceSummary, 'Nettoyage et désinfection');
    });
  });

  group('reservationDateInfo', () {
    test('EN RECHERCHE carries no date', () {
      final info = reservationDateInfo(fr, reservation());
      expect(info.label, isNull);
      expect(info.date, isNull);
      expect(info.time, isNull);
    });

    test('CONFIRMEE renders "Prévu le {date} à {time}"', () {
      final r = reservation(
        status: ReservationStatus.confirmed,
        scheduledDate: '12 sept. 2026',
        scheduledTime: '10:00',
      );
      final info = reservationDateInfo(fr, r);
      expect(info.label, isNull);
      expect(info.date, 'Prévu le 12 sept. 2026 à 10:00');
      expect(info.time, isNull);
    });

    test('CONFIRMEE without a scheduled date still renders nothing', () {
      final r = reservation(status: ReservationStatus.confirmed);
      final info = reservationDateInfo(fr, r);
      expect(info.label, isNull);
      expect(info.date, isNull);
    });

    test('TERMINEE shows completion date only, no time and no "Prévu le"', () {
      final r = reservation(
        status: ReservationStatus.completed,
        completedDate: '15 juil. 2026',
      );
      final info = reservationDateInfo(fr, r);
      expect(info.label, 'Nettoyé le');
      expect(info.date, '15 juil. 2026');
      expect(info.time, isNull);
    });

    test('TERMINEE with no completion timestamp renders no date', () {
      // Older/legacy TERMINEE rows without a recorded completion keep
      // rendering no date rather than inventing one.
      final r = reservation(status: ReservationStatus.completed);
      final info = reservationDateInfo(fr, r);
      expect(info.label, 'Nettoyé le');
      expect(info.date, isNull);
      expect(info.time, isNull);
    });

    test('ANNULEE carries no date', () {
      final info = reservationDateInfo(
        fr,
        reservation(status: ReservationStatus.cancelled),
      );
      expect(info.label, isNull);
      expect(info.date, isNull);
      expect(info.time, isNull);
    });
  });

  group('reservationStatusLabel', () {
    test('maps every status to its localized label', () {
      expect(reservationStatusLabel(fr, ReservationStatus.searching), 'En recherche');
      expect(reservationStatusLabel(fr, ReservationStatus.confirmed), 'Confirmée');
      expect(reservationStatusLabel(fr, ReservationStatus.completed), 'Terminée');
      expect(reservationStatusLabel(fr, ReservationStatus.cancelled), 'Annulée');
    });
  });

  group('reservationCardTitle', () {
    test('uses the canonical localized name for the primary service', () {
      final r = Reservation(
        id: 'r1',
        status: ReservationStatus.searching,
        serviceName: 'Nettoyage',
        services: const ['Nettoyage'],
        serviceKeys: const ['NETTOYAGE'],
        reservoirType: 'Citerne',
        capacity: '5000 L',
        location: 'Alger',
      );
      expect(reservationCardTitle(fr, r), 'Nettoyage et désinfection');
    });

    test('appends +N for additional services', () {
      final r = Reservation(
        id: 'r1',
        status: ReservationStatus.searching,
        serviceName: 'Nettoyage + Filtre',
        services: const ['Nettoyage', 'Filtre'],
        serviceKeys: const ['NETTOYAGE', 'FILTRE'],
        reservoirType: 'Citerne',
        capacity: '5000 L',
        location: 'Alger',
      );
      expect(
        reservationCardTitle(fr, r),
        'Nettoyage et désinfection  +1',
      );
    });

    test('falls back to the stored name for an unknown key', () {
      final r = Reservation(
        id: 'r1',
        status: ReservationStatus.searching,
        serviceName: 'Nettoyage',
        services: const ['Nettoyage'],
        serviceKeys: const ['LEGACY_KEY'],
        reservoirType: 'Citerne',
        capacity: '5000 L',
        location: 'Alger',
      );
      expect(reservationCardTitle(fr, r), 'Nettoyage');
    });

    test('never shows a raw tank-type code as the main title', () {
      final r = Reservation(
        id: 'r1',
        status: ReservationStatus.searching,
        serviceName: 'CITERNE',
        services: const [],
        reservoirType: 'Citerne',
        capacity: '5000 L',
        location: 'Alger',
      );
      expect(reservationCardTitle(fr, r), 'Citerne');
    });
  });

  group('reservationDetailServiceLabels', () {
    test('maps detail services to canonical localized names', () {
      final detail = ReservationDetail(
        id: 'd1',
        status: ReservationStatus.searching,
        services: const ['Nettoyage', 'Filtre'],
        serviceKeys: const ['NETTOYAGE', 'FILTRE'],
        tankType: 'Citerne',
        capacity: '5000 L',
        address: 'Alger',
      );
      expect(reservationDetailServiceLabels(fr, detail), [
        'Nettoyage et désinfection',
        "Installation d'un filtre",
      ]);
    });
  });
}