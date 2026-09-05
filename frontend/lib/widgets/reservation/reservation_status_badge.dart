import 'package:flutter/material.dart';

import '../../models/reservation.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Colored status badge (dot + label) used on reservation cards.
///
/// The label text itself is passed in already-localized; this widget only
/// handles the color + layout so it stays reusable across screens.
class ReservationStatusBadge extends StatelessWidget {
  final ReservationStatus status;
  final String label;

  const ReservationStatusBadge({
    super.key,
    required this.status,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: status.background,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: status.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.badgeText.copyWith(color: status.color),
          ),
        ],
      ),
    );
  }
}
