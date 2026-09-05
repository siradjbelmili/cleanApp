-- DropIndex
DROP INDEX "OtpChallenge_phone_purpose_createdAt_idx";

-- CreateIndex
CREATE INDEX "OtpChallenge_phone_purpose_lastSentAt_idx" ON "OtpChallenge"("phone", "purpose", "lastSentAt");
