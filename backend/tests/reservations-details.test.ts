import { type FastifyInstance } from 'fastify';
import {
  PrismaClient,
  UserRole,
  TankType,
  ReservationStatus,
  PhotoType,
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
  const phone = `+2136${suffix.padStart(8, '0')}`;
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
  photoKeys: string[] = ['helper-key-1', 'helper-key-2'],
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

describe('GET /reservations/:id', () => {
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
    // Same reverse-FK, test-phone-scoped cleanup as beforeEach so the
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

  it('returns the full reservation details for the owning client', async () => {
    const phone = testPhone('80000010');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const created = await createReservationViaInject(
      app,
      accessToken,
      {
        address: 'Cité 1500 Logts',
        wilayaId,
        tankType: TankType.CITERNE,
        tankOrientation: 'VERTICALE',
        capacityLabel: '1500 - 5000 L',
        serviceIds: [serviceNettoyageId, serviceFiltreId],
        additionalInfo: 'Accès par la porte latérale.',
      },
      ['detail-photo-1', 'detail-photo-2', 'detail-photo-3'],
    );

    // Promote to CONFIRMEE with a scheduledAt so the date/time branch
    // is exercised on the details serializer too.
    const scheduled = new Date('2026-09-20T09:30:00.000Z');
    await prisma.reservation.update({
      where: { id: created.id },
      data: {
        status: ReservationStatus.CONFIRMEE,
        scheduledAt: scheduled,
      },
    });
    // Add a third (worker-uploaded) photo so photoCount > client upload count.
    await prisma.reservationPhoto.create({
      data: {
        reservationId: created.id,
        uploadedById: (
          await prisma.user.findFirstOrThrow({
            where: { phone },
            select: { id: true },
          })
        ).id,
        type: PhotoType.AFTER,
        storageKey: 'worker-after-1',
      },
    });

    const response = await app.inject({
      method: 'GET',
      url: `/reservations/${created.id}`,
      headers: { authorization: `Bearer ${accessToken}` },
    });

    expect(response.statusCode).toBe(200);
    const body = response.json();
    expect(body.status).toBe('ok');
    const r = body.reservation;
    expect(r.id).toBe(created.id);
    expect(r.status).toBe('CONFIRMEE');
    expect(typeof r.price).toBe('number');
    expect(typeof r.createdAt).toBe('string');
    expect(typeof r.createdAtLabel).toBe('string');
    expect(r.createdAtLabel).toMatch(/^\d{2} [a-zà-û.]+ \d{4}$/);
    expect(r.address).toBe('Cité 1500 Logts');
    expect(typeof r.wilayaName).toBe('string');
    expect(r.location).toBe(`Cité 1500 Logts, ${r.wilayaName}`);
    expect(r.tankType).toBe('CITERNE');
    expect(r.tankOrientation).toBe('VERTICALE');
    expect(r.capacityLabel).toBe('1500 - 5000 L');
    expect(r.additionalInfo).toBe('Accès par la porte latérale.');
    // 3 client-uploaded + 1 worker-uploaded = 4.
    expect(r.photoCount).toBe(4);
    expect(r.services).toEqual([
      { key: 'NETTOYAGE', name: 'Nettoyage' },
      { key: 'FILTRE', name: 'Filtre' },
    ]);
    expect(r.serviceName).toBe('Nettoyage + Filtre');
    expect(typeof r.scheduledDate).toBe('string');
    expect(typeof r.scheduledTime).toBe('string');
    expect(r.scheduledTime).toMatch(/^\d{2}:\d{2}$/);

    // Same redaction rules as the list endpoint.
    expect(r).not.toHaveProperty('clientId');
    expect(r).not.toHaveProperty('workerId');
    expect(r).not.toHaveProperty('wilayaId');
    expect(r).not.toHaveProperty('priceAtBooking');
    expect(r).not.toHaveProperty('photos');

    await app.close();
  });

  it('rejects unauthenticated requests with 401', async () => {
    const phone = testPhone('80000020');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);
    const created = await createReservationViaInject(app, accessToken, {
      address: '1 Rue A',
      wilayaId,
      tankType: TankType.CITERNE,
      capacityLabel: '1500 - 5000 L',
      serviceIds: [serviceNettoyageId],
    });

    const response = await app.inject({
      method: 'GET',
      url: `/reservations/${created.id}`,
    });
    expect(response.statusCode).toBe(401);
    expect(response.json().status).toBe('error');
    await app.close();
  });

  it('returns 404 when the reservation does not exist', async () => {
    const phone = testPhone('80000030');
    await createUser(phone);
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    // Valid UUID format but no row with that id.
    const missingId = '00000000-0000-0000-0000-000000000000';
    const response = await app.inject({
      method: 'GET',
      url: `/reservations/${missingId}`,
      headers: { authorization: `Bearer ${accessToken}` },
    });
    expect(response.statusCode).toBe(404);
    expect(response.json().status).toBe('error');
    expect(response.json().message).toBe('Reservation not found');
    await app.close();
  });

  it('returns 404 when the reservation belongs to another client', async () => {
    const alicePhone = testPhone('80000040');
    const bobPhone = testPhone('80000041');
    await createUser(alicePhone);
    await createUser(bobPhone);

    const { app, delivery } = await createApp();
    const aliceToken = await getAccessToken(app, delivery, alicePhone);
    const bobToken = await getAccessToken(app, delivery, bobPhone);

    // Alice creates a reservation.
    const aliceReservation = await createReservationViaInject(
      app,
      aliceToken,
      {
        address: 'Alice address',
        wilayaId,
        tankType: TankType.CITERNE,
        capacityLabel: '1500 - 5000 L',
        serviceIds: [serviceNettoyageId],
      },
    );

    // Bob tries to read Alice's reservation by id.
    const response = await app.inject({
      method: 'GET',
      url: `/reservations/${aliceReservation.id}`,
      headers: { authorization: `Bearer ${bobToken}` },
    });
    expect(response.statusCode).toBe(404);
    expect(response.json().status).toBe('error');
    expect(response.json().message).toBe('Reservation not found');

    // Sanity: Alice can still read her own reservation.
    const aliceResponse = await app.inject({
      method: 'GET',
      url: `/reservations/${aliceReservation.id}`,
      headers: { authorization: `Bearer ${aliceToken}` },
    });
    expect(aliceResponse.statusCode).toBe(200);
    expect(aliceResponse.json().reservation.id).toBe(aliceReservation.id);

    await app.close();
  });
});
