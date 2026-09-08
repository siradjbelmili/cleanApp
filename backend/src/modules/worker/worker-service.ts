import { z } from 'zod';
import { PrismaClient, WorkerVerificationStatus } from '@prisma/client';

/// A worker profile with its user identity and wilaya resolved, as
/// returned by the service layer. `avatarStorageKey` is never exposed
/// by the route — it is serialized into an `avatarUrl` reference there.
export interface WorkerProfileRecord {
  id: string;
  userId: string;
  wilayaId: number;
  verificationStatus: WorkerVerificationStatus;
  isAvailable: boolean;
  ratingAverage: number;
  ratingCount: number;
  completedJobsCount: number;
  user: {
    id: string;
    firstName: string | null;
    lastName: string | null;
    fullName: string | null;
    phone: string;
    avatarStorageKey: string | null;
  };
  wilaya: {
    id: number;
    code: string;
    nameFr: string;
    nameAr: string;
    nameEn: string;
  };
}

export interface UpdateWorkerProfileInput {
  wilayaId?: number;
  isAvailable?: boolean;
}

/// Thrown when the authenticated user has no WorkerProfile. The route
/// maps it to a 404.
export class WorkerProfileNotFoundError extends Error {
  statusCode = 404;
  constructor() {
    super('Worker profile not found');
    this.name = 'WorkerProfileNotFoundError';
  }
}

/// Thrown when a PATCH references a Wilaya that does not exist. The
/// route maps it to a 400.
export class WorkerWilayaNotFoundError extends Error {
  statusCode = 400;
  constructor() {
    super('Wilaya not found');
    this.name = 'WorkerWilayaNotFoundError';
  }
}

/**
 * Allowed fields a worker may update about themselves.
 *
 * Deliberately absent (server/client-protected):
 *   - verificationStatus (admin-controlled only),
 *   - ratingAverage / ratingCount / completedJobsCount (server
 *     aggregates),
 *   - role, userId, phone and any other identity field.
 *
 * `.strict()` rejects any unknown field (e.g. a client trying
 * `role: 'ADMIN'` or `verificationStatus: 'APPROVED'`).
 */
export const updateWorkerProfileSchema = z
  .object({
    wilayaId: z.number().int().positive().optional(),
    isAvailable: z.boolean().optional(),
  })
  .strict();

const workerProfileSelect = {
  id: true,
  userId: true,
  wilayaId: true,
  verificationStatus: true,
  isAvailable: true,
  ratingAverage: true,
  ratingCount: true,
  completedJobsCount: true,
  user: {
    select: {
      id: true,
      firstName: true,
      lastName: true,
      fullName: true,
      phone: true,
      avatarStorageKey: true,
    },
  },
  wilaya: {
    select: {
      id: true,
      code: true,
      nameFr: true,
      nameAr: true,
      nameEn: true,
    },
  },
} as const;

export class WorkerProfileService {
  constructor(private readonly prisma: PrismaClient) {}

  /**
   * Return the authenticated worker's own profile (identity derived from
   * the access token — never from a request parameter or body).
   */
  async getWorkerProfile(userId: string): Promise<WorkerProfileRecord | null> {
    return this.prisma.workerProfile.findUnique({
      where: { userId },
      select: workerProfileSelect,
    });
  }

  /**
   * Update the worker-editable fields of the authenticated worker's own
   * profile. Verification status, aggregates and role can never be
   * changed here — the strict input schema above already guarantees the
   * route cannot even express them.
   */
  async updateWorkerProfile(
    userId: string,
    input: UpdateWorkerProfileInput,
  ): Promise<WorkerProfileRecord> {
    return this.prisma.$transaction(async (tx) => {
      const current = await tx.workerProfile.findUnique({
        where: { userId },
        select: { id: true },
      });
      if (!current) {
        throw new WorkerProfileNotFoundError();
      }

      if (input.wilayaId !== undefined) {
        const wilaya = await tx.wilaya.findUnique({
          where: { id: input.wilayaId },
          select: { id: true },
        });
        if (!wilaya) {
          throw new WorkerWilayaNotFoundError();
        }
      }

      const profile = await tx.workerProfile.update({
        where: { userId },
        data: {
          ...(input.wilayaId !== undefined ? { wilayaId: input.wilayaId } : {}),
          ...(input.isAvailable !== undefined
            ? { isAvailable: input.isAvailable }
            : {}),
        },
        select: workerProfileSelect,
      });

      return profile;
    });
  }
}
