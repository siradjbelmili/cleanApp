import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/user_profile.dart';
import '../../services/auth_api_service.dart';
import '../../services/token_storage.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Personal Information screen.
///
/// Allows the user to view and edit their full name.
/// Phone number is displayed but not editable.
class PersonalInformationScreen extends StatefulWidget {
  const PersonalInformationScreen({
    super.key,
    required this.accessToken,
  });

  final String accessToken;

  @override
  State<PersonalInformationScreen> createState() =>
      _PersonalInformationScreenState();
}

class _PersonalInformationScreenState extends State<PersonalInformationScreen> {
  UserProfile? _profile;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullNameController;

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController();
    _loadProfile();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final profile = await AuthApiService().getCurrentUserProfile(
        accessToken: widget.accessToken,
      );
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _isLoading = false;
        _fullNameController.text = profile.fullName ?? '';
      });
    } on AuthApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = _getErrorMessage(e);
      });
    }
  }

  Future<void> _saveFullName() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSaving) return;

    final trimmedName = _fullNameController.text.trim();
    if (trimmedName.isEmpty) return;

    setState(() => _isSaving = true);

    try {
      final updatedProfile = await AuthApiService().updateCurrentUserProfile(
        accessToken: widget.accessToken,
        fullName: trimmedName,
      );
      if (!mounted) return;
      setState(() {
        _profile = updatedProfile;
        _isSaving = false;
        _showSuccessMessage();
      });
      // Update locally stored full name
      await SecureTokenStorage().saveFullName(updatedProfile.fullName ?? '');
    } on AuthApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = _getErrorMessage(e);
      });
    }
  }

  String _getErrorMessage(AuthApiException e) {
    if (e.statusCode == 401) {
      return AppLocalizations.of(context)!.profileSessionExpired;
    }
    return e.message.isEmpty
        ? AppLocalizations.of(context)!.profileErrorSaving
        : e.message;
  }

  void _showSuccessMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.profileFullNameSaved),
        backgroundColor: AppColors.statusConfirmed,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(l10n.profilePersonalInfoTitle),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _buildBody(l10n),
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return _buildErrorState(l10n);
    }

    if (_profile == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildFullNameField(l10n),
            const SizedBox(height: AppSpacing.lg),
            _buildPhoneField(l10n),
            const SizedBox(height: AppSpacing.xl),
            _buildSaveButton(l10n),
          ],
        ),
      ),
    );
  }

  Widget _buildFullNameField(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.profileFullNameLabel,
          style: AppTextStyles.inputFieldLabel,
        ),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: _fullNameController,
          decoration: InputDecoration(
            hintText: l10n.profileFullNamePlaceholder,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            filled: true,
            fillColor: AppColors.surface,
          ),
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _saveFullName(),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return l10n.profileInvalidFullName;
            }
            if (value.length > 120) {
              return 'Le nom ne doit pas dépasser 120 caractères';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildPhoneField(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.profilePhoneLabel,
          style: AppTextStyles.inputFieldLabel,
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.lg),
            border: Border.all(color: AppColors.border, width: 1.5),
          ),
          child: Text(
            _profile!.phone,
            style: AppTextStyles.inputText.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSaveButton(AppLocalizations l10n) {
    return ElevatedButton(
      onPressed: _isSaving ? null : _saveFullName,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        minimumSize: const Size(double.infinity, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
      ),
      child: _isSaving
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.onPrimary,
              ),
            )
          : Text(l10n.profileSave),
    );
  }

  Widget _buildErrorState(AppLocalizations l10n) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: AppTextStyles.authSubtitle.copyWith(
                color: AppColors.statusCancelled,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ElevatedButton(
              onPressed: _loadProfile,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                minimumSize: const Size(180, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(l10n.profileSave),
            ),
          ],
        ),
      ),
    );
  }
}
