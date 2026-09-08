import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_header.dart';

/// Notifications screen reached from the Home hero bell icon.
///
/// MVP: shows a localized empty state. Real push notifications / a
/// backend feed are not part of the client MVP, so there is nothing to
/// list yet.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppHeader(title: l10n.notificationsTitle),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.statusConfirmedBg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    size: 32,
                    color: AppColors.statusConfirmed,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.notificationsEmptyTitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.sectionTitle,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.notificationsEmptySubtitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.authSubtitle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}