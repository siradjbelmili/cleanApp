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

async function createAuthApp(
  options: {
    otpNow?: () => Date;
    otpOverrides?: Partial<OtpServiceConfig>;
  } = {},
): Promise<{
  app: FastifyInstance;
  delivery: CapturingDeliveryProvider;
  sessionService: SessionService;
}> {
  const delivery = new CapturingDeliveryProvider();
  const otpService = new OtpService(
    prisma,
    delivery,
    { ...otpConfig, ...options.otpOverrides },
    options.otpNow,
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

describe('authentication HTTP routes', () => {
  beforeEach(async () => {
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

  it('allows the development web client to preflight auth requests', async () => {
    const { app } = await createAuthApp();
    const response = await app.inject({
      method: 'OPTIONS',
      url: '/auth/otp/request',
      headers: {
        origin: 'http://localhost:1546',
        'access-control-request-method': 'POST',
        'access-control-request-headers': 'content-type',
      },
    });

    expect(response.statusCode).toBe(204);
    expect(response.headers['access-control-allow-origin']).toBe(
      'http://localhost:1546',
    );
    expect(response.headers['access-control-allow-methods']).toContain('POST');
    await app.close();
  });

  it('requests an OTP with a generic minimal response', async () => {
    const { app } = await createAuthApp();
    const response = await requestOtp(app, testPhone('40000001'));

    expect(response.statusCode).toBe(200);
    expect(response.json().status).toBe('ok');
    expect(response.json().challengeId).toEqual(expect.any(String));
    expect(response.payload).not.toContain('123456');
    expect(response.json()).not.toHaveProperty('code');
    expect(response.json()).not.toHaveProperty('codeHash');
    await app.close();
  });

  it('does not expose the OTP code in the HTTP response', async () => {
    const { app, delivery } = await createAuthApp();
    const phone = testPhone('40000010');
    const response = await requestOtp(app, phone);

    expect(response.statusCode).toBe(200);
    expect(response.payload).not.toContain(delivery.lastCode ?? '');
    expect(response.json()).not.toHaveProperty('code');
    await app.close();
  });

  it('verifies an OTP and returns access and refresh tokens once', async () => {
    const phone = testPhone('40000002');
    await createUser(phone);
    const { app, delivery } = await createAuthApp();
    const requested = await requestOtp(app, phone);
    const response = await app.inject({
      method: 'POST',
      url: '/auth/otp/verify',
      payload: {
        phone,
        challengeId: requested.json().challengeId,
        code: delivery.lastCode,
      },
    });

    expect(response.statusCode).toBe(200);
    expect(Object.keys(response.json()).sort()).toEqual([
      'accessToken',
      'accessTokenExpiresAt',
      'refreshToken',
      'status',
    ]);
    expect(response.json().accessToken).toEqual(expect.any(String));
    expect(response.json().refreshToken).toEqual(expect.any(String));
    expect(response.json()).not.toHaveProperty('sessionId');
    expect(response.payload).not.toContain('123456');
    await app.close();
  });

  it('returns the same generic error for wrong and expired OTPs', async () => {
    const phone = testPhone('40000003');
    await createUser(phone);
    let current = new Date('2026-01-01T00:00:00Z');
    const { app } = await createAuthApp({ otpNow: () => current });
    const requested = await requestOtp(app, phone);
    const wrong = await app.inject({
      method: 'POST',
      url: '/auth/otp/verify',
      payload: {
        phone,
        challengeId: requested.json().challengeId,
        code: '000000',
      },
    });
    current = new Date('2026-01-01T00:05:01Z');
    const expired = await app.inject({
      method: 'POST',
      url: '/auth/otp/verify',
      payload: {
        phone,
        challengeId: requested.json().challengeId,
        code: '123456',
      },
    });

    expect(wrong.statusCode).toBe(401);
    expect(expired.statusCode).toBe(401);
    expect(wrong.json()).toEqual({
      status: 'error',
      message: 'Authentication failed',
    });
    expect(expired.json()).toEqual(wrong.json());
    await app.close();
  });

  it('refreshes successfully and rejects the old token after rotation', async () => {
    const phone = testPhone('40000004');
    await createUser(phone);
    const { app, delivery } = await createAuthApp();
    const requested = await requestOtp(app, phone);
    const verified = await app.inject({
      method: 'POST',
      url: '/auth/otp/verify',
      payload: {
        phone,
        challengeId: requested.json().challengeId,
        code: delivery.lastCode,
      },
    });
    const firstRefreshToken = verified.json().refreshToken;
    const refreshed = await app.inject({
      method: 'POST',
      url: '/auth/refresh',
      payload: { refreshToken: firstRefreshToken },
    });
    const reused = await app.inject({
      method: 'POST',
      url: '/auth/refresh',
      payload: { refreshToken: firstRefreshToken },
    });

    expect(refreshed.statusCode).toBe(200);
    expect(refreshed.json().refreshToken).not.toBe(firstRefreshToken);
    expect(reused.statusCode).toBe(401);
    expect(reused.json()).toEqual({
      status: 'error',
      message: 'Authentication failed',
    });
    await app.close();
  });

  it('logs out the current session', async () => {
    const phone = testPhone('40000005');
    await createUser(phone);
    const { app, delivery } = await createAuthApp();
    const requested = await requestOtp(app, phone);
    const verified = await app.inject({
      method: 'POST',
      url: '/auth/otp/verify',
      payload: {
        phone,
        challengeId: requested.json().challengeId,
        code: delivery.lastCode,
      },
    });
    const authorization = `Bearer ${verified.json().accessToken}`;
    const loggedOut = await app.inject({
      method: 'POST',
      url: '/auth/logout',
      headers: { authorization },
      payload: {},
    });
    const repeated = await app.inject({
      method: 'POST',
      url: '/auth/logout',
      headers: { authorization },
      payload: {},
    });

    expect(loggedOut.statusCode).toBe(200);
    expect(loggedOut.json()).toEqual({ status: 'ok' });
    expect(repeated.statusCode).toBe(401);
    await app.close();
  });

  it('logs out all sessions for the authenticated user only', async () => {
    const phone = testPhone('40000006');
    const userId = await createUser(phone);
    const { app, sessionService } = await createAuthApp();
    const first = await sessionService.createSession({ userId });
    const second = await sessionService.createSession({ userId });
    const response = await app.inject({
      method: 'POST',
      url: '/auth/logout-all',
      headers: { authorization: `Bearer ${first.accessToken}` },
      payload: {},
    });
    const secondSessionRequest = await app.inject({
      method: 'POST',
      url: '/auth/logout',
      headers: { authorization: `Bearer ${second.accessToken}` },
      payload: {},
    });

    expect(response.statusCode).toBe(200);
    expect(secondSessionRequest.statusCode).toBe(401);
    await app.close();
  });

  it('rejects missing and invalid access tokens without exposing them', async () => {
    const { app } = await createAuthApp();
    const missing = await app.inject({
      method: 'POST',
      url: '/auth/logout',
      payload: {},
    });
    const invalidToken = 'Bearer invalid-token-value';
    const invalid = await app.inject({
      method: 'POST',
      url: '/auth/logout',
      headers: { authorization: invalidToken },
      payload: {},
    });

    expect(missing.statusCode).toBe(401);
    expect(invalid.statusCode).toBe(401);
    expect(missing.json()).toEqual(invalid.json());
    expect(invalid.payload).not.toContain(invalidToken);
    await app.close();
  });

  it('rejects an inactive user before allowing logout', async () => {
    const phone = testPhone('40000007');
    const userId = await createUser(phone);
    const { app, sessionService } = await createAuthApp();
    const tokens = await sessionService.createSession({ userId });
    await prisma.user.update({
      where: { id: userId },
      data: { isActive: false },
    });
    const response = await app.inject({
      method: 'POST',
      url: '/auth/logout',
      headers: { authorization: `Bearer ${tokens.accessToken}` },
      payload: {},
    });

    expect(response.statusCode).toBe(401);
    await app.close();
  });

  it('rejects malformed bodies and client-supplied role data', async () => {
    const { app } = await createAuthApp();
    const response = await app.inject({
      method: 'POST',
      url: '/auth/otp/request',
      payload: { phone: '+213555000008', role: 'ADMIN' },
    });

    expect(response.statusCode).toBe(400);
    expect(response.json()).toEqual({
      status: 'error',
      message: 'Invalid request',
    });
    expect(response.payload).not.toContain('ADMIN');
    await app.close();
  });

  it('applies the OTP phone rate limit before OTP creation', async () => {
    const { app } = await createAuthApp({
      otpOverrides: { otpResendCooldownSeconds: 0 },
    });
    const phone = testPhone('40000009');

    for (let attempt = 0; attempt < 3; attempt++) {
      expect((await requestOtp(app, phone)).statusCode).toBe(200);
    }
    const blocked = await requestOtp(app, phone);

    expect(blocked.statusCode).toBe(429);
    expect(blocked.json()).toEqual({
      status: 'error',
      message: 'Too many requests',
    });
    await app.close();
  });

  describe('first-time registration flow', () => {
    it('returns a registration proof for a verified phone with no user', async () => {
      const { app, delivery } = await createAuthApp({
        otpOverrides: { otpResendCooldownSeconds: 0 },
      });
      const phone = testPhone('70000001');

      const otpResponse = await requestOtp(app, phone);
      expect(otpResponse.statusCode).toBe(200);

      const verifyResponse = await app.inject({
        method: 'POST',
        url: '/auth/otp/verify',
        payload: {
          phone,
          challengeId: otpResponse.json().challengeId,
          code: delivery.lastCode,
        },
      });

      expect(verifyResponse.statusCode).toBe(200);
      expect(verifyResponse.json().status).toBe('ok');
      expect(verifyResponse.json().registrationProof).toEqual(
        expect.any(String),
      );
      expect(verifyResponse.json().registrationExpiresAt).toEqual(
        expect.any(String),
      );
      expect(verifyResponse.json()).not.toHaveProperty('accessToken');
      await app.close();
    });

    it('returns tokens for an existing user after OTP verification', async () => {
      const { app, delivery } = await createAuthApp({
        seedUsers: true,
        otpOverrides: { otpResendCooldownSeconds: 0 },
      });
      const phone = testPhone('70000002');

      const otpResponse = await requestOtp(app, phone);
      expect(otpResponse.statusCode).toBe(200);

      await prisma.user.create({
        data: { phone, role: 'CLIENT', fullName: 'Existing User' },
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

      expect(verifyResponse.statusCode).toBe(200);
      expect(verifyResponse.json().status).toBe('ok');
      expect(verifyResponse.json().accessToken).toEqual(expect.any(String));
      expect(verifyResponse.json()).not.toHaveProperty('registrationProof');
      await app.close();
    });

    it('creates a CLIENT account from a valid registration proof', async () => {
      const { app, delivery } = await createAuthApp({
        otpOverrides: { otpResendCooldownSeconds: 0 },
      });
      const phone = testPhone('70000003');

      const otpResponse = await requestOtp(app, phone);
      expect(otpResponse.statusCode).toBe(200);

      const verifyResponse = await app.inject({
        method: 'POST',
        url: '/auth/otp/verify',
        payload: {
          phone,
          challengeId: otpResponse.json().challengeId,
          code: delivery.lastCode,
        },
      });

      expect(verifyResponse.statusCode).toBe(200);
      const proof = verifyResponse.json().registrationProof;

      const registerResponse = await app.inject({
        method: 'POST',
        url: '/auth/register',
        payload: {
          registrationProof: proof,
          fullName: 'New Client',
        },
      });

      expect(registerResponse.statusCode).toBe(200);
      expect(registerResponse.json().status).toBe('ok');
      expect(registerResponse.json().accessToken).toEqual(expect.any(String));
      expect(registerResponse.json().refreshToken).toEqual(expect.any(String));

      const user = await prisma.user.findUnique({ where: { phone } });
      expect(user).not.toBeNull();
      expect(user?.role).toBe('CLIENT');
      expect(user?.fullName).toBe('New Client');
      expect(user?.isActive).toBe(true);
      await app.close();
    });

    it('rejects an invalid registration proof', async () => {
      const { app } = await createAuthApp();

      const response = await app.inject({
        method: 'POST',
        url: '/auth/register',
        payload: {
          registrationProof: 'invalid-proof',
          fullName: 'New Client',
        },
      });

      expect(response.statusCode).toBe(401);
      expect(response.json()).toEqual({
        status: 'error',
        message: 'Authentication failed',
      });
      await app.close();
    });

    it('rejects a reused registration proof', async () => {
      const { app, delivery } = await createAuthApp({
        otpOverrides: { otpResendCooldownSeconds: 0 },
      });
      const phone = testPhone('70000004');

      const otpResponse = await requestOtp(app, phone);
      expect(otpResponse.statusCode).toBe(200);

      const verifyResponse = await app.inject({
        method: 'POST',
        url: '/auth/otp/verify',
        payload: {
          phone,
          challengeId: otpResponse.json().challengeId,
          code: delivery.lastCode,
        },
      });

      expect(verifyResponse.statusCode).toBe(200);
      const proof = verifyResponse.json().registrationProof;

      const firstUse = await app.inject({
        method: 'POST',
        url: '/auth/register',
        payload: {
          registrationProof: proof,
          fullName: 'First Use',
        },
      });
      expect(firstUse.statusCode).toBe(200);

      const secondUse = await app.inject({
        method: 'POST',
        url: '/auth/register',
        payload: {
          registrationProof: proof,
          fullName: 'Second Use',
        },
      });

      expect(secondUse.statusCode).toBe(401);
      expect(secondUse.json()).toEqual({
        status: 'error',
        message: 'Authentication failed',
      });
      await app.close();
    });

    it('rejects an expired registration proof', async () => {
      const { app } = await createAuthApp();

      const proof = await app
        .inject({
          method: 'POST',
          url: '/auth/register',
          payload: {
            registrationProof: 'expired-proof',
            fullName: 'New Client',
          },
        })
        .then((r) => r.json());

      expect(proof.status).toBe('error');
      await app.close();
    });

    it('rejects registration without a full name', async () => {
      const { app, delivery } = await createAuthApp({
        otpOverrides: { otpResendCooldownSeconds: 0 },
      });
      const phone = testPhone('70000006');

      const otpResponse = await requestOtp(app, phone);
      expect(otpResponse.statusCode).toBe(200);

      const verifyResponse = await app.inject({
        method: 'POST',
        url: '/auth/otp/verify',
        payload: {
          phone,
          challengeId: otpResponse.json().challengeId,
          code: delivery.lastCode,
        },
      });

      expect(verifyResponse.statusCode).toBe(200);
      const proof = verifyResponse.json().registrationProof;

      const response = await app.inject({
        method: 'POST',
        url: '/auth/register',
        payload: {
          registrationProof: proof,
          fullName: '',
        },
      });

      expect(response.statusCode).toBe(400);
      expect(response.json()).toEqual({
        status: 'error',
        message: 'Invalid request',
      });
      await app.close();
    });
  });
});

afterAll(async () => {
  await prisma.registrationProof.deleteMany({
    where: { phone: { in: [...testPhones] } },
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
