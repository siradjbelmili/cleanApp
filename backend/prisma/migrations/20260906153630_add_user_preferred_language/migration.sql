-- Migration: add a persistent UI language preference to User.
--
-- Adds the `PreferredLanguage` enum (FR / EN / AR) and a non-nullable
-- `User.preferredLanguage` column defaulting to `FR`, the app's current
-- primary language. Because the column is NOT NULL with a default, the
-- ALTER TABLE backfills every existing user with `FR` in the same
-- statement — no user is ever left with a NULL language, and newly
-- created users inherit the default too.
--
-- This is a purely additive change: no existing table, column, index,
-- or enum value is modified or dropped.

-- CreateEnum
CREATE TYPE "PreferredLanguage" AS ENUM ('FR', 'EN', 'AR');

-- AlterTable
ALTER TABLE "User" ADD COLUMN "preferredLanguage" "PreferredLanguage" NOT NULL DEFAULT 'FR';
