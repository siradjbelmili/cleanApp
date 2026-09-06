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

async function createUser(
  phone: string,
  options: { fullName?: string; isActive?: boolean; role?: UserRole } = {},
): Promise<string> {
  const user = await prisma.user.create({
    data: {
      phone,
      role: options.role ?? UserRole.CLIENT,
      fullName: options.fullName ?? null,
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

  it('returns the authenticated user profile', async () => {
    const phone = testPhone('40000001');
    await createUser(phone, { fullName: 'Test User' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });

    const otpResponse = await requestOtp(app, phone);
    const verifyResponse = await app.inject({
      method: 'POST',
      url: '/auth/otp/verify',
      payload: { phone, challengeId: otpResponse.json().challengeId, code: delivery.lastCode },
    });

    expect(verifyResponse.statusCode).toBe(200);
    const accessToken = verifyResponse.json().accessToken;
    expect(accessToken).toBeDefined();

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
        fullName: 'Test User',
        role: 'CLIENT',
        isActive: true,
        preferredLanguage: 'FR',
      },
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

  it('updates the authenticated user fullName', async () => {
    const phone = testPhone('40000005');
    await createUser(phone, { fullName: 'Old Name' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });

    const otpResponse = await requestOtp(app, phone);
    const verifyResponse = await app.inject({
      method: 'POST',
      url: '/auth/otp/verify',
      payload: { phone, challengeId: otpResponse.json().challengeId, code: delivery.lastCode },
    });
    const accessToken = verifyResponse.json().accessToken;

    const response = await app.inject({
      method: 'PATCH',
      url: '/users/me',
      headers: {
        authorization: `Bearer ${accessToken}`,
        'content-type': 'application/json',
      },
      payload: { fullName: 'New Name' },
    });

    expect(response.statusCode).toBe(200);
    expect(response.json()).toEqual({
      status: 'ok',
      user: {
        id: expect.any(String),
        phone,
        fullName: 'New Name',
        role: 'CLIENT',
        isActive: true,
        preferredLanguage: 'FR',
      },
    });

    const user = await prisma.user.findUnique({ where: { phone } });
    expect(user?.fullName).toBe('New Name');

    await app.close();
  });

  it('rejects PATCH with empty fullName', async () => {
    const phone = testPhone('40000007');
    await createUser(phone, { fullName: 'Test User' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });

    const otpResponse = await requestOtp(app, phone);
    const verifyResponse = await app.inject({
      method: 'POST',
      url: '/auth/otp/verify',
      payload: { phone, challengeId: otpResponse.json().challengeId, code: delivery.lastCode },
    });
    const accessToken = verifyResponse.json().accessToken;

    const response = await app.inject({
      method: 'PATCH',
      url: '/users/me',
      headers: {
        authorization: `Bearer ${accessToken}`,
        'content-type': 'application/json',
      },
      payload: { fullName: '   ' },
    });

    expect(response.statusCode).toBe(400);
    expect(response.json()).toEqual({
      status: 'error',
      message: 'Invalid request',
    });

    const user = await prisma.user.findUnique({ where: { phone } });
    expect(user?.fullName).toBe('Test User');

    await app.close();
  });

  it('rejects PATCH with unknown fields', async () => {
    const phone = testPhone('40000009');
    await createUser(phone, { fullName: 'Test User' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });

    const otpResponse = await requestOtp(app, phone);
    const verifyResponse = await app.inject({
      method: 'POST',
      url: '/auth/otp/verify',
      payload: { phone, challengeId: otpResponse.json().challengeId, code: delivery.lastCode },
    });
    const accessToken = verifyResponse.json().accessToken;

    const response = await app.inject({
      method: 'PATCH',
      url: '/users/me',
      headers: {
        authorization: `Bearer ${accessToken}`,
        'content-type': 'application/json',
      },
      payload: {
        fullName: 'New Name',
        role: 'ADMIN',
        isActive: false,
        phone: '+213555000000',
      },
    });

    expect(response.statusCode).toBe(400);
    expect(response.json()).toEqual({
      status: 'error',
      message: 'Invalid request',
    });

    await app.close();
  });

  it('rejects unauthenticated PATCH requests', async () => {
    const { app } = await createUserApp();

    const response = await app.inject({
      method: 'PATCH',
      url: '/users/me',
      headers: { 'content-type': 'application/json' },
      payload: { fullName: 'New Name' },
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

    const otpResponse = await requestOtp(app, phone);
    const verifyResponse = await app.inject({
      method: 'POST',
      url: '/auth/otp/verify',
      payload: { phone, challengeId: otpResponse.json().challengeId, code: delivery.lastCode },
    });
    const accessToken = verifyResponse.json().accessToken;

    const response = await app.inject({
      method: 'PATCH',
      url: '/users/me',
      headers: {
        authorization: `Bearer ${accessToken}`,
        'content-type': 'application/json',
      },
      payload: {},
    });

    expect(response.statusCode).toBe(200);
    expect(response.json()).toEqual({
      status: 'ok',
      user: {
        id: expect.any(String),
        phone,
        fullName: 'Test User',
        role: 'CLIENT',
        isActive: true,
        preferredLanguage: 'FR',
      },
    });

    await app.close();
  });

  it('trims whitespace from fullName', async () => {
    const phone = testPhone('40000016');
    await createUser(phone, { fullName: 'Test User' });
    const { app, delivery } = await createUserApp({ otpNow: () => new Date() });

    const otpResponse = await requestOtp(app, phone);
    const verifyResponse = await app.inject({
      method: 'POST',
      url: '/auth/otp/verify',
      payload: { phone, challengeId: otpResponse.json().challengeId, code: delivery.lastCode },
    });
    const accessToken = verifyResponse.json().accessToken;

    const response = await app.inject({
      method: 'PATCH',
      url: '/users/me',
      headers: {
        authorization: `Bearer ${accessToken}`,
        'content-type': 'application/json',
      },
      payload: { fullName: '  Trimmed Name  ' },
    });

    expect(response.statusCode).toBe(200);
    expect(response.json().user.fullName).toBe('Trimmed Name');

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
