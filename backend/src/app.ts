import Fastify, { type FastifyError, type FastifyInstance } from 'fastify';
import {
  registerAuthRoutes,
  type AuthRouteDependencies,
} from './modules/auth/auth-routes.js';

export const authSensitiveLogPaths = [
  'req.headers.authorization',
  'req.body.otp',
  'req.body.code',
  'req.body.refreshToken',
  'req.body.accessToken',
  'req.body.smsCredentials',
  'res.body.accessToken',
  'res.body.refreshToken',
] as const;

export interface BuildAppOptions {
  auth?: AuthRouteDependencies;
}

export function buildApp(options: BuildAppOptions = {}): FastifyInstance {
  const app = Fastify({
    logger: {
      redact: [...authSensitiveLogPaths],
    },
  });

  app.get('/health', async () => ({
    status: 'ok',
  }));

  if (options.auth) {
    registerAuthRoutes(app, options.auth);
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
