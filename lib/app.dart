import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart';
import 'screens/home/home_screen.dart';
import 'theme/app_theme.dart';

/// Root widget for the TempClean app.
class TempCleanApp extends StatelessWidget {
  const TempCleanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TempClean',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,

      // ---- Localization setup ------------------------------------------
      // French is forced as the active language for now — nothing visual
      // changes yet. Arabic and English are already registered as
      // supported locales below, so turning them on later is just a
      // matter of removing (or changing) the `locale:` line — no other
      // setup work needed. Arabic automatically renders right-to-left
      // once it's selected; Flutter derives text direction from the
      // locale via GlobalWidgetsLocalizations, so no manual RTL code is
      // required here.
      locale: const Locale('fr'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      home: const HomeScreen(),
    );
  }
}