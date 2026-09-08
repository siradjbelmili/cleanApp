import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import { z } from 'zod';
import { PrismaClient, ReservationStatus } from '@prisma/client';
import {
  TankType,
  TankOrientation,
  FilterType,
  LocationSource,
} from '@prisma/client';
import { createReadStream, promises as fs } from 'node:fs';
import { createAuthenticationPreHandler } from '../../middleware/authenticate-request.js';
import { SessionService } from '../auth/session-service.js';
import type { PhotoStorage } from '../uploads/photo-storage.js';
import {
  ReservationService,
  InvalidServiceError,
  type CancelledReservation,
  type ReservationListItem,
  type ReservationDetailItem,
} from './reservation-service.js';

const createReservationSchema = z
  .object({
    address: z.string().trim().min(1).max(500),
    wilayaId: z.number().int().positive().optional(),
    locationSource: z
      .nativeEnum(LocationSource)
      .optional()
      .default(LocationSource.MANUAL_ADDRESS),
    latitude: z.number().min(-90).max(90).optional(),
    longitude: z.number().min(-180).max(180).optional(),
    tankType: z.nativeEnum(TankType),
    tankOrientation: z.nativeEnum(TankOrientation).optional(),
    capacityLabel: z.string().trim().min(1).max(60),
    serviceIds: z.array(z.string().uuid()).min(1),
    filterType: z.nativeEnum(FilterType).optional(),
    paintLength: z.number().positive().optional(),
    paintWidth: z.number().positive().optional(),
    paintHeight: z.number().positive().optional(),
    additionalInfo: z.string().trim().max(2000).optional(),
    // At least 2, at most 5 photo storage keys. The frontend also
    // enforces this range, but the backend must not trust the client.
    photos: z
      .array(
        z.object({
          storageKey: z.string().trim().min(1).max(500),
        }),
      )
      .min(2)
      .max(5),
  })
  .strict();

// Cancellation reason: required, trimmed, 1..500 chars — same shape as
// the create address rule. The frontend cancel sheet sends either a
// predefined reason label or the user's free text under `reason`; the
// backend re-validates and never trusts the client.
const cancelReservationSchema = z
  .object({
    reason: z.string().trim().min(1).max(500),
  })
  .strict();

export interface ReservationRouteDependencies {
  prisma: PrismaClient;
  reservationService: ReservationService;
  sessionService: SessionService;
  /// Optional until the reservation-photo retrieval endpoint is mounted.
  /// When omitted (e.g. older isolated tests), the photo route below is
  /// simply not registered.
  photoStorage?: PhotoStorage;
}

const invalidRequestResponse = {
  status: 'error',
  message: 'Invalid request',
} as const;

const authenticationFailedResponse = {
  status: 'error',
  message: 'Authentication required',
} as const;

function isNodeNotFoundError(error: unknown): boolean {
  return (
    typeof error === 'object' &&
    error !== null &&
    'code' in error &&
    (error as { code: unknown }).code === 'ENOENT'
  );
}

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

/// Content type served for a stored image, keyed by the extension chosen
/// from the fixed allow-list at store time. Mirrors the avatar serving
/// logic in the uploads module.
const CONTENT_TYPE_BY_EXTENSION: Readonly<Record<string, string>> = {
  jpg: 'image/jpeg',
  png: 'image/png',
  webp: 'image/webp',
};

