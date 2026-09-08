import { type FastifyInstance } from 'fastify';
import FormData from 'form-data';
import { promises as fs } from 'node:fs';
import path from 'node:path';
import { tmpdir } from 'node:os';
import { randomBytes } from 'node:crypto';
import { PrismaClient, UserRole } from '@prisma/client';
import { afterAll, beforeEach, describe, expect, it } from 'vitest';
import { buildApp } from '../src/app.js';
import { AuthRateLimiter } from '../src/middleware/auth-rate-limiter.js';
import { AuthenticationService } from '../src/modules/auth/authentication-service.js';
import {
  OtpService,
  type OtpDeliveryProvider,
  type OtpServiceConfig,
} from '../src/modules/auth/otp-service.js';
import { RegistrationService } from '../src/modules/auth/registration-service.js';
import { SessionService } from '../src/modules/auth/session-service.js';
import { AvatarService } from '../src/modules/uploads/avatar-service.js';
import { LocalPhotoStorage } from '../src/modules/uploads/local-photo-storage.js';
import { UserProfileService } from '../src/modules/user/user-service.js';

const prisma = new PrismaClient();
const testPhones = new Set<string>();
const otpConfig: OtpServiceConfig = {
  otpPepper: 'test-only-otp-pepper-that-is-at-least-32-chars',
  otpTtlSeconds: 300,
  otpMaxAttempts: 5,
  otpResendCooldownSeconds: 60,
};
const sessionConfig = {
  accessTokenSecret: 'test-only-access-token-secret-at-least-32-chars',
  accessTokenTtlSeconds: 900,
  refreshTokenTtlDays: 30,
};

class CapturingDeliveryProvider implements OtpDeliveryProvider {
  lastCode: string | undefined;

  async send(_phone: string, code: string): Promise<void> {
    this.lastCode = code;
  }
}

function testPhone(suffix: string): string {
  const phone = `+2136${suffix.padStart(8, '0')}`;
  testPhones.add(phone);
  return phone;
}

// Minimal valid PNG (1x1 transparent)
const PNG_BYTES = Buffer.from([
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d, 0x49,
  0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06,
  0x00, 0x00, 0x00, 0x1f, 0x15, 0xc4, 0x89, 0x00, 0x00, 0x00, 0x0d, 0x49, 0x44,
  0x41, 0x54, 0x78, 0x9c, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, 0x0d,
  0x0a, 0x2d, 0xb4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4e, 0x44, 0xae, 0x42,
  0x60, 0x82,
]);

const JPEG_BYTES = Buffer.from([
  0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46, 0x49, 0x46, 0x00, 0x01, 0x01,
  0x00, 0x00, 0x01, 0x00, 0x01, 0x00, 0x00, 0xff, 0xd9,
]);

async function createUser(phone: string, isActive = true): Promise<string> {
  const user = await prisma.user.create({
    data: { phone, role: UserRole.CLIENT, isActive },
    select: { id: true },
  });
  return user.id;
}

async function createTestStorageDirs(): Promise<{
  dir: string;
  storage: LocalPhotoStorage;
  avatarStorage: LocalPhotoStorage;
}> {
  const dir = await fs.mkdtemp(path.join(tmpdir(), 'tempclean-avatar-test-'));
  const storage = new LocalPhotoStorage(dir);
  const avatarStorage = new LocalPhotoStorage(dir, 'avatar/');
  return { dir, storage, avatarStorage };
}

async function createApp(options: {
  storage: LocalPhotoStorage;
  avatarStorage: LocalPhotoStorage;
  avatarMaxFileSize?: number;
}): Promise<{
  app: FastifyInstance;
  delivery: CapturingDeliveryProvider;
}> {
  const delivery = new CapturingDeliveryProvider();
  const otpService = new OtpService(
    prisma,
    delivery,
    otpConfig,
    undefined,
    () => '123456',
  );
  const sessionService = new SessionService(prisma, sessionConfig);
  const app = buildApp({
    prisma,
    auth: {
      prisma,
      otpService,
      authenticationService: new AuthenticationService(
        prisma,
        otpService,
        sessionService,
      ),
      sessionService,
      registrationService: new RegistrationService(prisma),
      rateLimiter: new AuthRateLimiter(),
    },
    user: {
      prisma,
      userProfileService: new UserProfileService(prisma),
      sessionService,
    },
    uploads: {
      prisma,
      sessionService,
      photoStorage: options.storage,
      avatarStorage: options.avatarStorage,
      avatarService: new AvatarService(prisma, options.avatarStorage),
      ...(options.avatarMaxFileSize !== undefined
        ? { avatarMaxFileSizeBytes: options.avatarMaxFileSize }
        : {}),
    },
  });
  await app.ready();
  return { app, delivery };
}

