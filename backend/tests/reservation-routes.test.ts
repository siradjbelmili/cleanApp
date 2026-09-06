import { type FastifyInstance } from 'fastify';
import { PrismaClient, UserRole, TankType } from '@prisma/client';
import { afterAll, afterEach, beforeEach, describe, expect, it } from 'vitest';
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
  const phone = `+2135${suffix.padStart(8, '0')}`;
  testPhones.add(phone);
  return phone;
}

async function createUser(phone: string, isActive = true): Promise<string> {
  const user = await prisma.user.create({
    data: { phone, role: UserRole.CLIENT, isActive },
    select: { id: true },
  });
  return user.id;
}

async function createApp(): Promise<{
  app: FastifyInstance;
  delivery: CapturingDeliveryProvider;
  sessionService: SessionService;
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
  });
  await app.ready();
  return { app, delivery, sessionService };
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

// Default photo payload to satisfy the backend's 2..5 photo rule.
const defaultPhotos = [
  { storageKey: 'default-photo-1' },
  { storageKey: 'default-photo-2' },
];

describe('reservation HTTP routes', () => {
  let wilayaId: number;
  let serviceNettoyageId: string;
  let serviceFiltreId: string;
  let servicePeintureId: string;

  beforeEach(async () => {
    // Delete in reverse FK order, scoped to test phones only, so other
    // in-flight test files never see their rows vanish under them.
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
      await prisma.workerRequest.deleteMany({
        where: { reservationId: { in: ids } },
      });
      await prisma.rating.deleteMany({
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
    const filtre = await prisma.cleaningService.findUnique({
      where: { key: 'FILTRE' },
    });
    const peinture = await prisma.cleaningService.findUnique({
      where: { key: 'PEINTURE' },
    });

    if (!nettoyage || !filtre || !peinture) {
      throw new Error('Required cleaning services not found in test DB');
    }

    serviceNettoyageId = nettoyage.id;
    serviceFiltreId = filtre.id;
    servicePeintureId = peinture.id;
  });

  afterAll(async () => {
    // Same reverse-FK, testphone-scoped cleanup as beforeEach so the
    // database is left tidy for the next test file.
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
      await prisma.workerRequest.deleteMany({
        where: { reservationId: { in: ids } },
      });
      await prisma.rating.deleteMany({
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
  });

  it('rejects unauthenticated requests with 401', async () => {
    const { app } = await createApp();
    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      payload: {
        address: '123 Test Street',
        wilayaId,
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: [serviceNettoyageId],
        photos: defaultPhotos,
      },
    });

    expect(response.statusCode).toBe(401);
    expect(response.json().status).toBe('error');
    await app.close();
  });

  it('creates a reservation successfully when authenticated', async () => {
    const phone = testPhone('50000001');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: '123 Test Street',
        wilayaId,
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: [serviceNettoyageId],
        photos: defaultPhotos,
      },
    });

    expect(response.statusCode).toBe(201);
    const body = response.json();
    expect(body.status).toBe('ok');
    expect(body.reservation.id).toEqual(expect.any(String));
    expect(body.reservation.status).toBe('EN_RECHERCHE');
    expect(body.reservation.price).toBe(7500);
    await app.close();
  });

  it('derives client ID from authenticated session', async () => {
    const phone = testPhone('50000002');
    const userId = await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: '123 Test Street',
        wilayaId,
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: [serviceNettoyageId],
        photos: defaultPhotos,
      },
    });

    expect(response.statusCode).toBe(201);
    const body = response.json();
    expect(body.reservation.clientId).toBe(userId);

    const dbReservation = await prisma.reservation.findUnique({
      where: { id: body.reservation.id },
    });
    expect(dbReservation?.clientId).toBe(userId);
    await app.close();
  });

  it('rejects client-supplied clientId via strict schema', async () => {
    const phone = testPhone('50000003');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: '123 Test Street',
        wilayaId,
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: [serviceNettoyageId],
        photos: defaultPhotos,
        clientId: 'fake-client-id',
      },
    });

    expect(response.statusCode).toBe(400);
    expect(response.json().status).toBe('error');
    await app.close();
  });

  it('rejects client-supplied price via strict schema', async () => {
    const phone = testPhone('50000004');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: '123 Test Street',
        wilayaId,
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: [serviceNettoyageId],
        photos: defaultPhotos,
        price: 1,
      },
    });

    expect(response.statusCode).toBe(400);
    expect(response.json().status).toBe('error');
    await app.close();
  });

  it('rejects client-supplied capacityLiters via strict schema', async () => {
    const phone = testPhone('50000005');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: '123 Test Street',
        wilayaId,
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: [serviceNettoyageId],
        photos: defaultPhotos,
        capacityLiters: 9999,
      },
    });

    expect(response.statusCode).toBe(400);
    expect(response.json().status).toBe('error');
    await app.close();
  });

  it('parses capacity server-side from capacityLabel', async () => {
    const phone = testPhone('50000006');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: '123 Test Street',
        wilayaId,
        tankType: TankType.CITERNE,
        capacityLabel: '1 500 - 5 000 L',
        serviceIds: [serviceNettoyageId],
        photos: defaultPhotos,
      },
    });

    expect(response.statusCode).toBe(201);
    const body = response.json();
    const dbReservation = await prisma.reservation.findUnique({
      where: { id: body.reservation.id },
    });
    expect(dbReservation?.capacityLiters).toBe(1500);
    await app.close();
  });

  it('rejects unknown service IDs with 400', async () => {
    const phone = testPhone('50000007');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: '123 Test Street',
        wilayaId,
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: ['00000000-0000-0000-0000-000000000000'],
        photos: defaultPhotos,
      },
    });

    expect(response.statusCode).toBe(400);
    expect(response.json().message).toContain('Unknown cleaning service');
    await app.close();
  });

  it('rejects inactive service IDs with 400', async () => {
    const phone = testPhone('50000008');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const inactiveService = await prisma.cleaningService.create({
      data: {
        key: 'TEST_INACTIVE',
        name: 'Test Inactive',
        isActive: false,
        sortOrder: 99,
      },
    });

    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: '123 Test Street',
        wilayaId,
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: [inactiveService.id],
        photos: defaultPhotos,
      },
    });

    expect(response.statusCode).toBe(400);
    expect(response.json().message).toContain('not active');

    await prisma.cleaningService.delete({ where: { id: inactiveService.id } });
    await app.close();
  });

  it('creates a reservation with two photos (minimum allowed)', async () => {
    const phone = testPhone('50000009');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: '123 Test Street',
        wilayaId,
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: [serviceNettoyageId],
        photos: defaultPhotos,
      },
    });

    expect(response.statusCode).toBe(201);
    const body = response.json();
    const photos = await prisma.reservationPhoto.count({
      where: { reservationId: body.reservation.id },
    });
    expect(photos).toBe(2);
    await app.close();
  });

  it('does not leave partial data when service validation fails', async () => {
    const phone = testPhone('50000010');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    // Scope the count to the test client so cross-test pollution from
    // other test files does not make this assertion flaky.
    const beforeCount = await prisma.reservation.count({
      where: { client: { phone } },
    });

    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: '123 Test Street',
        wilayaId,
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: ['00000000-0000-0000-0000-000000000000'],
        photos: defaultPhotos,
      },
    });

    expect(response.statusCode).toBe(400);
    const afterCount = await prisma.reservation.count({
      where: { client: { phone } },
    });
    expect(afterCount).toBe(beforeCount);
    await app.close();
  });

  it('creates reservation with multiple services and correct prices', async () => {
    const phone = testPhone('50000011');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: '123 Test Street',
        wilayaId,
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: [serviceNettoyageId, serviceFiltreId],
        photos: defaultPhotos,
      },
    });

    expect(response.statusCode).toBe(201);
    const body = response.json();
    expect(body.reservation.price).toBe(10000);

    const services = await prisma.reservationCleaningService.findMany({
      where: { reservationId: body.reservation.id },
    });
    expect(services).toHaveLength(2);
    await app.close();
  });

  it('creates reservation with five photos (maximum allowed)', async () => {
    const phone = testPhone('50000012');
    const userId = await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: '123 Test Street',
        wilayaId,
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: [serviceNettoyageId],
        photos: [
          { storageKey: 'p-1' },
          { storageKey: 'p-2' },
          { storageKey: 'p-3' },
          { storageKey: 'p-4' },
          { storageKey: 'p-5' },
        ],
      },
    });

    expect(response.statusCode).toBe(201);
    const body = response.json();
    const photos = await prisma.reservationPhoto.findMany({
      where: { reservationId: body.reservation.id },
    });
    expect(photos).toHaveLength(5);
    expect(photos.every((p) => p.uploadedById === userId)).toBe(true);
    expect(photos.every((p) => p.type === 'RESERVATION')).toBe(true);
    await app.close();
  });

  it('calculates painting price based on dimensions', async () => {
    const phone = testPhone('50000013');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: '123 Test Street',
        wilayaId,
        tankType: TankType.BACHE_A_EAU,
        capacityLabel: '2000',
        serviceIds: [serviceNettoyageId, servicePeintureId],
        paintLength: 2,
        paintWidth: 2,
        paintHeight: 2,
        photos: defaultPhotos,
      },
    });

    expect(response.statusCode).toBe(201);
    const body = response.json();
    const nettoyagePrice = Math.round((2000 / 1000) * 1600);
    const paintingPrice = Math.round(2 * (2 + 2 + 2) * 1850);
    expect(body.reservation.price).toBe(nettoyagePrice + paintingPrice);
    await app.close();
  });

  afterEach(async () => {
    // Clean up the inactive service the 'rejects inactive service IDs'
    // test creates, so the next run of the same test (or any test
    // that re-uses the key) does not violate the unique constraint.
    await prisma.cleaningService.deleteMany({
      where: { key: 'TEST_INACTIVE' },
    });
  });
});

