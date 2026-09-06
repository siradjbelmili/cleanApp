import { type FastifyInstance } from 'fastify';
import {
  PrismaClient,
  UserRole,
  TankType,
  ReservationStatus,
} from '@prisma/client';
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
  const phone = `+2137${suffix.padStart(8, '0')}`;
  testPhones.add(phone);
  return phone;
}

async function createUser(phone: string): Promise<string> {
  const user = await prisma.user.create({
    data: { phone, role: UserRole.CLIENT, isActive: true },
    select: { id: true },
  });
  return user.id;
}

async function createApp(): Promise<{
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

async function createReservationViaInject(
  app: FastifyInstance,
  accessToken: string,
  payload: Record<string, unknown>,
  photoKeys: string[] = [
    'helper-key-1',
    'helper-key-2',
  ],
): Promise<{ id: string; createdAt: Date }> {
  const response = await app.inject({
    method: 'POST',
    url: '/reservations',
    headers: { authorization: `Bearer ${accessToken}` },
    payload: {
      ...payload,
      photos: photoKeys.map((k) => ({ storageKey: k })),
    },
  });
  expect(response.statusCode).toBe(201);
  const body = response.json();
  const created = await prisma.reservation.findUnique({
    where: { id: body.reservation.id as string },
    select: { id: true, createdAt: true },
  });
  if (!created) throw new Error('Reservation not found after create');
  return created;
}

describe('GET /reservations', () => {
  let wilayaId: number;
  let serviceNettoyageId: string;
  let serviceFiltreId: string;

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
    if (!nettoyage || !filtre) {
      throw new Error('Required cleaning services not found in test DB');
    }
    serviceNettoyageId = nettoyage.id;
    serviceFiltreId = filtre.id;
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
    await prisma.$disconnect();
  });

  it('rejects unauthenticated requests with 401', async () => {
    const { app } = await createApp();
    const response = await app.inject({
      method: 'GET',
      url: '/reservations',
    });
    expect(response.statusCode).toBe(401);
    expect(response.json().status).toBe('error');
    await app.close();
  });

  it('returns an empty list for an authenticated client with no reservations', async () => {
    const phone = testPhone('70000001');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await app.inject({
      method: 'GET',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
    });

    expect(response.statusCode).toBe(200);
    const body = response.json();
    expect(body.status).toBe('ok');
    expect(body.reservations).toEqual([]);
    await app.close();
  });

  it('returns only the authenticated client reservations, newest first', async () => {
    const alicePhone = testPhone('70000010');
    const bobPhone = testPhone('70000011');
    const aliceId = await createUser(alicePhone);
    const bobId = await createUser(bobPhone);

    const { app, delivery } = await createApp();
    const aliceToken = await getAccessToken(app, delivery, alicePhone);
    const bobToken = await getAccessToken(app, delivery, bobPhone);

    // Alice: create 3 reservations, spaced 1 ms apart so the order is deterministic.
    const alice1 = await createReservationViaInject(app, aliceToken, {
      address: '1 Rue A',
      wilayaId,
      tankType: TankType.CITERNE,
      capacityLabel: '1500 - 5000 L',
      serviceIds: [serviceNettoyageId],
    });
    await new Promise((r) => setTimeout(r, 5));
    const alice2 = await createReservationViaInject(app, aliceToken, {
      address: '2 Rue B',
      wilayaId,
      tankType: TankType.BACHE_A_EAU,
      capacityLabel: '2000',
      serviceIds: [serviceNettoyageId, serviceFiltreId],
    });
    await new Promise((r) => setTimeout(r, 5));
    const alice3 = await createReservationViaInject(app, aliceToken, {
      address: '3 Rue C',
      wilayaId,
      tankType: TankType.CITERNE,
      capacityLabel: '6000 - 10 000 L',
      serviceIds: [serviceFiltreId],
    });

    // Bob: 1 reservation; must NOT appear in Alice's response.
    const bob1 = await createReservationViaInject(app, bobToken, {
      address: 'Bob address',
      wilayaId,
      tankType: TankType.CITERNE,
      capacityLabel: '1500 - 5000 L',
      serviceIds: [serviceNettoyageId],
    });

    const aliceResponse = await app.inject({
      method: 'GET',
      url: '/reservations',
      headers: { authorization: `Bearer ${aliceToken}` },
    });
    expect(aliceResponse.statusCode).toBe(200);
    const aliceBody = aliceResponse.json();
    expect(aliceBody.status).toBe('ok');
    expect(Array.isArray(aliceBody.reservations)).toBe(true);

    const aliceIds = (aliceBody.reservations as Array<{ id: string }>).map(
      (r) => r.id,
    );
    expect(aliceIds).toEqual([alice3.id, alice2.id, alice1.id]);
    expect(aliceIds).not.toContain(bob1.id);
    expect(aliceIds).toHaveLength(3);

    const bobResponse = await app.inject({
      method: 'GET',
      url: '/reservations',
      headers: { authorization: `Bearer ${bobToken}` },
    });
    expect(bobResponse.statusCode).toBe(200);
    const bobIds = (bobResponse.json().reservations as Array<{ id: string }>)
      .map((r) => r.id);
    expect(bobIds).toEqual([bob1.id]);

    // Sanity: IDs really belong to the right clients in the DB.
    const dbAliceCount = await prisma.reservation.count({
      where: { clientId: aliceId },
    });
    const dbBobCount = await prisma.reservation.count({
      where: { clientId: bobId },
    });
    expect(dbAliceCount).toBe(3);
    expect(dbBobCount).toBe(1);
    await app.close();
  });

  it('serializes reservations with the data the Flutter history UI needs', async () => {
    const phone = testPhone('70000020');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    await createReservationViaInject(app, accessToken, {
      address: 'Cité 1500 Logts',
      wilayaId,
      tankType: TankType.CITERNE,
      tankOrientation: 'VERTICALE',
      capacityLabel: '1500 - 5000 L',
      serviceIds: [serviceNettoyageId, serviceFiltreId],
    });
    // Promote one reservation to CONFIRMEE with a scheduledAt so we can
    // exercise the date/time serialization branch.
    const created = await prisma.reservation.findFirst({
      where: { client: { phone } },
    });
    if (!created) throw new Error('Reservation not found');
    const scheduled = new Date('2026-08-15T09:00:00.000Z');
    await prisma.reservation.update({
      where: { id: created.id },
      data: { status: ReservationStatus.CONFIRMEE, scheduledAt: scheduled },
    });

    const response = await app.inject({
      method: 'GET',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(response.statusCode).toBe(200);
    const body = response.json();
    expect(body.reservations).toHaveLength(1);

    const r = body.reservations[0];
    expect(r.id).toBe(created.id);
    expect(r.status).toBe('CONFIRMEE');
    expect(typeof r.price).toBe('number');
    expect(typeof r.createdAt).toBe('string');
    expect(r.address).toBe('Cité 1500 Logts');
    expect(typeof r.wilayaName).toBe('string');
    expect((r.wilayaName as string).length).toBeGreaterThan(0);
    expect(r.location).toBe(`Cité 1500 Logts, ${r.wilayaName}`);
    expect(r.tankType).toBe('CITERNE');
    expect(r.tankOrientation).toBe('VERTICALE');
    expect(r.capacityLabel).toBe('1500 - 5000 L');
    expect(r.services).toEqual([
      { key: 'NETTOYAGE', name: 'Nettoyage' },
      { key: 'FILTRE', name: 'Filtre' },
    ]);
    expect(r.serviceName).toBe('Nettoyage + Filtre');
    // Scheduled fields are present for CONFIRMEE.
    expect(typeof r.scheduledDate).toBe('string');
    expect(typeof r.scheduledTime).toBe('string');
    expect(r.scheduledTime).toMatch(/^\d{2}:\d{2}$/);

    // Sensitive/internal fields must NOT be exposed.
    expect(r).not.toHaveProperty('clientId');
    expect(r).not.toHaveProperty('workerId');
    expect(r).not.toHaveProperty('wilayaId');
    expect(r).not.toHaveProperty('priceAtBooking');
    expect(r).not.toHaveProperty('photos');

    await app.close();
  });

  it('omits scheduledDate/scheduledTime for non-CONFIRMEE reservations', async () => {
    const phone = testPhone('70000030');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    await createReservationViaInject(app, accessToken, {
      address: 'Rue X',
      wilayaId,
      tankType: TankType.CITERNE,
      capacityLabel: '1500 - 5000 L',
      serviceIds: [serviceNettoyageId],
    });

    const response = await app.inject({
      method: 'GET',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
    });
    const r = response.json().reservations[0];
    expect(r.status).toBe('EN_RECHERCHE');
    expect(r).not.toHaveProperty('scheduledDate');
    expect(r).not.toHaveProperty('scheduledTime');
    expect(r).not.toHaveProperty('scheduledAt');
    await app.close();
  });
});