async function getAccessToken(
  app: FastifyInstance,
  delivery: CapturingDeliveryProvider,
  phone: string,
): Promise<string> {
  const otpResponse = await app.inject({
    method: 'POST',
    url: '/auth/otp/request',
    payload: { phone },
  });
  const verifyResponse = await app.inject({
    method: 'POST',
    url: '/auth/otp/verify',
    payload: {
      phone,
      challengeId: otpResponse.json().challengeId,
      code: delivery.lastCode,
    },
  });
  return verifyResponse.json().accessToken;
}

function buildMultipart(
  filename: string,
  contentType: string,
  data: Buffer,
): { payload: Buffer; headers: Record<string, string> } {
  const form = new FormData();
  form.append('file', data, { filename, contentType });
  const headers = form.getHeaders();
  const payload = form.getBuffer();
  return { payload, headers };
}

describe('avatar endpoints', () => {
  let storage: LocalPhotoStorage;
  let avatarStorage: LocalPhotoStorage;

  beforeEach(async () => {
    await prisma.otpChallenge.deleteMany({
      where: { phone: { in: [...testPhones] } },
    });
    await prisma.session.deleteMany({
      where: { user: { phone: { in: [...testPhones] } } },
    });
    await prisma.user.deleteMany({
      where: { phone: { in: [...testPhones] } },
    });
    const dirs = await createTestStorageDirs();
    storage = dirs.storage;
    avatarStorage = dirs.avatarStorage;
  });

  afterAll(async () => {
    await prisma.otpChallenge.deleteMany({
      where: { phone: { in: [...testPhones] } },
    });
    await prisma.session.deleteMany({
      where: { user: { phone: { in: [...testPhones] } } },
    });
    await prisma.user.deleteMany({
      where: { phone: { in: [...testPhones] } },
    });
    await prisma.$disconnect();
  });

  it('rejects unauthenticated uploads with 401', async () => {
    const { app } = await createApp({ storage, avatarStorage });
    const { payload, headers } = buildMultipart(
      'avatar.png',
      'image/png',
      PNG_BYTES,
    );
    const response = await app.inject({
      method: 'POST',
      url: '/uploads/avatar',
      headers,
      payload,
    });
    expect(response.statusCode).toBe(401);
    expect(response.json()).toEqual({
      status: 'error',
      message: 'Authentication required',
    });
    await app.close();
  });

  it('accepts a valid PNG, associates it with the authenticated user, and returns an avatarUrl', async () => {
    const phone = testPhone('60000001');
    const userId = await createUser(phone);
    const { app, delivery } = await createApp({ storage, avatarStorage });
    const accessToken = await getAccessToken(app, delivery, phone);

    const { payload, headers } = buildMultipart(
      'avatar.png',
      'image/png',
      PNG_BYTES,
    );
    const response = await app.inject({
      method: 'POST',
      url: '/uploads/avatar',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });

    expect(response.statusCode).toBe(201);
    const body = response.json();
    expect(body.status).toBe('ok');
    // Response exposes a relative API reference, never a filesystem path.
    expect(body.avatarUrl).toMatch(
      /^\/uploads\/avatar\/avatar\/[0-9a-f-]+\.png$/,
    );
    expect(body.avatarUrl).not.toContain('avatar.png');
    expect(body.avatarUrl).not.toContain('\\');
    expect(body.avatarUrl).not.toContain('..');

    const user = await prisma.user.findUnique({ where: { id: userId } });
    expect(user?.avatarStorageKey).toBe(
      body.avatarUrl.replace('/uploads/avatar/', ''),
    );

    const written = await fs.readFile(
      avatarStorage.resolveAbsolutePath(user!.avatarStorageKey!),
    );
    expect(written.equals(PNG_BYTES)).toBe(true);
    await app.close();
  });

  it('generates an opaque storage key, ignoring the client filename', async () => {
    const phone = testPhone('60000002');
    await createUser(phone);
    const { app, delivery } = await createApp({ storage, avatarStorage });
    const accessToken = await getAccessToken(app, delivery, phone);

    const { payload, headers } = buildMultipart(
      '../../../../etc/passwd.png',
      'image/png',
      PNG_BYTES,
    );
    const response = await app.inject({
      method: 'POST',
      url: '/uploads/avatar',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });

    expect(response.statusCode).toBe(201);
    const key = response.json().avatarUrl.replace('/uploads/avatar/', '');
    expect(key).toMatch(/^avatar\/[0-9a-f-]+\.png$/);
    expect(key).not.toContain('etc');
    expect(key).not.toContain('..');
    await app.close();
  });

  it('accepts JPEG avatars', async () => {
    const phone = testPhone('60000003');
    await createUser(phone);
    const { app, delivery } = await createApp({ storage, avatarStorage });
    const accessToken = await getAccessToken(app, delivery, phone);

    const { payload, headers } = buildMultipart(
      'a.jpg',
      'image/jpeg',
      JPEG_BYTES,
    );
    const response = await app.inject({
      method: 'POST',
      url: '/uploads/avatar',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });

    expect(response.statusCode).toBe(201);
    expect(response.json().avatarUrl).toMatch(/\.jpg$/);
    await app.close();
  });

  it('rejects unsupported MIME types with 400', async () => {
    const phone = testPhone('60000004');
    await createUser(phone);
    const { app, delivery } = await createApp({ storage, avatarStorage });
    const accessToken = await getAccessToken(app, delivery, phone);

    const { payload, headers } = buildMultipart(
      'avatar.pdf',
      'application/pdf',
      Buffer.from('%PDF-1.4\n'),
    );
    const response = await app.inject({
      method: 'POST',
      url: '/uploads/avatar',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });

    expect(response.statusCode).toBe(400);
    expect(response.json().message).toMatch(/Unsupported image format/);
    await app.close();
  });

  it('rejects content that does not match the declared image type (magic bytes)', async () => {
    const phone = testPhone('60000005');
    await createUser(phone);
    const { app, delivery } = await createApp({ storage, avatarStorage });
    const accessToken = await getAccessToken(app, delivery, phone);

    // Claimed PNG, actual content is plain text — must be rejected even
    // though the MIME header is valid.
    const { payload, headers } = buildMultipart(
      'fake.png',
      'image/png',
      Buffer.from('this is definitely not a png image'),
    );
    const response = await app.inject({
      method: 'POST',
      url: '/uploads/avatar',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });

    expect(response.statusCode).toBe(400);
    expect(response.json().message).toMatch(/does not match/);
    await app.close();
  });

  it('rejects oversized avatars with 413', async () => {
    const phone = testPhone('60000006');
    await createUser(phone);
    const { app, delivery } = await createApp({
      storage,
      avatarStorage,
      avatarMaxFileSize: 1024,
    });
    const accessToken = await getAccessToken(app, delivery, phone);

    const big = Buffer.concat([PNG_BYTES, randomBytes(2048)]);
    const { payload, headers } = buildMultipart('big.png', 'image/png', big);
    const response = await app.inject({
      method: 'POST',
      url: '/uploads/avatar',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });

    expect(response.statusCode).toBe(413);
    expect(response.json().message).toMatch(/exceeds maximum size/);
    await app.close();
  });

  it('ignores any client-supplied userId in the multipart body', async () => {
    const phone = testPhone('60000007');
    await createUser(phone);
    const { app, delivery } = await createApp({ storage, avatarStorage });
    const accessToken = await getAccessToken(app, delivery, phone);

    const form = new FormData();
    form.append('file', PNG_BYTES, {
      filename: 'a.png',
      contentType: 'image/png',
    });
    form.append('userId', 'someone-elses-id');
    const response = await app.inject({
      method: 'POST',
      url: '/uploads/avatar',
      headers: { ...form.getHeaders(), authorization: `Bearer ${accessToken}` },
      payload: form.getBuffer(),
    });

    expect(response.statusCode).toBe(201);
    const user = await prisma.user.findFirst({
      where: { phone },
      select: { avatarStorageKey: true },
    });
    expect(user?.avatarStorageKey).not.toBeNull();
    await app.close();
  });

  it('replaces an existing avatar and removes the previous file', async () => {
    const phone = testPhone('60000008');
    const userId = await createUser(phone);
    const { app, delivery } = await createApp({ storage, avatarStorage });
    const accessToken = await getAccessToken(app, delivery, phone);

    const firstMp = buildMultipart('one.png', 'image/png', PNG_BYTES);
    const first = await app.inject({
      method: 'POST',
      url: '/uploads/avatar',
      headers: { ...firstMp.headers, authorization: `Bearer ${accessToken}` },
      payload: firstMp.payload,
    });
    expect(first.statusCode).toBe(201);
    const firstKey = first.json().avatarUrl.replace('/uploads/avatar/', '');

    const secondMp = buildMultipart('two.jpg', 'image/jpeg', JPEG_BYTES);
    const second = await app.inject({
      method: 'POST',
      url: '/uploads/avatar',
      headers: { ...secondMp.headers, authorization: `Bearer ${accessToken}` },
      payload: secondMp.payload,
    });
    expect(second.statusCode).toBe(201);
    const secondKey = second.json().avatarUrl.replace('/uploads/avatar/', '');

    expect(secondKey).not.toBe(firstKey);

    const user = await prisma.user.findUnique({ where: { id: userId } });
    expect(user?.avatarStorageKey).toBe(secondKey);

    // The old file must be gone; the new one must exist.
    await expect(
      fs.stat(avatarStorage.resolveAbsolutePath(firstKey)),
    ).rejects.toMatchObject({ code: 'ENOENT' });
    const written = await fs.readFile(
      avatarStorage.resolveAbsolutePath(secondKey),
    );
    expect(written.equals(JPEG_BYTES)).toBe(true);
    await app.close();
  });

  it('removes the avatar and is idempotent', async () => {
    const phone = testPhone('60000009');
    const userId = await createUser(phone);
    const { app, delivery } = await createApp({ storage, avatarStorage });
    const accessToken = await getAccessToken(app, delivery, phone);

    const { payload, headers } = buildMultipart(
      'a.png',
      'image/png',
      PNG_BYTES,
    );
    const upload = await app.inject({
      method: 'POST',
      url: '/uploads/avatar',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });
    const key = upload.json().avatarUrl.replace('/uploads/avatar/', '');

    const first = await app.inject({
      method: 'DELETE',
      url: '/uploads/avatar',
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(first.statusCode).toBe(200);
    expect(first.json()).toEqual({ status: 'ok', removed: true });

    const user = await prisma.user.findUnique({ where: { id: userId } });
    expect(user?.avatarStorageKey).toBeNull();
    await expect(
      fs.stat(avatarStorage.resolveAbsolutePath(key)),
    ).rejects.toMatchObject({ code: 'ENOENT' });

    // Idempotent: removing again succeeds with removed:false.
    const second = await app.inject({
      method: 'DELETE',
      url: '/uploads/avatar',
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(second.statusCode).toBe(200);
    expect(second.json()).toEqual({ status: 'ok', removed: false });
    await app.close();
  });

  it('rejects unauthenticated remove with 401', async () => {
    const { app } = await createApp({ storage, avatarStorage });
    const response = await app.inject({
      method: 'DELETE',
      url: '/uploads/avatar',
    });
    expect(response.statusCode).toBe(401);
    await app.close();
  });

  it('enforces user isolation: one user cannot read another user avatar', async () => {
    const phoneA = testPhone('60000010');
    const phoneB = testPhone('60000011');
    await createUser(phoneA);
    await createUser(phoneB);
    const { app, delivery } = await createApp({ storage, avatarStorage });

    const tokenA = await getAccessToken(app, delivery, phoneA);
    const tokenB = await getAccessToken(app, delivery, phoneB);

    const { payload, headers } = buildMultipart(
      'a.png',
      'image/png',
      PNG_BYTES,
    );
    const upload = await app.inject({
      method: 'POST',
      url: '/uploads/avatar',
      headers: { ...headers, authorization: `Bearer ${tokenA}` },
      payload,
    });
    const avatarUrl = upload.json().avatarUrl as string;

    // B cannot fetch A's avatar.
    const fetchAsB = await app.inject({
      method: 'GET',
      url: avatarUrl,
      headers: { authorization: `Bearer ${tokenB}` },
    });
    expect(fetchAsB.statusCode).toBe(404);

    // A can fetch it.
    const fetchAsA = await app.inject({
      method: 'GET',
      url: avatarUrl,
      headers: { authorization: `Bearer ${tokenA}` },
    });
    expect(fetchAsA.statusCode).toBe(200);

    // B's delete only ever touches B's own (empty) avatar.
    const deleteAsB = await app.inject({
      method: 'DELETE',
      url: '/uploads/avatar',
      headers: { authorization: `Bearer ${tokenB}` },
    });
    expect(deleteAsB.json()).toEqual({ status: 'ok', removed: false });

    const userA = await prisma.user.findFirst({
      where: { phone: phoneA },
      select: { avatarStorageKey: true },
    });
    expect(userA?.avatarStorageKey).not.toBeNull();
    await app.close();
  });

  it('GET /users/me reflects the avatar state', async () => {
    const phone = testPhone('60000012');
    await createUser(phone);
    const { app, delivery } = await createApp({ storage, avatarStorage });
    const accessToken = await getAccessToken(app, delivery, phone);

    const before = await app.inject({
      method: 'GET',
      url: '/users/me',
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(before.json().user.avatarUrl).toBeNull();

    const { payload, headers } = buildMultipart(
      'a.png',
      'image/png',
      PNG_BYTES,
    );
    const upload = await app.inject({
      method: 'POST',
      url: '/uploads/avatar',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });
    const avatarUrl = upload.json().avatarUrl as string;

    const afterUpload = await app.inject({
      method: 'GET',
      url: '/users/me',
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(afterUpload.json().user.avatarUrl).toBe(avatarUrl);

    await app.inject({
      method: 'DELETE',
      url: '/uploads/avatar',
      headers: { authorization: `Bearer ${accessToken}` },
    });

    const afterRemove = await app.inject({
      method: 'GET',
      url: '/users/me',
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(afterRemove.json().user.avatarUrl).toBeNull();
    await app.close();
  });

  it('returns the stored image bytes for the owner', async () => {
    const phone = testPhone('60000013');
    await createUser(phone);
    const { app, delivery } = await createApp({ storage, avatarStorage });
    const accessToken = await getAccessToken(app, delivery, phone);

    const { payload, headers } = buildMultipart(
      'a.png',
      'image/png',
      PNG_BYTES,
    );
    const upload = await app.inject({
      method: 'POST',
      url: '/uploads/avatar',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });
    const avatarUrl = upload.json().avatarUrl as string;

    const fetch = await app.inject({
      method: 'GET',
      url: avatarUrl,
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(fetch.statusCode).toBe(200);
    expect(fetch.headers['content-type']).toBe('image/png');
    expect(fetch.rawPayload.equals(PNG_BYTES)).toBe(true);
    await app.close();
  });

  it('returns 404 for a storage key the user never had (path traversal included)', async () => {
    const phone = testPhone('60000014');
    await createUser(phone);
    const { app, delivery } = await createApp({ storage, avatarStorage });
    const accessToken = await getAccessToken(app, delivery, phone);

    for (const key of [
      'avatar/00000000-0000-0000-0000-000000000000.png',
      '..%2F..%2Fetc%2Fpasswd',
      'reservation/00000000-0000-0000-0000-000000000000.jpg',
      'avatar',
    ]) {
      const response = await app.inject({
        method: 'GET',
        url: `/uploads/avatar/${key}`,
        headers: { authorization: `Bearer ${accessToken}` },
      });
      expect(response.statusCode).toBe(404);
    }

    await app.close();
  });

  it('rejects unauthenticated avatar retrieval with 401', async () => {
    const { app } = await createApp({ storage, avatarStorage });
    const response = await app.inject({
      method: 'GET',
      url: '/uploads/avatar/avatar/00000000-0000-0000-0000-000000000000.png',
    });
    expect(response.statusCode).toBe(401);
    await app.close();
  });
});
