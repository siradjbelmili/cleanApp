import {
  createHmac,
  randomBytes,
  randomInt,
  randomUUID,
  timingSafeEqual,
} from 'node:crypto';
import { OtpPurpose, Prisma, PrismaClient } from '@prisma/client';

export interface OtpDeliveryProvider {
  send(phone: string, code: string): Promise<void>;
}

/** Development-safe until an SMS provider is integrated. */
export class NoopOtpDeliveryProvider implements OtpDeliveryProvider {
  async send(): Promise<void> {}
}

export class DevelopmentOtpDeliveryProvider implements OtpDeliveryProvider {
  constructor(private readonly environment = process.env.NODE_ENV ?? 'development') {}

  async send(phone: string, code: string): Promise<void> {
    if (this.environment !== 'development' && this.environment !== 'test') {
      throw new Error(
        'DevelopmentOtpDeliveryProvider must not be used outside development/test',
      );
    }

    console.log(
      `\n[DEV OTP] Phone: ${phone} | Code: ${code}\n`,
    );
  }
}

export interface OtpServiceConfig {
  otpPepper: string;
  otpTtlSeconds: number;
  otpMaxAttempts: number;
  otpResendCooldownSeconds: number;
}

export interface RequestLoginOtpInput {
  phone: string;
  requestIp?: string;
  deviceId?: string;
}

export interface RequestLoginOtpResult {
  challengeId: string;
  expiresAt: Date;
  resendAvailableAt: Date;
  resendCooldownSeconds: number;
}

export interface VerifyLoginOtpInput {
  phone: string;
  challengeId: string;
  code: string;
}

export interface VerifyLoginOtpResult {
  verified: boolean;
}

export class InvalidPhoneNumberError extends Error {
  constructor() {
    super('Invalid phone number');
    this.name = 'InvalidPhoneNumberError';
  }
}

export class OtpResendCooldownError extends Error {
  constructor() {
    super('OTP resend cooldown is active');
    this.name = 'OtpResendCooldownError';
  }
}

export function normalizePhoneNumber(phone: string): string {
  const compact = phone.trim().replace(/[\s().-]/g, '');
  let nationalNumber: string;

  if (compact.startsWith('+213')) {
    nationalNumber = compact.slice(4);
  } else if (compact.startsWith('00213')) {
    nationalNumber = compact.slice(5);
  } else if (compact.startsWith('0')) {
    nationalNumber = compact.slice(1);
  } else {
    nationalNumber = compact;
  }

  if (!/^[567]\d{8}$/.test(nationalNumber)) {
    throw new InvalidPhoneNumberError();
  }

  return `+213${nationalNumber}`;
}

export class OtpService {
  constructor(
    private readonly prisma: PrismaClient,
    private readonly delivery: OtpDeliveryProvider,
    private readonly config: OtpServiceConfig,
    private readonly now: () => Date = () => new Date(),
    private readonly generateOtp: () => string = () =>
      randomInt(100000, 1000000).toString(),
  ) {}

