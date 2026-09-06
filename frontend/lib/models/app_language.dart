import 'package:flutter/material.dart';

/// The app's supported UI languages, mirroring the backend's
/// `PreferredLanguage` enum (FR / EN / AR — the only values PATCH
/// /users/me accepts).
enum AppLanguage {
  french('FR', Locale('fr')),
  english('EN', Locale('en')),
  arabic('AR', Locale('ar'));

  const AppLanguage(this.apiValue, this.locale);

  /// Exact value the backend expects (uppercase ISO code).
  final String apiValue;

  /// Flutter locale used to drive MaterialApp.
  final Locale locale;

  /// Parses a backend `preferredLanguage` value ("FR" | "EN" | "AR").
  /// Returns null for anything else — invalid/missing values are never
  /// applied to the UI.
  static AppLanguage? tryParse(String? value) {
    for (final language in AppLanguage.values) {
      if (language.apiValue == value) return language;
    }
    return null;
  }
}
