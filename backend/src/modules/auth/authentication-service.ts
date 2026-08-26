import { PrismaClient } from '@prisma/client';
import {
  OtpService,
  type VerifyLoginOtpInput,
  normalizePhoneNumber,
} from './otp-service.js';
import {
  SessionService,
  type CreateSessionInput,
  type SessionTokens,
} from './session-service.js';

export interface AuthenticateLoginInput
  extends VerifyLoginOtpInput, Omit<CreateSessionInput, 'userId'> {}

export interface AuthenticateLoginResult {
  authenticated: boolean;
  tokens?: SessionTokens;
}

export class AuthenticationService {
  constructor(
    private readonly prisma: PrismaClient,
    private readonly otpService: OtpService,
    private readonly sessionService: SessionService,
  ) {}

  async authenticateLogin(
    input: AuthenticateLoginInput,
  ): Promise<AuthenticateLoginResult> {
    const otpResult = await this.otpService.verifyLoginOtp({
      phone: input.phone,
      challengeId: input.challengeId,
      code: input.code,
    });

    if (!otpResult.verified) {
      return { authenticated: false };
    }

    const phone = normalizePhoneNumber(input.phone);
    const user = await this.prisma.user.findUnique({
      where: { phone },
      select: { id: true, isActive: true },
    });

    if (!user || !user.isActive) {
      return { authenticated: false };
    }

    const tokens = await this.sessionService.createSession({
      userId: user.id,
      deviceId: input.deviceId,
      userAgent: input.userAgent,
      ip: input.ip,
    });

    return { authenticated: true, tokens };
  }
}
