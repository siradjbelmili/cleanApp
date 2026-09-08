import 'package:flutter_test/flutter_test.dart';
import 'package:start/models/reservation_options.dart';
import 'package:start/models/reservation_pricing.dart';

void main() {
  group('ReservationPricing', () {
    test('calculates the cleaning price for a standard citerne capacity', () {
      final total = ReservationPricing.calculateTotal(
        tankType: TankType.citerne,
        capacity: '500 - 1 000 L',
        selectedServices: {ServiceKind.nettoyage},
      );

      expect(total, 4500);
    });

    test('adds filter and pump pricing when those services are selected', () {
      final total = ReservationPricing.calculateTotal(
        tankType: TankType.citerne,
        capacity: '1 500 - 5 000 L',
        selectedServices: {
          ServiceKind.nettoyage,
          ServiceKind.installationFiltre,
          ServiceKind.maintenancePompe,
        },
        selectedFilterType: FilterType.simple,
      );

      expect(total, 7500 + 2500 + 3500);
    });

    test('calculates painting price from length, width, and height', () {
      final total = ReservationPricing.calculateTotal(
        tankType: TankType.citerne,
        capacity: '500 - 1 000 L',
        selectedServices: {ServiceKind.peinture},
        paintLength: '2',
        paintWidth: '3',
        paintHeight: '4',
      );

      // Mirrors the server-authoritative formula (backend
      // pricing.ts): totalSurface = 2 * (length + width + height),
      // then × the painting unit rate (1850). For 2/3/4 that is
      // 2*(2+3+4)=18 -> 18 * 1850.
      expect(total, 1850 * 18);
    });
  });
}
