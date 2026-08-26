import { createHash, randomBytes, randomUUID } from 'node:crypto';
import { Prisma, PrismaClient } from '@prisma/client';
import { jwtVerify, SignJWT } from 'jose';

export interface SessionServiceConfig {
  accessTokenSecret: string;
  accessTokenTtlSeconds: number;
  refreshTokenTtlDays: number;
}

export interface CreateSessionInput {
  userId: string;
  deviceId?: string;
  userAgent?: string;
  ip?: string;
}

export interface RefreshSessionInput {
  refreshToken: string;
  deviceId?: string;
  userAgent?: string;
  ip?: string;
}

export interface SessionTokens {
  accessToken: string;
  refreshToken: string;
  sessionId: string;
  accessTokenExpiresAt: Date;
  refreshTokenExpiresAt: Date;
}

export interface AccessTokenClaims {
  userId: string;
  sessionId: string;
  issuedAt: Date;
  expiresAt: Date;
}

export class InactiveAccountError extends Error {
  constructor() {
    super('Account is inactive');
    this.name = 'InactiveAccountError';
  }
}

export class InvalidRefreshTokenError extends Error {
  constructor() {
    super('Invalid refresh token');
    this.name = 'InvalidRefreshTokenError';
  }
}

export class InvalidAccessTokenError extends Error {
  constructor() {
    super('Invalid access token');
    this.name = 'InvalidAccessTokenError';
  }
}

export class RefreshTokenReuseError extends Error {
  constructor() {
    super('Refresh token reuse detected');
    this.name = 'RefreshTokenReuseError';
  }
}

export class SessionService {
  private readonly signingKey: Uint8Array;

  constructor(
    private readonly prisma: PrismaClient,
    private readonly config: SessionServiceConfig,
    private readonly now: () => Date = () => new Date(),
    private readonly generateRefreshToken: () => string = () =>
      randomBytes(32).toString('base64url'),
  ) {
    this.signingKey = new TextEncoder().encode(config.accessTokenSecret);
  }

  async createSession(input: CreateSessionInput): Promise<SessionTokens> {
    const user = await this.prisma.user.findUnique({
      where: { id: input.userId },
      select: { id: true, isActive: true },
    });

    if (!user || !user.isActive) {
      throw new InactiveAccountError();
    }

    const createdAt = this.now();
    const refreshToken = this.generateRefreshToken();
    const sessionId = randomUUID();
    const refreshTokenExpiresAt = this.addDays(
      createdAt,
      this.config.refreshTokenTtlDays,
    );
    const session = await this.prisma.session.create({
      data: {
        id: sessionId,
        userId: user.id,
        refreshHash: this.hashRefreshToken(refreshToken),
        createdAt,
        expiresAt: refreshTokenExpiresAt,
        deviceHash: input.deviceId ? this.hashMetadata(input.deviceId) : null,
        userAgent: input.userAgent ?? null,
        ipHash: input.ip ? this.hashMetadata(input.ip) : null,
      },
    });

    const accessToken = await this.signAccessToken(
      session.userId,
      session.id,
      createdAt,
    );

    return {
      accessToken,
      refreshToken,
      sessionId: session.id,
      accessTokenExpiresAt: this.addSeconds(
        createdAt,
        this.config.accessTokenTtlSeconds,
      ),
      refreshTokenExpiresAt,
    };
  }

  async verifyAccessToken(token: string): Promise<AccessTokenClaims> {
    const { payload } = await jwtVerify(token, this.signingKey, {
      algorithms: ['HS256'],
      currentDate: this.now(),
    });
    const userId = payload.sub;
    const sessionId = this.stringClaim(payload.sid);
    const issuedAt = this.numericClaim(payload.iat);
    const expiresAt = this.numericClaim(payload.exp);

    if (!userId || !sessionId || issuedAt === null || expiresAt === null) {
      throw new InvalidAccessTokenError();
    }

    const session = await this.prisma.session.findUnique({
      where: { id: sessionId },
      select: {
        userId: true,
        expiresAt: true,
        revokedAt: true,
        user: { select: { isActive: true } },
      },
    });
    const currentTime = this.now();

    if (
      !session ||
      session.userId !== userId ||
      session.revokedAt !== null ||
      session.expiresAt <= currentTime ||
      !session.user.isActive
    ) {
      throw new InvalidAccessTokenError();
    }

    return {
      userId,
      sessionId,
      issuedAt: new Date(issuedAt * 1000),
      expiresAt: new Date(expiresAt * 1000),
    };
  }

