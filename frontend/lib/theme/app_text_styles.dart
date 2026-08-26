import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Text styles used across the app, built only from AppColors.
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

  // Hero
  static TextStyle greeting = _base(
    fontSize: 15,
    fontWeight: FontWeight.bold,
    color: AppColors.onPrimary,
  );

  static TextStyle promoHeading = _base(
    fontSize: 18,
    fontWeight: FontWeight.bold,
    color: AppColors.onPrimary,
    height: 1.25,
  );

  static TextStyle promoBody = _base(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    color: AppColors.onPrimaryMuted,
    height: 1.55,
  );

  static TextStyle ctaButton = _base(
    fontSize: 13,
    fontWeight: FontWeight.bold,
    color: AppColors.primary,
  );

  // Section headers
  static TextStyle sectionTitle = _base(
    fontSize: 15,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  static TextStyle sectionLink = _base(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    color: AppColors.primary,
  );

  // Booking card
  static TextStyle badgeText = _base(
    fontSize: 11,
    fontWeight: FontWeight.bold,
    color: AppColors.statusSearching,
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
    fontSize: 15,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  static TextStyle supportTitle = _base(
    fontSize: 13.5,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  static TextStyle supportSubtitle = _base(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    color: AppColors.textSecondary,
    height: 1.5,
  );

  static TextStyle supportSubtitleBold = _base(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    height: 1.5,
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
    height: 1.2,
  );

  // Bottom navigation
  static TextStyle navLabelActive = _base(
    fontSize: 10.5,
    fontWeight: FontWeight.w600,
    color: AppColors.primaryDark,
  );

  static TextStyle navLabelInactive = _base(
    fontSize: 10.5,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );

  // ---- Reservation screen ---------------------------------------------

  static TextStyle screenHeaderTitle = _base(
    fontSize: 16,
    fontWeight: FontWeight.bold,
    color: AppColors.onPrimary,
  );

  /// Bold section label above each form field (e.g. "Adresse",
  /// "Type de réservoir").
  static TextStyle formSectionLabel = _base(
    fontSize: 13,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
    letterSpacing: -0.325,
  );

  static TextStyle inputText = _base(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle inputPlaceholder = _base(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.textPlaceholder,
  );

  static TextStyle outlineButtonLabel = _base(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.primary,
  );

  static TextStyle segmentActive = _base(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle segmentInactive = _base(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
  );

  static TextStyle orientationLabelSelected = _base(
    fontSize: 12,
    fontWeight: FontWeight.bold,
    color: AppColors.primary,
  );

  static TextStyle orientationLabelUnselected = _base(
    fontSize: 12,
    fontWeight: FontWeight.bold,
    color: AppColors.textSecondary,
  );

  static TextStyle dropdownValue = _base(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle serviceCardTitle = _base(
    fontSize: 13,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  static TextStyle serviceCardSubtitle = _base(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
    height: 1.4,
  );

  static TextStyle uploadTitle = _base(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle uploadHint = _base(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textPlaceholder,
  );

  static TextStyle optionalBadge = _base(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textPlaceholder,
  );

  static TextStyle textAreaPlaceholder = _base(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.textPlaceholder,
    height: 1.55,
  );

  static TextStyle helperHint = _base(
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: AppColors.textPlaceholder,
    height: 1.4,
  );

  static TextStyle priceLabel = _base(
    fontSize: 10.5,
    fontWeight: FontWeight.w600,
    color: AppColors.textPlaceholder,
    letterSpacing: 1.05,
  );

  static TextStyle priceValue = _base(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
    letterSpacing: -0.7,
  );

  static TextStyle priceCurrency = _base(
    fontSize: 14,
    fontWeight: FontWeight.bold,
    color: AppColors.textSecondary,
  );

  static TextStyle paymentTag = _base(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: AppColors.statusConfirmed,
  );

  static TextStyle continueButtonLabel = _base(
    fontSize: 15,
    fontWeight: FontWeight.bold,
    color: AppColors.onPrimary,
    letterSpacing: -0.375,
  );

  static TextStyle sectionHelperText = _base(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
    height: 1.4,
  );

  // ---- Auth flow (Splash / Welcome / OTP) -------------------------------

  static TextStyle appLogoTitle = _base(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
    letterSpacing: -0.56,
  );

  static TextStyle welcomeHeading = _base(
    fontSize: 22,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
    letterSpacing: -0.44,
  );

  static TextStyle otpHeading = _base(
    fontSize: 22,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
    letterSpacing: -0.44,
  );

  static TextStyle authSubtitle = _base(
    fontSize: 13,
    fontWeight: FontWeight.normal,
    color: AppColors.textSecondary,
    height: 1.55,
  );

  static TextStyle authSubtitleBold = _base(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    height: 1.55,
  );

  static TextStyle inputFieldLabel = _base(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    letterSpacing: 0.13,
  );

  static TextStyle phoneCountryCode = _base(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle legalText = _base(
    fontSize: 11,
    fontWeight: FontWeight.normal,
    color: AppColors.textPlaceholder,
    height: 1.6,
  );

  static TextStyle legalLink = _base(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: AppColors.primary,
    height: 1.6,
  );

  static TextStyle otpDigit = _base(
    fontSize: 19,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
  );

  static TextStyle resendPrompt = _base(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    color: AppColors.textPlaceholder,
  );

  static TextStyle resendTimer = _base(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.textPlaceholder,
  );

  static TextStyle resendTimerValue = _base(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
    letterSpacing: 0.56,
  );

  static TextStyle resendActive = _base(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.primary,
  );

  static TextStyle helpFooterText = _base(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    color: AppColors.textPlaceholder,
  );

  static TextStyle helpFooterLink = _base(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
  );
}
