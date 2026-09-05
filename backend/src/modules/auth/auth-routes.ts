import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import { z } from 'zod';
import { env } from '../../config/env.js';
import { AuthRateLimiter } from '../../middleware/auth-rate-limiter.js';
import {
  createAuthenticationPreHandler,
  registerAuthentication,
} from '../../middleware/authenticate-request.js';
import {
  AuthenticationService,
  type AuthenticateLoginInput,
} from './authentication-service.js';
import {
  InvalidPhoneNumberError,
  OtpResendCooldownError,
  OtpService,
  normalizePhoneNumber,
} from './otp-service.js';
import { RegistrationService } from './registration-service.js';
import {
  InvalidRefreshTokenError,
  RefreshTokenReuseError,
  SessionService,
} from './session-service.js';
import { PrismaClient } from '@prisma/client';

const phoneSchema = z.string().trim().min(1).max(32);
const deviceIdSchema = z.string().trim().min(1).max(256).optional();

const otpRequestSchema = z.object({ phone: phoneSchema }).strict();

const otpVerifySchema = z
  .object({
    phone: phoneSchema,
    challengeId: z.string().uuid(),
    code: z.string().regex(/^\d{6}$/),
    deviceId: deviceIdSchema,
  })
  .strict();

const refreshSchema = z
  .object({
    refreshToken: z.string().min(1).max(512),
    deviceId: deviceIdSchema,
  })
  .strict();

const registrationSchema = z
  .object({
    registrationProof: z.string().min(1).max(256),
    fullName: z.string().trim().min(1).max(120),
  })
  .strict();

const emptyBodySchema = z.object({}).strict();

export interface AuthRouteDependencies {
  prisma: PrismaClient;
  otpService: OtpService;
  authenticationService: AuthenticationService;
  sessionService: SessionService;
  registrationService: RegistrationService;
  rateLimiter: AuthRateLimiter;
}

const invalidRequestResponse = {
  status: 'error',
  message: 'Invalid request',
} as const;

const authenticationFailedResponse = {
  status: 'error',
  message: 'Authentication failed',
} as const;

function parseBody<T extends z.ZodType>(
  schema: T,
  request: FastifyRequest,
  reply: FastifyReply,
): z.infer<T> | null {
  const parsed = schema.safeParse(request.body ?? {});
  if (!parsed.success) {
    void reply.code(400).send(invalidRequestResponse);
    return null;
  }
  return parsed.data;
}

function sendRateLimitResponse(
  reply: FastifyReply,
  retryAfterSeconds: number,
): void {
  void reply
    .header('retry-after', retryAfterSeconds.toString())
    .code(429)
    .send({ status: 'error', message: 'Too many requests' });
}