describe('POST /reservations photo count enforcement', () => {
  let wilayaId: number;
  let serviceNettoyageId: string;

  beforeEach(async () => {
    // Delete in reverse FK order, scoped to test phones only.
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
      await prisma.workerRequest.deleteMany({
        where: { reservationId: { in: ids } },
      });
      await prisma.rating.deleteMany({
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
    if (!nettoyage) throw new Error('NETTOYAGE service missing');
    serviceNettoyageId = nettoyage.id;
  });

  function newPhone(suffix: string): string {
    const phone = testPhone(suffix);
    return phone;
  }

  async function createUserAndToken(
    suffix: string,
  ): Promise<{ accessToken: string }> {
    const phone = newPhone(suffix);
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);
    return { accessToken };
  }

  function basePayload(): Record<string, unknown> {
    return {
      address: '123 Test Street',
      wilayaId,
      tankType: TankType.CITERNE,
      capacityLabel: '1500 - 5000 L',
      serviceIds: [serviceNettoyageId],
    };
  }

  it('rejects a request with zero photos with 400', async () => {
    const { accessToken } = await createUserAndToken('50010001');
    const { app } = await createApp();
    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { ...basePayload(), photos: [] },
    });
    expect(response.statusCode).toBe(400);
    expect(response.json().status).toBe('error');
    await app.close();
  });

  it('rejects a request with one photo with 400', async () => {
    const { accessToken } = await createUserAndToken('50010002');
    const { app } = await createApp();
    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        ...basePayload(),
        photos: [{ storageKey: 'only-one' }],
      },
    });
    expect(response.statusCode).toBe(400);
    await app.close();
  });

  it('accepts a request with two photos', async () => {
    const { accessToken } = await createUserAndToken('50010003');
    const { app } = await createApp();
    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        ...basePayload(),
        photos: [
          { storageKey: 'p-1' },
          { storageKey: 'p-2' },
        ],
      },
    });
    expect(response.statusCode).toBe(201);
    await app.close();
  });

  it('accepts a request with five photos (maximum)', async () => {
    const { accessToken } = await createUserAndToken('50010004');
    const { app } = await createApp();
    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        ...basePayload(),
        photos: [
          { storageKey: 'p-1' },
          { storageKey: 'p-2' },
          { storageKey: 'p-3' },
          { storageKey: 'p-4' },
          { storageKey: 'p-5' },
        ],
      },
    });
    expect(response.statusCode).toBe(201);
    await app.close();
  });

  it('rejects a request with six photos (above maximum) with 400', async () => {
    const { accessToken } = await createUserAndToken('50010005');
    const { app } = await createApp();
    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        ...basePayload(),
        photos: [
          { storageKey: 'p-1' },
          { storageKey: 'p-2' },
          { storageKey: 'p-3' },
          { storageKey: 'p-4' },
          { storageKey: 'p-5' },
          { storageKey: 'p-6' },
        ],
      },
    });
    expect(response.statusCode).toBe(400);
    await app.close();
  });

  it('accepts server-issued storageKey strings without trusting client names', async () => {
    const { accessToken } = await createUserAndToken('50010006');
    const { app } = await createApp();
    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        ...basePayload(),
        photos: [
          { storageKey: 'reservation/abc-123.png' },
          { storageKey: 'reservation/def-456.jpg' },
        ],
      },
    });
    expect(response.statusCode).toBe(201);
    const body = response.json();
    const saved = await prisma.reservationPhoto.findMany({
      where: { reservationId: body.reservation.id },
    });
    expect(saved.map((p) => p.storageKey).sort()).toEqual([
      'reservation/abc-123.png',
      'reservation/def-456.jpg',
    ]);
    await app.close();
  });
});

