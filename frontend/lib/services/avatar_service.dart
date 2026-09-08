import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Locally persists the profile avatar image, scoped per account.
///
/// The backend is now the **authoritative** avatar store (POST/DELETE
/// /uploads/avatar + avatarUrl on GET /users/me). This service is the
/// client-side companion layer:
///   - it caches the server avatar's bytes so the photo survives app
///     restarts and offline sessions;
///   - it keeps the legacy local fallback for accounts that never
///     uploaded to the server (shown only while the server avatar
///     state is unknown);
///   - nothing is ever uploaded from here — uploads happen explicitly
///     through the authenticated API when the user picks a photo.
///
/// Files live under `<app documents>/avatars/` keyed by an account
/// identifier (the user's phone number). Because files are keyed by
/// account, logging out and logging in as a different user never shows
/// the previous account's avatar.
class AvatarService {
  AvatarService({Future<Directory> Function()? baseDirectoryProvider})
      : _baseDirectoryProvider =
            baseDirectoryProvider ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _baseDirectoryProvider;

  static const _avatarsFolderName = 'avatars';

  Future<Directory> _avatarsDirectory() async {
    final base = await _baseDirectoryProvider();
    final dir = Directory(
      '${base.path}${Platform.pathSeparator}$_avatarsFolderName',
    );
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Maps an account key (e.g. a phone number) to a safe file name.
  String _fileName(String accountKey) {
    final sanitized = accountKey.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return 'avatar_$sanitized.jpg';
  }

  Future<File> _fileFor(String accountKey) async {
    final dir = await _avatarsDirectory();
    return File('${dir.path}${Platform.pathSeparator}${_fileName(accountKey)}');
  }

  /// Returns the avatar [File] for [accountKey], or null when none has
  /// been saved.
  Future<File?> loadAvatar(String accountKey) async {
    if (accountKey.trim().isEmpty) return null;
    final file = await _fileFor(accountKey);
    if (await file.exists()) return file;
    return null;
  }

  /// Writes [bytes] as the avatar for [accountKey] and returns the
  /// absolute path of the stored file.
  Future<String> saveAvatar(String accountKey, Uint8List bytes) async {
    final file = await _fileFor(accountKey);
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  /// Removes the stored avatar for [accountKey] (no-op when absent).
  Future<void> deleteAvatar(String accountKey) async {
    final file = await _fileFor(accountKey);
    if (await file.exists()) {
      await file.delete();
    }
  }
}