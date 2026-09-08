import { type FastifyInstance } from 'fastify';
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
  const phone = `+2135${suffix.padStart(8, '0')}`;
  testPhones.add(phone);
  return phone;
}

/// Splits a combined name the same way the backend backfill does, so
/// directly-created test users are consistent with the new schema.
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
    },
    select: { id: true },
  });
  return user.id;
}

async function createUserApp(): Promise<FastifyInstance> {
  const delivery = new CapturingDeliveryProvider();
  const otpService = new OtpService(
    prisma,
    delivery,
    otpConfig,
    () => new Date(),
    () => '123456',
  );
  const sessionService = new SessionService(prisma, sessionConfig);
  const userProfileService = new UserProfileService(prisma);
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
    user: {
      prisma,
      userProfileService,
      sessionService,
    },
  });
  await app.ready();
  return app;
}

/**
 * Runs the OTP request/verify flow for a phone and returns a valid
 * access token for that user.
 */
async function getAccessToken(
  app: FastifyInstance,
  phone: string,
  ip: string,
): Promise<string> {
  const otpResponse = await app.inject({
    method: 'POST',
    url: '/auth/otp/request',
    headers: { 'x-forwarded-for': ip },
    payload: { phone },
  });
  expect(otpResponse.statusCode).toBe(200);

  const verifyResponse = await app.inject({
    method: 'POST',
    url: '/auth/otp/verify',
    payload: { phone, challengeId: otpResponse.json().challengeId, code: '123456' },
  });
  expect(verifyResponse.statusCode).toBe(200);

  const accessToken = verifyResponse.json().accessToken;
  expect(accessToken).toBeDefined();
  return accessToken;
}

async function getProfile(
  app: FastifyInstance,
  accessToken: string,
): Promise<Record<string, unknown>> {
  const response = await app.inject({
    method: 'GET',
    url: '/users/me',
    headers: { authorization: `Bearer ${accessToken}` },
  });
  expect(response.statusCode).toBe(200);
  return response.json().user as Record<string, unknown>;
}

async function patchProfile(
  app: FastifyInstance,
  accessToken: string,
  payload: Record<string, unknown>,
): Promise<{ statusCode: number; body: Record<string, unknown> }> {
  const response = await app.inject({
    method: 'PATCH',
    url: '/users/me',
    headers: {
      authorization: `Bearer ${accessToken}`,
      'content-type': 'application/json',
    },
    payload,
  });
  return { statusCode: response.statusCode, body: response.json() };
}

