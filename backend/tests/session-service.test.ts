import { PrismaClient, UserRole } from '@prisma/client';
import { decodeJwt } from 'jose';
import { afterAll, beforeEach, describe, expect, it } from 'vitest';
import {
  AuthenticationService,
  type AuthenticateLoginInput,
} from '../src/modules/auth/authentication-service.js';
import {
  OtpService,
  type OtpDeliveryProvider,
  type OtpServiceConfig,
} from '../src/modules/auth/otp-service.js';
import {
  InactiveAccountError,
  InvalidAccessTokenError,
  RefreshTokenReuseError,
  SessionService,
  type SessionServiceConfig,
} from '../src/modules/auth/session-service.js';

const prisma = new PrismaClient();
const testPhones = new Set<string>();
const otpConfig: OtpServiceConfig = {
  otpPepper: 'test-only-otp-pepper-that-is-at-least-32-chars',
  otpTtlSeconds: 300,
  otpMaxAttempts: 5,
  otpResendCooldownSeconds: 60,
};
const sessionConfig: SessionServiceConfig = {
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

function createSessionService(
  now: () => Date = () => new Date('2026-01-01T00:00:00Z'),
): SessionService {
  return new SessionService(prisma, sessionConfig, now);
}

describe('SessionService', () => {
  beforeEach(async () => {
    await prisma.session.deleteMany({
      where: { user: { phone: { in: [...testPhones] } } },
    });
    await prisma.user.deleteMany({
      where: { phone: { in: [...testPhones] } },
    });
  });

  it('creates a session with a short-lived access token and minimum claims', async () => {
    const userId = await createUser(testPhone('20000001'));
    const service = createSessionService();
    const tokens = await service.createSession({ userId });
    const claims = decodeJwt(tokens.accessToken);

    expect(Object.keys(claims).sort()).toEqual(['exp', 'iat', 'sid', 'sub']);
    expect(claims.sub).toBe(userId);
    expect(claims.sid).toBe(tokens.sessionId);
    expect(tokens.refreshToken).not.toBe(tokens.accessToken);
    expect(tokens.refreshToken).not.toContain(tokens.sessionId);
    expect(
      tokens.accessTokenExpiresAt.getTime() -
        new Date('2026-01-01T00:00:00Z').getTime(),
    ).toBe(900000);

    await expect(
      service.verifyAccessToken(tokens.accessToken),
    ).resolves.toEqual(
      expect.objectContaining({ userId, sessionId: tokens.sessionId }),
    );
  });

  it('rotates refresh tokens and revokes the previous session', async () => {
    const userId = await createUser(testPhone('20000002'));
    const service = createSessionService();
    const first = await service.createSession({ userId });
    const second = await service.refreshSession({
      refreshToken: first.refreshToken,
    });

    expect(second.sessionId).not.toBe(first.sessionId);
    expect(second.refreshToken).not.toBe(first.refreshToken);
    await expect(
      service.refreshSession({ refreshToken: first.refreshToken }),
    ).rejects.toBeInstanceOf(RefreshTokenReuseError);

    const previous = await prisma.session.findUnique({
      where: { id: first.sessionId },
      select: { revokedAt: true, replacedById: true, refreshHash: true },
    });
    expect(previous?.revokedAt).not.toBeNull();
    expect(previous?.replacedById).toBe(second.sessionId);
    expect(previous?.refreshHash).not.toBe(first.refreshToken);
  });

  it('revokes all sessions when a rotated refresh token is reused', async () => {
    const userId = await createUser(testPhone('20000003'));
    const service = createSessionService();
    const first = await service.createSession({ userId });
    const other = await service.createSession({ userId });
    await service.refreshSession({ refreshToken: first.refreshToken });

    await expect(
      service.refreshSession({ refreshToken: first.refreshToken }),
    ).rejects.toBeInstanceOf(RefreshTokenReuseError);

    const sessions = await prisma.session.findMany({
      where: { userId },
      select: { revokedAt: true },
    });
    expect(sessions).toHaveLength(3);
    expect(sessions.every((session) => session.revokedAt !== null)).toBe(true);
    expect(other.sessionId).toBeDefined();
  });

  it('revokes one session on logout and invalidates its access token', async () => {
    const userId = await createUser(testPhone('20000004'));
    const service = createSessionService();
    const tokens = await service.createSession({ userId });

    await service.revokeSession(tokens.sessionId);

    await expect(
      service.verifyAccessToken(tokens.accessToken),
    ).rejects.toBeInstanceOf(InvalidAccessTokenError);
  });

  it('revokes every session for a user', async () => {
    const userId = await createUser(testPhone('20000005'));
    const service = createSessionService();
    const first = await service.createSession({ userId });
    const second = await service.createSession({ userId });

    await service.revokeAllSessions(userId);

    await expect(
      service.verifyAccessToken(first.accessToken),
    ).rejects.toBeInstanceOf(InvalidAccessTokenError);
    await expect(
      service.verifyAccessToken(second.accessToken),
    ).rejects.toBeInstanceOf(InvalidAccessTokenError);
  });

  it('does not create sessions for inactive accounts', async () => {
    const userId = await createUser(testPhone('20000006'), false);
    const service = createSessionService();

    await expect(service.createSession({ userId })).rejects.toBeInstanceOf(
      InactiveAccountError,
    );
  });

  it('establishes a session only after successful OTP verification', async () => {
    const phone = testPhone('20000007');
    const userId = await createUser(phone);
    const delivery = new CapturingDeliveryProvider();
    const otpService = new OtpService(
      prisma,
      delivery,
      otpConfig,
      () => new Date('2026-01-01T00:00:00Z'),
      () => '123456',
    );
    const sessionService = createSessionService();
    const authenticationService = new AuthenticationService(
      prisma,
      otpService,
      sessionService,
    );
    const challenge = await otpService.requestLoginOtp({ phone });
    const input: AuthenticateLoginInput = {
      phone: '0520000007',
      challengeId: challenge.challengeId,
      code: delivery.lastCode ?? '',
    };

    const result = await authenticationService.authenticateLogin(input);

    expect(result.authenticated).toBe(true);
    expect(result.tokens?.sessionId).toBeDefined();
    await expect(
      sessionService.verifyAccessToken(result.tokens?.accessToken ?? ''),
    ).resolves.toEqual(expect.objectContaining({ userId }));
  });
});

afterAll(async () => {
  await prisma.session.deleteMany({
    where: { user: { phone: { in: [...testPhones] } } },
  });
  await prisma.otpChallenge.deleteMany({
    where: { phone: { in: [...testPhones] } },
  });
  await prisma.user.deleteMany({
    where: { phone: { in: [...testPhones] } },
  });
  await prisma.$disconnect();
});
