import { TankType, type CleaningService } from '@prisma/client';

export interface PricingContext {
  tankType: TankType;
  capacityLabel: string;
  paintLength?: number;
  paintWidth?: number;
  paintHeight?: number;
}

export function parseCapacityLiters(capacityLabel: string): number {
  const parts = capacityLabel.split('-');
  const firstRangeValue = parts[0] ?? '';
  const cleaned = firstRangeValue.replace(/[^0-9]/g, '').trim();
  if (cleaned.length === 0) return 0;
  const parsed = parseInt(cleaned, 10);
  return Number.isNaN(parsed) ? 0 : parsed;
}

function cleaningCiternePrice(liters: number): number {
  if (liters <= 1000) return 4500;
  if (liters <= 5000) return 7500;
  return 10000;
}

function cleaningBachePrice(liters: number): number {
  const cubicMeters = liters / 1000;
  return Math.round(cubicMeters * 1600);
}

function paintingPrice(
  unitRate: number | null,
  length?: number,
  width?: number,
  height?: number,
): number {
  const l = length ?? 0;
  const w = width ?? 0;
  const h = height ?? 0;
  const totalSurface = 2 * (l + w + h);
  return Math.round(totalSurface * (unitRate ?? 0));
}

export function calculateServicePrice(
  service: CleaningService,
  context: PricingContext,
): number {
  const liters = parseCapacityLiters(context.capacityLabel);

  switch (service.key) {
    case 'NETTOYAGE':
      return context.tankType === TankType.CITERNE
        ? cleaningCiternePrice(liters)
        : cleaningBachePrice(liters);
    case 'PEINTURE':
      return paintingPrice(
        service.unitRate,
        context.paintLength,
        context.paintWidth,
        context.paintHeight,
      );
    default:
      return service.flatPrice ?? 0;
  }
}

export function calculateTotalPrice(
  services: CleaningService[],
  context: PricingContext,
): { total: number; servicePrices: Array<{ serviceId: string; price: number }> } {
  const servicePrices = services.map((service) => ({
    serviceId: service.id,
    price: calculateServicePrice(service, context),
  }));

  const total = servicePrices.reduce((sum, sp) => sum + sp.price, 0);

  return { total, servicePrices };
}
