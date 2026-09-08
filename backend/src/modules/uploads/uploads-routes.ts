import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import { createReadStream, promises as fs } from 'node:fs';
import { PrismaClient } from '@prisma/client';
import { createAuthenticationPreHandler } from '../../middleware/authenticate-request.js';
import { SessionService } from '../auth/session-service.js';
import {
  AvatarService,
  AvatarUserNotFoundError,
} from './avatar-service.js';
import type { PhotoStorage } from './photo-storage.js';

export const ALLOWED_PHOTO_CONTENT_TYPES = [
  'image/jpeg',
  'image/png',
  'image/webp',
] as const;

export const RESERVATION_PHOTO_MAX_BYTES = 10 * 1024 * 1024; // 10 MiB
export const AVATAR_MAX_BYTES = 5 * 1024 * 1024; // 5 MiB

/// Content type served back for a stored image, keyed by the extension
/// chosen from the fixed allow-list at store time.
const CONTENT_TYPE_BY_EXTENSION: Readonly<Record<string, string>> = {
  jpg: 'image/jpeg',
  png: 'image/png',
  webp: 'image/webp',
};

export interface UploadRouteDependencies {
  prisma: PrismaClient;
  sessionService: SessionService;
  photoStorage: PhotoStorage;
  avatarStorage?: PhotoStorage;
  avatarService?: AvatarService;
  maxFileSizeBytes?: number;
  avatarMaxFileSizeBytes?: number;
}

export function registerUploadRoutes(
  app: FastifyInstance,
  dependencies: UploadRouteDependencies,
): void {
  const {
    prisma,
    sessionService,
    photoStorage,
    avatarStorage,
    avatarService,
    maxFileSizeBytes = RESERVATION_PHOTO_MAX_BYTES,
    avatarMaxFileSizeBytes = AVATAR_MAX_BYTES,
  } = dependencies;

  const authenticationPreHandler = createAuthenticationPreHandler(
    prisma,
    sessionService,
  );

  app.post(
    '/uploads/reservation-photo',
    { preHandler: authenticationPreHandler },
    async (request: FastifyRequest, reply: FastifyReply) => {
      const authenticatedUser = request.authenticatedUser;
      if (!authenticatedUser) {
        await reply.code(401).send({
          status: 'error',
          message: 'Authentication required',
        });
        return;
      }

      // `request.file` is set by @fastify/multipart when a single file is
      // uploaded. We use a non-array call to require exactly one file.
      const file = await request.file().catch(() => null);
      if (!file) {
        await reply.code(400).send({
          status: 'error',
          message: 'A photo file is required (multipart/form-data, field "file")',
        });
        return;
      }

      const contentType = normalizeContentType(file.mimetype);
      if (!ALLOWED_PHOTO_CONTENT_TYPES.includes(contentType as never)) {
        await reply.code(400).send({
          status: 'error',
          message: 'Unsupported image format. Allowed: JPEG, PNG, WebP.',
        });
        return;
      }

      const chunks: Buffer[] = [];
      let totalBytes = 0;
      for await (const chunk of file.file) {
        const buffer = toBuffer(chunk);
        totalBytes += buffer.length;
        if (totalBytes > maxFileSizeBytes) {
          await reply.code(413).send({
            status: 'error',
            message: `Photo exceeds maximum size of ${maxFileSizeBytes} bytes`,
          });
          return;
        }
        chunks.push(buffer);
      }

      let storageKey: string;
      try {
        const result = await photoStorage.store({
          bytes: Buffer.concat(chunks, totalBytes),
          contentType,
        });
        storageKey = result.storageKey;
      } catch {
        await reply.code(500).send({
          status: 'error',
          message: 'Failed to store photo',
        });
        return;
      }

      await reply.code(201).send({
        status: 'ok',
        storageKey,
      });
    },
  );

  // ─── Avatar endpoints ────────────────────────────────────────────────
  // Registered only when avatar storage + service are wired up.

  if (avatarStorage !== undefined && avatarService !== undefined) {
    registerAvatarRoutes(
      app,
      authenticationPreHandler,
      prisma,
      avatarService,
      avatarStorage,
      avatarMaxFileSizeBytes,
    );
  }
}

