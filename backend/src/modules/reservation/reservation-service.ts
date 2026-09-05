import {
  PrismaClient,
  ReservationStatus,
  PhotoType,
  type Reservation,
  type TankType,
  type TankOrientation,
  type FilterType,
  type LocationSource,
  Prisma,
} from '@prisma/client';
import {
  parseCapacityLiters,
  calculateTotalPrice,
  type PricingContext,
} from './pricing.js';

export interface CreateReservationPhotoInput {
  storageKey: string;
}

export interface CreateReservationInput {
  clientId: string;
  address: string;
  /**
   * Optional. The client reservation flow no longer requires a Wilaya
   * selection; the future worker-assignment phase will resolve it
   * server-side from the lat/lng + a Wilaya polygon/centroid table.
   * Pass `undefined` to leave `Reservation.wilayaId` NULL.
   */
  wilayaId?: number;
  locationSource: LocationSource;
  latitude?: number;
  longitude?: number;
  tankType: TankType;
  tankOrientation?: TankOrientation;
  capacityLabel: string;
  serviceIds: string[];
  filterType?: FilterType;
  paintLength?: number;
  paintWidth?: number;
  paintHeight?: number;
  additionalInfo?: string;
  photos?: CreateReservationPhotoInput[];
}

export class InvalidServiceError extends Error {
  statusCode = 400;
  constructor(message: string) {
    super(message);
    this.name = 'InvalidServiceError';
  }
}

export class ReservationService {
  constructor(private readonly prisma: PrismaClient) {}

  async createReservation(input: CreateReservationInput): Promise<Reservation> {
    const uniqueServiceIds = [...new Set(input.serviceIds)];
    if (uniqueServiceIds.length !== input.serviceIds.length) {
      throw new InvalidServiceError('Duplicate service IDs are not allowed');
    }

    const services = await this.prisma.cleaningService.findMany({
      where: { id: { in: uniqueServiceIds } },
    });

    if (services.length !== uniqueServiceIds.length) {
      throw new InvalidServiceError('Unknown cleaning service ID');
    }

    const inactiveService = services.find((s) => !s.isActive);
    if (inactiveService) {
      throw new InvalidServiceError(
        `Cleaning service ${inactiveService.key} is not active`,
      );
    }

    const capacityLiters = parseCapacityLiters(input.capacityLabel);

    const pricingContext: PricingContext = {
      tankType: input.tankType,
      capacityLabel: input.capacityLabel,
      paintLength: input.paintLength,
      paintWidth: input.paintWidth,
      paintHeight: input.paintHeight,
    };

    const { total, servicePrices } = calculateTotalPrice(
      services,
      pricingContext,
    );

    return this.prisma.$transaction(async (tx) => {
      const reservation = await tx.reservation.create({
        data: {
          clientId: input.clientId,
          address: input.address,
          // The Wilaya FK is nullable; when the client did not send a
          // wilayaId we leave it NULL for the future worker-assignment
          // phase to populate. We use the FK column directly here to
          // stay in the UncheckedCreateInput shape (the checked input
          // would require us to also supply the `client` relation).
          wilayaId: input.wilayaId ?? null,
          locationSource: input.locationSource,
          latitude:
            input.latitude !== undefined
              ? new Prisma.Decimal(input.latitude)
              : null,
          longitude:
            input.longitude !== undefined
              ? new Prisma.Decimal(input.longitude)
              : null,
          tankType: input.tankType,
          tankOrientation: input.tankOrientation ?? null,
          capacityLabel: input.capacityLabel,
          capacityLiters,
          filterType: input.filterType ?? null,
          paintLength:
            input.paintLength !== undefined
              ? new Prisma.Decimal(input.paintLength)
              : null,
          paintWidth:
            input.paintWidth !== undefined
              ? new Prisma.Decimal(input.paintWidth)
              : null,
          paintHeight:
            input.paintHeight !== undefined
              ? new Prisma.Decimal(input.paintHeight)
              : null,
          additionalInfo: input.additionalInfo ?? null,
          price: total,
          status: ReservationStatus.EN_RECHERCHE,
        },
      });

      await tx.reservationCleaningService.createMany({
        data: servicePrices.map((sp) => ({
          reservationId: reservation.id,
          serviceId: sp.serviceId,
          priceAtBooking: sp.price,
        })),
      });

      if (input.photos && input.photos.length > 0) {
        await tx.reservationPhoto.createMany({
          data: input.photos.map((p) => ({
            reservationId: reservation.id,
            storageKey: p.storageKey,
            type: PhotoType.RESERVATION,
            uploadedById: input.clientId,
          })),
        });
      }

      return reservation;
    });
  }

  /// Return a single reservation owned by [clientId], or `null` if no
  /// such reservation exists. Scoping the Prisma `where` to
  /// `{ id, clientId }` makes it impossible at the DB layer to leak
  /// another client's reservation — both "not found" and "belongs to
  /// someone else" return `null`, which the route turns into a 404.
  async getForClient(
    clientId: string,
    reservationId: string,
  ): Promise<ReservationDetailItem | null> {
    const row = await this.prisma.reservation.findFirst({
      where: { id: reservationId, clientId },
      select: {
        id: true,
        status: true,
        price: true,
        address: true,
        createdAt: true,
        scheduledAt: true,
        tankType: true,
        tankOrientation: true,
        capacityLabel: true,
        additionalInfo: true,
        wilaya: { select: { nameFr: true } },
        services: {
          select: {
            service: { select: { key: true, name: true } },
          },
        },
        _count: { select: { photos: true } },
      },
    });
    return row;
  }

  /// Return the [clientId]'s reservations, newest first, with the data
  /// the client history UI needs (tank info, location, services). No
  /// sensitive internal fields are selected.
  async listForClient(clientId: string): Promise<ReservationListItem[]> {
    const rows = await this.prisma.reservation.findMany({
      where: { clientId },
      orderBy: { createdAt: 'desc' },
      select: {
        id: true,
        status: true,
        price: true,
        address: true,
        createdAt: true,
        scheduledAt: true,
        tankType: true,
        tankOrientation: true,
        capacityLabel: true,
        wilaya: { select: { nameFr: true } },
        services: {
          select: {
            service: { select: { key: true, name: true } },
          },
        },
      },
    });
    return rows;
  }
}

export interface ReservationListItem {
  id: string;
  status: ReservationStatus;
  price: number;
  address: string;
  createdAt: Date;
  scheduledAt: Date | null;
  tankType: TankType;
  tankOrientation: TankOrientation | null;
  capacityLabel: string;
  // Nullable on the row because the client reservation flow no longer
  // sets `wilayaId`; the relation is left empty until the future
  // worker-assignment phase populates it server-side.
  wilaya: { nameFr: string } | null;
  services: { service: { key: string; name: string } }[];
}

export interface ReservationDetailItem {
  id: string;
  status: ReservationStatus;
  price: number;
  address: string;
  createdAt: Date;
  scheduledAt: Date | null;
  tankType: TankType;
  tankOrientation: TankOrientation | null;
  capacityLabel: string;
  additionalInfo: string | null;
  wilaya: { nameFr: string } | null;
  services: { service: { key: string; name: string } }[];
  // Server-aggregated photo count for the details UI strip. Includes
  // both client-uploaded (RESERVATION) and worker-uploaded (BEFORE/AFTER)
  // photos; the route does not expose individual storage keys.
  _count: { photos: number };
}
