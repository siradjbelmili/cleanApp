import 'package:flutter/material.dart';

/// Central place for every color used across the app.
///
/// Names are based on where each color shows up in the Figma file so it's
/// easy to map a design element back to a constant here.
class AppColors {
  AppColors._(); // prevents instantiation

  // Core brand colors
  static const Color primary = Color(0xFF2563EB); // blue banner / buttons
  static const Color primaryDark = Color(0xFF155DFC); // active nav icon/label

  // Backgrounds
  static const Color background = Color(0xFFF8FAFC); // screen background
  static const Color white = Colors.white;
  static const Color chipBackground = Color(0xFFF1F5F9); // pill chips
  static const Color divider = Color(0xFFF1F5F9);

  // Text colors
  static const Color textPrimary = Color(0xFF0F172A); // headings, dark text
  static const Color textHeading = Color(0xFF1E2939); // section titles
  static const Color textSecondary = Color(0xFF64748B); // supporting text
  static const Color textMuted = Color(0xFF99A1AF); // inactive nav labels
  static const Color textOnPrimary = Colors.white;
  static const Color textOnPrimaryMuted = Color(0xBFFFFFFF); // ~75% white

  // Borders
  static const Color border = Color(0xFFE2E8F0);

  // "En recherche" status badge
  static const Color statusSearchingBg = Color(0xFFFEF9C3);
  static const Color statusSearchingText = Color(0xFFB45309);
  static const Color statusSearchingDot = Color(0xFFF59E0B);
  static const Color statusSearchingAccent = Color(0xFFF59E0B); // card top bar

  // Trust badges (icon bubble backgrounds + icon colors)
  static const Color badgeGreenBg = Color(0x1722C55E); // ~9% opacity
  static const Color badgeGreenIcon = Color(0xFF22C55E);
  static const Color badgeTealBg = Color(0x1714B8A6); // ~9% opacity
  static const Color badgeTealIcon = Color(0xFF14B8A6);
  static const Color badgeBlueBg = Color(0x172563EB); // ~9% opacity
  static const Color badgeBlueIcon = primary;

  // Support card
  static const Color supportIconBg = Color(0xFFF0FDF4);
  static const Color supportIconColor = Color(0xFF16A34A);
  static const Color contactButtonBg = Color(0xFFEFF6FF);

  // Shadow color used for cards
  static const Color shadow = Color(0x0F0F172A); // rgba(15,23,42,0.06)
  static const Color shadowOutline = Color(0x0A0F172A); // rgba(15,23,42,0.04)
}
