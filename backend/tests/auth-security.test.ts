import Fastify from 'fastify';
import { PrismaClient, UserRole } from '@prisma/client';
import { SignJWT } from 'jose';
import { afterAll, beforeEach, describe, expect, it } from 'vitest';
import { authSensitiveLogPaths } from '../src/app.js';
import {
  createAuthenticationPreHandler,
  registerAuthentication,
} from '../src/middleware/authenticate-request.js';
import {
  AuthRateLimiter,
  InMemoryRateLimiter,
} from '../src/middleware/auth-rate-limiter.js';
import { SessionService } from '../src/modules/auth/session-service.js';

const prisma = new PrismaClient();
const accessTokenSecret = 'test-only-access-token-secret-at-least-32-chars';
const testPhones = new Set<string>();

function testPhone(suffix: string): string {
  const phone = `+2135${suffix.padStart(8, '0')}`;
  testPhones.add(phone);
  return phone;
}

async function createUser(
  phone: string,
  isActive = true,
): Promise<{
  id: string;
  role: UserRole;
}> {
  return prisma.user.create({
    data: { phone, role: UserRole.CLIENT, isActive },
    select: { id: true, role: true },
  });
}

function createSessionService(): SessionService {
  return new SessionService(prisma, {
    accessTokenSecret,
    accessTokenTtlSeconds: 900,
    refreshTokenTtlDays: 30,
  });
}

async function createProtectedApp(sessionService: SessionService) {
  const app = Fastify({ logger: false });
  registerAuthentication(app);
  app.get(
    '/protected',
    { preHandler: createAuthenticationPreHandler(prisma, sessionService) },
    async (request) => ({
      id: request.authenticatedUser?.id,
      role: request.authenticatedUser?.role,
    }),
  );
  await app.ready();
  return app;
}

