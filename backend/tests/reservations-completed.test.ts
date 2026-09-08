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
  reservationService: ReservationService;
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
  return { app, delivery, reservationService };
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
): Promise<{ id: string }> {
  const response = await app.inject({
    method: 'POST',
    url: '/reservations',
    headers: { authorization: `Bearer ${accessToken}` },
    payload: {
      ...payload,
      photos: ['helper-key-1', 'helper-key-2'].map((k) => ({ storageKey: k })),
    },
  });
  expect(response.statusCode).toBe(201);
  return { id: response.json().reservation.id as string };
}

async function cleanupTestReservations(): Promise<void> {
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
    await prisma.reservation.deleteMany({
      where: { client: { phone: { in: [...testPhones] } } },
    });
  }
}

describe('reservation completion (completedAt)', () => {
  let serviceNettoyageId: string;

  beforeEach(async () => {
    await cleanupTestReservations();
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
    if (!nettoyage) throw new Error('Required cleaning service not found');
    serviceNettoyageId = nettoyage.id;
  });

  afterAll(async () => {
    await cleanupTestReservations();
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

  it('starts without completedAt and omits it from the API response', async () => {
    const phone = testPhone('80000001');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const { id } = await createReservationViaInject(app, accessToken, {
      address: '1 Rue Test',
      tankType: TankType.CITERNE,
      capacityLabel: '1500 - 5000 L',
      serviceIds: [serviceNettoyageId],
    });

    const row = await prisma.reservation.findUnique({ where: { id } });
    expect(row?.status).toBe(ReservationStatus.EN_RECHERCHE);
    expect(row?.completedAt).toBeNull();

    const list = await app.inject({
      method: 'GET',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(list.statusCode).toBe(200);
    expect(list.json().reservations[0]).not.toHaveProperty('completedAt');
    expect(list.json().reservations[0]).not.toHaveProperty('completedDate');

    await app.close();
  });

  it('the client cannot supply completedAt (rejected at the route)', async () => {
    const phone = testPhone('80000002');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await app.inject({
      method: 'POST',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {
        address: '1 Rue Test',
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: [serviceNettoyageId],
        photos: [{ storageKey: 'k1' }, { storageKey: 'k2' }],
        completedAt: '2026-01-01T00:00:00.000Z',
      },
    });

    expect(response.statusCode).toBe(400);
    expect(response.json()).toEqual({
      status: 'error',
      message: 'Invalid request',
    });
    await app.close();
  });

  it('completeReservation sets a server-generated completedAt and TERMINEE status', async () => {
    const phone = testPhone('80000003');
    await createUser(phone);
    const { app, delivery, reservationService } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const { id } = await createReservationViaInject(app, accessToken, {
      address: '1 Rue Test',
      tankType: TankType.CITERNE,
      capacityLabel: '1500 - 5000 L',
      serviceIds: [serviceNettoyageId],
    });

    const before = Date.now();
    const completed = await reservationService.completeReservation(id);
    const after = Date.now();

    expect(completed).not.toBeNull();
    expect(completed?.status).toBe(ReservationStatus.TERMINEE);
    expect(completed?.completedAt.getTime()).toBeGreaterThanOrEqual(before);
    expect(completed?.completedAt.getTime()).toBeLessThanOrEqual(after);

    const row = await prisma.reservation.findUnique({ where: { id } });
    expect(row?.status).toBe(ReservationStatus.TERMINEE);
    expect(row?.completedAt).not.toBeNull();

    await app.close();
  });

  it('duplicate completion does not overwrite the original completedAt', async () => {
    const phone = testPhone('80000004');
    await createUser(phone);
    const { app, delivery, reservationService } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const { id } = await createReservationViaInject(app, accessToken, {
      address: '1 Rue Test',
      tankType: TankType.CITERNE,
      capacityLabel: '1500 - 5000 L',
      serviceIds: [serviceNettoyageId],
    });

    const first = await reservationService.completeReservation(id);
    expect(first).not.toBeNull();

    await new Promise((r) => setTimeout(r, 5));

    const second = await reservationService.completeReservation(id);
    expect(second).toBeNull();

    const row = await prisma.reservation.findUnique({ where: { id } });
    expect(row?.completedAt?.getTime()).toBe(first?.completedAt.getTime());

    await app.close();
  });

  it('concurrent completion is safe: exactly one wins, one timestamp recorded', async () => {
    const phone = testPhone('80000005');
    await createUser(phone);
    const { app, delivery, reservationService } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const { id } = await createReservationViaInject(app, accessToken, {
      address: '1 Rue Test',
      tankType: TankType.CITERNE,
      capacityLabel: '1500 - 5000 L',
      serviceIds: [serviceNettoyageId],
    });

    const results = await Promise.all([
      reservationService.completeReservation(id),
      reservationService.completeReservation(id),
      reservationService.completeReservation(id),
    ]);

    const winners = results.filter((r) => r !== null);
    expect(winners).toHaveLength(1);

    const row = await prisma.reservation.findUnique({ where: { id } });
    expect(row?.status).toBe(ReservationStatus.TERMINEE);
    expect(row?.completedAt).not.toBeNull();

    await app.close();
  });

  it('does not complete an already-cancelled reservation', async () => {
    const phone = testPhone('80000006');
    await createUser(phone);
    const { app, delivery, reservationService } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const { id } = await createReservationViaInject(app, accessToken, {
      address: '1 Rue Test',
      tankType: TankType.CITERNE,
      capacityLabel: '1500 - 5000 L',
      serviceIds: [serviceNettoyageId],
    });
    await prisma.reservation.update({
      where: { id },
      data: { status: ReservationStatus.ANNULEE },
    });

    const completed = await reservationService.completeReservation(id);
    expect(completed).toBeNull();

    const row = await prisma.reservation.findUnique({ where: { id } });
    expect(row?.status).toBe(ReservationStatus.ANNULEE);
    expect(row?.completedAt).toBeNull();

    await app.close();
  });

  it('TERMINEE reservations expose completedAt and completedDate in the list endpoint', async () => {
    const phone = testPhone('80000007');
    await createUser(phone);
    const { app, delivery, reservationService } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const { id } = await createReservationViaInject(app, accessToken, {
      address: '1 Rue Test',
      tankType: TankType.CITERNE,
      capacityLabel: '1500 - 5000 L',
      serviceIds: [serviceNettoyageId],
    });
    await reservationService.completeReservation(id);

    const list = await app.inject({
      method: 'GET',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(list.statusCode).toBe(200);
    const r = list.json().reservations.find((x: { id: string }) => x.id === id);
    expect(r.status).toBe('TERMINEE');
    expect(typeof r.completedAt).toBe('string');
    expect(typeof r.completedDate).toBe('string');
    // Date only — no time component in the formatted value.
    expect(r.completedDate).toMatch(/^\d{2} [a-zéû]+\.? \d{4}$/);
    expect(r).not.toHaveProperty('scheduledDate');

    await app.close();
  });

  it('TERMINEE reservations expose completedAt and completedDate in the details endpoint', async () => {
    const phone = testPhone('80000008');
    await createUser(phone);
    const { app, delivery, reservationService } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const { id } = await createReservationViaInject(app, accessToken, {
      address: '1 Rue Test',
      tankType: TankType.CITERNE,
      capacityLabel: '1500 - 5000 L',
      serviceIds: [serviceNettoyageId],
    });
    await reservationService.completeReservation(id);

    const detail = await app.inject({
      method: 'GET',
      url: `/reservations/${id}`,
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(detail.statusCode).toBe(200);
    const r = detail.json().reservation;
    expect(r.status).toBe('TERMINEE');
    expect(typeof r.completedAt).toBe('string');
    expect(typeof r.completedDate).toBe('string');

    await app.close();
  });

  it('non-TERMINEE reservations never expose completedAt', async () => {
    const phone = testPhone('80000009');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const { id } = await createReservationViaInject(app, accessToken, {
      address: '1 Rue Test',
      tankType: TankType.CITERNE,
      capacityLabel: '1500 - 5000 L',
      serviceIds: [serviceNettoyageId],
    });
    await prisma.reservation.update({
      where: { id },
      data: { status: ReservationStatus.ANNULEE },
    });

    const list = await app.inject({
      method: 'GET',
      url: '/reservations',
      headers: { authorization: `Bearer ${accessToken}` },
    });
    const listed = list.json().reservations[0];
    expect(listed.status).toBe('ANNULEE');
    expect(listed).not.toHaveProperty('completedAt');

    await app.close();
  });

  it('completion data stays client-owned: another client cannot see it', async () => {
    const phoneA = testPhone('80000010');
    const phoneB = testPhone('80000011');
    await createUser(phoneA);
    await createUser(phoneB);
    const { app, delivery, reservationService } = await createApp();

    const tokenA = await getAccessToken(app, delivery, phoneA);
    const tokenB = await getAccessToken(app, delivery, phoneB);

    const { id } = await createReservationViaInject(app, tokenA, {
      address: '1 Rue Test',
      tankType: TankType.CITERNE,
      capacityLabel: '1500 - 5000 L',
      serviceIds: [serviceNettoyageId],
    });
    await reservationService.completeReservation(id);

    // B cannot read A's TERMINEE reservation at all.
    const detailAsB = await app.inject({
      method: 'GET',
      url: `/reservations/${id}`,
      headers: { authorization: `Bearer ${tokenB}` },
    });
    expect(detailAsB.statusCode).toBe(404);

    // B's list has no completed reservation from A.
    const listAsB = await app.inject({
      method: 'GET',
      url: '/reservations',
      headers: { authorization: `Bearer ${tokenB}` },
    });
    expect(listAsB.json().reservations).toEqual([]);

    await app.close();
  });
});
