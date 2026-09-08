import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import { z } from 'zod';
import { PrismaClient } from '@prisma/client';
import { createAuthenticationPreHandler } from '../../middleware/authenticate-request.js';
import { SessionService } from '../auth/session-service.js';
import {
  UserProfileService,
  updateProfileSchema,
  ProfileNameTooLongError,
  ProfileUserNotFoundError,
  type UserProfile,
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

/**
 * Serialize the server-side profile for the client.
 *
 * The avatar is exposed as a relative API reference
 * (`/uploads/avatar/<opaque storage key>`) — never a filesystem path,
 * never the raw column value as-is. The key itself is a server-generated
 * opaque UUID, so exposing it in the URL leaks nothing about the
 * underlying storage.
 */
function serializeUserProfile(profile: UserProfile): Record<string, unknown> {
  return {
    id: profile.id,
    phone: profile.phone,
    firstName: profile.firstName,
    lastName: profile.lastName,
    fullName: profile.fullName,
    avatarUrl:
      profile.avatarStorageKey !== null
        ? `/uploads/avatar/${profile.avatarStorageKey}`
        : null,
    role: profile.role,
    isActive: profile.isActive,
    preferredLanguage: profile.preferredLanguage,
  };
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
        user: serializeUserProfile(profile),
      });
    },
  );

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
        body.firstName === undefined &&
        body.lastName === undefined &&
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
          user: serializeUserProfile(profile),
        });
        return;
      }

      try {
        const updated = await userProfileService.updateProfile(
          authenticatedUser.id,
          {
            ...(body.fullName !== undefined ? { fullName: body.fullName } : {}),
            ...(body.firstName !== undefined
              ? { firstName: body.firstName }
              : {}),
            ...(body.lastName !== undefined ? { lastName: body.lastName } : {}),
            ...(body.preferredLanguage !== undefined
              ? { preferredLanguage: body.preferredLanguage }
              : {}),
          },
        );

        await reply.send({
          status: 'ok',
          user: serializeUserProfile(updated),
        });
      } catch (error) {
        if (error instanceof ProfileUserNotFoundError) {
          await reply.code(404).send({
            status: 'error',
            message: 'User not found',
          });
          return;
        }
        if (error instanceof ProfileNameTooLongError) {
          await reply.code(400).send({
            status: 'error',
            message: error.message,
          });
          return;
        }
        throw error;
      }
    },
  );
}