export function registerReservationRoutes(
  app: FastifyInstance,
  dependencies: ReservationRouteDependencies,
): void {
  const { prisma, reservationService, sessionService, photoStorage } =
    dependencies;

  const authenticationPreHandler = createAuthenticationPreHandler(
    prisma,
    sessionService,
  );

  app.get('/services', async (request, reply) => {
    const services = await prisma.cleaningService.findMany({
      where: { isActive: true },
      select: { id: true, key: true, name: true, sortOrder: true },
      orderBy: { sortOrder: 'asc' },
    });

    await reply.send({
      status: 'ok',
      services,
    });
  });

  app.post(
    '/reservations',
    { preHandler: authenticationPreHandler },
    async (request, reply) => {
      const body = parseBody(createReservationSchema, request, reply);
      if (!body) return;

      const authenticatedUser = request.authenticatedUser;
      if (!authenticatedUser) {
        await reply.code(401).send(authenticationFailedResponse);
        return;
      }

      try {
        const reservation = await reservationService.createReservation({
          clientId: authenticatedUser.id,
          address: body.address,
          wilayaId: body.wilayaId,
          locationSource: body.locationSource,
          latitude: body.latitude,
          longitude: body.longitude,
          tankType: body.tankType,
          tankOrientation: body.tankOrientation,
          capacityLabel: body.capacityLabel,
          serviceIds: body.serviceIds,
          filterType: body.filterType,
          paintLength: body.paintLength,
          paintWidth: body.paintWidth,
          paintHeight: body.paintHeight,
          additionalInfo: body.additionalInfo,
          photos: body.photos,
        });

        await reply.code(201).send({
          status: 'ok',
          reservation: {
            id: reservation.id,
            clientId: reservation.clientId,
            status: reservation.status,
            price: reservation.price,
            createdAt: reservation.createdAt.toISOString(),
          },
        });
      } catch (error) {
        if (error instanceof InvalidServiceError) {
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

  app.get(
    '/reservations',
    { preHandler: authenticationPreHandler },
    async (request, reply) => {
      const authenticatedUser = request.authenticatedUser;
      if (!authenticatedUser) {
        await reply.code(401).send(authenticationFailedResponse);
        return;
      }

      const reservations = await reservationService.listForClient(
        authenticatedUser.id,
      );

      await reply.send({
        status: 'ok',
        reservations: reservations.map(serializeReservation),
      });
    },
  );

  app.get<{ Params: { id: string } }>(
    '/reservations/:id',
    { preHandler: authenticationPreHandler },
    async (request, reply) => {
      const authenticatedUser = request.authenticatedUser;
      if (!authenticatedUser) {
        await reply.code(401).send(authenticationFailedResponse);
        return;
      }

      const reservationId = request.params.id;
      // Guard against obviously-bad IDs at the route layer so the
      // service can stay focused on "find the row owned by this client".
      // The Prisma client throws on malformed UUIDs otherwise.
      if (
        typeof reservationId !== 'string' ||
        !/^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$/.test(
          reservationId,
        )
      ) {
        await reply.code(404).send({
          status: 'error',
          message: 'Reservation not found',
        });
        return;
      }

      const reservation = await reservationService.getForClient(
        authenticatedUser.id,
        reservationId,
      );
      if (!reservation) {
        await reply.code(404).send({
          status: 'error',
          message: 'Reservation not found',
        });
        return;
      }

      await reply.send({
        status: 'ok',
        reservation: serializeReservationDetail(reservation),
      });
    },
  );

  // Authenticated reservation-photo retrieval. Registered only when a
  // photo storage backend is wired in (production app and new tests).
  // The photo must belong to a reservation owned by the authenticated
  // user; "not found" and "not yours" are indistinguishable (404).
  if (photoStorage !== undefined) {
    app.get<{ Params: { id: string; photoId: string } }>(
      '/reservations/:id/photos/:photoId',
      { preHandler: authenticationPreHandler },
      async (request, reply) => {
        const authenticatedUser = request.authenticatedUser;
        if (!authenticatedUser) {
          await reply.code(401).send(authenticationFailedResponse);
          return;
        }

        const { id: reservationId, photoId } = request.params;
        if (
          typeof reservationId !== 'string' ||
          !/^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$/.test(
            reservationId,
          ) ||
          typeof photoId !== 'string' ||
          !/^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$/.test(
            photoId,
          )
        ) {
          await reply.code(404).send({
            status: 'error',
            message: 'Photo not found',
          });
          return;
        }

        // Authorization is derived exclusively from the token: the photo
        // must belong to a reservation owned by the authenticated user.
        // "not found" and "not ours" are indistinguishable (404).
        const photo = await prisma.reservationPhoto.findFirst({
          where: {
            id: photoId,
            reservationId,
            reservation: { clientId: authenticatedUser.id },
          },
          select: { storageKey: true },
        });
        if (!photo) {
          await reply.code(404).send({
            status: 'error',
            message: 'Photo not found',
          });
          return;
        }

        // Serve the stored file directly from the storage backend. The
        // storage key is never exposed to the client: the URL carries
        // only the opaque ReservationPhoto id.
        let absolutePath: string;
        try {
          absolutePath = photoStorage.resolveAbsolutePath(photo.storageKey);
        } catch {
          await reply.code(404).send({
            status: 'error',
            message: 'Photo not found',
          });
          return;
        }

        let fileHandle;
        try {
          fileHandle = await fs.open(absolutePath, 'r');
        } catch (error) {
          if (isNodeNotFoundError(error)) {
            await reply.code(404).send({
              status: 'error',
              message: 'Photo not found',
            });
            return;
          }
          throw error;
        }
        await fileHandle.close();

        const extension = photo.storageKey.split('.').pop() ?? '';
        const contentType =
          CONTENT_TYPE_BY_EXTENSION[extension] ?? 'image/jpeg';
        await reply
          .code(200)
          .header('Content-Type', contentType)
          .header('Cache-Control', 'private, max-age=3600')
          .send(createReadStream(absolutePath));
      },
    );
  }

  app.post<{ Params: { id: string } }>(
    '/reservations/:id/cancel',
    { preHandler: authenticationPreHandler },
    async (request, reply) => {
      const authenticatedUser = request.authenticatedUser;
      if (!authenticatedUser) {
        await reply.code(401).send(authenticationFailedResponse);
        return;
      }

      // Same UUID guard as GET /reservations/:id: a malformed id must
      // surface as 404, not as a Prisma cast error.
      const reservationId = request.params.id;
      if (
        typeof reservationId !== 'string' ||
        !/^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$/.test(
          reservationId,
        )
      ) {
        await reply.code(404).send({
          status: 'error',
          message: 'Reservation not found',
        });
        return;
      }

      const body = parseBody(cancelReservationSchema, request, reply);
      if (!body) return;

      // clientId comes ONLY from the token — never from the body.
      const cancelled = await reservationService.cancelReservation(
        authenticatedUser.id,
        reservationId,
        body.reason,
      );

      if (!cancelled) {
        // The atomic update returns null for "missing / not ours" and
        // for "status not cancellable" alike. Re-check ownership with
        // the same client-scoped read as GET /reservations/:id to tell
        // 404 apart from 409 without opening a second mutation race.
        const existing = await reservationService.getForClient(
          authenticatedUser.id,
          reservationId,
        );
        if (!existing) {
          await reply.code(404).send({
            status: 'error',
            message: 'Reservation not found',
          });
          return;
        }
        await reply.code(409).send({
          status: 'error',
          message: 'Reservation cannot be cancelled in its current status',
        });
        return;
      }

      await reply.send({
        status: 'ok',
        reservation: serializeCancelledReservation(cancelled),
      });
    },
  );
}

const MONTHS_FR = [
  'janv.',
  'févr.',
  'mars',
  'avr.',
  'mai',
  'juin',
  'juil.',
  'août',
  'sept.',
  'oct.',
  'nov.',
  'déc.',
] as const;

function formatFrenchShortDate(value: Date): string {
  const day = value.getUTCDate().toString().padStart(2, '0');
  const month = MONTHS_FR[value.getUTCMonth()] ?? '';
  const year = value.getUTCFullYear();
  return `${day} ${month} ${year}`;
}

function formatTimeOfDay(value: Date): string {
  const hh = value.getUTCHours().toString().padStart(2, '0');
  const mm = value.getUTCMinutes().toString().padStart(2, '0');
  return `${hh}:${mm}`;
}

function serializeCancelledReservation(
  reservation: CancelledReservation,
): Record<string, unknown> {
  return {
    id: reservation.id,
    status: reservation.status,
    cancelReason: reservation.cancelReason,
  };
}

function serializeReservation(
  reservation: ReservationListItem,
): Record<string, unknown> {
  const services = reservation.services
    .map((s) => s.service.name)
    .filter((name) => name && name.length > 0);

  // The Wilaya may be NULL on reservations created by the current
  // client flow (the future worker-assignment phase will populate it).
  const wilayaName = reservation.wilaya?.nameFr ?? null;
  const location =
    wilayaName !== null
        ? `${reservation.address}, ${wilayaName}`
        : reservation.address;

  const base: Record<string, unknown> = {
    id: reservation.id,
    status: reservation.status,
    price: reservation.price,
    createdAt: reservation.createdAt.toISOString(),
    address: reservation.address,
    wilayaName,
    location,
    tankType: reservation.tankType,
    tankOrientation: reservation.tankOrientation,
    capacityLabel: reservation.capacityLabel,
    services: reservation.services.map((s) => ({
      key: s.service.key,
      name: s.service.name,
    })),
    serviceName:
      services.length > 0 ? services.join(' + ') : reservation.tankType,
  };

  if (
    reservation.status === ReservationStatus.CONFIRMEE &&
    reservation.scheduledAt !== null
  ) {
    const at = reservation.scheduledAt;
    base['scheduledAt'] = at.toISOString();
    base['scheduledDate'] = formatFrenchShortDate(at);
    base['scheduledTime'] = formatTimeOfDay(at);
  }

  // Real completion timestamp, recorded server-side when the
  // reservation became TERMINEE. Exposed as an ISO value plus a
  // pre-formatted French short date; omitted entirely when absent so
  // the client never mistakes a derived value for the real one.
  if (reservation.completedAt !== null) {
    base['completedAt'] = reservation.completedAt.toISOString();
    base['completedDate'] = formatFrenchShortDate(reservation.completedAt);
  }

  return base;
}

/// Detail serializer. Extends the list shape with the fields the
/// Flutter `ReservationDetailsScreen` needs but the history list
/// does not display:
///   * `createdAtLabel` — pre-formatted booking date.
///   * `additionalInfo` — free-text note from the booking form.
///   * `photoCount`     — count, never the storage keys.
///
/// Same redaction rules as [serializeReservation]: no clientId,
/// wilayaId, workerId, or per-service `priceAtBooking`.
function serializeReservationDetail(
  reservation: ReservationDetailItem,
): Record<string, unknown> {
  const services = reservation.services
    .map((s) => s.service.name)
    .filter((name) => name && name.length > 0);

  const wilayaName = reservation.wilaya?.nameFr ?? null;
  const location =
    wilayaName !== null
      ? `${reservation.address}, ${wilayaName}`
      : reservation.address;

  const base: Record<string, unknown> = {
    id: reservation.id,
    status: reservation.status,
    price: reservation.price,
    createdAt: reservation.createdAt.toISOString(),
    createdAtLabel: formatFrenchShortDate(reservation.createdAt),
    address: reservation.address,
    wilayaName,
    location,
    tankType: reservation.tankType,
    tankOrientation: reservation.tankOrientation,
    capacityLabel: reservation.capacityLabel,
    additionalInfo: reservation.additionalInfo,
    photoCount: reservation._count.photos,
    // Opaque photo IDs (never storage keys) so the client can fetch
    // each image through the authenticated photo endpoint below.
    photoIds: reservation.photos.map((p) => p.id),
    services: reservation.services.map((s) => ({
      key: s.service.key,
      name: s.service.name,
    })),
    serviceName:
      services.length > 0 ? services.join(' + ') : reservation.tankType,
  };

  if (
    reservation.status === ReservationStatus.CONFIRMEE &&
    reservation.scheduledAt !== null
  ) {
    const at = reservation.scheduledAt;
    base['scheduledAt'] = at.toISOString();
    base['scheduledDate'] = formatFrenchShortDate(at);
    base['scheduledTime'] = formatTimeOfDay(at);
  }

  // Same completion fields as the list serializer.
  if (reservation.completedAt !== null) {
    base['completedAt'] = reservation.completedAt.toISOString();
    base['completedDate'] = formatFrenchShortDate(reservation.completedAt);
  }

  return base;
}
