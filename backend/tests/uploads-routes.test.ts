import { type FastifyInstance } from 'fastify';
import FormData from 'form-data';
import { promises as fs } from 'node:fs';
import path from 'node:path';
import { tmpdir } from 'node:os';
import { randomBytes } from 'node:crypto';
import { PrismaClient, UserRole, TankType } from '@prisma/client';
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
import { ReservationService } from '../src/modules/reservation/reservation-service.js';
import { LocalPhotoStorage } from '../src/modules/uploads/local-photo-storage.js';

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

// Minimal valid PNG (1x1 transparent) header + IHDR + IDAT + IEND
const PNG_BYTES = Buffer.from([
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1f, 0x15, 0xc4, 0x89, 0x00, 0x00, 0x00,
  0x0d, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9c, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0d, 0x0a, 0x2d, 0xb4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4e, 0x44, 0xae, 0x42, 0x60, 0x82,
]);

const JPEG_BYTES = Buffer.from([
  0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46, 0x49, 0x46, 0x00, 0x01,
  0x01, 0x00, 0x00, 0x01, 0x00, 0x01, 0x00, 0x00, 0xff, 0xd9,
]);

async function createUser(phone: string, isActive = true): Promise<string> {
  const user = await prisma.user.create({
    data: { phone, role: UserRole.CLIENT, isActive },
    select: { id: true },
  });
  return user.id;
}

async function createTestStorageDir(): Promise<{
  dir: string;
  storage: LocalPhotoStorage;
}> {
  const dir = await fs.mkdtemp(
    path.join(tmpdir(), 'tempclean-uploads-test-'),
  );
  const storage = new LocalPhotoStorage(dir);
  return { dir, storage };
}

