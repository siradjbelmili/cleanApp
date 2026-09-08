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

    // New users are created with structured name parts from the very
    // start so `fullName = combine(firstName, lastName)` holds from day
    // one (existing users were backfilled by migration). Same split rule
    // as the backfill: first token = first name, rest = last name.
    const parts = splitFullName(fullName);
    const user = await this.prisma.user.create({
      data: {
        phone: proof.phone,
        fullName,
        firstName: parts.first,
        lastName: parts.last,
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

/// Split a combined name into first + last (first token vs the rest),
/// matching the migration backfill rule so multi-word last names like
/// "Karim Ben Ali" survive.
function splitFullName(fullName: string): {
  first: string | null;
  last: string | null;
} {
  const trimmed = fullName.trim();
  if (!trimmed) return { first: null, last: null };
  const firstSpace = trimmed.search(/\s+/);
  if (firstSpace === -1) return { first: trimmed, last: null };
  const first = trimmed.slice(0, firstSpace);
  const last = trimmed.slice(firstSpace).trim();
  return { first, last: last === '' ? null : last };
}
