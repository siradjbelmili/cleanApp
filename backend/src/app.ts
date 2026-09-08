import Fastify, { type FastifyError, type FastifyInstance } from 'fastify';
import fastifyMultipart from '@fastify/multipart';
import { PrismaClient } from '@prisma/client';
import {
  registerAuthRoutes,
  type AuthRouteDependencies,
} from './modules/auth/auth-routes.js';
import {
  registerReservationRoutes,
  type ReservationRouteDependencies,
} from './modules/reservation/reservation-routes.js';
import {
  registerUploadRoutes,
  type UploadRouteDependencies,
} from './modules/uploads/uploads-routes.js';
import {
  registerUserRoutes,
  type UserRouteDependencies,
} from './modules/user/user-routes.js';
import {
  registerWorkerRoutes,
  type WorkerRouteDependencies,
} from './modules/worker/worker-routes.js';

export const authSensitiveLogPaths = [
  'req.headers.authorization',
  'req.body.otp',
  'req.body.code',
  'req.body.refreshToken',
  'req.body.accessToken',
  'req.body.registrationProof',
  'req.body.smsCredentials',
  'res.body.accessToken',
  'res.body.refreshToken',
] as const;

export interface BuildAppOptions {
  auth?: AuthRouteDependencies;
  reservation?: ReservationRouteDependencies;
  uploads?: UploadRouteDependencies;
  user?: UserRouteDependencies;
  worker?: WorkerRouteDependencies;
  prisma?: PrismaClient;
}

function isAllowedDevelopmentOrigin(origin: string | undefined): boolean {
  if (process.env.NODE_ENV === 'production' || !origin) return false;
  return /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin);
}

export function buildApp(options: BuildAppOptions = {}): FastifyInstance {
  const app = Fastify({
    logger: {
      redact: [...authSensitiveLogPaths],
    },
  });

  // Multipart is always registered (even when no upload deps are
  // supplied) so tests can mount the upload route in isolation. The
  // global body limit is generous; the per-file limit is enforced by
  // the upload route.
  app.register(fastifyMultipart, {
    limits: {
      fileSize: 20 * 1024 * 1024,
      files: 1,
    },
  });

  app.addHook('onRequest', async (request, reply) => {
    const origin = request.headers.origin;
    if (!isAllowedDevelopmentOrigin(origin)) return;

    reply.header('access-control-allow-origin', origin);
    reply.header('vary', 'Origin');

    if (request.method === 'OPTIONS') {
      reply
        .header('access-control-allow-methods', 'GET,HEAD,POST,PUT,PATCH,DELETE,OPTIONS')
        .header('access-control-allow-headers', 'Content-Type, Authorization');
      await reply.code(204).send();
    }
  });

  app.get('/health', async () => ({
    status: 'ok',
  }));

  app.get('/health/details', async (request, reply) => {
    let databaseHealthy = false;

    if (options.prisma) {
      try {
        await options.prisma.$queryRaw`SELECT 1`;
        databaseHealthy = true;
      } catch {
        request.log.error('Health check: database unreachable');
        return reply.status(503).send({
          status: 'error',
          message: 'Service unavailable',
        });
      }
    }

    return {
      status: 'ok',
      service: 'tempclean-backend',
      environment: process.env.NODE_ENV ?? 'development',
      database: databaseHealthy,
    };
  });

  if (options.auth) {
    registerAuthRoutes(app, options.auth);
  }

  if (options.reservation) {
    registerReservationRoutes(app, options.reservation);
  }

  if (options.uploads) {
    registerUploadRoutes(app, options.uploads);
  }

  if (options.user) {
    registerUserRoutes(app, options.user);
  }

  if (options.worker) {
    registerWorkerRoutes(app, options.worker);
  }

  app.setErrorHandler((error: FastifyError, request, reply) => {
    request.log.error(error);

    const statusCode =
      error.statusCode && error.statusCode >= 400 ? error.statusCode : 500;

    return reply.status(statusCode).send({
      status: 'error',
      message: statusCode >= 500 ? 'Internal server error' : error.message,
    });
  });

  return app;
}