async function createApp(options: {
  storage: LocalPhotoStorage;
  maxFileSize?: number;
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
  const reservationService = new ReservationService(prisma);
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
    reservation: {
      prisma,
      reservationService,
      sessionService,
    },
    uploads: {
      prisma,
      sessionService,
      photoStorage: options.storage,
      ...(options.maxFileSize !== undefined
        ? { maxFileSizeBytes: options.maxFileSize }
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
  // form-data returns a stream-like body via getBuffer/getHeaders
  const headers = form.getHeaders();
  const payload = form.getBuffer();
  return { payload, headers };
}

describe('POST /uploads/reservation-photo', () => {
  let storage: LocalPhotoStorage;

  beforeEach(async () => {
    await prisma.reservationPhoto.deleteMany({});
    await prisma.reservationCleaningService.deleteMany({});
    await prisma.reservation.deleteMany({
      where: { client: { phone: { in: [...testPhones] } } },
    });
    await prisma.otpChallenge.deleteMany({
      where: { phone: { in: [...testPhones] } },
    });
    await prisma.session.deleteMany({
      where: { user: { phone: { in: [...testPhones] } } },
    });
    await prisma.user.deleteMany({
      where: { phone: { in: [...testPhones] } },
    });
    const created = await createTestStorageDir();
    storage = created.storage;
  });

  afterAll(async () => {
    await prisma.reservationPhoto.deleteMany({});
    await prisma.reservationCleaningService.deleteMany({});
    await prisma.reservation.deleteMany({
      where: { client: { phone: { in: [...testPhones] } } },
    });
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
    const { app } = await createApp({ storage });
    const { payload, headers } = buildMultipart(
      'photo.png',
      'image/png',
      PNG_BYTES,
    );
    const response = await app.inject({
      method: 'POST',
      url: '/uploads/reservation-photo',
      headers,
      payload,
    });
    expect(response.statusCode).toBe(401);
    expect(response.json().status).toBe('error');
    await app.close();
  });

  it('accepts a valid PNG and returns an opaque storage key', async () => {
    const phone = testPhone('60000001');
    await createUser(phone);
    const { app, delivery } = await createApp({ storage });
    const accessToken = await getAccessToken(app, delivery, phone);

    const { payload, headers } = buildMultipart(
      'photo.png',
      'image/png',
      PNG_BYTES,
    );
    const response = await app.inject({
      method: 'POST',
      url: '/uploads/reservation-photo',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });

    expect(response.statusCode).toBe(201);
    const body = response.json();
    expect(body.status).toBe('ok');
    expect(typeof body.storageKey).toBe('string');
    expect(body.storageKey.startsWith('reservation/')).toBe(true);
    expect(body.storageKey.endsWith('.png')).toBe(true);
    expect(body.storageKey).not.toContain('photo.png');
    // Must be a real file on disk
    const written = await fs.readFile(
      storage.resolveAbsolutePath(body.storageKey),
    );
    expect(written.length).toBe(PNG_BYTES.length);
    await app.close();
  });

  it('accepts JPEG uploads', async () => {
    const phone = testPhone('60000002');
    await createUser(phone);
    const { app, delivery } = await createApp({ storage });
    const accessToken = await getAccessToken(app, delivery, phone);

    const { payload, headers } = buildMultipart(
      'a.jpg',
      'image/jpeg',
      JPEG_BYTES,
    );
    const response = await app.inject({
      method: 'POST',
      url: '/uploads/reservation-photo',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });

    expect(response.statusCode).toBe(201);
    expect(response.json().storageKey.endsWith('.jpg')).toBe(true);
    await app.close();
  });

  it('rejects non-image MIME types with 400', async () => {
    const phone = testPhone('60000003');
    await createUser(phone);
    const { app, delivery } = await createApp({ storage });
    const accessToken = await getAccessToken(app, delivery, phone);

    const { payload, headers } = buildMultipart(
      'doc.pdf',
      'application/pdf',
      Buffer.from('%PDF-1.4\n'),
    );
    const response = await app.inject({
      method: 'POST',
      url: '/uploads/reservation-photo',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });

    expect(response.statusCode).toBe(400);
    expect(response.json().message).toMatch(/Unsupported image format/);
    await app.close();
  });

  it('rejects text/plain uploads with 400', async () => {
    const phone = testPhone('60000004');
    await createUser(phone);
    const { app, delivery } = await createApp({ storage });
    const accessToken = await getAccessToken(app, delivery, phone);

    const { payload, headers } = buildMultipart(
      'note.txt',
      'text/plain',
      Buffer.from('hello'),
    );
    const response = await app.inject({
      method: 'POST',
      url: '/uploads/reservation-photo',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });

    expect(response.statusCode).toBe(400);
    await app.close();
  });

  it('rejects uploads that exceed the configured max size with 413', async () => {
    const phone = testPhone('60000005');
    await createUser(phone);
    const { storage: smallStorage } = await createTestStorageDir();
    const { app, delivery } = await createApp({
      storage: smallStorage,
      maxFileSize: 1024,
    });
    const accessToken = await getAccessToken(app, delivery, phone);

    const big = Buffer.concat([
      PNG_BYTES,
      randomBytes(2048), // 2 KiB > 1 KiB limit
    ]);
    const { payload, headers } = buildMultipart('big.png', 'image/png', big);
    const response = await app.inject({
      method: 'POST',
      url: '/uploads/reservation-photo',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });

    expect(response.statusCode).toBe(413);
    expect(response.json().message).toMatch(/exceeds maximum size/);
    await app.close();
  });

  it('rejects when no file is present in the multipart body with 400', async () => {
    const phone = testPhone('60000006');
    await createUser(phone);
    const { app, delivery } = await createApp({ storage });
    const accessToken = await getAccessToken(app, delivery, phone);

    const form = new FormData();
    form.append('not-a-file', 'just a string');
    const headers = form.getHeaders();
    const payload = form.getBuffer();

    const response = await app.inject({
      method: 'POST',
      url: '/uploads/reservation-photo',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });

    expect(response.statusCode).toBe(400);
    await app.close();
  });

  it('generates a unique opaque key per upload (no client control)', async () => {
    const phone = testPhone('60000007');
    await createUser(phone);
    const { app, delivery } = await createApp({ storage });
    const accessToken = await getAccessToken(app, delivery, phone);

    const { payload, headers } = buildMultipart(
      'attempted-name.png',
      'image/png',
      PNG_BYTES,
    );

    const first = await app.inject({
      method: 'POST',
      url: '/uploads/reservation-photo',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });
    const second = await app.inject({
      method: 'POST',
      url: '/uploads/reservation-photo',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });

    expect(first.statusCode).toBe(201);
    expect(second.statusCode).toBe(201);
    const firstKey = first.json().storageKey as string;
    const secondKey = second.json().storageKey as string;
    // Server must not echo back the client-supplied filename
    expect(firstKey).not.toContain('attempted-name');
    expect(secondKey).not.toContain('attempted-name');
    // Two uploads of the same bytes must produce different keys
    expect(firstKey).not.toBe(secondKey);
    // And both files must exist on disk
    await fs.access(storage.resolveAbsolutePath(firstKey));
    await fs.access(storage.resolveAbsolutePath(secondKey));
    await app.close();
  });

  it('returned storageKey is accepted by POST /reservations (end-to-end)', async () => {
    const phone = testPhone('60000008');
    await createUser(phone);
    const { app, delivery } = await createApp({ storage });
    const accessToken = await getAccessToken(app, delivery, phone);

    const { payload, headers } = buildMultipart(
      'photo.png',
      'image/png',
      PNG_BYTES,
    );
    const uploadResponse = await app.inject({
      method: 'POST',
      url: '/uploads/reservation-photo',
      headers: { ...headers, authorization: `Bearer ${accessToken}` },
      payload,
    });
    expect(uploadResponse.statusCode).toBe(201);
    const storageKey = uploadResponse.json().storageKey as string;

    const wilaya = await prisma.wilaya.findFirst();
    if (!wilaya) throw new Error('No wilaya found in test DB');
    const nettoyage = await prisma.cleaningService.findUnique({
      where: { key: 'NETTOYAGE' },
    });
    if (!nettoyage) throw new Error('NETTOYAGE service missing');

    const reservationResponse = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: '123 Test Street',
        wilayaId: wilaya.id,
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: [nettoyage.id],
        photos: [
          { storageKey },
          { storageKey: 'reservation/second-photo.jpg' },
        ],
      },
    });

    expect(reservationResponse.statusCode).toBe(201);
    const reservationId = reservationResponse.json().reservation.id as string;

    const photos = await prisma.reservationPhoto.findMany({
      where: { reservationId },
    });
    expect(photos).toHaveLength(2);
    expect(photos.find((p) => p.storageKey === storageKey)).toBeTruthy();
    expect(photos.every((p) => p.type === 'RESERVATION')).toBe(true);
    await app.close();
  });
});
