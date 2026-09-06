import { z } from 'zod';
import {
  PrismaClient,
  PreferredLanguage,
  UserRole,
} from '@prisma/client';

export interface UserProfile {
  id: string;
  phone: string;
  fullName: string | null;
  role: UserRole;
  isActive: boolean;
  preferredLanguage: PreferredLanguage;
}

export interface UpdateUserProfileInput {
  fullName?: string;
  preferredLanguage?: PreferredLanguage;
}

/** Validates that only allowed profile fields are provided. */
export const updateProfileSchema = z
  .object({
    fullName: z.string().trim().min(1).max(120).optional(),
    preferredLanguage: z.nativeEnum(PreferredLanguage).optional(),
  })
  .strict();

const userProfileSelect = {
  id: true,
  phone: true,
  fullName: true,
  role: true,
  isActive: true,
  preferredLanguage: true,
} as const;

export class UserProfileService {
  constructor(private readonly prisma: PrismaClient) {}

  async getProfile(userId: string): Promise<UserProfile | null> {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: userProfileSelect,
    });

    return user;
  }

  async updateProfile(
    userId: string,
    input: UpdateUserProfileInput,
  ): Promise<UserProfile> {
    const user = await this.prisma.user.update({
      where: { id: userId },
      data: {
        ...(input.fullName !== undefined
          ? { fullName: input.fullName }
          : {}),
        ...(input.preferredLanguage !== undefined
          ? { preferredLanguage: input.preferredLanguage }
          : {}),
      },
      select: userProfileSelect,
    });

    return user;
  }
}
