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
  options: { fullName?: string; isActive?: boolean; role?: UserRole } = {},
): Promise<string> {
  const parts = splitName(options.fullName);
  const user = await prisma.user.create({
    data: {
      phone,
      role: options.role ?? UserRole.CLIENT,
      fullName: options.fullName ?? null,
      firstName: parts.firstName,
      lastName: parts.lastName,
      isActive: options.isActive ?? true,
    },
    select: { id: true },
  });
  return user.id;
}

async function createUserApp(options: { otpNow?: () => Date } = {}): Promise<{
  app: FastifyInstance;
  delivery: CapturingDeliveryProvider;
  sessionService: SessionService;
}> {
  const delivery = new CapturingDeliveryProvider();
  const otpService = new OtpService(
    prisma,
    delivery,
    otpConfig,
    options.otpNow,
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
  return { app, delivery, sessionService };
}

async function requestOtp(
  app: FastifyInstance,
  phone: string,
  ip = '10.0.0.1',
) {
  return app.inject({
    method: 'POST',
    url: '/auth/otp/request',
    headers: { 'x-forwarded-for': ip },
    payload: { phone },
  });
}

async function getAccessToken(
  app: FastifyInstance,
  delivery: CapturingDeliveryProvider,
  phone: string,
): Promise<string> {
  const otpResponse = await requestOtp(app, phone);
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

async function patchProfile(
  app: FastifyInstance,
  accessToken: string,
  payload: Record<string, unknown>,
) {
  return app.inject({
    method: 'PATCH',
    url: '/users/me',
    headers: {
      authorization: `Bearer ${accessToken}`,
      'content-type': 'application/json',
    },
    payload,
  });
}

describe('user profile HTTP routes', () => {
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
  });

  it('returns the authenticated user profile with firstName, lastName, fullName', async () => {
    const phone = testPhone('40000001');
    await createUser(phone, { fullName: 'Test User' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });
    const accessToken = await getAccessToken(app, delivery, phone);

    const profileResponse = await app.inject({
      method: 'GET',
      url: '/users/me',
      headers: { authorization: `Bearer ${accessToken}` },
    });

    expect(profileResponse.statusCode).toBe(200);
    expect(profileResponse.json()).toEqual({
      status: 'ok',
      user: {
        id: expect.any(String),
        phone,
        firstName: 'Test',
        lastName: 'User',
        fullName: 'Test User',
        avatarUrl: null,
        role: 'CLIENT',
        isActive: true,
        preferredLanguage: 'FR',
      },
    });
    await app.close();
  });

  it('returns nulls for a user without any stored name', async () => {
    const phone = testPhone('40000002');
    await createUser(phone);
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });
    const accessToken = await getAccessToken(app, delivery, phone);

    const profileResponse = await app.inject({
      method: 'GET',
      url: '/users/me',
      headers: { authorization: `Bearer ${accessToken}` },
    });

    expect(profileResponse.statusCode).toBe(200);
    expect(profileResponse.json().user).toMatchObject({
      firstName: null,
      lastName: null,
      fullName: null,
      avatarUrl: null,
    });
    await app.close();
  });

  it('rejects unauthenticated requests', async () => {
    const { app } = await createUserApp();

    const response = await app.inject({
      method: 'GET',
      url: '/users/me',
    });

    expect(response.statusCode).toBe(401);
    expect(response.json()).toEqual({
      status: 'error',
      message: 'Authentication required',
    });
    await app.close();
  });

  it('updates the authenticated user fullName (legacy contract) and keeps fullName consistent', async () => {
    const phone = testPhone('40000005');
    await createUser(phone, { fullName: 'Old Name' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await patchProfile(app, accessToken, {
      fullName: 'New Name',
    });

    expect(response.statusCode).toBe(200);
    expect(response.json()).toEqual({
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
        preferredLanguage: 'FR',
      },
    });

    const user = await prisma.user.findUnique({ where: { phone } });
    expect(user?.fullName).toBe('New Name');
    expect(user?.firstName).toBe('New');
    expect(user?.lastName).toBe('Name');

    await app.close();
  });

  it('updates firstName and lastName independently', async () => {
    const phone = testPhone('40000003');
    await createUser(phone, { fullName: 'Old Name' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await patchProfile(app, accessToken, {
      firstName: 'Siradj',
      lastName: 'Belmili',
    });

    expect(response.statusCode).toBe(200);
    expect(response.json().user).toMatchObject({
      firstName: 'Siradj',
      lastName: 'Belmili',
      fullName: 'Siradj Belmili',
    });

    const user = await prisma.user.findUnique({ where: { phone } });
    expect(user?.firstName).toBe('Siradj');
    expect(user?.lastName).toBe('Belmili');
    expect(user?.fullName).toBe('Siradj Belmili');

    await app.close();
  });

  it('updates firstName only and preserves the existing lastName', async () => {
    const phone = testPhone('40000004');
    await createUser(phone, { fullName: 'Old Last' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await patchProfile(app, accessToken, {
      firstName: 'New',
    });

    expect(response.statusCode).toBe(200);
    expect(response.json().user).toMatchObject({
      firstName: 'New',
      lastName: 'Last',
      fullName: 'New Last',
    });

    const user = await prisma.user.findUnique({ where: { phone } });
    expect(user?.fullName).toBe('New Last');

    await app.close();
  });

  it('clears the optional lastName with an empty string', async () => {
    const phone = testPhone('40000010');
    await createUser(phone, { fullName: 'First Last' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await patchProfile(app, accessToken, { lastName: '' });

    expect(response.statusCode).toBe(200);
    expect(response.json().user).toMatchObject({
      firstName: 'First',
      lastName: null,
      fullName: 'First',
    });

    const user = await prisma.user.findUnique({ where: { phone } });
    expect(user?.lastName).toBeNull();
    expect(user?.fullName).toBe('First');

    await app.close();
  });

  it('supports multi-word last names via fullName', async () => {
    const phone = testPhone('40000011');
    await createUser(phone, { fullName: 'Old Name' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await patchProfile(app, accessToken, {
      fullName: 'Abdel Karim Ben Ali',
    });

    expect(response.statusCode).toBe(200);
    expect(response.json().user).toMatchObject({
      firstName: 'Abdel',
      lastName: 'Karim Ben Ali',
      fullName: 'Abdel Karim Ben Ali',
    });

    const user = await prisma.user.findUnique({ where: { phone } });
    expect(user?.firstName).toBe('Abdel');
    expect(user?.lastName).toBe('Karim Ben Ali');

    await app.close();
  });

  it('supports Unicode (Arabic) and accented names', async () => {
    const phone = testPhone('40000012');
    await createUser(phone);
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await patchProfile(app, accessToken, {
      firstName: 'محمد',
      lastName: 'بن علي',
    });

    expect(response.statusCode).toBe(200);
    expect(response.json().user).toMatchObject({
      firstName: 'محمد',
      lastName: 'بن علي',
      fullName: 'محمد بن علي',
    });

    const accented = await patchProfile(app, accessToken, {
      firstName: 'Élodie',
      lastName: "O'Brien-Jeanne",
    });
    expect(accented.statusCode).toBe(200);
    expect(accented.json().user.fullName).toBe("Élodie O'Brien-Jeanne");

    await app.close();
  });

  it('trims whitespace from first and last names', async () => {
    const phone = testPhone('40000013');
    await createUser(phone, { fullName: 'Old Name' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await patchProfile(app, accessToken, {
      firstName: '  Siradj  ',
      lastName: '   Belmili   ',
    });

    expect(response.statusCode).toBe(200);
    expect(response.json().user).toMatchObject({
      firstName: 'Siradj',
      lastName: 'Belmili',
      fullName: 'Siradj Belmili',
    });

    await app.close();
  });

  it('rejects an empty or whitespace-only firstName', async () => {
    const phone = testPhone('40000006');
    await createUser(phone, { fullName: 'Test User' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });
    const accessToken = await getAccessToken(app, delivery, phone);

    for (const invalid of ['', '   ', '\t']) {
      const response = await patchProfile(app, accessToken, {
        firstName: invalid,
      });
      expect(response.statusCode).toBe(400);
      expect(response.json()).toEqual({
        status: 'error',
        message: 'Invalid request',
      });
    }

    const user = await prisma.user.findUnique({ where: { phone } });
    expect(user?.firstName).toBe('Test');
    expect(user?.lastName).toBe('User');

    await app.close();
  });

  it('rejects invalid name content (HTML/scripts)', async () => {
    const phone = testPhone('40000008');
    await createUser(phone, { fullName: 'Test User' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });
    const accessToken = await getAccessToken(app, delivery, phone);

    for (const invalid of ['<script>alert(1)</script>', 'Name<img>', 'a<b']) {
      const response = await patchProfile(app, accessToken, {
        firstName: invalid,
      });
      expect(response.statusCode).toBe(400);
    }

    const user = await prisma.user.findUnique({ where: { phone } });
    expect(user?.firstName).toBe('Test');

    await app.close();
  });

  it('rejects an over-long firstName and an over-long combined fullName', async () => {
    const phone = testPhone('40000014');
    await createUser(phone, { fullName: 'Test User' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });
    const accessToken = await getAccessToken(app, delivery, phone);

    const longFirstName = await patchProfile(app, accessToken, {
      firstName: 'x'.repeat(61),
    });
    expect(longFirstName.statusCode).toBe(400);

    const longFullName = await patchProfile(app, accessToken, {
      firstName: 'y'.repeat(60),
      lastName: 'z'.repeat(60),
    });
    expect(longFullName.statusCode).toBe(400);

    const user = await prisma.user.findUnique({ where: { phone } });
    expect(user?.fullName).toBe('Test User');

    await app.close();
  });

  it('rejects PATCH with unknown fields', async () => {
    const phone = testPhone('40000009');
    await createUser(phone, { fullName: 'Test User' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await patchProfile(app, accessToken, {
      fullName: 'New Name',
      role: 'ADMIN',
      isActive: false,
      phone: '+213555000000',
    });

    expect(response.statusCode).toBe(400);
    expect(response.json()).toEqual({
      status: 'error',
      message: 'Invalid request',
    });

    await app.close();
  });

  it('rejects protected fields even combined with a valid name update', async () => {
    const phone = testPhone('40000017');
    await createUser(phone, { fullName: 'Test User' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await patchProfile(app, accessToken, {
      firstName: 'Siradj',
      lastName: 'Belmili',
      id: 'someone-else',
      clientId: 'someone-else',
    });

    expect(response.statusCode).toBe(400);

    const user = await prisma.user.findUnique({ where: { phone } });
    expect(user?.firstName).toBe('Test');

    await app.close();
  });

  it('rejects unauthenticated PATCH requests', async () => {
    const { app } = await createUserApp();

    const response = await app.inject({
      method: 'PATCH',
      url: '/users/me',
      headers: { 'content-type': 'application/json' },
      payload: { firstName: 'New Name' },
    });

    expect(response.statusCode).toBe(401);
    expect(response.json()).toEqual({
      status: 'error',
      message: 'Authentication required',
    });
    await app.close();
  });

  it('returns current profile when PATCH has no fields', async () => {
    const phone = testPhone('40000015');
    await createUser(phone, { fullName: 'Test User' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await patchProfile(app, accessToken, {});

    expect(response.statusCode).toBe(200);
    expect(response.json()).toEqual({
      status: 'ok',
      user: {
        id: expect.any(String),
        phone,
        firstName: 'Test',
        lastName: 'User',
        fullName: 'Test User',
        avatarUrl: null,
        role: 'CLIENT',
        isActive: true,
        preferredLanguage: 'FR',
      },
    });

    await app.close();
  });

  it('never lets one user see or change another user profile', async () => {
    const phoneA = testPhone('40000018');
    const phoneB = testPhone('40000019');
    await createUser(phoneA, { fullName: 'User A' });
    await createUser(phoneB, { fullName: 'User B' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });

    const tokenA = await getAccessToken(app, delivery, phoneA);
    const tokenB = await getAccessToken(app, delivery, phoneB);

    // B's PATCH only touches B's own row.
    const patchB = await patchProfile(app, tokenB, {
      firstName: 'Changed B',
    });
    expect(patchB.statusCode).toBe(200);

    const profileA = await app.inject({
      method: 'GET',
      url: '/users/me',
      headers: { authorization: `Bearer ${tokenA}` },
    });
    expect(profileA.json().user.fullName).toBe('User A');

    const userB = await prisma.user.findUnique({ where: { phone: phoneB } });
    expect(userB?.firstName).toBe('Changed B');
    const userA = await prisma.user.findUnique({ where: { phone: phoneA } });
    expect(userA?.firstName).toBe('User');

    await app.close();
  });

  it('trims whitespace from fullName (legacy contract)', async () => {
    const phone = testPhone('40000016');
    await createUser(phone, { fullName: 'Test User' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });
    const accessToken = await getAccessToken(app, delivery, phone);

    const response = await patchProfile(app, accessToken, {
      fullName: '  Trimmed Name  ',
    });

    expect(response.statusCode).toBe(200);
    expect(response.json().user.fullName).toBe('Trimmed Name');
    expect(response.json().user.firstName).toBe('Trimmed');
    expect(response.json().user.lastName).toBe('Name');

    const user = await prisma.user.findUnique({ where: { phone } });
    expect(user?.fullName).toBe('Trimmed Name');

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
