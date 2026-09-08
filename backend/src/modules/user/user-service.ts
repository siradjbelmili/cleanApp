import { z } from 'zod';
import { PrismaClient, PreferredLanguage, UserRole } from '@prisma/client';

export interface UserProfile {
  id: string;
  phone: string;
  fullName: string | null;
  firstName: string | null;
  lastName: string | null;
  // Server-side avatar storage key. Only the user service / route layer
  // ever sees this; it is never exposed to clients directly — the route
  // serializes it into a `avatarUrl` reference instead.
  avatarStorageKey: string | null;
  role: UserRole;
  isActive: boolean;
  preferredLanguage: PreferredLanguage;
}

export interface UpdateUserProfileInput {
  fullName?: string;
  firstName?: string;
  lastName?: string;
  preferredLanguage?: PreferredLanguage;
}

/// Thrown when the resulting `fullName` (combine of first/last) exceeds
/// the backend's 120-character limit. The route maps it to a 400.
export class ProfileNameTooLongError extends Error {
  statusCode = 400;
  constructor() {
    super('fullName exceeds the maximum length of 120 characters');
    this.name = 'ProfileNameTooLongError';
  }
}

/// Thrown when the authenticated user does not exist (deleted account).
/// The route maps it to a 404.
export class ProfileUserNotFoundError extends Error {
  statusCode = 404;
  constructor() {
    super('User not found');
    this.name = 'ProfileUserNotFoundError';
  }
}

/**
 * Name content rule shared by first/last name fields:
 * - letters (any script: Latin accents, Arabic, ...) and combining marks,
 * - internal spaces, hyphens, apostrophes, dots (e.g. "Anne-Marie", "O'Brien").
 * Anything else — digits-only names, HTML/scripts, control characters —
 * is rejected. Leading/trailing whitespace is trimmed before validation.
 */
const NAME_PATTERN = /^[\p{L}\p{M}][\p{L}\p{M}\s'\-.]*$/u;

const firstNameSchema = z
  .string()
  .trim()
  .min(1)
  .max(60)
  .regex(NAME_PATTERN, 'Invalid first name');

// Last name is optional: empty string (after trim) means "no last name".
const lastNameSchema = z
  .string()
  .trim()
  .max(60)
  .refine((value) => value === '' || NAME_PATTERN.test(value), {
    message: 'Invalid last name',
  });

/** Validates that only allowed profile fields are provided. */
export const updateProfileSchema = z
  .object({
    // Compatibility: the existing Flutter client may still send the
    // combined value; it is normalized into firstName/lastName.
    fullName: z.string().trim().min(1).max(120).optional(),
    firstName: firstNameSchema.optional(),
    lastName: lastNameSchema.optional(),
    preferredLanguage: z.nativeEnum(PreferredLanguage).optional(),
  })
  .strict();

const userProfileSelect = {
  id: true,
  phone: true,
  fullName: true,
  firstName: true,
  lastName: true,
  avatarStorageKey: true,
  role: true,
  isActive: true,
  preferredLanguage: true,
} as const;

/**
 * Split a combined name into first + last using the same rule the
 * migration backfill uses: the first token is the first name, every
 * remaining token stays in the last name (multi-word last names like
 * "Karim Ben Ali" are preserved). Extra whitespace collapses.
 */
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

/** Combine first/last into the single `fullName`, avoiding double spaces. */
function combineFullName(first: string | null, last: string | null): string {
  const f = first?.trim() ?? '';
  const l = last?.trim() ?? '';
  if (!f) return l;
  if (!l) return f;
  return `${f} ${l}`;
}

export class UserProfileService {
  constructor(private readonly prisma: PrismaClient) {}

  async getProfile(userId: string): Promise<UserProfile | null> {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: userProfileSelect,
    });

    return user;
  }

  /**
   * Update the authenticated user's allowed profile fields.
   *
   * Authoritative behavior: `firstName`/`lastName` are the source of
   * truth and `fullName` is always derived as
   * `combine(firstName, lastName)` on every write that touches the
   * name, so the stored value can never drift from the parts.
   *
   * A `fullName` payload (old client contract) is normalized into
   * first/last parts first. Updates that only touch `preferredLanguage`
   * leave the name fields completely untouched.
   */
  async updateProfile(
    userId: string,
    input: UpdateUserProfileInput,
  ): Promise<UserProfile> {
    return this.prisma.$transaction(async (tx) => {
      const current = await tx.user.findUnique({
        where: { id: userId },
        select: { id: true, fullName: true, firstName: true, lastName: true },
      });
      if (!current) {
        throw new ProfileUserNotFoundError();
      }

      const nameChanged =
        input.fullName !== undefined ||
        input.firstName !== undefined ||
        input.lastName !== undefined;

      let firstName = current.firstName;
      let lastName = current.lastName;
      let fullName = current.fullName;

      if (nameChanged) {
        if (input.fullName !== undefined) {
          const parts = splitFullName(input.fullName);
          firstName = parts.first;
          lastName = parts.last;
        } else {
          if (input.firstName !== undefined) {
            firstName = input.firstName;
          }
          if (input.lastName !== undefined) {
            // Empty (after trim) means "no last name" -> NULL.
            lastName = input.lastName === '' ? null : input.lastName;
          }
        }
        fullName = combineFullName(firstName, lastName);
        if (fullName.length > 120) {
          throw new ProfileNameTooLongError();
        }
      }

      const user = await tx.user.update({
        where: { id: userId },
        data: {
          ...(nameChanged
            ? {
                firstName,
                lastName,
                fullName: fullName === '' ? null : fullName,
              }
            : {}),
          ...(input.preferredLanguage !== undefined
            ? { preferredLanguage: input.preferredLanguage }
            : {}),
        },
        select: userProfileSelect,
      });

      return user;
    });
  }
}