describe('authentication security layer', () => {
  beforeEach(async () => {
    await prisma.session.deleteMany({
      where: { user: { phone: { in: [...testPhones] } } },
    });
    await prisma.user.deleteMany({
      where: { phone: { in: [...testPhones] } },
    });
  });

  it('rejects a request without an access token', async () => {
    const app = await createProtectedApp(createSessionService());
    const response = await app.inject({ method: 'GET', url: '/protected' });

    expect(response.statusCode).toBe(401);
    expect(response.json()).toEqual({
      status: 'error',
      message: 'Authentication required',
    });
    await app.close();
  });

  it('rejects malformed and expired access tokens generically', async () => {
    const app = await createProtectedApp(createSessionService());
    const malformed = await app.inject({
      method: 'GET',
      url: '/protected',
      headers: { authorization: 'Bearer not-a-jwt' },
    });
    const expiredToken = await new SignJWT({ sid: 'expired-session' })
      .setProtectedHeader({ alg: 'HS256', typ: 'JWT' })
      .setSubject('expired-user')
      .setIssuedAt(1)
      .setExpirationTime(2)
      .sign(new TextEncoder().encode(accessTokenSecret));
    const expired = await app.inject({
      method: 'GET',
      url: '/protected',
      headers: { authorization: `Bearer ${expiredToken}` },
    });

    expect(malformed.statusCode).toBe(401);
    expect(expired.statusCode).toBe(401);
    expect(malformed.json()).toEqual(expired.json());
    expect(expired.payload).not.toContain(expiredToken);
    await app.close();
  });

  it('rejects a revoked session', async () => {
    const user = await createUser(testPhone('30000001'));
    const sessionService = createSessionService();
    const tokens = await sessionService.createSession({ userId: user.id });
    const app = await createProtectedApp(sessionService);
    await sessionService.revokeSession(tokens.sessionId);

    const response = await app.inject({
      method: 'GET',
      url: '/protected',
      headers: { authorization: `Bearer ${tokens.accessToken}` },
    });

    expect(response.statusCode).toBe(401);
    expect(response.payload).not.toContain(tokens.accessToken);
    await app.close();
  });

  it('rejects an inactive user even with a signed token', async () => {
    const user = await createUser(testPhone('30000002'));
    const sessionService = createSessionService();
    const tokens = await sessionService.createSession({ userId: user.id });
    await prisma.user.update({
      where: { id: user.id },
      data: { isActive: false },
    });
    const app = await createProtectedApp(sessionService);

    const response = await app.inject({
      method: 'GET',
      url: '/protected',
      headers: { authorization: `Bearer ${tokens.accessToken}` },
    });

    expect(response.statusCode).toBe(401);
    await app.close();
  });

  it('attaches the current database identity and ignores body role values', async () => {
    const user = await createUser(testPhone('30000003'));
    const sessionService = createSessionService();
    const tokens = await sessionService.createSession({ userId: user.id });
    const app = Fastify({ logger: false });
    registerAuthentication(app);
    app.post(
      '/protected',
      { preHandler: createAuthenticationPreHandler(prisma, sessionService) },
      async (request) => ({
        id: request.authenticatedUser?.id,
        role: request.authenticatedUser?.role,
      }),
    );
    await app.ready();

    const response = await app.inject({
      method: 'POST',
      url: '/protected',
      headers: {
        authorization: `Bearer ${tokens.accessToken}`,
        'content-type': 'application/json',
      },
      payload: { id: 'attacker-id', role: 'ADMIN' },
    });

    expect(response.statusCode).toBe(200);
    expect(response.json()).toEqual({ id: user.id, role: UserRole.CLIENT });
    await app.close();
  });

  it('limits OTP requests by phone and IP', () => {
    const limiter = new AuthRateLimiter(new InMemoryRateLimiter(() => 0));

    expect(limiter.checkOtpRequest('+213555000001', '10.0.0.1').allowed).toBe(
      true,
    );
    expect(limiter.checkOtpRequest('+213555000001', '10.0.0.1').allowed).toBe(
      true,
    );
    expect(limiter.checkOtpRequest('+213555000001', '10.0.0.1').allowed).toBe(
      true,
    );
    const blocked = limiter.checkOtpRequest('+213555000001', '10.0.0.1');

    expect(blocked.allowed).toBe(false);
    expect(blocked.retryAfterSeconds).toBe(600);
  });

  it('limits verification, refresh, and logout attempts', () => {
    const limiter = new AuthRateLimiter(new InMemoryRateLimiter(() => 0));

    for (let attempt = 0; attempt < 10; attempt++) {
      expect(
        limiter.checkOtpVerification('+213555000002', '10.0.0.2').allowed,
      ).toBe(true);
    }
    expect(
      limiter.checkOtpVerification('+213555000002', '10.0.0.2').allowed,
    ).toBe(false);

    for (let attempt = 0; attempt < 20; attempt++) {
      expect(limiter.checkRefresh('10.0.0.3', 'device-1').allowed).toBe(true);
    }
    expect(limiter.checkRefresh('10.0.0.3', 'device-1').allowed).toBe(false);

    for (let attempt = 0; attempt < 30; attempt++) {
      expect(limiter.checkLogout('10.0.0.4', 'device-2').allowed).toBe(true);
    }
    expect(limiter.checkLogout('10.0.0.4', 'device-2').allowed).toBe(false);
  });

  it('defines redaction paths for authentication-sensitive data', () => {
    expect(authSensitiveLogPaths).toEqual(
      expect.arrayContaining([
        'req.headers.authorization',
        'req.body.otp',
        'req.body.code',
        'req.body.refreshToken',
        'req.body.accessToken',
        'req.body.smsCredentials',
      ]),
    );
  });
});

afterAll(async () => {
  await prisma.session.deleteMany({
    where: { user: { phone: { in: [...testPhones] } } },
  });
  await prisma.user.deleteMany({
    where: { phone: { in: [...testPhones] } },
  });
  await prisma.$disconnect();
});
