import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Blue header bar with a circular back button and a title.
///
/// Figma reuses this exact header component on both the Reservation form
/// and the Récapitulatif (summary) screen, so it's built as its own
/// reusable widget rather than duplicated inline.
class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onBackTap;
  final Widget? trailing;

  const AppHeader({
    super.key,
    required this.title,
    this.onBackTap,
    this.trailing,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            Material(
              color: AppColors.heroOverlay,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onBackTap ?? () => Navigator.of(context).maybePop(),
                customBorder: const CircleBorder(),
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: AppColors.onPrimary,
                    size: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.screenHeaderTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}