describe('POST /reservations: wilayaId is optional', () => {
  let serviceNettoyageId: string;

  beforeEach(async () => {
    // Delete in reverse FK order, scoped to test phones only.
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
      await prisma.workerRequest.deleteMany({
        where: { reservationId: { in: ids } },
      });
      await prisma.rating.deleteMany({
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
    const nettoyage = await prisma.cleaningService.findUnique({
      where: { key: 'NETTOYAGE' },
    });
    if (!nettoyage) throw new Error('NETTOYAGE service missing');
    serviceNettoyageId = nettoyage.id;
  });

  it('accepts a request without wilayaId (worker phase will fill it later)', async () => {
    // Use a unique phone each run so stale rows from previous runs
    // (which our beforeEach would still clean up) cannot collide.
    const phone = testPhone(`3001${Date.now() % 10000}`);
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: 'GPS-only location',
        // no wilayaId — the future worker phase will resolve it.
        latitude: 36.75,
        longitude: 3.05,
        locationSource: 'MAP_PIN',
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: [serviceNettoyageId],
        photos: defaultPhotos,
      },
    });

    expect(response.statusCode).toBe(201);
    const body = response.json();
    const dbReservation = await prisma.reservation.findUnique({
      where: { id: body.reservation.id },
    });
    expect(dbReservation?.wilayaId).toBeNull();
    expect(dbReservation?.latitude?.toString()).toBe('36.75');
    expect(dbReservation?.longitude?.toString()).toBe('3.05');
    expect(dbReservation?.locationSource).toBe('MAP_PIN');
    await app.close();
  });

  it('accepts a request with explicit wilayaId (legacy / worker pre-filled case)', async () => {
    const phone = testPhone(`3002${Date.now() % 10000}`);
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const wilaya = await prisma.wilaya.findFirst();
    if (!wilaya) throw new Error('No wilaya found in test DB');

    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: 'Prefilled',
        wilayaId: wilaya.id,
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: [serviceNettoyageId],
        photos: defaultPhotos,
      },
    });

    expect(response.statusCode).toBe(201);
    const body = response.json();
    const dbReservation = await prisma.reservation.findUnique({
      where: { id: body.reservation.id },
    });
    expect(dbReservation?.wilayaId).toBe(wilaya.id);
    await app.close();
  });
});

