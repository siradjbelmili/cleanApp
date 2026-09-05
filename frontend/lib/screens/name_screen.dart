import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../services/auth_api_service.dart';
import '../services/token_storage.dart';
import 'home/home_screen.dart';

class NameScreen extends StatefulWidget {
  final String phoneNumber;
  final String? registrationProof;

  const NameScreen({
    super.key,
    this.phoneNumber = '',
    this.registrationProof,
  });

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

  Future<void> _onContinue() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    if (widget.registrationProof != null) {
      try {
        final tokens = await AuthApiService().register(
          registrationProof: widget.registrationProof!,
          fullName: name,
        );

        await SecureTokenStorage().saveTokens(tokens, fullName: name);

        if (!mounted) return;

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => HomeScreen(
              userName: name,
              accessToken: tokens.accessToken,
            ),
          ),
        );
        return;
      } catch (_) {
        if (!mounted) return;
        setState(() {});
        return;
      }
    }

    await SecureTokenStorage().saveFullName(name);

    final storedTokens = await SecureTokenStorage().readTokens();

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => HomeScreen(
          userName: name,
          accessToken: storedTokens?.accessToken ?? '',
        ),
      ),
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