function registerAvatarRoutes(
  app: FastifyInstance,
  authenticationPreHandler: (
    request: FastifyRequest,
    reply: FastifyReply,
  ) => Promise<void>,
  prisma: PrismaClient,
  avatarService: AvatarService,
  avatarStorage: PhotoStorage,
  avatarMaxFileSizeBytes: number,
): void {
  // POST /uploads/avatar — store a new avatar for the authenticated user.
  // The user id comes ONLY from the access token; a client-supplied
  // userId is never accepted (multipart form data is ignored).
  app.post(
    '/uploads/avatar',
    { preHandler: authenticationPreHandler },
    async (request: FastifyRequest, reply: FastifyReply) => {
      const authenticatedUser = request.authenticatedUser;
      if (!authenticatedUser) {
        await reply.code(401).send({
          status: 'error',
          message: 'Authentication required',
        });
        return;
      }

      const file = await request.file().catch(() => null);
      if (!file) {
        await reply.code(400).send({
          status: 'error',
          message: 'An avatar file is required (multipart/form-data, field "file")',
        });
        return;
      }

      const contentType = normalizeContentType(file.mimetype);
      if (!ALLOWED_PHOTO_CONTENT_TYPES.includes(contentType as never)) {
        await reply.code(400).send({
          status: 'error',
          message: 'Unsupported image format. Allowed: JPEG, PNG, WebP.',
        });
        return;
      }

      const chunks: Buffer[] = [];
      let totalBytes = 0;
      for await (const chunk of file.file) {
        const buffer = toBuffer(chunk);
        totalBytes += buffer.length;
        if (totalBytes > avatarMaxFileSizeBytes) {
          await reply.code(413).send({
            status: 'error',
            message: `Avatar exceeds maximum size of ${avatarMaxFileSizeBytes} bytes`,
          });
          return;
        }
        chunks.push(buffer);
      }

      const bytes = Buffer.concat(chunks, totalBytes);

      // Validate the actual content, not just the claimed MIME type, so
      // a mislabeled non-image is rejected before it reaches storage.
      if (!hasValidImageSignature(bytes, contentType)) {
        await reply.code(400).send({
          status: 'error',
          message: 'Uploaded content does not match the declared image format',
        });
        return;
      }

      try {
        const result = await avatarService.upload(authenticatedUser.id, {
          bytes,
          contentType,
        });
        await reply.code(201).send({
          status: 'ok',
          avatarUrl: result.avatarUrl,
        });
      } catch (error) {
        if (error instanceof AvatarUserNotFoundError) {
          await reply.code(404).send({
            status: 'error',
            message: 'User not found',
          });
          return;
        }
        await reply.code(500).send({
          status: 'error',
          message: 'Failed to store avatar',
        });
        return;
      }
    },
  );

  // DELETE /uploads/avatar — remove the authenticated user's avatar.
  // Idempotent: removing with no avatar stored is still a 200.
  app.delete(
    '/uploads/avatar',
    { preHandler: authenticationPreHandler },
    async (request: FastifyRequest, reply: FastifyReply) => {
      const authenticatedUser = request.authenticatedUser;
      if (!authenticatedUser) {
        await reply.code(401).send({
          status: 'error',
          message: 'Authentication required',
        });
        return;
      }

      try {
        const { removed } = await avatarService.remove(authenticatedUser.id);
        await reply.send({ status: 'ok', removed });
      } catch (error) {
        if (error instanceof AvatarUserNotFoundError) {
          await reply.code(404).send({
            status: 'error',
            message: 'User not found',
          });
          return;
        }
        throw error;
      }
    },
  );

  // GET /uploads/avatar/* — retrieve the authenticated user's own avatar
  // file. The wildcard carries the full storage key ("avatar/<uuid>.png")
  // so the URL is exactly `avatarUrl` from GET /users/me. The key is
  // opaque and ownership is enforced against the user's stored reference
  // BEFORE any file access, so a client can never read another user's
  // avatar or traverse the filesystem.
  app.get<{ Params: { '*': string } }>(
    '/uploads/avatar/*',
    { preHandler: authenticationPreHandler },
    async (
      request: FastifyRequest<{ Params: { '*': string } }>,
      reply: FastifyReply,
    ) => {
      const authenticatedUser = request.authenticatedUser;
      if (!authenticatedUser) {
        await reply.code(401).send({
          status: 'error',
          message: 'Authentication required',
        });
        return;
      }

      const storageKey = request.params['*'];
      if (typeof storageKey !== 'string' || storageKey.length === 0) {
        await reply.code(404).send({
          status: 'error',
          message: 'Avatar not found',
        });
        return;
      }

      const owner = await prisma.user.findFirst({
        where: { id: authenticatedUser.id, avatarStorageKey: storageKey },
        select: { id: true },
      });
      if (!owner) {
        await reply.code(404).send({
          status: 'error',
          message: 'Avatar not found',
        });
        return;
      }

      let absolutePath: string;
      try {
        absolutePath = avatarStorage.resolveAbsolutePath(storageKey);
      } catch {
        await reply.code(404).send({
          status: 'error',
          message: 'Avatar not found',
        });
        return;
      }

      let fileHandle;
      try {
        fileHandle = await fs.open(absolutePath, 'r');
      } catch (error) {
        if (isNodeNotFoundError(error)) {
          await reply.code(404).send({
            status: 'error',
            message: 'Avatar not found',
          });
          return;
        }
        throw error;
      }
      await fileHandle.close();

      const extension = storageKey.split('.').pop() ?? '';
      await reply
        .header(
          'content-type',
          CONTENT_TYPE_BY_EXTENSION[extension] ?? 'application/octet-stream',
        )
        .header('cache-control', 'private, max-age=3600')
        .send(createReadStream(absolutePath));
    },
  );
}

function normalizeContentType(raw: string | undefined | null): string {
  if (!raw) return '';
  const semi = raw.indexOf(';');
  return (semi === -1 ? raw : raw.slice(0, semi)).trim().toLowerCase();
}

function toBuffer(chunk: unknown): Buffer {
  if (Buffer.isBuffer(chunk)) return chunk;
  if (chunk instanceof Uint8Array) return Buffer.from(chunk);
  throw new Error('Unexpected upload chunk type');
}

function isNodeNotFoundError(error: unknown): boolean {
  return (
    typeof error === 'object' &&
    error !== null &&
    'code' in error &&
    (error as { code: unknown }).code === 'ENOENT'
  );
}

/// Lightweight magic-byte verification: the first bytes of the uploaded
/// content must match the declared image format.
function hasValidImageSignature(bytes: Buffer, contentType: string): boolean {
  if (bytes.length < 12) return false;
  switch (contentType) {
    case 'image/jpeg':
      return bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff;
    case 'image/png':
      return (
        bytes[0] === 0x89 &&
        bytes[1] === 0x50 &&
        bytes[2] === 0x4e &&
        bytes[3] === 0x47
      );
    case 'image/webp':
      return (
        bytes.toString('latin1', 0, 4) === 'RIFF' &&
        bytes.toString('latin1', 8, 12) === 'WEBP'
      );
    default:
      return false;
  }
}