import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/auth_api_service.dart';
import '../../services/language_state.dart';
import '../../services/token_storage.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../welcome_screen.dart';
import '../reservation/reservation_history_screen.dart';
import '../../widgets/profile/profile_header.dart';
import '../../widgets/profile/profile_menu_item.dart';
import 'language_selection_screen.dart';
import 'personal_information_screen.dart';
import 'settings_screen.dart';

/// Profile screen ("Profil").
///
/// Shows the logged-in user's identity, a set of account menu items and a
/// logout button. The disconnect button reuses the existing backend logout
/// flow: it calls [AuthApiService.logout], clears the secure token storage,
/// then returns the user to the welcome/auth screen.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.userName,
    required this.accessToken,
  });

  final String userName;
  final String accessToken;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _phone;

  @override
  void initState() {
    super.initState();
    _loadPhone();
  }

  Future<void> _loadPhone() async {
    final phone = await SecureTokenStorage().readPhone();
    if (!mounted) return;
    setState(() => _phone = phone);
  }

  Future<void> _logout(BuildContext context) async {
    try {
      await AuthApiService().logout(widget.accessToken);
    } catch (_) {
      if (!context.mounted) return;
    }

    await SecureTokenStorage().clear();

    if (!context.mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const WelcomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ProfileHeader(userName: widget.userName, phone: _phone),
                    const SizedBox(height: AppSpacing.lg),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                      ),
                      child: Text(
                        l10n.profileAccountTitle,
                        style: AppTextStyles.formSectionLabel,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        border: Border.all(color: AppColors.border, width: 1.5),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          ProfileMenuItem(
                            icon: Icons.person_outline_rounded,
                            label: l10n.profilePersonalInfo,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      PersonalInformationScreen(
                                        accessToken: widget.accessToken,
                                      ),
                                ),
                              );
                            },
                          ),
                          ProfileMenuItem(
                            icon: Icons.language_outlined,
                            label: l10n.profileLanguage,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      LanguageSelectionScreen(
                                        languageState:
                                            LanguageState.instance,
                                        accessToken: widget.accessToken,
                                      ),
                                ),
                              );
                            },
                          ),
                          ProfileMenuItem(
                            icon: Icons.calendar_today_outlined,
                            label: l10n.profileMyReservations,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const ReservationHistoryScreen(),
                                ),
                              );
                            },
                          ),
                          ProfileMenuItem(
                            icon: Icons.settings_outlined,
                            label: l10n.profileSettings,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const SettingsScreen(),
                                ),
                              );
                            },
                          ),
                          ProfileMenuItem(
                            icon: Icons.help_outline_rounded,
                            label: l10n.profileHelp,
                            onTap: () {
                              // TODO: navigate to help screen.
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.section),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: _LogoutButton(
                label: l10n.profileLogout,
                onTap: () => _logout(context),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.profileVersion('1.0.0'), style: AppTextStyles.helperHint),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _LogoutButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: AppColors.border, width: 1.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.logout_rounded,
                size: 18,
                color: AppColors.statusCancelled,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                label,
                style: AppTextStyles.continueButtonLabel.copyWith(
                  color: AppColors.statusCancelled,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
