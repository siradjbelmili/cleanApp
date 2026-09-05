-- CreateTable
CREATE TABLE "RegistrationProof" (
    "id" TEXT NOT NULL,
    "phone" TEXT NOT NULL,
    "token" TEXT NOT NULL,
    "expiresAt" TIMESTAMP(3) NOT NULL,
    "usedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "RegistrationProof_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "RegistrationProof_token_key" ON "RegistrationProof"("token");

-- CreateIndex
CREATE INDEX "RegistrationProof_phone_idx" ON "RegistrationProof"("phone");

-- CreateIndex
CREATE INDEX "RegistrationProof_expiresAt_idx" ON "RegistrationProof"("expiresAt");
