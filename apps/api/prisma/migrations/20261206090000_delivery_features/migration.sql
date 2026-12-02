-- G9 delivery features: proof photo at delivery, end-of-day cash handover, day route (no schema change).
-- Additive only: a new enum, two new tables and nullable columns on payments and business_settings. Safe on live data.
-- business_settings.cash_handover_from takes the moment this runs, so cash partners collected before handovers existed
-- is not asked for in a handover.

-- CreateEnum
CREATE TYPE "CashHandoverStatus" AS ENUM ('PENDING', 'RECEIVED', 'DISPUTED');

-- AlterTable
ALTER TABLE "business_settings" ADD COLUMN     "cash_handover_from" TIMESTAMP(3) DEFAULT CURRENT_TIMESTAMP;
-- The column is a UTC timestamp without a zone (as Prisma stores them), while CURRENT_TIMESTAMP above follows the session's
-- zone: set it to the UTC moment explicitly.
UPDATE "business_settings" SET "cash_handover_from" = (now() AT TIME ZONE 'UTC');

-- AlterTable
ALTER TABLE "payments" ADD COLUMN     "cash_handover_id" UUID;

-- CreateTable
CREATE TABLE "order_delivery_photos" (
    "id" UUID NOT NULL,
    "order_id" UUID,
    "uploaded_by_id" UUID NOT NULL,
    "key" TEXT NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "order_delivery_photos_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "cash_handovers" (
    "id" UUID NOT NULL,
    "driver_id" UUID NOT NULL,
    "business_date" DATE NOT NULL,
    "amount_paise" INTEGER NOT NULL,
    "status" "CashHandoverStatus" NOT NULL DEFAULT 'PENDING',
    "received_amount_paise" INTEGER,
    "received_by_id" UUID,
    "received_at" TIMESTAMP(3),
    "note" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "cash_handovers_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "order_delivery_photos_key_key" ON "order_delivery_photos"("key");

-- CreateIndex
CREATE INDEX "order_delivery_photos_order_id_idx" ON "order_delivery_photos"("order_id");

-- CreateIndex
CREATE INDEX "order_delivery_photos_uploaded_by_id_created_at_idx" ON "order_delivery_photos"("uploaded_by_id", "created_at");

-- CreateIndex
CREATE INDEX "cash_handovers_status_created_at_idx" ON "cash_handovers"("status", "created_at" DESC);

-- CreateIndex
CREATE INDEX "cash_handovers_driver_id_business_date_idx" ON "cash_handovers"("driver_id", "business_date");

-- CreateIndex
CREATE INDEX "payments_collected_by_id_cash_handover_id_idx" ON "payments"("collected_by_id", "cash_handover_id");

-- CreateIndex
CREATE INDEX "payments_cash_handover_id_idx" ON "payments"("cash_handover_id");

-- AddForeignKey
ALTER TABLE "payments" ADD CONSTRAINT "payments_cash_handover_id_fkey" FOREIGN KEY ("cash_handover_id") REFERENCES "cash_handovers"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_delivery_photos" ADD CONSTRAINT "order_delivery_photos_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "orders"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_delivery_photos" ADD CONSTRAINT "order_delivery_photos_uploaded_by_id_fkey" FOREIGN KEY ("uploaded_by_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "cash_handovers" ADD CONSTRAINT "cash_handovers_driver_id_fkey" FOREIGN KEY ("driver_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "cash_handovers" ADD CONSTRAINT "cash_handovers_received_by_id_fkey" FOREIGN KEY ("received_by_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- Hand-written CHECKs (Prisma does not model them; the drift check ignores them).
ALTER TABLE "cash_handovers" ADD CONSTRAINT "cash_handovers_amount_paise_check" CHECK ("amount_paise" > 0);
ALTER TABLE "cash_handovers" ADD CONSTRAINT "cash_handovers_received_amount_paise_check" CHECK ("received_amount_paise" IS NULL OR "received_amount_paise" >= 0);
ALTER TABLE "cash_handovers" ADD CONSTRAINT "cash_handovers_note_check" CHECK ("note" IS NULL OR char_length("note") <= 300);
