import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Dashed-border tap target for adding photos from the gallery.
class PhotoUploadBox extends StatelessWidget {
  final VoidCallback? onTap;
  final bool hasError;
  final int selectedCount;

  const PhotoUploadBox({
    super.key,
    this.onTap,
    this.hasError = false,
    this.selectedCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final hasSelection = selectedCount > 0;

    return GestureDetector(
      onTap: onTap,
      child: DottedBorderBox(
        hasError: hasError,
        child: Container(
          height: 170,
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primaryBg,
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                ),
                child: const Icon(
                  Icons.camera_alt_outlined,
                  size: 22,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                hasSelection
                    ? '$selectedCount ${selectedCount > 1 ? 'photos ajoutées' : 'photo ajoutée'}'
                    : l10n.addPhotos,
                style: AppTextStyles.uploadTitle,
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 13,
                    color: AppColors.textPlaceholder,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    hasSelection
                        ? 'Ajouter d’autres photos'
                        : l10n.photosMaxHint,
                    style: AppTextStyles.uploadHint,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A simple dashed-border container, since Flutter has no built-in
/// dashed border and we're avoiding a new dependency for one box.
class DottedBorderBox extends StatelessWidget {
  final Widget child;
  final bool hasError;

  const DottedBorderBox({
    super.key,
    required this.child,
    this.hasError = false,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(hasError: hasError),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Container(color: AppColors.surface, child: child),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final bool hasError;

  const _DashedBorderPainter({this.hasError = false});

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(AppRadii.lg);
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      radius,
    );

    final paint = Paint()
      ..color = hasError ? AppColors.statusCancelled : AppColors.borderMedium
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    final path = Path()..addRRect(rrect);
    const dashWidth = 6.0;
    const dashSpace = 4.0;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(distance, distance + dashWidth),
          paint,
        );
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
