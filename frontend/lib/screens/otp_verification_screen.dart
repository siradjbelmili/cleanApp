import 'dart:async';
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/auth/app_logo_badge.dart';
import '../widgets/auth/help_footer.dart';
import '../widgets/auth/otp_code_input.dart';
import 'name_screen.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String phoneNumber;

  const OtpVerificationScreen({super.key, required this.phoneNumber});

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  static const _resendSeconds = 30;

  String _code = '';
  final ValueNotifier<int> _secondsLeft = ValueNotifier(_resendSeconds);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startResendTimer();
  }

  void _startResendTimer() {
    _secondsLeft.value = _resendSeconds;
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

  bool get _isCodeComplete => _code.length == 4;

  void _onConfirm() {
    if (!_isCodeComplete) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const NameScreen()),
    );
  }

  void _onResend() {
    if (_secondsLeft.value > 0) return;
    _startResendTimer();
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
                                  onChanged: (code) {
                                    final wasComplete = _isCodeComplete;
                                    _code = code;
                                    if (wasComplete != _isCodeComplete) {
                                      setState(() {});
                                    }
                                  },
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                Material(
                                  color: _isCodeComplete
                                      ? AppColors.primary
                                      : AppColors.disabledPrimary,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.lg,
                                  ),
                                  child: InkWell(
                                    onTap: _isCodeComplete ? _onConfirm : null,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.lg,
                                    ),
                                    child: SizedBox(
                                      width: double.infinity,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: AppSpacing.md,
                                        ),
                                        child: Text(
                                          l10n.confirmButton,
                                          textAlign: TextAlign.center,
                                          style:
                                              AppTextStyles.continueButtonLabel,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                ValueListenableBuilder<int>(
                                  valueListenable: _secondsLeft,
                                  builder: (context, secondsLeft, child) {
                                    return Column(
                                      children: [
                                        Text(
                                          l10n.resendPrompt,
                                          style: AppTextStyles.resendPrompt,
                                        ),
                                        const SizedBox(height: 2),
                                        GestureDetector(
                                          onTap: _onResend,
                                          child: Text(
                                            secondsLeft > 0
                                                ? '${l10n.resendCode}   ${_formattedTime(secondsLeft)}'
                                                : l10n.resendCode,
                                            style: secondsLeft > 0
                                                ? AppTextStyles.resendTimer
                                                : AppTextStyles.resendActive,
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