export function registerAuthRoutes(
  app: FastifyInstance,
  dependencies: AuthRouteDependencies,
): void {
  const {
    prisma,
    otpService,
    authenticationService,
    sessionService,
    registrationService,
    rateLimiter,
  } = dependencies;
  registerAuthentication(app);

  app.post('/auth/otp/request', async (request, reply) => {
    const body = parseBody(otpRequestSchema, request, reply);
    if (!body) return;

    let phone: string;
    try {
      phone = normalizePhoneNumber(body.phone);
    } catch (error) {
      if (error instanceof InvalidPhoneNumberError) {
        await reply.code(400).send(invalidRequestResponse);
        return;
      }
      await reply.code(400).send(invalidRequestResponse);
      return;
    }

    const rateLimit = rateLimiter.checkOtpRequest(phone, request.ip);
    if (!rateLimit.allowed) {
      sendRateLimitResponse(reply, rateLimit.retryAfterSeconds);
      return;
    }

    try {
      const challenge = await otpService.requestLoginOtp({
        phone,
        requestIp: request.ip,
        deviceId: getDeviceId(request),
      });
      await reply.code(200).send({
        status: 'ok',
        challengeId: challenge.challengeId,
        resendCooldownSeconds: challenge.resendCooldownSeconds,
      });
    } catch (error) {
      if (error instanceof OtpResendCooldownError) {
        sendRateLimitResponse(reply, env.AUTH_OTP_RESEND_COOLDOWN_SECONDS);
        return;
      }
      await reply.code(200).send({
        status: 'ok',
        message: 'If the number can receive messages, a code has been sent.',
      });
    }
  });

  app.post('/auth/otp/verify', async (request, reply) => {
    const body = parseBody(otpVerifySchema, request, reply);
    if (!body) return;

    let phone: string;
    try {
      phone = normalizePhoneNumber(body.phone);
    } catch {
      await reply.code(400).send(invalidRequestResponse);
      return;
    }

    const rateLimit = rateLimiter.checkOtpVerification(phone, request.ip);
    if (!rateLimit.allowed) {
      sendRateLimitResponse(reply, rateLimit.retryAfterSeconds);
      return;
    }

    const input: AuthenticateLoginInput = {
      phone,
      challengeId: body.challengeId,
      code: body.code,
      deviceId: body.deviceId,
      ip: request.ip,
      userAgent: request.headers['user-agent'],
    };

    try {
      const result = await authenticationService.authenticateLogin(input);
      if (result.authenticated && result.tokens) {
        await reply.code(200).send({
          status: 'ok',
          accessToken: result.tokens.accessToken,
          refreshToken: result.tokens.refreshToken,
          accessTokenExpiresAt: result.tokens.accessTokenExpiresAt,
          fullName: result.fullName,
        });
        return;
      }

      if (result.reason === 'otp_invalid' || result.reason === 'user_inactive') {
        await reply.code(401).send(authenticationFailedResponse);
        return;
      }

      const proof = await registrationService.createProof({
        phone,
        ttlSeconds: env.AUTH_REGISTRATION_PROOF_TTL_SECONDS,
      });

      await reply.code(200).send({
        status: 'ok',
        registrationProof: proof.token,
        registrationExpiresAt: proof.expiresAt.toISOString(),
      });
    } catch {
      await reply.code(401).send(authenticationFailedResponse);
    }
  });

  app.post('/auth/register', async (request, reply) => {
    const body = parseBody(registrationSchema, request, reply);
    if (!body) return;

    try {
      const user = await registrationService.consumeProof(
        body.registrationProof,
        body.fullName,
      );

      const tokens = await sessionService.createSession({
        userId: user.id,
        deviceId: getDeviceId(request),
        userAgent: request.headers['user-agent'],
        ip: request.ip,
      });

      await reply.code(200).send({
        status: 'ok',
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
        accessTokenExpiresAt: tokens.accessTokenExpiresAt,
      });
    } catch {
      await reply.code(401).send(authenticationFailedResponse);
    }
  });

  app.post('/auth/refresh', async (request, reply) => {
    const body = parseBody(refreshSchema, request, reply);
    if (!body) return;

    const rateLimit = rateLimiter.checkRefresh(request.ip, body.deviceId);
    if (!rateLimit.allowed) {
      sendRateLimitResponse(reply, rateLimit.retryAfterSeconds);
      return;
    }

    try {
      const tokens = await sessionService.refreshSession({
        refreshToken: body.refreshToken,
        deviceId: body.deviceId,
        ip: request.ip,
        userAgent: request.headers['user-agent'],
      });
      await reply.code(200).send({
        status: 'ok',
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
        accessTokenExpiresAt: tokens.accessTokenExpiresAt,
      });
    } catch (error) {
      if (
        error instanceof InvalidRefreshTokenError ||
        error instanceof RefreshTokenReuseError
      ) {
        await reply.code(401).send(authenticationFailedResponse);
        return;
      }
      await reply.code(401).send(authenticationFailedResponse);
    }
  });

  const authenticationPreHandler = createAuthenticationPreHandler(
    prisma,
    sessionService,
  );

  app.post(
    '/auth/logout',
    { preHandler: authenticationPreHandler },
    async (request, reply) => {
      const body = parseBody(emptyBodySchema, request, reply);
      if (!body) return;

      const authenticatedUser = request.authenticatedUser;
      if (!authenticatedUser) {
        await reply.code(401).send(authenticationFailedResponse);
        return;
      }

      const rateLimit = rateLimiter.checkLogout(request.ip);
      if (!rateLimit.allowed) {
        sendRateLimitResponse(reply, rateLimit.retryAfterSeconds);
        return;
      }

      await sessionService.revokeSession(authenticatedUser.sessionId);
      await reply.code(200).send({ status: 'ok' });
    },
  );

  app.post(
    '/auth/logout-all',
    { preHandler: authenticationPreHandler },
    async (request, reply) => {
      const body = parseBody(emptyBodySchema, request, reply);
      if (!body) return;

      const authenticatedUser = request.authenticatedUser;
      if (!authenticatedUser) {
        await reply.code(401).send(authenticationFailedResponse);
        return;
      }

      const rateLimit = rateLimiter.checkLogout(request.ip);
      if (!rateLimit.allowed) {
        sendRateLimitResponse(reply, rateLimit.retryAfterSeconds);
        return;
      }

      await sessionService.revokeAllSessions(authenticatedUser.id);
      await reply.code(200).send({ status: 'ok' });
    },
  );
}

function getDeviceId(request: FastifyRequest): string | undefined {
  const value = request.headers['x-device-id'];
  return typeof value === 'string' ? value : undefined;
}
