import 'package:flutter/material.dart';

/// Central color system for the app.
///
/// These are the ONLY raw hex values that should exist in the codebase.
/// Every widget should reference a constant from this file (or a
/// `.withOpacity()` derivative of one) instead of hardcoding colors.
class AppColors {
  AppColors._(); // prevents instantiation



/// Central color system for the app.
///
/// These are the ONLY raw hex values that should exist in the codebase.
/// Every widget should reference a constant from this file (or a
/// `.withOpacity()` derivative of one) instead of hardcoding colors.


  // ---- Core palette -------------------------------------------------
  static const Color primary = Color(0xFF2563EB); // Primary Blue
  static const Color primaryDark = Color(0xFF1D4ED8); // Primary Blue Dark
  static const Color background = Color(0xFFF8FAFC); // Page background
  static const Color surface = Color(0xFFFFFFFF); // Card / Surface
  static const Color textPrimary = Color(0xFF0F172A); // Text Primary
  static const Color textSecondary = Color(0xFF64748B); // Text Secondary
  static const Color border = Color(0xFFE2E8F0); // Border / Divider

  // Status colors
  static const Color statusSearching = Color(0xFFF59E0B); // En recherche
  static const Color statusConfirmed = Color(0xFF10B981); // Confirmé
  static const Color infoAccent = Color(0xFF0EA5E9); // Info / Accent
  static const Color statusCancelled = Color(0xFFEF4444); // Annulé
  static const Color statusCompleted = Color(0xFF8B5CF6); // Terminé

  // ---- Semantic aliases ----------------------------------------------
  static const Color white = Colors.white;
  static const Color black = Colors.black;
  // Not part of the provided palette board — kept only for the inactive
  // bottom-nav icon/label, which needs a neutral gray between border and
  // textSecondary. Derived by dimming textSecondary rather than a new hex.
  static Color textMuted = textSecondary.withOpacity(0.62);

  // ---- Opacity-derived helpers (all built from the palette above) ----
  static Color statusSearchingBg = statusSearching.withOpacity(0.14);
  static Color statusConfirmedBg = statusConfirmed.withOpacity(0.12);
  static Color infoAccentBg = infoAccent.withOpacity(0.12);
  static Color primaryBg = primary.withOpacity(0.08);
  static Color primaryDarkBg = primaryDark.withOpacity(0.10);

  static Color onPrimary = white; // text/icons on the blue hero
  static Color onPrimaryMuted = white.withOpacity(0.85);
  static Color heroOverlay = white.withOpacity(0.15); // notif button bg

  // Soft shadow spec for the hero (black 8% opacity, blur 20, offset 0,10)
  static Color heroShadow = black.withOpacity(0.08);
  // Lighter ambient shadow used on regular cards
  static Color cardShadow = textPrimary.withOpacity(0.06);
  static Color cardOutline = textPrimary.withOpacity(0.04);
  // A more visible card border than `border` alone — `border` (#E2E8F0)
  // is very close to white and can read as invisible on some screens.
  static Color cardBorderVisible = textSecondary.withOpacity(0.22);
}