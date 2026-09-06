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
  serviceId: string,
): Promise<{ id: string }> {
  const response = await app.inject({
    method: 'POST',
    url: '/reservations',
    headers: { authorization: `Bearer ${accessToken}` },
    payload: {
      address: '1 Rue de Test',
      tankType: TankType.CITERNE,
      capacityLabel: '1500 - 5000 L',
      serviceIds: [serviceId],
      photos: [{ storageKey: 'cancel-photo-1' }, { storageKey: 'cancel-photo-2' }],
    },
  });
  expect(response.statusCode).toBe(201);
  const body = response.json();
  return { id: body.reservation.id as string };
}

async function setStatus(reservationId: string, status: ReservationStatus): Promise<void> {
  await prisma.reservation.update({
    where: { id: reservationId },
    data: { status },
  });
}

describe('POST /reservations/:id/cancel', () => {
  let serviceNettoyageId: string;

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

    const nettoyage = await prisma.cleaningService.findUnique({
      where: { key: 'NETTOYAGE' },
    });
    if (!nettoyage) throw new Error('NETTOYAGE service missing');
    serviceNettoyageId = nettoyage.id;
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

  it('cancels an EN_RECHERCHE reservation owned by the client', async () => {
    const phone = testPhone('90000001');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const reservation = await createReservationViaInject(
      app,
      accessToken,
      serviceNettoyageId,
    );

    const response = await app.inject({
      method: 'POST',
      url: `/reservations/${reservation.id}/cancel`,
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { reason: 'Je me suis trompé' },
    });

    expect(response.statusCode).toBe(200);
    const body = response.json();
    expect(body.status).toBe('ok');
    expect(body.reservation.id).toBe(reservation.id);
    expect(body.reservation.status).toBe('ANNULEE');
    expect(body.reservation.cancelReason).toBe('Je me suis trompé');

    const dbRow = await prisma.reservation.findUnique({
      where: { id: reservation.id },
      select: { status: true, cancelReason: true },
    });
    expect(dbRow?.status).toBe(ReservationStatus.ANNULEE);
    expect(dbRow?.cancelReason).toBe('Je me suis trompé');
    await app.close();
  });

  it('cancels a CONFIRMEE reservation owned by the client', async () => {
    const phone = testPhone('90000002');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const reservation = await createReservationViaInject(
      app,
      accessToken,
      serviceNettoyageId,
    );
    await setStatus(reservation.id, ReservationStatus.CONFIRMEE);

    const response = await app.inject({
      method: 'POST',
      url: `/reservations/${reservation.id}/cancel`,
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { reason: 'Change of plans' },
    });

    expect(response.statusCode).toBe(200);
    expect(response.json().reservation.status).toBe('ANNULEE');
    await app.close();
  });

  it('rejects unauthenticated requests with 401', async () => {
    const phone = testPhone('90000003');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);
    const reservation = await createReservationViaInject(
      app,
      accessToken,
      serviceNettoyageId,
    );

    const response = await app.inject({
      method: 'POST',
      url: `/reservations/${reservation.id}/cancel`,
      payload: { reason: 'No token' },
    });

    expect(response.statusCode).toBe(401);
    expect(response.json().status).toBe('error');
    await app.close();
  });

  it('returns 404 when the reservation does not exist', async () => {
    const phone = testPhone('90000004');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const missingId = '00000000-0000-0000-0000-000000000000';
    const response = await app.inject({
      method: 'POST',
      url: `/reservations/${missingId}/cancel`,
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { reason: 'Missing reservation' },
    });

    expect(response.statusCode).toBe(404);
    expect(response.json().status).toBe('error');
    expect(response.json().message).toBe('Reservation not found');
    await app.close();
  });

  it('returns 404 when the reservation belongs to another client', async () => {
    const alicePhone = testPhone('90000005');
    const bobPhone = testPhone('90000006');
    await createUser(alicePhone);
    await createUser(bobPhone);

    const { app, delivery } = await createApp();
    const aliceToken = await getAccessToken(app, delivery, alicePhone);
    const bobToken = await getAccessToken(app, delivery, bobPhone);

    const aliceReservation = await createReservationViaInject(
      app,
      aliceToken,
      serviceNettoyageId,
    );

    // Bob attempts to cancel Alice's reservation.
    const bobResponse = await app.inject({
      method: 'POST',
      url: `/reservations/${aliceReservation.id}/cancel`,
      headers: { authorization: `Bearer ${bobToken}` },
      payload: { reason: 'Not mine' },
    });
    expect(bobResponse.statusCode).toBe(404);
    expect(bobResponse.json().message).toBe('Reservation not found');

    // Alice's reservation must be untouched.
    const untouched = await prisma.reservation.findUnique({
      where: { id: aliceReservation.id },
      select: { status: true, cancelReason: true },
    });
    expect(untouched?.status).toBe(ReservationStatus.EN_RECHERCHE);
    expect(untouched?.cancelReason).toBeNull();

    // Alice can still cancel her own reservation afterwards.
    const aliceResponse = await app.inject({
      method: 'POST',
      url: `/reservations/${aliceReservation.id}/cancel`,
      headers: { authorization: `Bearer ${aliceToken}` },
      payload: { reason: 'Owner can still cancel' },
    });
    expect(aliceResponse.statusCode).toBe(200);
    await app.close();
  });

  it('rejects cancellation of a TERMINEE reservation with 409', async () => {
    const phone = testPhone('90000007');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const reservation = await createReservationViaInject(
      app,
      accessToken,
      serviceNettoyageId,
    );
    await setStatus(reservation.id, ReservationStatus.TERMINEE);

    const response = await app.inject({
      method: 'POST',
      url: `/reservations/${reservation.id}/cancel`,
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { reason: 'Too late' },
    });

    expect(response.statusCode).toBe(409);
    expect(response.json().status).toBe('error');

    const dbRow = await prisma.reservation.findUnique({
      where: { id: reservation.id },
      select: { status: true, cancelReason: true },
    });
    expect(dbRow?.status).toBe(ReservationStatus.TERMINEE);
    expect(dbRow?.cancelReason).toBeNull();
    await app.close();
  });

  it('rejects cancellation of an ANNULEE reservation with 409', async () => {
    const phone = testPhone('90000008');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const reservation = await createReservationViaInject(
      app,
      accessToken,
      serviceNettoyageId,
    );
    await setStatus(reservation.id, ReservationStatus.ANNULEE);

    const response = await app.inject({
      method: 'POST',
      url: `/reservations/${reservation.id}/cancel`,
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { reason: 'Already cancelled' },
    });

    expect(response.statusCode).toBe(409);
    expect(response.json().status).toBe('error');
    await app.close();
  });

  it('rejects a missing reason with 400', async () => {
    const phone = testPhone('90000009');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const reservation = await createReservationViaInject(
      app,
      accessToken,
      serviceNettoyageId,
    );

    const response = await app.inject({
      method: 'POST',
      url: `/reservations/${reservation.id}/cancel`,
      headers: { authorization: `Bearer ${accessToken}` },
      payload: {},
    });

    expect(response.statusCode).toBe(400);
    expect(response.json().status).toBe('error');
    await app.close();
  });

  it('rejects a non-string reason with 400', async () => {
    const phone = testPhone('90000010');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const reservation = await createReservationViaInject(
      app,
      accessToken,
      serviceNettoyageId,
    );

    const response = await app.inject({
      method: 'POST',
      url: `/reservations/${reservation.id}/cancel`,
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { reason: 42 },
    });

    expect(response.statusCode).toBe(400);
    expect(response.json().status).toBe('error');
    await app.close();
  });

  it('rejects a whitespace-only reason with 400', async () => {
    const phone = testPhone('90000011');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const reservation = await createReservationViaInject(
      app,
      accessToken,
      serviceNettoyageId,
    );

    const response = await app.inject({
      method: 'POST',
      url: `/reservations/${reservation.id}/cancel`,
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { reason: '   ' },
    });

    expect(response.statusCode).toBe(400);
    expect(response.json().status).toBe('error');
    await app.close();
  });

  it('rejects a reason longer than 500 chars with 400', async () => {
    const phone = testPhone('90000012');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const reservation = await createReservationViaInject(
      app,
      accessToken,
      serviceNettoyageId,
    );

    const response = await app.inject({
      method: 'POST',
      url: `/reservations/${reservation.id}/cancel`,
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { reason: 'x'.repeat(501) },
    });

    expect(response.statusCode).toBe(400);
    expect(response.json().status).toBe('error');
    await app.close();
  });

  it('trims the reason before persisting it', async () => {
    const phone = testPhone('90000013');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const reservation = await createReservationViaInject(
      app,
      accessToken,
      serviceNettoyageId,
    );

    const response = await app.inject({
      method: 'POST',
      url: `/reservations/${reservation.id}/cancel`,
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { reason: '  Padded reason  ' },
    });

    expect(response.statusCode).toBe(200);
    const dbRow = await prisma.reservation.findUnique({
      where: { id: reservation.id },
      select: { cancelReason: true },
    });
    expect(dbRow?.cancelReason).toBe('Padded reason');
    await app.close();
  });

  it('rejects unknown body fields via strict schema with 400', async () => {
    const phone = testPhone('90000014');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const reservation = await createReservationViaInject(
      app,
      accessToken,
      serviceNettoyageId,
    );

    const response = await app.inject({
      method: 'POST',
      url: `/reservations/${reservation.id}/cancel`,
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { reason: 'ok', status: 'ANNULEE' },
    });

    expect(response.statusCode).toBe(400);
    expect(response.json().status).toBe('error');
    await app.close();
  });

  it('rejects a malformed reservation id with 404', async () => {
    const phone = testPhone('90000015');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await app.inject({
      method: 'POST',
      url: '/reservations/not-a-uuid/cancel',
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { reason: 'Bad id' },
    });

    expect(response.statusCode).toBe(404);
    expect(response.json().message).toBe('Reservation not found');
    await app.close();
  });

  it('prevents a duplicate cancellation: the second attempt gets 409', async () => {
    const phone = testPhone('90000016');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const reservation = await createReservationViaInject(
      app,
      accessToken,
      serviceNettoyageId,
    );

    const first = await app.inject({
      method: 'POST',
      url: `/reservations/${reservation.id}/cancel`,
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { reason: 'First cancellation wins' },
    });
    expect(first.statusCode).toBe(200);

    const second = await app.inject({
      method: 'POST',
      url: `/reservations/${reservation.id}/cancel`,
      headers: { authorization: `Bearer ${accessToken}` },
      payload: { reason: 'Second attempt must not succeed' },
    });
    expect(second.statusCode).toBe(409);
    expect(second.json().status).toBe('error');

    // The persisted reason is the first one.
    const dbRow = await prisma.reservation.findUnique({
      where: { id: reservation.id },
      select: { status: true, cancelReason: true },
    });
    expect(dbRow?.status).toBe(ReservationStatus.ANNULEE);
    expect(dbRow?.cancelReason).toBe('First cancellation wins');
    await app.close();
  });

  it('prevents two concurrent cancellations from both succeeding', async () => {
    const phone = testPhone('90000017');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const reservation = await createReservationViaInject(
      app,
      accessToken,
      serviceNettoyageId,
    );

    const cancelRequest = () =>
      app.inject({
        method: 'POST',
        url: `/reservations/${reservation.id}/cancel`,
        headers: { authorization: `Bearer ${accessToken}` },
        payload: { reason: 'Race between two clients of the same account' },
      });

    const [a, b] = await Promise.all([cancelRequest(), cancelRequest()]);

    const statuses = [a.statusCode, b.statusCode].sort();
    // Exactly one of the two must win.
    expect(statuses).toEqual([200, 409]);

    // Both responses carry the standard error/success envelope.
    const winner = [a, b].find((r) => r.statusCode === 200);
    expect(winner?.json().reservation.status).toBe('ANNULEE');

    const dbRow = await prisma.reservation.findUnique({
      where: { id: reservation.id },
      select: { status: true },
    });
    expect(dbRow?.status).toBe(ReservationStatus.ANNULEE);
    await app.close();
  });
});
