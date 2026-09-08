/// Photo storage abstraction for reservation photos.
///
/// A simple interface that the HTTP route layer talks to, so the
/// concrete implementation can be swapped from a local-disk store (used
/// in development and tests) to an object-storage backend (S3, MinIO,
/// ...) without touching the upload route or the reservation flow.
export interface PhotoStorage {
  /**
   * Persist a photo to storage.
   *
   * Implementations must:
   * - generate their own opaque storage key (the caller must not be able
   *   to influence it);
   * - write atomically — either the file is fully stored or nothing is
   *   left on disk in case of failure;
   * - never overwrite an existing object (collision should throw);
   * - treat [bytes] as untrusted binary and not log it.
   */
  store(input: { bytes: Buffer; contentType: string }): Promise<{ storageKey: string }>;

  /**
   * Resolve a storage key to an absolute filesystem path.
   * Intended for test/admin use; never expose this path to clients.
   */
  resolveAbsolutePath(storageKey: string): string;

  /**
   * Remove a previously-stored photo. No-op if the key does not exist.
   */
  remove(storageKey: string): Promise<void>;
}