describe('user preferred language preference', () => {
  let app: FastifyInstance;

  beforeEach(async () => {
    await prisma.session.deleteMany({
      where: { user: { phone: { in: [...testPhones] } } },
    });
    await prisma.user.deleteMany({
      where: { phone: { in: [...testPhones] } },
    });
    await prisma.otpChallenge.deleteMany({
      where: { phone: { in: [...testPhones] } },
    });
    app = await createUserApp();
  });

  it('returns preferredLanguage on GET /users/me with the FR default for a newly created user', async () => {
    const phone = testPhone('50000001');
    await createUser(phone, { fullName: 'Lang User' });
    const accessToken = await getAccessToken(app, phone, '10.1.0.1');

    const user = await getProfile(app, accessToken);
    expect(user.preferredLanguage).toBe('FR');

    await app.close();
  });

  it('each language update is accepted, returned, and persisted (FR, EN, AR)', async () => {
    const phone = testPhone('50000002');
    await createUser(phone, { fullName: 'Lang User' });
    const accessToken = await getAccessToken(app, phone, '10.1.0.2');

    for (const language of ['EN', 'AR', 'FR'] as const) {
      const { statusCode, body } = await patchProfile(app, accessToken, {
        preferredLanguage: language,
      });

      expect(statusCode).toBe(200);
      expect(body).toEqual({
        status: 'ok',
        user: {
          id: expect.any(String),
          phone,
          firstName: 'Lang',
          lastName: 'User',
          fullName: 'Lang User',
          avatarUrl: null,
          role: 'CLIENT',
          isActive: true,
          preferredLanguage: language,
        },
      });

      const persisted = await prisma.user.findUnique({ where: { phone } });
      expect(persisted?.preferredLanguage).toBe(language);
    }

    await app.close();
  });

  it('rejects invalid language values with 400 and persists nothing', async () => {
    const phone = testPhone('50000003');
    await createUser(phone, { fullName: 'Lang User' });
    const accessToken = await getAccessToken(app, phone, '10.1.0.3');

    for (const invalid of ['French', 'fr', 'Arabic', 'whatever', '']) {
      const { statusCode, body } = await patchProfile(app, accessToken, {
        preferredLanguage: invalid,
      });

      expect(statusCode).toBe(400);
      expect(body).toEqual({
        status: 'error',
        message: 'Invalid request',
      });
    }

    const persisted = await prisma.user.findUnique({ where: { phone } });
    expect(persisted?.preferredLanguage).toBe('FR');

    await app.close();
  });

  it('rejects unauthenticated PATCH requests for the language preference', async () => {
    const { statusCode, body } = await patchProfile(app, '', {
      preferredLanguage: 'AR',
    });

    expect(statusCode).toBe(401);
    expect(body).toEqual({
      status: 'error',
      message: 'Authentication required',
    });

    await app.close();
  });

  it('rejects protected and unknown fields even when combined with a valid language', async () => {
    const phone = testPhone('50000004');
    const userId = await createUser(phone, { fullName: 'Lang User' });
    const accessToken = await getAccessToken(app, phone, '10.1.0.4');

    const attempts: Array<Record<string, unknown>> = [
      { preferredLanguage: 'AR', role: 'ADMIN' },
      { preferredLanguage: 'AR', phone: '+213555111222' },
      { preferredLanguage: 'AR', isActive: false },
      { preferredLanguage: 'AR', id: 'someone-else' },
      { preferredLanguage: 'AR', clientId: 'someone-else' },
      { preferredLanguage: 'AR', workerField: 'nope' },
      { preferredLanguage: 'AR', totallyUnknown: 'nope' },
    ];

    for (const payload of attempts) {
      const { statusCode } = await patchProfile(app, accessToken, payload);
      expect(statusCode).toBe(400);
    }

    const persisted = await prisma.user.findUnique({ where: { phone } });
    expect(persisted?.role).toBe(UserRole.CLIENT);
    expect(persisted?.isActive).toBe(true);
    expect(persisted?.id).toBe(userId);
    expect(persisted?.preferredLanguage).toBe('FR');

    await app.close();
  });

  it('updates fullName and preferredLanguage together', async () => {
    const phone = testPhone('50000005');
    await createUser(phone, { fullName: 'Old Name' });
    const accessToken = await getAccessToken(app, phone, '10.1.0.5');

    const { statusCode, body } = await patchProfile(app, accessToken, {
      fullName: 'New Name',
      preferredLanguage: 'AR',
    });

    expect(statusCode).toBe(200);
    expect(body).toEqual({
      status: 'ok',
      user: {
        id: expect.any(String),
        phone,
        firstName: 'New',
        lastName: 'Name',
        fullName: 'New Name',
        avatarUrl: null,
        role: 'CLIENT',
        isActive: true,
        preferredLanguage: 'AR',
      },
    });

    const persisted = await prisma.user.findUnique({ where: { phone } });
    expect(persisted?.fullName).toBe('New Name');
    expect(persisted?.preferredLanguage).toBe('AR');

    await app.close();
  });

  it('PATCH with only preferredLanguage leaves fullName untouched', async () => {
    const phone = testPhone('50000006');
    await createUser(phone, { fullName: 'Kept Name' });
    const accessToken = await getAccessToken(app, phone, '10.1.0.6');

    const { statusCode } = await patchProfile(app, accessToken, {
      preferredLanguage: 'EN',
    });

    expect(statusCode).toBe(200);

    const persisted = await prisma.user.findUnique({ where: { phone } });
    expect(persisted?.fullName).toBe('Kept Name');
    expect(persisted?.preferredLanguage).toBe('EN');

    await app.close();
  });

  it('changing one user’s language never affects another user', async () => {
    const phoneA = testPhone('50000007');
    const phoneB = testPhone('50000008');
    await createUser(phoneA, { fullName: 'User A' });
    await createUser(phoneB, { fullName: 'User B' });

    const tokenA = await getAccessToken(app, phoneA, '10.1.0.7');
    const tokenB = await getAccessToken(app, phoneB, '10.1.0.8');

    const { statusCode } = await patchProfile(app, tokenA, {
      preferredLanguage: 'AR',
    });
    expect(statusCode).toBe(200);

    const userB = await getProfile(app, tokenB);
    expect(userB.preferredLanguage).toBe('FR');

    const persistedA = await prisma.user.findUnique({ where: { phone: phoneA } });
    const persistedB = await prisma.user.findUnique({ where: { phone: phoneB } });
    expect(persistedA?.preferredLanguage).toBe('AR');
    expect(persistedB?.preferredLanguage).toBe('FR');

    await app.close();
  });
});

afterAll(async () => {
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
