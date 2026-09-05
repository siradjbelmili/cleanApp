-- Migration: make Reservation.wilayaId optional.
--
-- The client reservation flow now collects GPS coordinates instead of
-- a client-selected Wilaya. The client no longer sends `wilayaId` in
-- the create-reservation request; it is left NULL until the future
-- worker-assignment phase resolves it server-side (e.g. via a Wilaya
-- polygon / centroid table).
--
-- The Wilaya concept itself is preserved: `Wilaya` table, `WorkerProfile.
-- wilayaId`, the `Reservation.wilayaId` column (now nullable) and the
-- `(status, wilayaId)` index remain in place for the worker phase.

ALTER TABLE "Reservation" ALTER COLUMN "wilayaId" DROP NOT NULL;
