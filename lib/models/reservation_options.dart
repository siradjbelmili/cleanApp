import 'package:flutter/material.dart';

/// The two tank types shown in the "Type de réservoir" segmented control.
enum TankType { citerne, bacheAEau }

/// The two tank orientations shown as illustrated cards.
enum TankOrientation { verticale, horizontale }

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
  final String title;
  final String subtitle;
  final IconData icon;

  const ServiceOption({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  static const List<ServiceOption> mockOptions = [
    ServiceOption(
      title: 'Nettoyage et désinfection',
      subtitle: 'Nettoyage complet du réservoir',
      icon: Icons.auto_awesome_outlined,
    ),
    ServiceOption(
      title: "Installation d'un filtre",
      subtitle: "Pose et raccordement d'un filtre à eau",
      icon: Icons.filter_alt_outlined,
    ),
    ServiceOption(
      title: 'Maintenance de la pompe',
      subtitle: 'Vérification et entretien du système de pompage.',
      icon: Icons.build_outlined,
    ),
  ];
}
