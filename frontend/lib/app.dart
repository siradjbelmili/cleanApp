import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart';
import 'screens/splash_screen.dart';
import 'services/language_state.dart';
import 'theme/app_theme.dart';

/// Root widget for the TempClean app.
///
/// The active locale comes from [LanguageState] (a plain ValueNotifier):
/// it is seeded with French — the app's primary language — then replaced
/// at startup by the locally persisted preference and reconciled with
/// the user's backend preference when authenticated. Selecting a
/// language in the profile rebuilds MaterialApp immediately.
class TempCleanApp extends StatefulWidget {
  const TempCleanApp({super.key});

  @override
  State<TempCleanApp> createState() => _TempCleanAppState();
}

class _TempCleanAppState extends State<TempCleanApp> {
  final LanguageState _languageState = LanguageState.instance;

  @override
  void initState() {
    super.initState();
    // Apply the locally persisted language right away (offline-safe).
    // The backend reconciliation happens later in the splash flow, once
    // the session has been restored.
    _languageState.loadLocal();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _languageState,
      builder: (context, _) {
        return MaterialApp(
          title: 'TempClean',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,

          // ---- Localization setup ------------------------------------
          // The locale is driven by LanguageState. Arabic automatically
          // renders right-to-left once selected; Flutter derives text
          // direction from the locale via GlobalWidgetsLocalizations, so
          // no manual RTL code is required here.
          locale: _languageState.value.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],

          home: const SplashScreen(),
        );
      },
    );
  }
}