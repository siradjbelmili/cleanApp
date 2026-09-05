import { PrismaClient } from '@prisma/client';
import crypto from 'node:crypto';

export interface RegistrationProof {
  token: string;
  phone: string;
  expiresAt: Date;
}

export interface CreateRegistrationProofInput {
  phone: string;
  ttlSeconds: number;
}

export class RegistrationService {
  constructor(private readonly prisma: PrismaClient) {}

  async createProof(input: CreateRegistrationProofInput): Promise<RegistrationProof> {
    const token = crypto.randomBytes(32).toString('hex');
    const expiresAt = new Date(Date.now() + input.ttlSeconds * 1000);

    await this.prisma.registrationProof.create({
      data: {
        phone: input.phone,
        token,
        expiresAt,
      },
    });

    return { token, phone: input.phone, expiresAt };
  }

  async consumeProof(token: string, fullName: string) {
    const proof = await this.prisma.registrationProof.findUnique({
      where: { token },
    });

    if (!proof) {
      throw new Error('Invalid registration proof');
    }

    if (proof.usedAt !== null) {
      throw new Error('Registration proof already used');
    }

    if (proof.expiresAt < new Date()) {
      throw new Error('Registration proof expired');
    }

    const user = await this.prisma.user.create({
      data: {
        phone: proof.phone,
        fullName,
        role: 'CLIENT',
      },
      select: { id: true, phone: true, role: true },
    });

    await this.prisma.registrationProof.update({
      where: { id: proof.id },
      data: { usedAt: new Date() },
    });

    return user;
  }
}
