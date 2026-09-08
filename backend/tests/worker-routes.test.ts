import { type FastifyInstance } from 'fastify';
import {
  PrismaClient,
  UserRole,
  WorkerVerificationStatus,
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
import { WorkerProfileService } from '../src/modules/worker/worker-service.js';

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

/// Splits a combined name the same way the backend backfill does.
function splitName(fullName: string | undefined): {
  firstName: string | null;
  lastName: string | null;
} {
  const trimmed = (fullName ?? '').trim();
  if (!trimmed) return { firstName: null, lastName: null };
  const idx = trimmed.search(/\s+/);
  if (idx === -1) return { firstName: trimmed, lastName: null };
  return {
    firstName: trimmed.slice(0, idx),
    lastName: trimmed.slice(idx).trim() || null,
  };
}

async function createUser(
  phone: string,
  options: { fullName?: string; role?: UserRole } = {},
): Promise<string> {
  const parts = splitName(options.fullName);
  const user = await prisma.user.create({
    data: {
      phone,
      role: options.role ?? UserRole.CLIENT,
      fullName: options.fullName ?? null,
      firstName: parts.firstName,
      lastName: parts.lastName,
      isActive: true,
    },
    select: { id: true },
  });
  return user.id;
}

/// Creates a user with role WORKER together with their WorkerProfile.
/// Returns both ids plus the chosen wilaya.
async function createWorker(
  phone: string,
  options: {
    fullName?: string;
    wilayaId?: number;
    verificationStatus?: WorkerVerificationStatus;
    isAvailable?: boolean;
  } = {},
): Promise<{ userId: string; profileId: string; wilayaId: number }> {
  const wilaya =
    options.wilayaId ??
    (
      await prisma.wilaya.findFirst({
        select: { id: true },
      })
    )!.id;
  const userId = await createUser(phone, {
    fullName: options.fullName,
    role: UserRole.WORKER,
  });
  const profile = await prisma.workerProfile.create({
    data: {
      userId,
      wilayaId: wilaya,
      verificationStatus: options.verificationStatus ?? 'APPROVED',
      isAvailable: options.isAvailable ?? true,
    },
    select: { id: true },
  });
  return { userId, profileId: profile.id, wilayaId: wilaya };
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
    () => new Date(),
    () => '123456',
  );
  const sessionService = new SessionService(prisma, sessionConfig);
  const app = buildApp({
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
    worker: {
      prisma,
      workerProfileService: new WorkerProfileService(prisma),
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
    headers: { 'x-forwarded-for': '10.0.0.1' },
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

function patchWorker(
  app: FastifyInstance,
  accessToken: string,
  payload: Record<string, unknown>,
) {
  return app.inject({
    method: 'PATCH',
    url: '/workers/me',
    headers: {
      authorization: `Bearer ${accessToken}`,
      'content-type': 'application/json',
    },
    payload,
  });
}

function getWorkerMe(app: FastifyInstance, accessToken: string) {
  return app.inject({
    method: 'GET',
    url: '/workers/me',
    headers: { authorization: `Bearer ${accessToken}` },
  });
}

describe('worker profile HTTP routes', () => {
  beforeEach(async () => {
    await prisma.workerProfile.deleteMany({
      where: { user: { phone: { in: [...testPhones] } } },
    });
    await prisma.session.deleteMany({
      where: { user: { phone: { in: [...testPhones] } } },
    });
    await prisma.user.deleteMany({
      where: { phone: { in: [...testPhones] } },
    });
    await prisma.otpChallenge.deleteMany({
      where: { phone: { in: [...testPhones] } },
    });
  });

  it('returns the worker profile for an authenticated WORKER', async () => {
    const phone = testPhone('50000001');
    await createWorker(phone, { fullName: 'Karim Worker', wilayaId: 16 });
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await getWorkerMe(app, accessToken);

    expect(response.statusCode).toBe(200);
    const body = response.json();
    expect(body.status).toBe('ok');
    expect(body.worker).toMatchObject({
      id: expect.any(String),
      user: {
        id: expect.any(String),
        firstName: 'Karim',
        lastName: 'Worker',
        fullName: 'Karim Worker',
        phone,
        avatarUrl: null,
      },
      wilaya: {
        id: 16,
        code: '16',
        nameFr: 'Alger',
      },
      verificationStatus: 'APPROVED',
      isAvailable: true,
      // No ratings yet: average is null, count is 0.
      ratingAverage: null,
      ratingCount: 0,
      completedJobsCount: 0,
    });
    await app.close();
  });

  it('rejects CLIENT access to worker-only endpoints', async () => {
    const phone = testPhone('50000002');
    await createUser(phone, { fullName: 'Plain Client' });
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const getResponse = await getWorkerMe(app, accessToken);
    const patchResponse = await patchWorker(app, accessToken, {
      isAvailable: false,
    });

    expect(getResponse.statusCode).toBe(403);
    expect(getResponse.json()).toEqual({
      status: 'error',
      message: 'Forbidden',
    });
    expect(patchResponse.statusCode).toBe(403);
    await app.close();
  });

  it('rejects ADMIN role from worker-only endpoints (WORKER role required)', async () => {
    const phone = testPhone('50000003');
    await createUser(phone, { role: UserRole.ADMIN });
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await getWorkerMe(app, accessToken);

    expect(response.statusCode).toBe(403);
    expect(response.json()).toEqual({
      status: 'error',
      message: 'Forbidden',
    });
    await app.close();
  });

  it('rejects unauthenticated requests', async () => {
    const { app } = await createApp();

    const response = await app.inject({
      method: 'GET',
      url: '/workers/me',
    });

    expect(response.statusCode).toBe(401);
    expect(response.json()).toEqual({
      status: 'error',
      message: 'Authentication required',
    });
    await app.close();
  });

  it('returns 404 when a WORKER has no WorkerProfile', async () => {
    const phone = testPhone('50000004');
    await createUser(phone, { role: UserRole.WORKER, fullName: 'No Profile' });
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await getWorkerMe(app, accessToken);

    expect(response.statusCode).toBe(404);
    expect(response.json()).toEqual({
      status: 'error',
      message: 'Worker profile not found',
    });
    await app.close();
  });

  it('lets a worker update their own wilaya and availability', async () => {
    const phone = testPhone('50000005');
    await createWorker(phone, { fullName: 'Movable Worker', wilayaId: 16 });
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await patchWorker(app, accessToken, {
      wilayaId: 25,
      isAvailable: false,
    });

    expect(response.statusCode).toBe(200);
    expect(response.json().worker).toMatchObject({
      wilaya: { id: 25, code: '25', nameFr: 'Constantine' },
      isAvailable: false,
    });

    // Persisted.
    const profile = await prisma.workerProfile.findFirst({
      where: { user: { phone } },
      select: { wilayaId: true, isAvailable: true },
    });
    expect(profile?.wilayaId).toBe(25);
    expect(profile?.isAvailable).toBe(false);
    await app.close();
  });

  it('updates availability only without touching other fields', async () => {
    const phone = testPhone('50000006');
    await createWorker(phone, { fullName: 'Toggle Worker', wilayaId: 31 });
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await patchWorker(app, accessToken, {
      isAvailable: false,
    });

    expect(response.statusCode).toBe(200);
    expect(response.json().worker).toMatchObject({
      wilaya: { id: 31 },
      isAvailable: false,
      verificationStatus: 'APPROVED',
      completedJobsCount: 0,
    });
    await app.close();
  });

  it('rejects protected fields: role, verificationStatus, rating and job count', async () => {
    const phone = testPhone('50000007');
    await createWorker(phone, {
      fullName: 'Protected Worker',
      wilayaId: 16,
      verificationStatus: 'PENDING',
    });
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    for (const payload of [
      { verificationStatus: 'APPROVED' },
      { role: 'ADMIN' },
      { ratingAverage: 5 },
      { ratingCount: 1 },
      { completedJobsCount: 99 },
      { userId: 'someone-else' },
      { wilayaId: 16, verificationStatus: 'APPROVED', role: 'WORKER' },
    ]) {
      const response = await patchWorker(app, accessToken, payload);
      expect(response.statusCode).toBe(400);
      expect(response.json()).toEqual({
        status: 'error',
        message: 'Invalid request',
      });
    }

    // Nothing changed: still PENDING, still the original wilaya.
    const profile = await prisma.workerProfile.findFirst({
      where: { user: { phone } },
      select: {
        wilayaId: true,
        verificationStatus: true,
        ratingAverage: true,
        ratingCount: true,
        completedJobsCount: true,
      },
    });
    expect(profile?.verificationStatus).toBe('PENDING');
    expect(profile?.wilayaId).toBe(16);
    expect(profile?.ratingCount).toBe(0);
    expect(profile?.completedJobsCount).toBe(0);
    await app.close();
  });

  it('rejects malformed wilaya values (non-integer, string, negative)', async () => {
    const phone = testPhone('50000008');
    await createWorker(phone, { fullName: 'Strict Worker', wilayaId: 16 });
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    for (const payload of [
      { wilayaId: '16' },
      { wilayaId: 16.5 },
      { wilayaId: -3 },
      { wilayaId: 0 },
    ]) {
      const response = await patchWorker(app, accessToken, payload);
      expect(response.statusCode).toBe(400);
      expect(response.json()).toEqual({
        status: 'error',
        message: 'Invalid request',
      });
    }

    const profile = await prisma.workerProfile.findFirst({
      where: { user: { phone } },
      select: { wilayaId: true },
    });
    expect(profile?.wilayaId).toBe(16);
    await app.close();
  });

  it('rejects a nonexistent wilaya', async () => {
    const phone = testPhone('50000009');
    await createWorker(phone, { fullName: 'Fixed Worker', wilayaId: 16 });
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await patchWorker(app, accessToken, {
      wilayaId: 999999,
    });

    expect(response.statusCode).toBe(400);
    expect(response.json()).toEqual({
      status: 'error',
      message: 'Wilaya not found',
    });

    const profile = await prisma.workerProfile.findFirst({
      where: { user: { phone } },
      select: { wilayaId: true },
    });
    expect(profile?.wilayaId).toBe(16);
    await app.close();
  });

  it('defaults are correct for a newly created profile (PENDING, available, zero aggregates)', async () => {
    const phone = testPhone('50000010');
    // Create the WorkerProfile with only userId + wilaya so every
    // default applies.
    const userId = await createUser(phone, {
      role: UserRole.WORKER,
      fullName: 'Fresh Worker',
    });
    const wilaya = await prisma.wilaya.findFirst({ select: { id: true } });
    await prisma.workerProfile.create({
      data: { userId, wilayaId: wilaya!.id },
    });
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await getWorkerMe(app, accessToken);

    expect(response.statusCode).toBe(200);
    expect(response.json().worker).toMatchObject({
      verificationStatus: 'PENDING',
      isAvailable: true,
      ratingAverage: null,
      ratingCount: 0,
      completedJobsCount: 0,
    });
    await app.close();
  });

  it('keeps each worker isolated: no cross-user access through /workers/me', async () => {
    const phoneA = testPhone('50000011');
    const phoneB = testPhone('50000012');
    const { wilayaId: wilayaA } = await createWorker(phoneA, {
      fullName: 'Worker A',
      wilayaId: 16,
      isAvailable: true,
    });
    const { wilayaId: wilayaB } = await createWorker(phoneB, {
      fullName: 'Worker B',
      wilayaId: 31,
      isAvailable: false,
    });
    const { app, delivery } = await createApp();
    const tokenA = await getAccessToken(app, delivery, phoneA);
    const tokenB = await getAccessToken(app, delivery, phoneB);

    const profileA = await getWorkerMe(app, tokenA);
    const profileB = await getWorkerMe(app, tokenB);

    expect(profileA.json().worker.user.fullName).toBe('Worker A');
    expect(profileA.json().worker.wilaya.id).toBe(wilayaA);
    expect(profileA.json().worker.isAvailable).toBe(true);
    expect(profileB.json().worker.user.fullName).toBe('Worker B');
    expect(profileB.json().worker.wilaya.id).toBe(wilayaB);
    expect(profileB.json().worker.isAvailable).toBe(false);

    // B cannot mutate A's profile: B's PATCH only touches B's row.
    const patchB = await patchWorker(app, tokenB, { wilayaId: 16 });
    expect(patchB.statusCode).toBe(200);

    const profileAAfter = await getWorkerMe(app, tokenA);
    expect(profileAAfter.json().worker.wilaya.id).toBe(wilayaA);

    await app.close();
  });

  it('returns the current profile for an empty PATCH (no-op)', async () => {
    const phone = testPhone('50000013');
    await createWorker(phone, { fullName: 'Noop Worker', wilayaId: 16 });
    const { app, delivery } = await createApp();
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await patchWorker(app, accessToken, {});

    expect(response.statusCode).toBe(200);
    expect(response.json().worker.user.fullName).toBe('Noop Worker');
    expect(response.json().worker.wilaya.id).toBe(16);
    await app.close();
  });
});

afterAll(async () => {
  await prisma.workerProfile.deleteMany({
    where: { user: { phone: { in: [...testPhones] } } },
  });
  await prisma.session.deleteMany({
    where: { user: { phone: { in: [...testPhones] } } },
  });
  await prisma.user.deleteMany({
    where: { phone: { in: [...testPhones] } },
  });
  await prisma.otpChallenge.deleteMany({
    where: { phone: { in: [...testPhones] } },
  });
  await prisma.$disconnect();
});
