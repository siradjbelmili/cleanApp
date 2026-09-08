-- WorkerProfile: verification lifecycle + aggregate foundation
-- ------------------------------------------------------------
-- Replaces the boolean `isVerified` with a three-state
-- WorkerVerificationStatus (PENDING/APPROVED/REJECTED) so a worker
-- profile can also represent a pending application, and adds the
-- server-maintained rating/jobs aggregate columns.

-- CreateEnum
CREATE TYPE "WorkerVerificationStatus" AS ENUM ('PENDING', 'APPROVED', 'REJECTED');

-- Add the new status column (PENDING is the default for new records).
ALTER TABLE "WorkerProfile" ADD COLUMN "verificationStatus" "WorkerVerificationStatus" NOT NULL DEFAULT 'PENDING';

-- Backfill existing rows: a previously verified profile becomes
-- APPROVED; everything else stays PENDING. (No WorkerProfile rows exist
-- in practice yet; this keeps any existing data honest.)
UPDATE "WorkerProfile" SET "verificationStatus" = 'APPROVED' WHERE "isVerified" = true;

-- Drop the boolean column and its lookup index.
DROP INDEX "WorkerProfile_wilayaId_isVerified_isAvailable_idx";
ALTER TABLE "WorkerProfile" DROP COLUMN "isVerified";

-- Aggregate foundation columns (server-maintained only; clients can
-- never write them). ratingAverage 0 / ratingCount 0 means "no ratings
-- yet" — the API serializes null when ratingCount is 0.
ALTER TABLE "WorkerProfile"
    ADD COLUMN "ratingAverage" DOUBLE PRECISION NOT NULL DEFAULT 0,
    ADD COLUMN "ratingCount" INTEGER NOT NULL DEFAULT 0,
    ADD COLUMN "completedJobsCount" INTEGER NOT NULL DEFAULT 0;

-- Recreate the lookup index on the new status column.
CREATE INDEX "WorkerProfile_wilayaId_verificationStatus_isAvailable_idx"
    ON "WorkerProfile"("wilayaId", "verificationStatus", "isAvailable");
