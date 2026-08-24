import 'package:flutter/material.dart';

/// The two tank types shown in the "Type de réservoir" segmented control.
enum TankType { citerne, bacheAEau }

/// The two tank orientations shown as illustrated cards.
enum TankOrientation { verticale, horizontale }

enum ServiceKind {
  nettoyage,
  installationFiltre,
  maintenancePompe,
  peinture,
  installationTampon,
}

enum FilterType { simple, double, triple }

/// A single selectable capacity option for the capacity picker.
class CapacityOption {
  final String label;

  const CapacityOption(this.label);

  static const List<CapacityOption> mockOptions = [
    CapacityOption('1 000 L'),
    CapacityOption('1 500 L'),
    CapacityOption('2 000 L'),
    CapacityOption('3 000 L'),
    CapacityOption('5 000 L'),
  ];
}

/// A single selectable service in "Prestation souhaitée".
///
/// This is mock/static data for now — a future version will likely load
/// this list (and its price) from a backend.
class ServiceOption {
  final ServiceKind kind;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isExpandable;

  const ServiceOption({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.isExpandable = false,
  });
}
