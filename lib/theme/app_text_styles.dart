import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Text styles used across the app.
///
/// The Figma file uses "Plus Jakarta Sans" everywhere, so we pull it from
/// Google Fonts once here instead of hardcoding font families all over the
/// widget tree. If you'd rather bundle the font locally instead of using
/// the google_fonts package, see the note in pubspec_additions.md.
class AppTextStyles {
  AppTextStyles._();

  static TextStyle _base({
    required double fontSize,
    required FontWeight fontWeight,
    required Color color,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  // Promo banner
  static TextStyle greeting = _base(
    fontSize: 16,
    fontWeight: FontWeight.bold,
    color: AppColors.textOnPrimary,
  );

  static TextStyle promoHeading = _base(
    fontSize: 19,
    fontWeight: FontWeight.bold,
    color: AppColors.textOnPrimary,
    height: 1.25,
  );

  static TextStyle promoBody = _base(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    color: AppColors.textOnPrimaryMuted,
    height: 1.6,
  );

  static TextStyle ctaButton = _base(
    fontSize: 14,
    fontWeight: FontWeight.bold,
    color: AppColors.primary,
  );

  // Section headers
  static TextStyle sectionTitle = _base(
    fontSize: 16,
    fontWeight: FontWeight.bold,
    color: AppColors.textHeading,
  );

  static TextStyle sectionLink = _base(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.primary,
  );

  // Booking card
  static TextStyle badgeText = _base(
    fontSize: 11,
    fontWeight: FontWeight.bold,
    color: AppColors.statusSearchingText,
  );

  static TextStyle cardTitle = _base(
    fontSize: 14,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
    letterSpacing: -0.2,
  );

  static TextStyle chipText = _base(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
  );

  static TextStyle metaTextMuted = _base(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
  );

  static TextStyle metaTextDark = _base(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  // "Besoin d'aide" + support card
  static TextStyle helpHeading = _base(
    fontSize: 16,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  static TextStyle supportTitle = _base(
    fontSize: 14,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  static TextStyle supportSubtitle = _base(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    color: AppColors.textSecondary,
    height: 1.6,
  );

  static TextStyle supportSubtitleBold = _base(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    height: 1.6,
  );

  static TextStyle contactButton = _base(
    fontSize: 12,
    fontWeight: FontWeight.bold,
    color: AppColors.primary,
  );

  // Trust badges
  static TextStyle trustLabel = _base(
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
    height: 1.25,
  );

  // Bottom navigation
  static TextStyle navLabelActive = _base(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: AppColors.primaryDark,
  );

  static TextStyle navLabelInactive = _base(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );
}
