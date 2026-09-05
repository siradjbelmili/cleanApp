import 'dart:io';

import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Dashed-border upload area for reservation photos.
///
/// When [photos] is empty, shows the "add" affordance. Otherwise shows a
/// horizontal row of thumbnails with a remove (×) button on each and a
/// small "add another" tile at the end. Tapping the add tile or the empty
/// state invokes [onAddPhotos]; tapping × invokes [onRemovePhoto] with
/// the index in [photos].
class PhotoUploadBox extends StatelessWidget {
  /// Currently selected local photo files.
  final List<File> photos;

  /// Maximum number of photos the user can attach. The add tile is hidden
  /// once this limit is reached.
  final int maxPhotos;

  /// Invoked when the user wants to add new photos.
  final VoidCallback? onAddPhotos;

  /// Invoked when the user wants to remove the photo at [index].
  final void Function(int index)? onRemovePhoto;

  const PhotoUploadBox({
    super.key,
    this.photos = const [],
    this.maxPhotos = 5,
    this.onAddPhotos,
    this.onRemovePhoto,
  }) : assert(maxPhotos >= 1);

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) {
      return _emptyState(context);
    }
    return _thumbnailsState(context);
  }

  Widget _emptyState(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return GestureDetector(
      onTap: onAddPhotos,
      child: DottedBorderBox(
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
              Text(l10n.addPhotos, style: AppTextStyles.uploadTitle),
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
                  Text(l10n.photosMaxHint, style: AppTextStyles.uploadHint),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumbnailsState(BuildContext context) {
    final canAdd = photos.length < maxPhotos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 110,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: photos.length + (canAdd ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, index) {
              if (canAdd && index == photos.length) {
                return _AddMoreTile(onTap: onAddPhotos);
              }
              return _PhotoTile(
                file: photos[index],
                onRemove: onRemovePhoto == null
                    ? null
                    : () => onRemovePhoto!(index),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget {
  final File file;
  final VoidCallback? onRemove;

  const _PhotoTile({required this.file, this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 110,
          height: 110,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            color: AppColors.surfaceMuted,
            border: Border.all(color: AppColors.border, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.file(file, fit: BoxFit.cover),
        ),
        if (onRemove != null)
          Positioned(
            top: -6,
            right: -6,
            child: Material(
              color: AppColors.statusCancelled,
              shape: const CircleBorder(),
              elevation: 2,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onRemove,
                child: const SizedBox(
                  width: 24,
                  height: 24,
                  child: Icon(Icons.close, color: Colors.white, size: 16),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _AddMoreTile extends StatelessWidget {
  final VoidCallback? onTap;

  const _AddMoreTile({this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: DottedBorderBox(
        child: Container(
          width: 110,
          height: 110,
          alignment: Alignment.center,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primaryBg,
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                ),
                child: const Icon(
                  Icons.add_a_photo_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Ajouter',
                style: AppTextStyles.uploadHint.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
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

  const DottedBorderBox({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Container(color: AppColors.surface, child: child),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(AppRadii.lg);
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      radius,
    );

    final paint = Paint()
      ..color = AppColors.borderMedium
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
