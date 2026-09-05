import { afterAll, beforeEach, describe, expect, it, vi } from 'vitest';
import { PrismaClient } from '@prisma/client';
import {
  DevelopmentOtpDeliveryProvider,
  OtpService,
  type OtpDeliveryProvider,
  type OtpServiceConfig,
  normalizePhoneNumber,
} from '../src/modules/auth/otp-service.js';

const prisma = new PrismaClient();
const testPhones = new Set<string>();
const config: OtpServiceConfig = {
  otpPepper: 'test-only-otp-pepper-that-is-at-least-32-chars',
  otpTtlSeconds: 300,
  otpMaxAttempts: 5,
  otpResendCooldownSeconds: 60,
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

function createService(
  delivery: CapturingDeliveryProvider,
  now: () => Date,
  otp = '123456',
  overrides: Partial<OtpServiceConfig> = {},
): OtpService {
  return new OtpService(
    prisma,
    delivery,
    { ...config, ...overrides },
    now,
    () => otp,
  );
}

describe('OtpService', () => {
  beforeEach(async () => {
    await prisma.otpChallenge.deleteMany({
      where: { phone: { in: [...testPhones] } },
    });
  });

  it('normalizes Algerian phone numbers', () => {
    expect(normalizePhoneNumber('0555 12 34 56')).toBe('+213555123456');
    expect(normalizePhoneNumber('00213 555 12 34 56')).toBe('+213555123456');
    expect(normalizePhoneNumber('+213 555 12 34 56')).toBe('+213555123456');
  });

  it('verifies a valid OTP without returning the code', async () => {
    const delivery = new CapturingDeliveryProvider();
    const service = createService(
      delivery,
      () => new Date('2026-01-01T00:00:00Z'),
    );
    const response = await service.requestLoginOtp({
      phone: testPhone('10000001'),
    });

    expect(delivery.lastCode).toBe('123456');
    expect(response).toHaveProperty('challengeId');
    expect(response).not.toHaveProperty('code');
    expect(response).not.toHaveProperty('codeHash');
    expect(response).not.toHaveProperty('salt');

    await expect(
      service.verifyLoginOtp({
        phone: testPhone('10000001'),
        challengeId: response.challengeId,
        code: '123456',
      }),
    ).resolves.toEqual({ verified: true });
  });

  it('rejects a wrong OTP and counts the attempt', async () => {
    const delivery = new CapturingDeliveryProvider();
    const service = createService(
      delivery,
      () => new Date('2026-01-01T00:00:00Z'),
    );
    const phone = testPhone('10000002');
    const response = await service.requestLoginOtp({ phone });

    await expect(
      service.verifyLoginOtp({
        phone,
        challengeId: response.challengeId,
        code: '000000',
      }),
    ).resolves.toEqual({ verified: false });

    const challenge = await prisma.otpChallenge.findUnique({
      where: { id: response.challengeId },
    });
    expect(challenge?.attempts).toBe(1);
  });

  it('rejects an expired OTP', async () => {
    const delivery = new CapturingDeliveryProvider();
    let current = new Date('2026-01-01T00:00:00Z');
    const service = createService(delivery, () => current);
    const phone = testPhone('10000003');
    const response = await service.requestLoginOtp({ phone });
    current = new Date('2026-01-01T00:05:01Z');

    await expect(
      service.verifyLoginOtp({
        phone,
        challengeId: response.challengeId,
        code: '123456',
      }),
    ).resolves.toEqual({ verified: false });
  });

  it('rejects verification after the maximum attempts', async () => {
    const delivery = new CapturingDeliveryProvider();
    const service = createService(
      delivery,
      () => new Date('2026-01-01T00:00:00Z'),
      '123456',
      { otpMaxAttempts: 2 },
    );
    const phone = testPhone('10000004');
    const response = await service.requestLoginOtp({ phone });

    for (let attempt = 0; attempt < 2; attempt++) {
      await service.verifyLoginOtp({
        phone,
        challengeId: response.challengeId,
        code: '000000',
      });
    }

    await expect(
      service.verifyLoginOtp({
        phone,
        challengeId: response.challengeId,
        code: '123456',
      }),
    ).resolves.toEqual({ verified: false });
  });

  it('does not allow an OTP to be reused', async () => {
    const delivery = new CapturingDeliveryProvider();
    const service = createService(
      delivery,
      () => new Date('2026-01-01T00:00:00Z'),
    );
    const phone = testPhone('10000005');
    const response = await service.requestLoginOtp({ phone });

    await expect(
      service.verifyLoginOtp({
        phone,
        challengeId: response.challengeId,
        code: '123456',
      }),
    ).resolves.toEqual({ verified: true });
    await expect(
      service.verifyLoginOtp({
        phone,
        challengeId: response.challengeId,
        code: '123456',
      }),
    ).resolves.toEqual({ verified: false });
  });

  it('invalidates the previous challenge when a new OTP is requested', async () => {
    const delivery = new CapturingDeliveryProvider();
    let current = new Date('2026-01-01T00:00:00Z');
    const service = createService(delivery, () => current, '123456');
    const phone = testPhone('10000006');
    const first = await service.requestLoginOtp({ phone });
    current = new Date('2026-01-01T00:01:01Z');
    const second = await service.requestLoginOtp({ phone });

    await expect(
      service.verifyLoginOtp({
        phone,
        challengeId: first.challengeId,
        code: '123456',
      }),
    ).resolves.toEqual({ verified: false });
    await expect(
      service.verifyLoginOtp({
        phone,
        challengeId: second.challengeId,
        code: '123456',
      }),
    ).resolves.toEqual({ verified: true });
  });

  it('rejects a new OTP request during the resend cooldown', async () => {
    const delivery = new CapturingDeliveryProvider();
    const current = new Date('2026-01-01T00:00:00Z');
    const service = createService(delivery, () => current);
    const phone = testPhone('10000009');
    await service.requestLoginOtp({ phone });

    await expect(service.requestLoginOtp({ phone })).rejects.toThrow(
      'OTP resend cooldown is active',
    );
  });

  it('allows only one concurrent verification to consume an OTP', async () => {
    const delivery = new CapturingDeliveryProvider();
    const service = createService(
      delivery,
      () => new Date('2026-01-01T00:00:00Z'),
    );
    const phone = testPhone('10000007');
    const response = await service.requestLoginOtp({ phone });

    const results = await Promise.all(
      Array.from({ length: 5 }, () =>
        service.verifyLoginOtp({
          phone,
          challengeId: response.challengeId,
          code: '123456',
        }),
      ),
    );

    expect(results.filter((result) => result.verified)).toHaveLength(1);
    expect(results.filter((result) => !result.verified)).toHaveLength(4);
  });

  it('returns generic results for unknown phone numbers', async () => {
    const delivery = new CapturingDeliveryProvider();
    const service = createService(
      delivery,
      () => new Date('2026-01-01T00:00:00Z'),
    );
    const phone = testPhone('10000008');
    const response = await service.requestLoginOtp({ phone });

    expect(Object.keys(response).sort()).toEqual([
      'challengeId',
      'expiresAt',
      'resendAvailableAt',
      'resendCooldownSeconds',
    ]);
    await expect(
      service.verifyLoginOtp({
        phone,
        challengeId: 'unknown-challenge',
        code: '123456',
      }),
    ).resolves.toEqual({ verified: false });
  });
});

describe('DevelopmentOtpDeliveryProvider', () => {
  it('logs the OTP to the console in development', async () => {
    const consoleSpy = vi.spyOn(console, 'log').mockImplementation(() => {});
    const provider = new DevelopmentOtpDeliveryProvider('development');

    await provider.send('+213555123456', '123456');

    expect(consoleSpy).toHaveBeenCalledWith(
      expect.stringContaining('[DEV OTP]'),
    );
    expect(consoleSpy).toHaveBeenCalledWith(
      expect.stringContaining('+213555123456'),
    );
    expect(consoleSpy).toHaveBeenCalledWith(
      expect.stringContaining('123456'),
    );

    consoleSpy.mockRestore();
  });

  it('throws when used outside development/test', async () => {
    const provider = new DevelopmentOtpDeliveryProvider('production');

    await expect(
      provider.send('+213555123456', '123456'),
    ).rejects.toThrow(
      'DevelopmentOtpDeliveryProvider must not be used outside development/test',
    );
  });
});

afterAll(async () => {
  await prisma.otpChallenge.deleteMany({
    where: { phone: { in: [...testPhones] } },
  });
  await prisma.$disconnect();
});
