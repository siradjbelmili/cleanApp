import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/auth/app_logo_badge.dart';
import '../widgets/auth/legal_footer_text.dart';
import '../widgets/auth/phone_number_field.dart';
import '../services/auth_api_service.dart';
import 'otp_verification_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _phoneController = TextEditingController();
  bool _legalAccepted = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _onContinue() async {
    if (!_legalAccepted || _isLoading) return;

    final l10n = AppLocalizations.of(context)!;
    final rawPhone = _phoneController.text.trim();
    final digitsOnly = rawPhone.replaceAll(RegExp(r'\s'), '');

    if (digitsOnly.length != 9) {
      setState(() {
        _errorMessage = l10n.errorInvalidPhone;
      });
      return;
    }

    final normalizedPhone = '+213$digitsOnly';

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final otpResult = await AuthApiService().requestOtp(normalizedPhone);
      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => OtpVerificationScreen(
            phoneNumber: normalizedPhone,
            challengeId: otpResult.challengeId,
            resendCooldownSeconds: otpResult.resendCooldownSeconds,
          ),
        ),
      );
    } on AuthApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = l10n.errorUnexpectedRetry;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Column(
            children: [
              const Spacer(flex: 3),
              const AppLogoBadge(),
              const SizedBox(height: AppSpacing.lg),
              Text(l10n.welcomeTitle, style: AppTextStyles.welcomeHeading),
              const SizedBox(height: AppSpacing.sm),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Text(
                  l10n.welcomeSubtitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.authSubtitle,
                ),
              ),
              const SizedBox(height: AppSpacing.section),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.cardShadow,
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PhoneNumberField(controller: _phoneController),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        _errorMessage!,
                        style: AppTextStyles.authSubtitle.copyWith(
                          color: AppColors.statusCancelled,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryGlow,
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Material(
                        color: _legalAccepted && !_isLoading
                            ? AppColors.primary
                            : AppColors.disabledPrimary,
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        child: InkWell(
                          onTap: _legalAccepted && !_isLoading
                              ? _onContinue
                              : null,
                          borderRadius: BorderRadius.circular(AppRadii.lg),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.onPrimary,
                                    ),
                                  )
                                : Text(
                                    l10n.continueButton,
                                    textAlign: TextAlign.center,
                                    style: AppTextStyles.continueButtonLabel,
                                  ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    LegalFooterText(
                      isAccepted: _legalAccepted,
                      onAcceptanceChanged: (value) {
                        setState(() => _legalAccepted = value ?? false);
                      },
                    ),
                  ],
                ),
              ),
              const Spacer(flex: 4),
            ],
          ),
        ),
      ),
    );
  }
}
