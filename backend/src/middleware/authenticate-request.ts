import type { FastifyInstance, FastifyReply, FastifyRequest } from 'fastify';
import { UserRole, PrismaClient } from '@prisma/client';
import { SessionService } from '../modules/auth/session-service.js';

export interface AuthenticatedUser {
  id: string;
  role: UserRole;
  sessionId: string;
}

declare module 'fastify' {
  interface FastifyRequest {
    authenticatedUser: AuthenticatedUser | null;
  }
}

const authenticationFailure = {
  status: 'error',
  message: 'Authentication required',
} as const;

export function registerAuthentication(app: FastifyInstance): void {
  app.decorateRequest('authenticatedUser', null);
}

export async function authenticateRequest(
  request: FastifyRequest,
  reply: FastifyReply,
  prisma: PrismaClient,
  sessionService: SessionService,
): Promise<void> {
  const authorization = request.headers.authorization;
  const match = authorization?.match(/^Bearer\s+(\S+)$/i);

  const token = match?.[1];

  if (!token) {
    await reply.code(401).send(authenticationFailure);
    return;
  }

  try {
    const claims = await sessionService.verifyAccessToken(token);
    const user = await prisma.user.findUnique({
      where: { id: claims.userId },
      select: { id: true, role: true, isActive: true },
    });

    if (!user || !user.isActive) {
      await reply.code(401).send(authenticationFailure);
      return;
    }

    request.authenticatedUser = {
      id: user.id,
      role: user.role,
      sessionId: claims.sessionId,
    };
  } catch {
    await reply.code(401).send(authenticationFailure);
  }
}

export function createAuthenticationPreHandler(
  prisma: PrismaClient,
  sessionService: SessionService,
) {
  return (request: FastifyRequest, reply: FastifyReply) =>
    authenticateRequest(request, reply, prisma, sessionService);
}
