import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// FAQ item with expandable answer.
class _FaqItem extends StatefulWidget {
  final String question;
  final String answer;
  final bool expanded;

  const _FaqItem({
    required this.question,
    required this.answer,
    required this.expanded,
  });

  @override
  State<_FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<_FaqItem> {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () {
              // Expansion handled by parent
            },
            borderRadius: BorderRadius.circular(AppRadii.lg),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.question,
                      style: AppTextStyles.supportTitle,
                    ),
                  ),
                  Icon(
                    widget.expanded
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.keyboard_arrow_right_rounded,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          if (widget.expanded)
            Container(
              margin: const EdgeInsets.only(
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                bottom: AppSpacing.md,
              ),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadii.lg),
              ),
              child: Text(
                widget.answer,
                style: AppTextStyles.supportSubtitle,
              ),
            ),
        ],
      ),
    );
  }
}

/// Help screen (\"Aide\").
///
/// Provides FAQ section and contact support options including WhatsApp.
class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final int _expandedFaqIndex = -1;
  bool _isLoadingContact = false;

  /// Number of FAQ entries; questions and answers are localized in ARB
  /// files (helpQ1…helpQ6 / helpA1…helpA6).
  static const int _faqCount = 6;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(l10n.profileHelp),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // FAQ Section
            Text(
              l10n.helpFaqTitle,
              style: AppTextStyles.formSectionLabel,
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                border: Border.all(color: AppColors.border, width: 1.5),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < _faqCount; i++)
                    _FaqItem(
                      question: _l10nFaqQuestion(i, l10n),
                      answer: _getFaqAnswer(i, l10n),
                      expanded: _expandedFaqIndex == i,
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Contact Section
            Text(
              l10n.helpContactTitle,
              style: AppTextStyles.formSectionLabel,
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                border: Border.all(color: AppColors.border, width: 1.5),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  // WhatsApp contact
                  _HelpContactTile(
                    icon: Icons.chat_rounded,
                    iconBackgroundColor: AppColors.whatsapp,
                    iconColor: Colors.white,
                    title: l10n.helpWhatsAppTitle,
                    subtitle: l10n.helpWhatsAppSubtitle,
                    onTap: _launchWhatsApp,
                    isLoading: _isLoadingContact,
                  ),
                  const Divider(height: AppSpacing.lg + 32, color: AppColors.border),
                  // Call support
                  _HelpContactTile(
                    icon: Icons.phone_outlined,
                    iconBackgroundColor: AppColors.primaryBg,
                    iconColor: AppColors.primary,
                    title: l10n.helpCallTitle,
                    subtitle: l10n.helpCallSubtitle,
                    onTap: _launchPhoneCall,
                    isLoading: _isLoadingContact,
                  ),
                  const Divider(height: AppSpacing.lg + 32, color: AppColors.border),
                  // Email support
                  _HelpContactTile(
                    icon: Icons.email_outlined,
                    iconBackgroundColor: AppColors.infoAccentBg,
                    iconColor: AppColors.infoAccent,
                    title: l10n.helpEmailTitle,
                    subtitle: l10n.helpEmailSubtitle,
                    onTap: _launchEmail,
                    isLoading: _isLoadingContact,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Support hours info
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.statusConfirmedBg,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                border: Border.all(color: AppColors.statusConfirmed.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.statusConfirmed,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.access_time_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.helpSupportHoursTitle,
                          style: AppTextStyles.supportTitle.copyWith(
                            color: AppColors.statusConfirmed,
                          ),
                        ),
                        Text(
                          l10n.helpSupportHours,
                          style: AppTextStyles.supportSubtitle,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            Text(
              l10n.helpVersionInfo,
              style: AppTextStyles.helperHint,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  String _l10nFaqQuestion(int index, AppLocalizations l10n) {
    return switch (index) {
      0 => l10n.helpQ1,
      1 => l10n.helpQ2,
      2 => l10n.helpQ3,
      3 => l10n.helpQ4,
      4 => l10n.helpQ5,
      5 => l10n.helpQ6,
      _ => '',
    };
  }

  String _getFaqAnswer(int index, AppLocalizations l10n) {
    // Answers are the same across languages for MVP simplicity
    // In production, these would be in ARB files
    return switch (index) {
      0 => l10n.helpA1,
      1 => l10n.helpA2,
      2 => l10n.helpA3,
      3 => l10n.helpA4,
      4 => l10n.helpA5,
      5 => l10n.helpA6,
      _ => '',
    };
  }

  Future<void> _launchWhatsApp() async {
    setState(() => _isLoadingContact = true);
    try {
      final uri = Uri.parse('https://wa.me/213555000111?text=Hallo');
      final canLaunch = await canLaunchUrl(uri);
      if (canLaunch) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (!mounted) return;
        _showUnsupportedMessage(AppLocalizations.of(context)!.helpWhatsAppUnavailable);
      }
    } catch (e) {
      if (!mounted) return;
      _showUnsupportedMessage(AppLocalizations.of(context)!.helpWhatsAppUnavailable);
    } finally {
      if (mounted) setState(() => _isLoadingContact = false);
    }
  }

  Future<void> _launchPhoneCall() async {
    setState(() => _isLoadingContact = true);
    try {
      final uri = Uri.parse('tel:+213555000111');
      final canLaunch = await canLaunchUrl(uri);
      if (canLaunch) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (!mounted) return;
        _showUnsupportedMessage(AppLocalizations.of(context)!.helpCallUnavailable);
      }
    } catch (e) {
      if (!mounted) return;
      _showUnsupportedMessage(AppLocalizations.of(context)!.helpCallUnavailable);
    } finally {
      if (mounted) setState(() => _isLoadingContact = false);
    }
  }

  Future<void> _launchEmail() async {
    setState(() => _isLoadingContact = true);
    try {
      final uri = Uri.parse('mailto:support@tempclean.dz?subject=Support%20Request');
      final canLaunch = await canLaunchUrl(uri);
      if (canLaunch) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (!mounted) return;
        _showUnsupportedMessage(AppLocalizations.of(context)!.helpEmailUnavailable);
      }
    } catch (e) {
      if (!mounted) return;
      _showUnsupportedMessage(AppLocalizations.of(context)!.helpEmailUnavailable);
    } finally {
      if (mounted) setState(() => _isLoadingContact = false);
    }
  }

  void _showUnsupportedMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.statusCancelled,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}

class _HelpContactTile extends StatelessWidget {
  final IconData icon;
  final Color iconBackgroundColor;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool isLoading;

  const _HelpContactTile({
    required this.icon,
    required this.iconBackgroundColor,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppColors.border, width: 1),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBackgroundColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.supportTitle),
                    Text(
                      subtitle,
                      style: AppTextStyles.helperHint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (!isLoading)
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
