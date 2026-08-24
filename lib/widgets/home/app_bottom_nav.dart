import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

class _NavItemData {
  final IconData icon;
  final String label;

  const _NavItemData({required this.icon, required this.label});
}

/// Bottom tab bar with Accueil / Réservations / Profil, matching the
/// Figma nav (icons swapped for Material equivalents — see note in
/// home_screen.dart if you'd like the exact Figma icon set instead).
class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;

  const AppBottomNav({super.key, this.currentIndex = 0, this.onTap});

  // Was a static const list — moved into a method because the labels now
  // come from AppLocalizations, which needs a BuildContext to resolve
  // the current language.
  List<_NavItemData> _items(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return [
      _NavItemData(icon: Icons.home_rounded, label: l10n.navHome),
      _NavItemData(
        icon: Icons.calendar_today_outlined,
        label: l10n.navReservations,
      ),
      _NavItemData(icon: Icons.person_outline_rounded, label: l10n.navProfile),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final items = _items(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(items.length, (index) {
              final item = items[index];
              final isActive = index == currentIndex;
              return _NavButton(
                item: item,
                isActive: isActive,
                onTap: () => onTap?.call(index),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final _NavItemData item;
  final bool isActive;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.primaryDark : AppColors.textMuted;
    final style = isActive
        ? AppTextStyles.navLabelActive
        : AppTextStyles.navLabelInactive;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(item.icon, size: 20, color: color),
            const SizedBox(height: 3),
            Text(item.label, style: style),
            const SizedBox(height: 3),
            if (isActive)
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.primaryDark,
                  shape: BoxShape.circle,
                ),
              )
            else
              const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}