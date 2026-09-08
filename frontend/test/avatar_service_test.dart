import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:start/services/avatar_service.dart';

/// A tiny valid 1x1 transparent PNG.
final Uint8List _pngBytes = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, //
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, //
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, //
  0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, //
  0x54, 0x78, 0x9C, 0x62, 0x00, 0x01, 0x00, 0x00, //
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, //
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, //
  0x42, 0x60, 0x82,
]);

void main() {
  group('AvatarService', () {
    late Directory tempDir;
    late AvatarService service;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('avatar_test_');
      service = AvatarService(baseDirectoryProvider: () async => tempDir);
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('loadAvatar returns null when nothing was saved', () async {
      expect(await service.loadAvatar('+213555123456'), isNull);
    });

    test('saveAvatar then loadAvatar returns the stored file', () async {
      final path = await service.saveAvatar('+213555123456', _pngBytes);
      final loaded = await service.loadAvatar('+213555123456');

      expect(loaded, isNotNull);
      expect(loaded!.path, path);
      expect(await loaded.exists(), isTrue);
      expect(await loaded.length(), _pngBytes.length);
    });

    test('avatars are scoped per account and do not leak', () async {
      await service.saveAvatar('+213555111111', _pngBytes);

      expect(await service.loadAvatar('+213555111111'), isNotNull);
      expect(await service.loadAvatar('+213555222222'), isNull);
    });

    test('the same account overwrites its previous avatar', () async {
      final first = await service.saveAvatar('+213555111111', _pngBytes);
      final second = await service.saveAvatar(
        '+213555111111',
        Uint8List.fromList([1, 2, 3]),
      );

      expect(second, first);
      final loaded = await service.loadAvatar('+213555111111');
      expect(await loaded!.length(), 3);
    });

    test('deleteAvatar removes the stored file', () async {
      await service.saveAvatar('+213555111111', _pngBytes);
      await service.deleteAvatar('+213555111111');

      expect(await service.loadAvatar('+213555111111'), isNull);
    });

    test('deleteAvatar is a no-op when nothing is stored', () async {
      await service.deleteAvatar('+213555111111');
      expect(await service.loadAvatar('+213555111111'), isNull);
    });

    test('empty account key never loads an avatar', () async {
      expect(await service.loadAvatar('   '), isNull);
    });
  });
}