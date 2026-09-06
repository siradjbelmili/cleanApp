import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import { z } from 'zod';
import { PrismaClient } from '@prisma/client';
import { createAuthenticationPreHandler } from '../../middleware/authenticate-request.js';
import { SessionService } from '../auth/session-service.js';
import {
  UserProfileService,
  updateProfileSchema,
} from './user-service.js';

export interface UserRouteDependencies {
  prisma: PrismaClient;
  userProfileService: UserProfileService;
  sessionService: SessionService;
}

const invalidRequestResponse = {
  status: 'error',
  message: 'Invalid request',
} as const;

const authenticationFailedResponse = {
  status: 'error',
  message: 'Authentication required',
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

export function registerUserRoutes(
  app: FastifyInstance,
  dependencies: UserRouteDependencies,
): void {
  const { prisma, userProfileService, sessionService } = dependencies;

  const authenticationPreHandler = createAuthenticationPreHandler(
    prisma,
    sessionService,
  );

  // GET /users/me — return the authenticated user's profile
  app.get(
    '/users/me',
    { preHandler: authenticationPreHandler },
    async (request, reply) => {
    const authenticatedUser = request.authenticatedUser;
    if (!authenticatedUser) {
      await reply.code(401).send(authenticationFailedResponse);
      return;
    }

    const profile = await userProfileService.getProfile(authenticatedUser.id);
    if (!profile) {
      await reply.code(404).send({
        status: 'error',
        message: 'User not found',
      });
      return;
    }

    await reply.send({
      status: 'ok',
      user: profile,
    });
  });

  // PATCH /users/me — update the authenticated user's allowed fields
  app.patch(
    '/users/me',
    { preHandler: authenticationPreHandler },
    async (request, reply) => {
    const authenticatedUser = request.authenticatedUser;
    if (!authenticatedUser) {
      await reply.code(401).send(authenticationFailedResponse);
      return;
    }

    const body = parseBody(updateProfileSchema, request, reply);
    if (!body) return;

    // If no fields to update, return the current profile
    if (
      body.fullName === undefined &&
      body.preferredLanguage === undefined
    ) {
      const profile = await userProfileService.getProfile(
        authenticatedUser.id,
      );
      if (!profile) {
        await reply.code(404).send({
          status: 'error',
          message: 'User not found',
        });
        return;
      }

      await reply.send({
        status: 'ok',
        user: profile,
      });
      return;
    }

    try {
      const updated = await userProfileService.updateProfile(
        authenticatedUser.id,
        {
          ...(body.fullName !== undefined
            ? { fullName: body.fullName }
            : {}),
          ...(body.preferredLanguage !== undefined
            ? { preferredLanguage: body.preferredLanguage }
            : {}),
        },
      );

      await reply.send({
        status: 'ok',
        user: updated,
      });
    } catch (error) {
      // Prisma will throw if the user doesn't exist
      if ((error as Error).name === 'PrismaClientKnownRequestError') {
        await reply.code(404).send({
          status: 'error',
          message: 'User not found',
        });
        return;
      }
      throw error;
    }
  });
}
