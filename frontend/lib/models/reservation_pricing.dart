import '../models/reservation_options.dart';

/// Shared pricing rules for the reservation flow.
///
/// These values are intentionally mocked from the business rules received
/// from the client and are recalculated live as the user changes the form.
class ReservationPricing {
  static const int filterInstallation = 2500;
  static const int pumpMaintenance = 3500;
  static const int tamponInstallation = 4000;
  static const int paintingPerSquareMeter = 1850;

  static int calculateTotal({
    required TankType tankType,
    required String capacity,
    required Set<ServiceKind> selectedServices,
    FilterType? selectedFilterType,
    String? paintLength,
    String? paintWidth,
    String? paintHeight,
  }) {
    var total = 0;

    if (selectedServices.contains(ServiceKind.nettoyage)) {
      total += tankType == TankType.citerne
          ? _cleaningCiternePrice(capacity)
          : _cleaningBachePrice(capacity);
    }

    if (selectedServices.contains(ServiceKind.installationFiltre)) {
      total += filterInstallation;
    }

    if (selectedServices.contains(ServiceKind.maintenancePompe)) {
      total += pumpMaintenance;
    }

    if (selectedServices.contains(ServiceKind.peinture)) {
      total += _paintingPrice(
        paintLength: paintLength,
        paintWidth: paintWidth,
        paintHeight: paintHeight,
      );
    }

    if (selectedServices.contains(ServiceKind.installationTampon)) {
      total += tamponInstallation;
    }

    return total;
  }

  static int _cleaningCiternePrice(String capacity) {
    final liters = _parseLiters(capacity);

    if (liters <= 1000) return 4500;
    if (liters <= 5000) return 7500;
    return 10000;
  }

  static int _cleaningBachePrice(String capacity) {
    final liters = _parseLiters(capacity);
    final cubicMeters = liters / 1000;
    return (cubicMeters * 1600).round();
  }

  static int _paintingPrice({
    required String? paintLength,
    required String? paintWidth,
    required String? paintHeight,
  }) {
    final length = _parseDouble(paintLength);
    final width = _parseDouble(paintWidth);
    final height = _parseDouble(paintHeight);
    final totalSurface = 2 * (length + width + height);
    return (totalSurface * paintingPerSquareMeter).round();
  }

  static int _parseLiters(String value) {
    final firstRangeValue = value.split('-').first;
    final cleaned = firstRangeValue.replaceAll(RegExp(r'[^0-9]'), '').trim();
    if (cleaned.isEmpty) return 0;
    return int.tryParse(cleaned) ?? 0;
  }

  static double _parseDouble(String? value) {
    if (value == null || value.trim().isEmpty) return 0;
    final normalized = value.replaceAll(',', '.');
    return double.tryParse(normalized) ?? 0;
  }
}