  async requestLoginOtp(
    input: RequestLoginOtpInput,
  ): Promise<RequestLoginOtpResult> {
    const phone = normalizePhoneNumber(input.phone);
    const requestedAt = this.now();
    const challengeId = randomUUID();
    const salt = randomBytes(16).toString('hex');
    const code = this.generateOtp();
    const codeHash = this.hashOtp(challengeId, salt, code);
    const expiresAt = new Date(
      requestedAt.getTime() + this.config.otpTtlSeconds * 1000,
    );
    const resendAvailableAt = new Date(
      requestedAt.getTime() + this.config.otpResendCooldownSeconds * 1000,
    );

    await this.prisma.$transaction(async (transaction) => {
      await this.lockPhone(transaction, phone);

      const cooldownStartedAt = new Date(
        requestedAt.getTime() - this.config.otpResendCooldownSeconds * 1000,
      );
      const recentChallenge = await transaction.otpChallenge.findFirst({
        where: {
          phone,
          purpose: OtpPurpose.LOGIN,
          lastSentAt: { gt: cooldownStartedAt },
        },
        orderBy: { lastSentAt: 'desc' },
      });

      if (recentChallenge) {
        throw new OtpResendCooldownError();
      }

      await transaction.otpChallenge.updateMany({
        where: {
          phone,
          purpose: OtpPurpose.LOGIN,
          consumedAt: null,
        },
        data: { consumedAt: requestedAt },
      });

      await transaction.otpChallenge.create({
        data: {
          id: challengeId,
          phone,
          purpose: OtpPurpose.LOGIN,
          codeHash,
          salt,
          expiresAt,
          maxAttempts: this.config.otpMaxAttempts,
          lastSentAt: requestedAt,
          requestIpHash: input.requestIp
            ? this.hashMetadata(input.requestIp)
            : null,
          deviceHash: input.deviceId ? this.hashMetadata(input.deviceId) : null,
        },
      });
    });

    await this.delivery.send(phone, code);

    return {
      challengeId,
      expiresAt,
      resendAvailableAt,
      resendCooldownSeconds: this.config.otpResendCooldownSeconds,
    };
  }

  async verifyLoginOtp(
    input: VerifyLoginOtpInput,
  ): Promise<VerifyLoginOtpResult> {
    const phone = normalizePhoneNumber(input.phone);
    const verified = await this.prisma.$transaction(async (transaction) => {
      await this.lockChallenge(transaction, input.challengeId);

      const challenge = await transaction.otpChallenge.findUnique({
        where: { id: input.challengeId },
      });

      if (
        !challenge ||
        challenge.phone !== phone ||
        challenge.purpose !== OtpPurpose.LOGIN ||
        challenge.consumedAt !== null ||
        challenge.expiresAt <= this.now() ||
        challenge.attempts >= challenge.maxAttempts
      ) {
        return false;
      }

      const submittedHash = this.hashOtp(
        challenge.id,
        challenge.salt,
        input.code,
      );
      const isCorrect = this.constantTimeEquals(
        submittedHash,
        challenge.codeHash,
      );

      if (!isCorrect) {
        await transaction.otpChallenge.updateMany({
          where: {
            id: challenge.id,
            consumedAt: null,
            attempts: { lt: challenge.maxAttempts },
          },
          data: { attempts: { increment: 1 } },
        });
        return false;
      }

      const consumed = await transaction.otpChallenge.updateMany({
        where: {
          id: challenge.id,
          phone,
          purpose: OtpPurpose.LOGIN,
          consumedAt: null,
          expiresAt: { gt: this.now() },
          attempts: { lt: challenge.maxAttempts },
        },
        data: { consumedAt: this.now() },
      });

      return consumed.count === 1;
    });

    return { verified };
  }

  private hashOtp(challengeId: string, salt: string, code: string): string {
    return createHmac('sha256', this.config.otpPepper)
      .update(`${challengeId}:${salt}:${code}`)
      .digest('hex');
  }

  private hashMetadata(value: string): string {
    return createHmac('sha256', this.config.otpPepper)
      .update(value)
      .digest('hex');
  }

  private constantTimeEquals(left: string, right: string): boolean {
    const leftBuffer = Buffer.from(left, 'hex');
    const rightBuffer = Buffer.from(right, 'hex');
    return (
      leftBuffer.length === rightBuffer.length &&
      timingSafeEqual(leftBuffer, rightBuffer)
    );
  }

  private async lockPhone(
    transaction: Prisma.TransactionClient,
    phone: string,
  ): Promise<void> {
    await transaction.$executeRaw`
      SELECT pg_advisory_xact_lock(hashtext(${phone}))
    `;
  }

  private async lockChallenge(
    transaction: Prisma.TransactionClient,
    challengeId: string,
  ): Promise<void> {
    await transaction.$executeRaw`
      SELECT pg_advisory_xact_lock(hashtext(${challengeId}))
    `;
  }
}
