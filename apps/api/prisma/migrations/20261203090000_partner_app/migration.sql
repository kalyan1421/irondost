-- Delivery partner web app (partner.irondost.in): how legs reach partners, and the customer's delivery code.
-- Additive only. Dispatch stays on automatic offers (OFFERS) until staff choose another mode in admin Settings → Dispatch.
-- Applied at container start by `prisma migrate deploy`.

-- CreateEnum
CREATE TYPE "DispatchMode" AS ENUM ('OFFERS', 'MANUAL', 'SINGLE_PARTNER');

-- AlterTable
ALTER TABLE "orders" ADD COLUMN     "delivered_without_code_reason" TEXT,
ADD COLUMN     "delivery_code" CHAR(4),
ADD COLUMN     "delivery_code_attempts" INTEGER NOT NULL DEFAULT 0;

-- AlterTable
ALTER TABLE "business_settings" ADD COLUMN     "dispatch_mode" "DispatchMode" NOT NULL DEFAULT 'OFFERS',
ADD COLUMN     "single_partner_id" UUID;

-- AddForeignKey
-- No CHECK ties SINGLE_PARTNER to a partner: removing that user sets the column to null, and dispatch then falls back to
-- staff assignment (the API refuses to save SINGLE_PARTNER without an active partner).
ALTER TABLE "business_settings" ADD CONSTRAINT "business_settings_single_partner_id_fkey" FOREIGN KEY ("single_partner_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- ── CHECKs ──
ALTER TABLE "orders" ADD CONSTRAINT "orders_delivery_code_check" CHECK ("delivery_code" ~ '^[0-9]{4}$');
ALTER TABLE "orders" ADD CONSTRAINT "orders_delivery_code_attempts_check" CHECK ("delivery_code_attempts" BETWEEN 0 AND 100);

-- ── Data: every order still on its way gets a code, so the partner can finish it in the new flow. ──
-- Delivered and cancelled orders keep none. random() is fine here: the code proves a handover, it is not a secret key.
UPDATE "orders"
SET "delivery_code" = lpad(floor(random() * 10000)::int::text, 4, '0')
WHERE "status" NOT IN ('DELIVERED', 'CANCELLED');
