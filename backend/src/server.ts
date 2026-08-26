import { env } from './config/env.js';
import { buildApp } from './app.js';
import { PrismaClient } from '@prisma/client';
import { AuthRateLimiter } from './middleware/auth-rate-limiter.js';
import { AuthenticationService } from './modules/auth/authentication-service.js';
import {
  NoopOtpDeliveryProvider,
  OtpService,
} from './modules/auth/otp-service.js';
import { SessionService } from './modules/auth/session-service.js';

const prisma = new PrismaClient();
const otpService = new OtpService(prisma, new NoopOtpDeliveryProvider(), {
  otpPepper: env.AUTH_OTP_PEPPER,
  otpTtlSeconds: env.AUTH_OTP_TTL_SECONDS,
  otpMaxAttempts: env.AUTH_OTP_MAX_ATTEMPTS,
  otpResendCooldownSeconds: env.AUTH_OTP_RESEND_COOLDOWN_SECONDS,
});
const sessionService = new SessionService(prisma, {
  accessTokenSecret: env.AUTH_ACCESS_TOKEN_SECRET,
  accessTokenTtlSeconds: env.AUTH_ACCESS_TOKEN_TTL_SECONDS,
  refreshTokenTtlDays: env.AUTH_REFRESH_TOKEN_TTL_DAYS,
});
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
    rateLimiter: new AuthRateLimiter(),
  },
});
app.addHook('onClose', async () => {
  await prisma.$disconnect();
});

async function start(): Promise<void> {
  try {
    await app.listen({ host: env.HOST, port: env.PORT });
  } catch (error) {
    app.log.error(error);
    process.exitCode = 1;
  }
}

async function shutdown(signal: string): Promise<void> {
  app.log.info({ signal }, 'Shutting down server');
  await app.close();
}

process.once('SIGINT', () => {
  void shutdown('SIGINT');
});

process.once('SIGTERM', () => {
  void shutdown('SIGTERM');
});

void start();
