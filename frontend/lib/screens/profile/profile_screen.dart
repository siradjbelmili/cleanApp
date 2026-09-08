import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../l10n/app_localizations.dart';
import '../../models/user_profile.dart';
import '../../services/auth_api_service.dart';
import '../../services/avatar_service.dart';
import '../../services/language_state.dart';
import '../../services/token_storage.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../welcome_screen.dart';
import '../reservation/reservation_history_screen.dart';
import '../../widgets/profile/profile_header.dart';
import '../../widgets/profile/profile_menu_item.dart';
import 'language_selection_screen.dart';
import 'personal_information_screen.dart';
import 'settings_screen.dart';
import 'help_screen.dart';

enum _AvatarAction { gallery, remove }

/// Profile screen ("Profil").
///
/// Shows the logged-in user's identity in a blue hero header, a clean
/// account menu and a destructive logout button. The disconnect button
/// reuses the existing backend logout flow: it calls
/// [AuthApiService.logout], clears the secure token storage, then
/// returns the user to the welcome/auth screen.
///
/// The hero always reflects the latest known profile state: it is seeded
/// from the session name + local storage, silently refreshed from
/// `GET /users/me` once, and updated with the profile returned by
/// Personal Information when the user edits and saves their name.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.userName,
    required this.accessToken,
    this.api,
    this.avatarService,
    this.avatarPicker,
  });

  final String userName;
  final String accessToken;

  /// Test seam: inject a fake [AuthApiService] (backed by `MockClient`).
  /// Production code never sets this.
  final AuthApiService? api;

  /// Test seam: inject an [AvatarService] rooted in a temp directory.
  /// Production code never sets this.
  final AvatarService? avatarService;

  /// Test seam: override the gallery picker (e.g. return null to simulate
  /// cancellation). Production code never sets this.
  final Future<XFile?> Function()? avatarPicker;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final AuthApiService _api = widget.api ?? AuthApiService();
  late final AvatarService _avatarService =
      widget.avatarService ?? AvatarService();

  String _displayName = '';
  String? _phone;
  String? _accountKey;

  /// Server-authoritative avatar state (from GET /users/me).
  String? _serverAvatarUrl;

  /// Last confirmed avatar image bytes (server-fetched or just
  /// uploaded). Kept when an upload fails so the previous avatar stays.
  Uint8List? _avatarBytes;

  /// Optimistic bytes shown while an upload is in flight.
  Uint8List? _uploadingBytes;
  bool _isUploading = false;

  /// Path of the locally cached fallback avatar file. It is displayed
  /// while the server state is unknown (offline) and cleared as soon as
  /// a successful refresh says the server has no avatar, so a stale
  /// local image never overrides the server state.
  String? _avatarPath;

  @override
  void initState() {
    super.initState();
    _displayName = widget.userName;
    _loadStoredProfile();
    _refreshFromBackend();
  }

  /// Reads the locally known name, phone and avatar (keyed by account)
  /// so the hero renders instantly without waiting on the network.
  Future<void> _loadStoredProfile() async {
    final storage = SecureTokenStorage();
    String? phone;
    String? storedName;
    try {
      phone = await storage.readPhone();
      storedName = await storage.readFullName();
    } catch (_) {
      // Storage failure: keep what we already have.
    }

    if (!mounted) return;
    setState(() {
      if (phone != null && phone.isNotEmpty) _phone = phone;
      if (storedName != null && storedName.trim().isNotEmpty) {
        _displayName = storedName;
      }
    });

    _accountKey = phone;
    if (_accountKey == null || _accountKey!.trim().isEmpty) return;

    try {
      final avatar = await _avatarService.loadAvatar(_accountKey!);
      if (!mounted) return;
      if (avatar != null) {
        setState(() => _avatarPath = avatar.path);
      }
    } catch (_) {
      // Avatar unavailable: fall back to initials.
    }
  }

  /// Silent one-time refresh from `GET /users/me` to keep the hero in
  /// sync (e.g. when the name changed on another device). Never shows a
  /// spinner and never disturbs locally known data on failure.
  Future<void> _refreshFromBackend() async {
    try {
      final profile = await _api.getCurrentUserProfile(
        accessToken: widget.accessToken,
      );
      if (!mounted) return;
      final name = profile.fullName ?? '';
      final phone = profile.phone;

      if (name.trim().isNotEmpty && name != _displayName) {
        await SecureTokenStorage().saveFullName(name);
      }
      if (phone.isNotEmpty && phone != _phone) {
        await SecureTokenStorage().savePhone(phone);
      }
      final serverUrl = profile.avatarUrl;
      final urlChanged = serverUrl != _serverAvatarUrl;
      if (!mounted) return;
      setState(() {
        if (name.trim().isNotEmpty) _displayName = name;
        if (phone.isNotEmpty) _phone = phone;
        _serverAvatarUrl = serverUrl;
        if (serverUrl == null || serverUrl.isEmpty) {
          // The server authoritatively has no avatar: never show a
          // stale locally cached image as the primary avatar.
          _avatarBytes = null;
          _avatarPath = null;
        }
      });
      // Fetch the server avatar image once per URL change. The backend
      // generates a fresh opaque key on every replacement, so a changed
      // URL always means new content — no stale cache.
      if (serverUrl != null && serverUrl.isNotEmpty && urlChanged) {
        await _fetchServerAvatar(serverUrl);
      }
    } catch (_) {
      // Offline / session error: keep locally known data. The hero never
      // shows an error state for a silent background refresh.
    }
  }

  /// Fetches the authenticated user's avatar bytes and displays them.
  /// The bytes are also cached per account so the avatar survives
  /// restarts and offline sessions. Failures are silent: the current
  /// display (initials or local fallback) stays put.
  Future<void> _fetchServerAvatar(String url) async {
    try {
      final bytes = await _api.fetchAvatarBytes(
        avatarUrl: url,
        accessToken: widget.accessToken,
      );
      if (!mounted || _serverAvatarUrl != url) return; // stale response

      String? cachedPath;
      if (_accountKey != null && _accountKey!.trim().isNotEmpty) {
        try {
          cachedPath = await _avatarService.saveAvatar(_accountKey!, bytes);
        } catch (_) {
          // Cache write failure: still display the server bytes.
        }
      }
      if (!mounted || _serverAvatarUrl != url) return;
      setState(() {
        _avatarBytes = bytes;
        _avatarPath = cachedPath;
      });
    } catch (_) {
      // Offline / server error: keep current display, never surface a
      // raw error for a silent background refresh.
    }
  }

  Future<void> _openPersonalInformation() async {
    final updated = await Navigator.of(context).push<UserProfile>(
      MaterialPageRoute(
        builder: (_) => PersonalInformationScreen(
          accessToken: widget.accessToken,
          api: _api,
        ),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      if (updated.fullName != null && updated.fullName!.trim().isNotEmpty) {
        _displayName = updated.fullName!;
      }
      if (updated.phone.isNotEmpty) _phone = updated.phone;
    });
  }

  Future<void> _onEditAvatar() async {
    final l10n = AppLocalizations.of(context)!;
    final hasAvatar = (_avatarBytes != null && _avatarBytes!.isNotEmpty) ||
        (_avatarPath != null && _avatarPath!.isNotEmpty) ||
        (_serverAvatarUrl != null && _serverAvatarUrl!.isNotEmpty);

    final action = await showModalBottomSheet<_AvatarAction>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.md),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.primary,
                ),
                title: Text(
                  l10n.profileAvatarGalleryAction,
                  style: AppTextStyles.supportTitle,
                ),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_AvatarAction.gallery),
              ),
              if (hasAvatar)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.statusCancelled,
                  ),
                  title: Text(
                    l10n.profileAvatarRemoveAction,
                    style: AppTextStyles.supportTitle.copyWith(
                      color: AppColors.statusCancelled,
                    ),
                  ),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(_AvatarAction.remove),
                ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: OutlinedButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    side: const BorderSide(color: AppColors.border),
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                    ),
                  ),
                  child: Text(l10n.profileAvatarCancelAction),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (!mounted || action == null) return;

    switch (action) {
      case _AvatarAction.gallery:
        await _pickAvatarFromGallery();
      case _AvatarAction.remove:
        await _removeAvatar();
    }
  }

  Future<XFile?> _defaultAvatarPicker() {
    return ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
  }

  Future<void> _pickAvatarFromGallery() async {
    final l10n = AppLocalizations.of(context)!;
    if (_isUploading) return; // prevent concurrent uploads
    if (_accountKey == null || _accountKey!.trim().isEmpty) return;

    XFile? picked;
    try {
      picked = await (widget.avatarPicker ?? _defaultAvatarPicker)();
    } catch (_) {
      if (!mounted) return;
      _showAvatarError(l10n.profileAvatarSaveError);
      return;
    }
    if (picked == null || !mounted) return; // user cancelled

    final Uint8List bytes;
    try {
      bytes = await picked.readAsBytes();
    } catch (_) {
      if (!mounted) return;
      _showAvatarError(l10n.profileAvatarSaveError);
      return;
    }
    if (!mounted || bytes.isEmpty) return;

    // Optimistically show the picked photo with a progress ring; on
    // failure the previous valid avatar is restored.
    final previousBytes = _avatarBytes;
    setState(() {
      _isUploading = true;
      _uploadingBytes = bytes;
    });

    try {
      final avatarUrl = await _api.uploadAvatar(
        fileBytes: bytes,
        filename: _avatarFilename(picked.name),
        contentType: _avatarContentType(picked.name),
        accessToken: widget.accessToken,
      );

      String? cachedPath;
      try {
        cachedPath = await _avatarService.saveAvatar(_accountKey!, bytes);
      } catch (_) {
        // Cache write failure: the server copy remains authoritative.
      }
      if (!mounted) return;
      setState(() {
        _serverAvatarUrl = avatarUrl;
        _avatarBytes = bytes;
        _avatarPath = cachedPath;
        _isUploading = false;
        _uploadingBytes = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.profileAvatarSaved),
          backgroundColor: AppColors.statusConfirmed,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isUploading = false;
        _uploadingBytes = null;
        // Keep the previously valid avatar (or fall back to initials).
        _avatarBytes = previousBytes;
      });
      _showAvatarError(
        e is AuthApiException && e.statusCode == 401
            ? l10n.profileSessionExpired
            : l10n.profileAvatarSaveError,
      );
    }
  }

  Future<void> _removeAvatar() async {
    final l10n = AppLocalizations.of(context)!;
    if (_isUploading) return;
    if (_accountKey == null || _accountKey!.trim().isEmpty) return;

    final hasServerAvatar =
        _serverAvatarUrl != null && _serverAvatarUrl!.isNotEmpty;

    if (hasServerAvatar) {
      try {
        await _api.deleteAvatar(accessToken: widget.accessToken);
      } on AuthApiException catch (e) {
        if (!mounted) return;
        _showAvatarError(
          e.statusCode == 401
              ? l10n.profileSessionExpired
              : l10n.profileAvatarRemoveError,
        );
        return; // keep the current valid avatar
      } catch (_) {
        if (!mounted) return;
        _showAvatarError(l10n.profileAvatarRemoveError);
        return;
      }
      if (!mounted) return;
    }

    // Server removal succeeded (or only a local fallback existed):
    // clear the local cache too so the account has no avatar left.
    try {
      await _avatarService.deleteAvatar(_accountKey!);
    } catch (_) {
      // File cleanup failure is not fatal; the UI state is cleared.
    }
    if (!mounted) return;
    setState(() {
      _serverAvatarUrl = null;
      _avatarBytes = null;
      _avatarPath = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.profileAvatarRemoved),
        backgroundColor: AppColors.statusConfirmed,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Derives a safe filename for the upload field (the server never
  /// uses it as the storage key — only for the multipart part name).
  String _avatarFilename(String pickedName) {
    final name = pickedName.trim();
    return name.isEmpty ? 'avatar.jpg' : name;
  }

  /// Maps the picked file extension to the content type the backend
  /// accepts (JPEG/PNG/WebP); everything else is sent as JPEG and
  /// rejected or handled by the server's validation.
  String _avatarContentType(String pickedName) {
    final lower = pickedName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  void _showAvatarError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.statusCancelled,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    try {
      await AuthApiService().logout(widget.accessToken);
    } catch (_) {
      if (!context.mounted) return;
    }

    await SecureTokenStorage().clear();

    if (!context.mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const WelcomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Hero header extends behind the status bar; the
                  // HomeScreen AnnotatedRegion keeps status-bar icons
                  // light over the blue.
                  ProfileHeader(
                    userName: _displayName,
                    phone: _phone,
                    avatarBytes:
                        _isUploading ? _uploadingBytes : _avatarBytes,
                    avatarPath: _avatarPath,
                    isUploading: _isUploading,
                    onEditAvatarTap: _onEditAvatar,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.section,
                      AppSpacing.xl,
                      AppSpacing.sm,
                    ),
                    child: Text(
                      l10n.profileAccountTitle,
                      style: AppTextStyles.formSectionLabel,
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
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
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        ProfileMenuItem(
                          icon: Icons.person_outline_rounded,
                          label: l10n.profilePersonalInfo,
                          onTap: _openPersonalInformation,
                        ),
                        ProfileMenuItem(
                          icon: Icons.language_outlined,
                          label: l10n.profileLanguage,
                          iconColor: AppColors.infoAccent,
                          iconBackground: AppColors.infoAccentBg,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => LanguageSelectionScreen(
                                  languageState: LanguageState.instance,
                                  accessToken: widget.accessToken,
                                ),
                              ),
                            );
                          },
                        ),
                        ProfileMenuItem(
                          icon: Icons.calendar_today_outlined,
                          label: l10n.profileMyReservations,
                          iconColor: AppColors.statusConfirmed,
                          iconBackground: AppColors.statusConfirmedBg,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const ReservationHistoryScreen(),
                              ),
                            );
                          },
                        ),
                        ProfileMenuItem(
                          icon: Icons.settings_outlined,
                          label: l10n.profileSettings,
                          iconColor: AppColors.statusSearching,
                          iconBackground: AppColors.statusSearchingBg,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const SettingsScreen(),
                              ),
                            );
                          },
                        ),
                        ProfileMenuItem(
                          icon: Icons.help_outlined,
                          label: l10n.profileHelp,
                          iconColor: AppColors.statusCompleted,
                          iconBackground: AppColors.statusCompletedBg,
                          showDivider: false,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const HelpScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.section),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              0,
              AppSpacing.xl,
              AppSpacing.md,
            ),
            child: _LogoutButton(
              label: l10n.profileLogout,
              onTap: () => _logout(context),
            ),
          ),
          Text(l10n.profileVersion('1.0.0'), style: AppTextStyles.helperHint),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _LogoutButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.statusCancelledBg,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: SizedBox(
          height: 52,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.logout_rounded,
                size: 18,
                color: AppColors.statusCancelled,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                label,
                style: AppTextStyles.continueButtonLabel.copyWith(
                  color: AppColors.statusCancelled,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}