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
import { AvatarService } from './modules/uploads/avatar-service.js';
import { LocalPhotoStorage } from './modules/uploads/local-photo-storage.js';
import { UserProfileService } from './modules/user/user-service.js';
import { WorkerProfileService } from './modules/worker/worker-service.js';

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
const workerProfileService = new WorkerProfileService(prisma);
const photoStorage = new LocalPhotoStorage(
  path.resolve(env.UPLOAD_STORAGE_DIR),
);
// Avatar images live under their own prefix (`avatar/`) in the same
// development storage directory, using the same storage abstraction so
// a future object-storage backend can serve both without touching the
// services.
const avatarStorage = new LocalPhotoStorage(
  path.resolve(env.UPLOAD_STORAGE_DIR),
  'avatar/',
);
const avatarService = new AvatarService(prisma, avatarStorage);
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
    photoStorage,
  },
  uploads: {
    prisma,
    sessionService,
    photoStorage,
    avatarStorage,
    avatarService,
    maxFileSizeBytes: env.UPLOAD_MAX_FILE_SIZE_BYTES,
  },
  user: {
    prisma,
    userProfileService,
    sessionService,
  },
  worker: {
    prisma,
    workerProfileService,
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
