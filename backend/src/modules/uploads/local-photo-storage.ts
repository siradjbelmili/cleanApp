import { randomUUID } from 'node:crypto';
import { promises as fs, createWriteStream } from 'node:fs';
import path from 'node:path';
import { Readable } from 'node:stream';
import { pipeline } from 'node:stream/promises';
import type { PhotoStorage } from './photo-storage.js';

/// Local-disk implementation of [PhotoStorage] for development and tests.
///
/// Files are written to:
///   <rootDir>/<keyPrefix>/<uuid>.<ext>
///
/// The opaque key returned to callers is the relative path inside
/// [rootDir] (e.g. "reservation/0e7c....jpg" or "avatar/0e7c....png") so
/// the storage backend can be swapped without changing the public
/// contract.
///
/// The `<ext>` segment is chosen from a fixed allow-list of image
/// extensions, derived from the validated MIME type — never from the
/// client-supplied filename.
export class LocalPhotoStorage implements PhotoStorage {
  private static readonly EXTENSION_BY_CONTENT_TYPE: Readonly<
    Record<string, string>
  > = {
    'image/jpeg': 'jpg',
    'image/png': 'png',
    'image/webp': 'webp',
  };

  constructor(
    private readonly rootDir: string,
    private readonly keyPrefix: string = 'reservation/',
  ) {}

  async store(input: {
    bytes: Buffer;
    contentType: string;
  }): Promise<{ storageKey: string }> {
    const ext = LocalPhotoStorage.EXTENSION_BY_CONTENT_TYPE[input.contentType];
    if (!ext) {
      throw new LocalPhotoStorageError(
        'UNSUPPORTED_CONTENT_TYPE',
        `Unsupported content type: ${input.contentType}`,
      );
    }

    await fs.mkdir(this.resolveDir(), { recursive: true });

    const storageKey = `${this.keyPrefix}${randomUUID()}.${ext}`;
    const absolutePath = this.resolveAbsolutePath(storageKey);

    if (await this.exists(absolutePath)) {
      throw new LocalPhotoStorageError(
        'STORAGE_KEY_COLLISION',
        'Storage key collision; refusing to overwrite existing file',
      );
    }

    // Atomic write: stream to a temp file in the same directory, then
    // rename. Prevents partial files from being observed if the
    // process is killed mid-write.
    const tempPath = `${absolutePath}.${randomUUID()}.tmp`;
    try {
      await pipeline(
        bytesToStream(input.bytes),
        createWriteStream(tempPath, { flags: 'wx' }),
      );
      await fs.rename(tempPath, absolutePath);
    } catch (error) {
      await fs.rm(tempPath, { force: true });
      throw error;
    }

    return { storageKey };
  }

  resolveAbsolutePath(storageKey: string): string {
    const safe = assertSafeStorageKey(storageKey);
    return path.resolve(this.rootDir, safe);
  }

  async remove(storageKey: string): Promise<void> {
    const safe = assertSafeStorageKey(storageKey);
    const absolutePath = this.resolveAbsolutePath(safe);
    // Only remove files that live inside the configured root.
    if (!absolutePath.startsWith(path.resolve(this.rootDir))) {
      return;
    }
    await fs.rm(absolutePath, { force: true });
  }

  private resolveDir(): string {
    return path.join(this.rootDir, this.keyPrefix);
  }

  private async exists(absolutePath: string): Promise<boolean> {
    try {
      await fs.stat(absolutePath);
      return true;
    } catch (error) {
      if (isNodeNotFoundError(error)) return false;
      throw error;
    }
  }
}

export class LocalPhotoStorageError extends Error {
  constructor(
    public readonly code: 'UNSUPPORTED_CONTENT_TYPE' | 'STORAGE_KEY_COLLISION',
    message: string,
  ) {
    super(message);
    this.name = 'LocalPhotoStorageError';
  }
}

function bytesToStream(bytes: Buffer): NodeJS.ReadableStream {
  return Readable.from(bytes);
}

function isNodeNotFoundError(error: unknown): boolean {
  return (
    typeof error === 'object' &&
    error !== null &&
    'code' in error &&
    (error as { code: unknown }).code === 'ENOENT'
  );
}

/**
 * Reject any storage key that:
 *   - is empty,
 *   - contains a NUL byte,
 *   - contains path traversal segments (".."),
 *   - is absolute,
 *   - uses backslashes (Windows path separator).
 *
 * Returns the trimmed, validated key.
 */
function assertSafeStorageKey(storageKey: string): string {
  if (typeof storageKey !== 'string' || storageKey.length === 0) {
    throw new Error('Invalid storage key');
  }
  if (storageKey.includes('\0')) {
    throw new Error('Invalid storage key');
  }
  if (storageKey.includes('\\')) {
    throw new Error('Invalid storage key');
  }
  if (path.isAbsolute(storageKey)) {
    throw new Error('Invalid storage key');
  }
  const segments = storageKey.split('/');
  for (const segment of segments) {
    if (segment === '..' || segment === '.') {
      throw new Error('Invalid storage key');
    }
  }
  return storageKey;
}