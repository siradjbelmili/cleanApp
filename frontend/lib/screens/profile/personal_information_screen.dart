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
/// Edits the user's name through two fields (Prénom / Nom) which are
/// combined back into the backend's single `fullName` field on save —
/// the backend does not (yet) store independent firstName/lastName
/// columns. Phone number is displayed full-width but protected from
/// editing.
class PersonalInformationScreen extends StatefulWidget {
  const PersonalInformationScreen({
    super.key,
    required this.accessToken,
    this.api,
  });

  final String accessToken;

  /// Test seam: lets widget tests inject a fake [AuthApiService]
  /// (typically backed by `MockClient`). Production code never sets
  /// this; the default constructor builds a real one.
  final AuthApiService? api;

  @override
  State<PersonalInformationScreen> createState() =>
      _PersonalInformationScreenState();
}

class _PersonalInformationScreenState extends State<PersonalInformationScreen> {
  late final AuthApiService _api = widget.api ?? AuthApiService();

  UserProfile? _profile;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;

  /// The last successfully saved profile, returned to the caller when
  /// this screen is popped so the Profile hero can refresh immediately.
  UserProfile? _savedProfile;

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController();
    _lastNameController = TextEditingController();
    _loadProfile();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final profile = await _api.getCurrentUserProfile(
        accessToken: widget.accessToken,
      );
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _isLoading = false;
        _applyFullName(profile.fullName);
      });
    } on AuthApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = _getErrorMessage(e);
      });
    }
  }

  /// Splits the backend `fullName` into first name + last name so the
  /// two editable fields are pre-populated. Multi-word names are
  /// preserved (everything after the first token becomes the last name).
  void _applyFullName(String? fullName) {
    final parts = ProfileName.split(fullName);
    _firstNameController.text = parts.first;
    _lastNameController.text = parts.last;
  }

  /// Combines both fields back into the single `fullName` the backend
  /// expects (PATCH /users/me), trimming and avoiding double spaces.
  String get _combinedFullName => ProfileName.combine(
        first: _firstNameController.text,
        last: _lastNameController.text,
      );

  Future<void> _saveFullName() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isSaving) return;

    final fullName = _combinedFullName;
    if (fullName.isEmpty) return;

    setState(() => _isSaving = true);

    try {
      final updatedProfile = await _api.updateCurrentUserProfile(
        accessToken: widget.accessToken,
        fullName: fullName,
      );
      if (!mounted) return;
      setState(() {
        _profile = updatedProfile;
        _savedProfile = updatedProfile;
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

    return PopScope<void>(
      // System back / gesture is intercepted so the saved profile is
      // returned to the Profile screen even without tapping the app-bar
      // button. The app-bar button pops directly with the result.
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !(ModalRoute.of(context)?.isFirst ?? true)) {
          Navigator.of(context).pop(_savedProfile);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(l10n.profilePersonalInfoTitle),
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).pop(_savedProfile),
          ),
        ),
        body: _buildBody(l10n),
      ),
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
            _buildNameField(
              key: const ValueKey('first-name-field'),
              controller: _firstNameController,
              label: l10n.profileFirstNameLabel,
              placeholder: l10n.profileFirstNamePlaceholder,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return l10n.profileInvalidFirstName;
                }
                if (_combinedFullName.length > 120) {
                  return l10n.profileInvalidNameLength;
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildNameField(
              key: const ValueKey('last-name-field'),
              controller: _lastNameController,
              label: l10n.profileLastNameLabel,
              placeholder: l10n.profileLastNamePlaceholder,
              isLastField: true,
              validator: (value) {
                if (_combinedFullName.length > 120) {
                  return l10n.profileInvalidNameLength;
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildPhoneField(l10n),
            const SizedBox(height: AppSpacing.xl),
            _buildSaveButton(l10n),
          ],
        ),
      ),
    );
  }

  Widget _buildNameField({
    required Key key,
    required TextEditingController controller,
    required String label,
    required String placeholder,
    required FormFieldValidator<String> validator,
    bool isLastField = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.inputFieldLabel),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          key: key,
          controller: controller,
          keyboardType: TextInputType.name,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: placeholder,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            filled: true,
            fillColor: AppColors.surface,
          ),
          textInputAction:
              isLastField ? TextInputAction.done : TextInputAction.next,
          onFieldSubmitted:
              isLastField ? (_) => _saveFullName() : null,
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildPhoneField(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.profilePhoneLabel, style: AppTextStyles.inputFieldLabel),
        const SizedBox(height: AppSpacing.sm),
        // Full-width read-only field: disabled so it cannot be edited,
        // greyed fill to communicate that the number is fixed.
        TextFormField(
          key: const ValueKey('phone-field'),
          initialValue: _profile!.phone,
          enabled: false,
          style: AppTextStyles.inputText.copyWith(
            color: AppColors.textSecondary,
          ),
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            filled: true,
            fillColor: AppColors.surfaceMuted,
            suffixIcon: const Icon(
              Icons.lock_outline_rounded,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.profilePhoneReadOnlyHint,
          style: AppTextStyles.helperHint,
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