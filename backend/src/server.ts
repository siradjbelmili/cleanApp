import path from 'node:path';
import { env } from './config/env.js';
import { buildApp } from './app.js';
import { PrismaClient } from '@prisma/client';
import { AuthRateLimiter } from './middleware/auth-rate-limiter.js';
import { AuthenticationService } from './modules/auth/authentication-service.js';
import {
  DevelopmentOtpDeliveryProvider,
  OtpService,
} from './modules/auth/otp-service.js';
import { RegistrationService } from './modules/auth/registration-service.js';
import { SessionService } from './modules/auth/session-service.js';
import { ReservationService } from './modules/reservation/reservation-service.js';
import { LocalPhotoStorage } from './modules/uploads/local-photo-storage.js';
import { UserProfileService } from './modules/user/user-service.js';

const prisma = new PrismaClient();
const otpService = new OtpService(prisma, new DevelopmentOtpDeliveryProvider(), {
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
const reservationService = new ReservationService(prisma);
const userProfileService = new UserProfileService(prisma);
const photoStorage = new LocalPhotoStorage(
  path.resolve(env.UPLOAD_STORAGE_DIR),
);
const app = buildApp({
  prisma,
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
  reservation: {
    prisma,
    reservationService,
    sessionService,
  },
  uploads: {
    prisma,
    sessionService,
    photoStorage,
    maxFileSizeBytes: env.UPLOAD_MAX_FILE_SIZE_BYTES,
  },
  user: {
    prisma,
    userProfileService,
    sessionService,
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
