import { type FastifyInstance } from 'fastify';
import { promises as fs } from 'node:fs';
import path from 'node:path';
import { tmpdir } from 'node:os';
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

// Minimal valid PNG (1x1 transparent) — signature + IHDR + IDAT + IEND.
const PNG_BYTES = Buffer.from([
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1f, 0x15, 0xc4, 0x89, 0x00, 0x00, 0x00,
  0x0d, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9c, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0d, 0x0a, 0x2d, 0xb4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4e, 0x44, 0xae, 0x42, 0x60, 0x82,
]);

async function createUser(phone: string): Promise<string> {
  const user = await prisma.user.create({
    data: { phone, role: UserRole.CLIENT, isActive: true },
    select: { id: true },
  });
  return user.id;
}

describe('GET /reservations/:id/photos/:photoId', () => {
  let app: FastifyInstance;
  let delivery: CapturingDeliveryProvider;
  let storageDir: string;
  let storage: LocalPhotoStorage;
  let wilayaId: number;
  let serviceNettoyageId: string;

  async function createAppWithStorage(): Promise<void> {
    delivery = new CapturingDeliveryProvider();
    const otpService = new OtpService(
      prisma,
      delivery,
      otpConfig,
      undefined,
      () => '123456',
    );
    const sessionService = new SessionService(prisma, sessionConfig);
    const reservationService = new ReservationService(prisma);
    app = buildApp({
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
        photoStorage: storage,
      },
    });
    await app.ready();
  }

  async function getAccessToken(phone: string): Promise<string> {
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

  /** Creates a reservation whose 2 photos are REAL stored files. */
  async function createReservationWithPhotos(
    phone: string,
  ): Promise<{ reservationId: string; photoIds: string[]; accessToken: string }> {
    const keys: string[] = [];
    for (let i = 0; i < 2; i++) {
      const { storageKey } = await storage.store({
        bytes: PNG_BYTES,
        contentType: 'image/png',
      });
      keys.push(storageKey);
    }

    const accessToken = await getAccessToken(phone);
    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: 'Cité 200 logts',
        wilayaId,
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: [serviceNettoyageId],
        photos: keys.map((k) => ({ storageKey: k })),
      },
    });
    expect(response.statusCode).toBe(201);
    const reservationId = response.json().reservation.id as string;

    const detailResponse = await app.inject({
      method: 'GET',
      url: `/reservations/${reservationId}`,
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(detailResponse.statusCode).toBe(200);
    const photoIds = detailResponse.json().reservation.photoIds as string[];
    expect(photoIds).toHaveLength(2);
    return { reservationId, photoIds, accessToken };
  }

  beforeEach(async () => {
    // Cleanup test-phone scoped rows.
    const testReservationIds = await prisma.reservation.findMany({
      where: { client: { phone: { in: [...testPhones] } } },
      select: { id: true },
    });
    const ids = testReservationIds.map((r) => r.id);
    if (ids.length > 0) {
      await prisma.reservationPhoto.deleteMany({
        where: { reservationId: { in: ids } },
      });
      await prisma.reservationCleaningService.deleteMany({
        where: { reservationId: { in: ids } },
      });
    }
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

    const wilaya = await prisma.wilaya.findFirst();
    if (!wilaya) throw new Error('No wilaya found in test DB');
    wilayaId = wilaya.id;
    const nettoyage = await prisma.cleaningService.findUnique({
      where: { key: 'NETTOYAGE' },
    });
    if (!nettoyage) throw new Error('NETTOYAGE service not seeded');
    serviceNettoyageId = nettoyage.id;

    storageDir = await fs.mkdtemp(
      path.join(tmpdir(), 'tempclean-res-photos-test-'),
    );
    storage = new LocalPhotoStorage(storageDir);
    await createAppWithStorage();
  });

  afterAll(async () => {
    const testReservationIds = await prisma.reservation.findMany({
      where: { client: { phone: { in: [...testPhones] } } },
      select: { id: true },
    });
    const ids = testReservationIds.map((r) => r.id);
    if (ids.length > 0) {
      await prisma.reservationPhoto.deleteMany({
        where: { reservationId: { in: ids } },
      });
      await prisma.reservationCleaningService.deleteMany({
        where: { reservationId: { in: ids } },
      });
    }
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
    await fs.rm(storageDir, { recursive: true, force: true });
    await prisma.$disconnect();
  });

  it('returns the stored image bytes to the owning client', async () => {
    const phone = testPhone('70000010');
    await createUser(phone);
    const { reservationId, photoIds, accessToken } =
      await createReservationWithPhotos(phone);

    const response = await app.inject({
      method: 'GET',
      url: `/reservations/${reservationId}/photos/${photoIds[0]}`,
      headers: { authorization: `Bearer ${accessToken}` },
    });

    expect(response.statusCode).toBe(200);
    expect(response.headers['content-type']).toBe('image/png');
    expect(response.rawPayload.length).toBe(PNG_BYTES.length);
  });

  it('serves each photo of a reservation by its own id', async () => {
    const phone = testPhone('70000020');
    await createUser(phone);
    const { reservationId, photoIds, accessToken } =
      await createReservationWithPhotos(phone);

    for (const photoId of photoIds) {
      const response = await app.inject({
        method: 'GET',
        url: `/reservations/${reservationId}/photos/${photoId}`,
        headers: { authorization: `Bearer ${accessToken}` },
      });
      expect(response.statusCode).toBe(200);
    }
  });

  it('rejects an unauthenticated request with 401', async () => {
    const phone = testPhone('70000030');
    await createUser(phone);
    const { reservationId, photoIds } = await createReservationWithPhotos(phone);

    const response = await app.inject({
      method: 'GET',
      url: `/reservations/${reservationId}/photos/${photoIds[0]}`,
    });

    expect(response.statusCode).toBe(401);
  });

  it('hides another client’s photo behind 404', async () => {
    const ownerPhone = testPhone('70000040');
    const intruderPhone = testPhone('70000041');
    await createUser(ownerPhone);
    await createUser(intruderPhone);
    const { reservationId, photoIds } =
      await createReservationWithPhotos(ownerPhone);
    const intruderToken = await getAccessToken(intruderPhone);

    const response = await app.inject({
      method: 'GET',
      url: `/reservations/${reservationId}/photos/${photoIds[0]}`,
      headers: { authorization: `Bearer ${intruderToken}` },
    });

    expect(response.statusCode).toBe(404);
  });

  it('returns 404 for an unknown photo id on a real reservation', async () => {
    const phone = testPhone('70000050');
    await createUser(phone);
    const { reservationId, accessToken } =
      await createReservationWithPhotos(phone);

    const response = await app.inject({
      method: 'GET',
      url: `/reservations/${reservationId}/photos/00000000-0000-4000-8000-000000000000`,
      headers: { authorization: `Bearer ${accessToken}` },
    });

    expect(response.statusCode).toBe(404);
  });

  it('returns 404 when the stored file is missing from storage', async () => {
    const phone = testPhone('70000060');
    await createUser(phone);
    const { reservationId, photoIds, accessToken } =
      await createReservationWithPhotos(phone);

    // Delete the underlying file directly (simulates an orphaned DB row
    // or external deletion).
    const photo = await prisma.reservationPhoto.findUnique({
      where: { id: photoIds[0] },
      select: { storageKey: true },
    });
    expect(photo).not.toBeNull();
    await fs.rm(storage.resolveAbsolutePath(photo!.storageKey), {
      force: true,
    });

    const response = await app.inject({
      method: 'GET',
      url: `/reservations/${reservationId}/photos/${photoIds[0]}`,
      headers: { authorization: `Bearer ${accessToken}` },
    });

    expect(response.statusCode).toBe(404);
  });

  it('returns 404 for a malformed reservation/photo id', async () => {
    const phone = testPhone('70000070');
    await createUser(phone);
    const accessToken = await getAccessToken(phone);

    const response = await app.inject({
      method: 'GET',
      url: `/reservations/not-a-uuid/photos/also-not-a-uuid`,
      headers: { authorization: `Bearer ${accessToken}` },
    });

    expect(response.statusCode).toBe(404);
  });
});
