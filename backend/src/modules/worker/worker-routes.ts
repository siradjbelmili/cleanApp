import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import { z } from 'zod';
import { PrismaClient, UserRole } from '@prisma/client';
import { createAuthenticationPreHandler } from '../../middleware/authenticate-request.js';
import { SessionService } from '../auth/session-service.js';
import {
  WorkerProfileService,
  updateWorkerProfileSchema,
  WorkerProfileNotFoundError,
  WorkerWilayaNotFoundError,
  type WorkerProfileRecord,
} from './worker-service.js';

export interface WorkerRouteDependencies {
  prisma: PrismaClient;
  workerProfileService: WorkerProfileService;
  sessionService: SessionService;
}

const authenticationFailedResponse = {
  status: 'error',
  message: 'Authentication required',
} as const;

const forbiddenResponse = {
  status: 'error',
  message: 'Forbidden',
} as const;

function parseBody<T extends z.ZodType>(
  schema: T,
  request: FastifyRequest,
  reply: FastifyReply,
): z.infer<T> | null {
  const parsed = schema.safeParse(request.body ?? {});
  if (!parsed.success) {
    void reply.code(400).send({
      status: 'error',
      message: 'Invalid request',
    });
    return null;
  }
  return parsed.data;
}

/**
 * Serialize a worker profile for the authenticated worker.
 *
 * The avatar is exposed as a relative API reference built from the
 * opaque server-side storage key (`/uploads/avatar/<key>`) — never a
 * filesystem path. `ratingAverage` is null until at least one rating
 * exists (server-written aggregates only).
 */
function serializeWorkerProfile(
  profile: WorkerProfileRecord,
): Record<string, unknown> {
  return {
    id: profile.id,
    user: {
      id: profile.user.id,
      firstName: profile.user.firstName,
      lastName: profile.user.lastName,
      fullName: profile.user.fullName,
      phone: profile.user.phone,
      avatarUrl:
        profile.user.avatarStorageKey !== null
          ? `/uploads/avatar/${profile.user.avatarStorageKey}`
          : null,
    },
    wilaya: profile.wilaya,
    verificationStatus: profile.verificationStatus,
    isAvailable: profile.isAvailable,
    ratingAverage: profile.ratingCount > 0 ? profile.ratingAverage : null,
    ratingCount: profile.ratingCount,
    completedJobsCount: profile.completedJobsCount,
  };
}

export function registerWorkerRoutes(
  app: FastifyInstance,
  dependencies: WorkerRouteDependencies,
): void {
  const { prisma, workerProfileService, sessionService } = dependencies;

  const authenticationPreHandler = createAuthenticationPreHandler(
    prisma,
    sessionService,
  );

  /**
   * Auth + worker role gate. The role always comes from the
   * authenticated User record loaded by the middleware — never from a
   * request body. Clients (and admins acting as clients) get 403.
   */
  const workerOnlyPreHandler = async (
    request: FastifyRequest,
    reply: FastifyReply,
  ): Promise<void> => {
    await authenticationPreHandler(request, reply);
    if (reply.sent) return; // 401 already sent by the auth middleware
    const authenticatedUser = request.authenticatedUser;
    if (!authenticatedUser) return;
    if (authenticatedUser.role !== UserRole.WORKER) {
      await reply.code(403).send(forbiddenResponse);
    }
  };

  // GET /workers/me — the authenticated worker's own profile.
  app.get(
    '/workers/me',
    { preHandler: workerOnlyPreHandler },
    async (request, reply) => {
      const authenticatedUser = request.authenticatedUser;
      if (!authenticatedUser) {
        await reply.code(401).send(authenticationFailedResponse);
        return;
      }

      const profile = await workerProfileService.getWorkerProfile(
        authenticatedUser.id,
      );
      if (!profile) {
        await reply.code(404).send({
          status: 'error',
          message: 'Worker profile not found',
        });
        return;
      }

      await reply.send({
        status: 'ok',
        worker: serializeWorkerProfile(profile),
      });
    },
  );

  // PATCH /workers/me — update the worker-editable profile fields.
  app.patch(
    '/workers/me',
    { preHandler: workerOnlyPreHandler },
    async (request, reply) => {
      const authenticatedUser = request.authenticatedUser;
      if (!authenticatedUser) {
        await reply.code(401).send(authenticationFailedResponse);
        return;
      }

      const body = parseBody(updateWorkerProfileSchema, request, reply);
      if (!body) return;

      // No fields to update: return the current profile unchanged.
      if (body.wilayaId === undefined && body.isAvailable === undefined) {
        const profile = await workerProfileService.getWorkerProfile(
          authenticatedUser.id,
        );
        if (!profile) {
          await reply.code(404).send({
            status: 'error',
            message: 'Worker profile not found',
          });
          return;
        }
        await reply.send({
          status: 'ok',
          worker: serializeWorkerProfile(profile),
        });
        return;
      }

      try {
        const updated = await workerProfileService.updateWorkerProfile(
          authenticatedUser.id,
          {
            ...(body.wilayaId !== undefined ? { wilayaId: body.wilayaId } : {}),
            ...(body.isAvailable !== undefined
              ? { isAvailable: body.isAvailable }
              : {}),
          },
        );
        await reply.send({
          status: 'ok',
          worker: serializeWorkerProfile(updated),
        });
      } catch (error) {
        if (error instanceof WorkerProfileNotFoundError) {
          await reply.code(404).send({
            status: 'error',
            message: error.message,
          });
          return;
        }
        if (error instanceof WorkerWilayaNotFoundError) {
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
