import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/app_language.dart';
import '../../services/language_preference_service.dart';
import '../../services/language_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Language selection screen ("Langue").
///
/// Lets the user pick between Français, English and العربية. Selecting a
/// language updates the UI immediately (the app rebuilds with the new
/// locale, including RTL for Arabic), persists the choice locally and
/// syncs it to the backend. Backend/offline failures never revert the
/// UI; a 401 surfaces the existing session-expired message.
class LanguageSelectionScreen extends StatefulWidget {
  const LanguageSelectionScreen({
    super.key,
    required this.languageState,
    this.accessToken,
  });

  final LanguageState languageState;

  /// Access token of the authenticated user, when logged in. Used to
  /// sync the choice to PATCH /users/me; when null the choice is only
  /// persisted locally.
  final String? accessToken;

  @override
  State<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  bool _isSyncing = false;

  AppLanguage get _current => widget.languageState.value;

  Future<void> _selectLanguage(AppLanguage language) async {
    if (language == _current || _isSyncing) return;

    setState(() => _isSyncing = true);

    // Updates the UI immediately (ValueNotifier) and persists locally;
    // never throws regardless of connectivity.
    final status = await widget.languageState.changeLanguage(language);

    if (!mounted) return;

    if (status == LanguageSyncStatus.unauthorized) {
      // Existing session-expired handling: the local choice is kept,
      // the user is informed the sync will happen after re-login.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.profileSessionExpired),
          backgroundColor: AppColors.statusCancelled,
          duration: const Duration(seconds: 2),
        ),
      );
    }

    setState(() => _isSyncing = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(l10n.profileLanguage),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ValueListenableBuilder<AppLanguage>(
        valueListenable: widget.languageState,
        builder: (context, current, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.languagePickerTitle,
                  style: AppTextStyles.formSectionLabel,
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    border: Border.all(color: AppColors.border, width: 1.5),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final language in AppLanguage.values)
                        _LanguageOptionTile(
                          language: language,
                          selected: language == current,
                          enabled: !_isSyncing,
                          onTap: () => _selectLanguage(language),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.languagePickerHint,
                  style: AppTextStyles.helperHint,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _LanguageOptionTile extends StatelessWidget {
  const _LanguageOptionTile({
    required this.language,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final AppLanguage language;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  /// Native endonym for each language, so users can always find their
  /// language even when the UI is currently in one they can't read.
  String get _nativeName => switch (language) {
        AppLanguage.french => 'Français',
        AppLanguage.english => 'English',
        AppLanguage.arabic => 'العربية',
      };

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppColors.border, width: 1),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _nativeName,
                  style: selected
                      ? AppTextStyles.supportTitle.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        )
                      : AppTextStyles.supportTitle,
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: AppColors.primary,
                )
              else
                Icon(
                  Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: AppColors.textPlaceholder,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
