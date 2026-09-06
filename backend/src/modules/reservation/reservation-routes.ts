import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import { z } from 'zod';
import { PrismaClient, ReservationStatus } from '@prisma/client';
import {
  TankType,
  TankOrientation,
  FilterType,
  LocationSource,
} from '@prisma/client';
import { createAuthenticationPreHandler } from '../../middleware/authenticate-request.js';
import { SessionService } from '../auth/session-service.js';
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

export function registerReservationRoutes(
  app: FastifyInstance,
  dependencies: ReservationRouteDependencies,
): void {
  const { prisma, reservationService, sessionService } = dependencies;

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

  return base;
}