  async refreshSession(input: RefreshSessionInput): Promise<SessionTokens> {
    const refreshHash = this.hashRefreshToken(input.refreshToken);
    const rotatedAt = this.now();
    const nextSessionId = randomUUID();
    const nextRefreshToken = this.generateRefreshToken();
    const nextExpiresAt = this.addDays(
      rotatedAt,
      this.config.refreshTokenTtlDays,
    );

    const rotatedSession = await this.prisma.$transaction(
      async (transaction) => {
        await this.lockRefreshToken(transaction, refreshHash);

        const session = await transaction.session.findUnique({
          where: { refreshHash },
          include: { user: { select: { id: true, isActive: true } } },
        });

        if (!session) {
          throw new InvalidRefreshTokenError();
        }

        if (session.revokedAt !== null) {
          if (session.replacedById !== null) {
            await transaction.session.updateMany({
              where: { userId: session.userId, revokedAt: null },
              data: { revokedAt: rotatedAt },
            });
            return null;
          }
          throw new InvalidRefreshTokenError();
        }

        if (session.expiresAt <= rotatedAt || !session.user.isActive) {
          throw new InvalidRefreshTokenError();
        }

        const nextSession = await transaction.session.create({
          data: {
            id: nextSessionId,
            userId: session.userId,
            refreshHash: this.hashRefreshToken(nextRefreshToken),
            createdAt: rotatedAt,
            expiresAt: nextExpiresAt,
            deviceHash: input.deviceId
              ? this.hashMetadata(input.deviceId)
              : session.deviceHash,
            userAgent: input.userAgent ?? session.userAgent,
            ipHash: input.ip ? this.hashMetadata(input.ip) : session.ipHash,
          },
        });

        await transaction.session.update({
          where: { id: session.id },
          data: {
            revokedAt: rotatedAt,
            replacedById: nextSession.id,
            lastUsedAt: rotatedAt,
          },
        });

        return nextSession;
      },
    );

    if (rotatedSession === null) {
      throw new RefreshTokenReuseError();
    }

    const accessToken = await this.signAccessToken(
      rotatedSession.userId,
      rotatedSession.id,
      rotatedAt,
    );

    return {
      accessToken,
      refreshToken: nextRefreshToken,
      sessionId: rotatedSession.id,
      accessTokenExpiresAt: this.addSeconds(
        rotatedAt,
        this.config.accessTokenTtlSeconds,
      ),
      refreshTokenExpiresAt: nextExpiresAt,
    };
  }

  async revokeSession(sessionId: string): Promise<void> {
    await this.prisma.session.updateMany({
      where: { id: sessionId, revokedAt: null },
      data: { revokedAt: this.now() },
    });
  }

  async revokeAllSessions(userId: string): Promise<void> {
    await this.prisma.session.updateMany({
      where: { userId, revokedAt: null },
      data: { revokedAt: this.now() },
    });
  }

  private async signAccessToken(
    userId: string,
    sessionId: string,
    issuedAt: Date,
  ): Promise<string> {
    const issuedAtSeconds = Math.floor(issuedAt.getTime() / 1000);
    const expiresAtSeconds =
      issuedAtSeconds + this.config.accessTokenTtlSeconds;

    return new SignJWT({ sid: sessionId })
      .setProtectedHeader({ alg: 'HS256', typ: 'JWT' })
      .setSubject(userId)
      .setIssuedAt(issuedAtSeconds)
      .setExpirationTime(expiresAtSeconds)
      .sign(this.signingKey);
  }

  private hashRefreshToken(token: string): string {
    return createHash('sha256').update(token).digest('hex');
  }

  private hashMetadata(value: string): string {
    return createHash('sha256').update(value).digest('hex');
  }

  private addSeconds(date: Date, seconds: number): Date {
    return new Date(date.getTime() + seconds * 1000);
  }

  private addDays(date: Date, days: number): Date {
    return this.addSeconds(date, days * 24 * 60 * 60);
  }

  private stringClaim(value: unknown): string | null {
    return typeof value === 'string' ? value : null;
  }

  private numericClaim(value: unknown): number | null {
    return typeof value === 'number' && Number.isFinite(value) ? value : null;
  }

  private async lockRefreshToken(
    transaction: Prisma.TransactionClient,
    refreshHash: string,
  ): Promise<void> {
    await transaction.$executeRaw`
      SELECT pg_advisory_xact_lock(hashtext(${refreshHash}))
    `;
  }
}
