import 'package:flutter/material.dart';

/// Central color system for the app.
///
/// These are the ONLY raw hex values that should exist in the codebase.
/// Every widget should reference a constant from this file (or a
/// `.withOpacity()` derivative of one) instead of hardcoding colors.
class AppColors {
  AppColors._(); // prevents instantiation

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

  // Added for the Reservation screen — a few extra neutral shades the
  // Home screen never needed (placeholder text, a slightly stronger
  // border for form controls, and a muted neutral surface for tracks
  // like the segmented control).
  static const Color textPlaceholder = Color(
    0xFF94A3B8,
  ); // input placeholders, hints
  static const Color borderMedium = Color(
    0xFFCBD5E1,
  ); // unselected radio outline, dashed upload border
  static const Color surfaceMuted = Color(
    0xFFF1F5F9,
  ); // segmented control track, "Optionnel" badge bg

  // ---- Semantic aliases ----------------------------------------------
  static const Color white = Colors.white;
  static const Color black = Colors.black;
  // Not part of the provided palette board — kept only for the inactive
  // bottom-nav icon/label, which needs a neutral gray between border and
  // textSecondary. Derived by dimming textSecondary rather than a new hex.
  static Color textMuted = textSecondary.withValues(alpha: 0.62);

  // ---- Opacity-derived helpers (all built from the palette above) ----
  static Color statusSearchingBg = statusSearching.withValues(alpha: 0.14);
  static Color statusConfirmedBg = statusConfirmed.withValues(alpha: 0.12);
  static Color infoAccentBg = infoAccent.withValues(alpha: 0.12);
  static Color statusCancelledBg = statusCancelled.withValues(alpha: 0.12);
  static Color statusCompletedBg = statusCompleted.withValues(alpha: 0.12);
  static Color primaryBg = primary.withValues(alpha: 0.08);
  static Color primaryDarkBg = primaryDark.withValues(alpha: 0.10);

  static const Color onPrimary = white; // text/icons on the blue hero
  static Color onPrimaryMuted = white.withValues(alpha: 0.85);
  static Color heroOverlay = white.withValues(alpha: 0.15); // notif button bg

  // Soft shadow spec for the hero — layered for more natural depth: a
  // tighter, darker shadow close to the edge plus a softer, more spread
  // one further out.
  static Color heroShadow = black.withValues(alpha: 0.10);
  static Color heroShadow2 = black.withValues(alpha: 0.06);
  // Lighter ambient shadow used on regular cards
  static Color cardShadow = textPrimary.withValues(alpha: 0.06);
  static Color cardOutline = textPrimary.withValues(alpha: 0.04);
  // A more visible card border than `border` alone — `border` (#E2E8F0)
  // is very close to white and can read as invisible on some screens.
  static Color cardBorderVisible = textSecondary.withValues(alpha: 0.22);

  // Glow shadow under the "Continuer" gradient button on the Reservation
  // screen (matches Figma's rgba(37,99,235,0.3)).
  static Color primaryGlow = primary.withValues(alpha: 0.3);

  // Muted primary for the disabled auth confirmation button.
  static Color disabledPrimary = primary.withValues(alpha: 0.35);

  /// WhatsApp brand green used on the reservation-details contact button.
  static const Color whatsapp = Color(0xFF25D366);
}
