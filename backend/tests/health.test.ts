import { afterAll, describe, expect, it } from 'vitest';
import { buildApp } from '../src/app.js';
import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();
const app = buildApp({ prisma });

describe('GET /health', () => {
  it('returns a healthy status', async () => {
    const response = await app.inject({
      method: 'GET',
      url: '/health',
    });

    expect(response.statusCode).toBe(200);
    expect(response.json()).toEqual({ status: 'ok' });
  });
});

describe('GET /health/details', () => {
  it('returns health details with database status', async () => {
    const response = await app.inject({
      method: 'GET',
      url: '/health/details',
    });

    expect(response.statusCode).toBe(200);
    expect(response.json()).toEqual({
      status: 'ok',
      service: 'tempclean-backend',
      environment: expect.any(String),
      database: true,
    });
  });

  it('returns a non-200 response when the database check fails', async () => {
    const failingPrisma = {
      $queryRaw: async () => {
        throw new Error('connection refused');
      },
    } as unknown as PrismaClient;

    const degradedApp = buildApp({ prisma: failingPrisma });
    const response = await degradedApp.inject({
      method: 'GET',
      url: '/health/details',
    });

    expect(response.statusCode).toBe(503);
    expect(response.json()).toEqual({
      status: 'error',
      message: 'Service unavailable',
    });

    await degradedApp.close();
  });
});

afterAll(async () => {
  await app.close();
  await prisma.$disconnect();
});
