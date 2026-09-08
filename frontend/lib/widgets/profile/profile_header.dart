import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Profile hero header: blue gradient section extending behind the status
/// bar with the user's avatar (photo or initials), name and phone.
///
/// This is the main visual element of the Profile screen — the gradient,
/// rounded bottom edge and soft layered shadow mirror the Home hero so
/// the two screens feel like one product.
///
/// The avatar image priority is: [avatarBytes] (server-backed image
/// data) first, then [avatarPath] (local fallback file), then initials
/// (or a person icon when the name is empty). [isUploading] overlays a
/// subtle progress ring while a new photo is being sent to the server.
/// [onEditAvatarTap] adds a small camera badge on the avatar's corner.
class ProfileHeader extends StatelessWidget {
  final String userName;
  final String? phone;

  /// Raw image bytes of the server-backed avatar (fetched through the
  /// authenticated API or just uploaded), or null when there is none.
  final Uint8List? avatarBytes;

  /// Absolute path of the locally stored fallback avatar image, or null.
  final String? avatarPath;

  /// When true, a subtle progress ring overlays the avatar.
  final bool isUploading;

  /// When non-null, a camera badge is shown on the avatar and tapping it
  /// invokes this callback.
  final VoidCallback? onEditAvatarTap;

  const ProfileHeader({
    super.key,
    required this.userName,
    this.phone,
    this.avatarBytes,
    this.avatarPath,
    this.isUploading = false,
    this.onEditAvatarTap,
  });

  String get _initials {
    final parts = userName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final topInset = MediaQuery.of(context).padding.top;
    final hasPhone = phone != null && phone!.trim().isNotEmpty;
    final displayName =
        userName.trim().isEmpty ? l10n.profileFallbackName : userName.trim();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        // Same gradient + corner treatment as the Home hero banner.
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.heroShadow,
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: AppColors.heroShadow2,
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          topInset + AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.section,
        ),
        child: Column(
          children: [
            _ProfileAvatar(
              avatarBytes: avatarBytes,
              avatarPath: avatarPath,
              initials: _initials,
              isUploading: isUploading,
              onEditTap: onEditAvatarTap,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              displayName,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.welcomeHeading.copyWith(
                color: AppColors.onPrimary,
              ),
            ),
            if (hasPhone) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                phone!.trim(),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.authSubtitle.copyWith(
                  color: AppColors.onPrimaryMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Circular avatar: server bytes when available, else the local fallback
/// file, else initials, else a person icon. A subtle progress ring
/// overlays the photo while [isUploading]; a small camera badge overlaps
/// the bottom-right corner when [onEditTap] is set.
class _ProfileAvatar extends StatelessWidget {
  final Uint8List? avatarBytes;
  final String? avatarPath;
  final String initials;
  final bool isUploading;
  final VoidCallback? onEditTap;

  const _ProfileAvatar({
    required this.avatarBytes,
    required this.avatarPath,
    required this.initials,
    this.isUploading = false,
    this.onEditTap,
  });

  Widget _buildImage() {
    final bytes = avatarBytes;
    final path = avatarPath;
    if (bytes != null && bytes.isNotEmpty) {
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) =>
            _InitialsContent(initials: initials),
      );
    }
    if (path != null && path.isNotEmpty) {
      return Image.file(
        File(path),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            _InitialsContent(initials: initials),
      );
    }
    return _InitialsContent(initials: initials);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Semantics(
      label: l10n.profileAvatarImageLabel,
      image: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: AppColors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.heroShadow2,
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipOval(
              child: SizedBox.expand(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _buildImage(),
                    if (isUploading)
                      ColoredBox(
                        color: AppColors.white.withValues(alpha: 0.45),
                        child: Center(
                          child: SizedBox(
                            width: 26,
                            height: 26,
                            child: Semantics(
                              label: AppLocalizations.of(context)!
                                  .profileAvatarUploading,
                              liveRegion: true,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (onEditTap != null)
            Positioned(
              right: -2,
              bottom: -2,
              child: Semantics(
                button: true,
                label: l10n.profileAvatarEditLabel,
                child: Material(
                  color: AppColors.white,
                  shape: const CircleBorder(),
                  elevation: 2,
                  child: InkWell(
                    onTap: onEditTap,
                    customBorder: const CircleBorder(),
                    child: Padding(
                      padding: const EdgeInsets.all(7),
                      child: Icon(
                        Icons.photo_camera_rounded,
                        size: 15,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InitialsContent extends StatelessWidget {
  final String initials;

  const _InitialsContent({required this.initials});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: initials.isNotEmpty
          ? Text(
              initials,
              style: AppTextStyles.welcomeHeading.copyWith(
                color: AppColors.primaryDark,
                fontSize: 24,
              ),
            )
          : const Icon(
              Icons.person_rounded,
              size: 40,
              color: AppColors.primary,
            ),
    );
  }
}