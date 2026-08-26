import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'home/home_screen.dart';

class NameScreen extends StatefulWidget {
  const NameScreen({super.key});

  @override
  State<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends State<NameScreen> {
  final _nameController = TextEditingController();
  bool _hasName = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _onContinue() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => HomeScreen(userName: name)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  MediaQuery.sizeOf(context).height -
                  MediaQuery.paddingOf(context).vertical,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.nameTitle, style: AppTextStyles.welcomeHeading),
                const SizedBox(height: AppSpacing.xs),
                Text(l10n.nameSubtitle, style: AppTextStyles.authSubtitle),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.cardShadow,
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.nameLabel,
                        style: AppTextStyles.inputFieldLabel,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        onChanged: (_) {
                          final hasName = _nameController.text
                              .trim()
                              .isNotEmpty;
                          if (hasName != _hasName) {
                            setState(() => _hasName = hasName);
                          }
                        },
                        onSubmitted: (_) => _onContinue(),
                        style: AppTextStyles.inputText,
                        decoration: InputDecoration(
                          hintText: l10n.namePlaceholder,
                          hintStyle: AppTextStyles.inputPlaceholder,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Material(
                        color: _hasName
                            ? AppColors.primary
                            : AppColors.disabledPrimary,
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        child: InkWell(
                          onTap: _hasName ? _onContinue : null,
                          borderRadius: BorderRadius.circular(AppRadii.lg),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                            ),
                            child: Text(
                              l10n.continueButton,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.continueButtonLabel,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
