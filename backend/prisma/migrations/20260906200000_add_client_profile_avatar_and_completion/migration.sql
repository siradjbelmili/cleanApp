-- AlterTable
ALTER TABLE "User" ADD COLUMN     "avatarStorageKey" TEXT,
ADD COLUMN     "firstName" TEXT,
ADD COLUMN     "lastName" TEXT;

-- AlterTable
ALTER TABLE "Reservation" ADD COLUMN     "completedAt" TIMESTAMP(3);

-- Backfill firstName/lastName from existing fullName values so no
-- existing user loses their name:
--   "Siradj Belmili"      -> first = "Siradj", last = "Belmili"
--   "Abdel Karim Ben Ali" -> first = "Abdel",  last = "Karim Ben Ali"
--   "Siradj"              -> first = "Siradj", last = NULL
-- Rows with NULL/blank fullName keep NULL name parts.
--
-- The last-name guard (`<> trim("fullName")`) skips single-token names
-- because PostgreSQL's regexp_replace returns the input unchanged when
-- the pattern does not match.
UPDATE "User"
SET "firstName" = regexp_replace(trim("fullName"), '^(\S+).*$', '\1')
WHERE "fullName" IS NOT NULL
  AND trim("fullName") <> '';

UPDATE "User"
SET "lastName" = trim(regexp_replace(trim("fullName"), '^\S+\s+(.*)$', '\1'))
WHERE "fullName" IS NOT NULL
  AND trim("fullName") <> ''
  AND regexp_replace(trim("fullName"), '^\S+\s+(.*)$', '\1') <> trim("fullName");