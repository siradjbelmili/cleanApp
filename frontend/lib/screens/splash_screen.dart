import 'dart:async';
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../services/auth_api_service.dart';
import '../services/auth_state.dart';
import '../services/language_state.dart';
import '../services/token_storage.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/auth/app_logo_badge.dart';
import 'welcome_screen.dart';
import 'home/home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _restoreOrContinue();
  }

  Future<void> _restoreOrContinue() async {
    // Overall timeout for splash initialization (10 seconds).
    // This ensures the app never hangs permanently on splash due to
    // network issues (wrong API URL, unreachable backend, etc.).
    await _runWithTimeout(_doRestoreOrContinue, const Duration(seconds: 10));
  }

  Future<void> _runWithTimeout(Future<void> Function() action, Duration timeout) async {
    try {
      await action().timeout(timeout);
    } on TimeoutException {
      _logDevelopment('Splash initialization timed out after ${timeout.inSeconds}s');
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const WelcomeScreen()),
        );
      }
    } catch (e) {
      _logDevelopment('Splash initialization failed: $e');
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const WelcomeScreen()),
        );
      }
    }
  }

  void _logDevelopment(String message) {
    if (const bool.fromEnvironment('dart.vm.product') == false) {
      debugPrint('[SplashScreen] $message');
    }
  }

  Future<void> _doRestoreOrContinue() async {
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    final authState = AuthState(
      tokenStorage: SecureTokenStorage(),
      apiService: AuthApiService(),
    );

    final session = await authState.restoreSession();

    // Reconcile the locally persisted language with the authenticated
    // user's backend preference (GET /users/me preferredLanguage). The
    // local choice wins on conflict or when the backend is unreachable.
    // Safe to run unauthenticated — it then just returns the local value.
    final languageState = LanguageState.instance;
    await languageState.loadLocal();
    await languageState.reconcileOnStartup();

    if (!mounted) return;

    if (session != null && session.fullName != null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => HomeScreen(
            userName: session.fullName!,
            accessToken: session.tokens.accessToken,
          ),
        ),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const WelcomeScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppLogoBadge(size: 96),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.appDisplayName, style: AppTextStyles.appLogoTitle),
          ],
        ),
      ),
    );
  }
}
