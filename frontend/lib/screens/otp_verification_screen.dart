import 'dart:async';
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../services/auth_api_service.dart';
import '../services/token_storage.dart';
import '../widgets/auth/app_logo_badge.dart';
import '../widgets/auth/help_footer.dart';
import '../widgets/auth/otp_code_input.dart';
import 'home/home_screen.dart';
import 'name_screen.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String phoneNumber;
  final String challengeId;
  final int resendCooldownSeconds;

  const OtpVerificationScreen({
    super.key,
    required this.phoneNumber,
    required this.challengeId,
    this.resendCooldownSeconds = 60,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  late String _challengeId;
  late int _resendCooldownSeconds;

  String _code = '';
  bool _isLoading = false;
  bool _isResending = false;
  String? _errorMessage;
  final ValueNotifier<int> _secondsLeft = ValueNotifier(0);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _challengeId = widget.challengeId;
    _resendCooldownSeconds = widget.resendCooldownSeconds;
    _startResendTimer();
  }

  void _startResendTimer() {
    _secondsLeft.value = _resendCooldownSeconds;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft.value == 0) {
        timer.cancel();
        return;
      }
      _secondsLeft.value--;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _secondsLeft.dispose();
    super.dispose();
  }

  bool get _isCodeComplete => _code.length == 6;

  Future<void> _onConfirm() async {
    if (!_isCodeComplete || _isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await AuthApiService().verifyOtp(
        phone: widget.phoneNumber,
        challengeId: _challengeId,
        code: _code,
      );

      await SecureTokenStorage().savePhone(widget.phoneNumber);

      if (!mounted) return;

      switch (result) {
        case VerifyOtpAuthenticated(:final tokens, :final userName):
          await SecureTokenStorage().saveTokens(tokens);
          if (!mounted) return;
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => HomeScreen(
                userName: userName ?? '',
                accessToken: tokens.accessToken,
              ),
            ),
          );
        case VerifyOtpNeedsRegistration(:final registrationProof):
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => NameScreen(
                phoneNumber: widget.phoneNumber,
                registrationProof: registrationProof,
              ),
            ),
          );
      }
    } on AuthApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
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

  Future<void> _onResend() async {
    if (_isResending || _secondsLeft.value > 0) return;

    setState(() {
      _isResending = true;
      _errorMessage = null;
    });

    try {
      final result = await AuthApiService().requestOtp(widget.phoneNumber);
      if (!mounted) return;
      setState(() {
        _challengeId = result.challengeId;
        _code = '';
        _resendCooldownSeconds = result.resendCooldownSeconds;
      });
      _startResendTimer();
    } on AuthApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      setState(() {
        _errorMessage = l10n.errorUnexpectedRetry;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isResending = false;
        });
      }
    }
  }

  String _formattedTime(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Material(
                    color: AppColors.surface,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: () => Navigator.of(context).maybePop(),
                      customBorder: const CircleBorder(),
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: AppColors.textPrimary,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                      ),
                      child: Column(
                        children: [
                          const SizedBox(height: AppSpacing.section * 3.5),
                          const AppLogoBadge(size: 64),
                          const SizedBox(height: AppSpacing.lg),
                          Text(l10n.otpTitle, style: AppTextStyles.otpHeading),
                          const SizedBox(height: AppSpacing.sm),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 288),
                            child: Column(
                              children: [
                                Text(
                                  l10n.otpSubtitlePrefix,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.authSubtitle,
                                ),
                                Text(
                                  '${widget.phoneNumber.isEmpty ? '+213 5X XX XX 03' : widget.phoneNumber}.',
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.authSubtitleBold,
                                ),
                              ],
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
                              children: [
                                OtpCodeInput(
                                  key: ValueKey(_challengeId),
                                  onChanged: (code) {
                                    final wasComplete = _isCodeComplete;
                                    _code = code;
                                    if (wasComplete != _isCodeComplete) {
                                      setState(() {});
                                    }
                                  },
                                ),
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
                                Material(
                                  color: _isCodeComplete && !_isLoading
                                      ? AppColors.primary
                                      : AppColors.disabledPrimary,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.lg,
                                  ),
                                  child: InkWell(
                                    onTap: _isCodeComplete && !_isLoading
                                        ? _onConfirm
                                        : null,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.lg,
                                    ),
                                    child: SizedBox(
                                      width: double.infinity,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: AppSpacing.md,
                                        ),
                                        child: _isLoading
                                            ? const SizedBox(
                                                height: 20,
                                                width: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color:
                                                          AppColors.onPrimary,
                                                    ),
                                              )
                                            : Text(
                                                l10n.confirmButton,
                                                textAlign: TextAlign.center,
                                                style: AppTextStyles
                                                    .continueButtonLabel,
                                              ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                ValueListenableBuilder<int>(
                                  valueListenable: _secondsLeft,
                                  builder: (context, secondsLeft, child) {
                                    final resendDisabled =
                                        _isResending || secondsLeft > 0;
                                    return Column(
                                      children: [
                                        Text(
                                          l10n.resendPrompt,
                                          style: AppTextStyles.resendPrompt,
                                        ),
                                        const SizedBox(height: 2),
                                        GestureDetector(
                                          onTap: resendDisabled
                                              ? null
                                              : _onResend,
                                          child: _isResending
                                              ? const SizedBox(
                                                  height: 14,
                                                  width: 14,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                      ),
                                                )
                                              : Text(
                                                  secondsLeft > 0
                                                      ? '${l10n.resendCode}   ${_formattedTime(secondsLeft)}'
                                                      : l10n.resendCode,
                                                  style: secondsLeft > 0
                                                      ? AppTextStyles
                                                            .resendTimer
                                                      : AppTextStyles
                                                            .resendActive,
                                                ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(
                      left: AppSpacing.xl,
                      right: AppSpacing.xl,
                      bottom: AppSpacing.lg,
                    ),
                    child: HelpFooter(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
