-- G28 pay after delivery: dues reminders and waivers on orders, shop-QR (UPI) payments, how a handover was given, and the
-- rider cash soft cap. Additive only: one new enum, one new enum value, nullable columns and columns with a default.

-- CreateEnum
CREATE TYPE "CashHandoverMethod" AS ENUM ('CASH', 'UPI');

-- AlterEnum
ALTER TYPE "PaymentProvider" ADD VALUE 'UPI_SHOP';

-- AlterTable
ALTER TABLE "business_settings" ADD COLUMN     "cash_soft_cap_paise" INTEGER NOT NULL DEFAULT 500000;

-- AlterTable
ALTER TABLE "cash_handovers" ADD COLUMN     "method" "CashHandoverMethod" NOT NULL DEFAULT 'CASH';

-- AlterTable
ALTER TABLE "orders" ADD COLUMN     "dues_reminded_24_at" TIMESTAMP(3),
ADD COLUMN     "dues_reminded_72_at" TIMESTAMP(3),
ADD COLUMN     "dues_waived_at" TIMESTAMP(3),
ADD COLUMN     "dues_waived_by_id" UUID,
ADD COLUMN     "dues_waived_reason" TEXT;

-- AddForeignKey
ALTER TABLE "orders" ADD CONSTRAINT "orders_dues_waived_by_id_fkey" FOREIGN KEY ("dues_waived_by_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- A waiver is complete or absent: when, who and why are all set, or all null. The staff member cannot be deleted while
-- an order records their waiver (RESTRICT), so the three never part.
ALTER TABLE "orders" ADD CONSTRAINT "orders_dues_waived_check" CHECK (
  ("dues_waived_at" IS NULL AND "dues_waived_by_id" IS NULL AND "dues_waived_reason" IS NULL)
  OR ("dues_waived_at" IS NOT NULL AND "dues_waived_by_id" IS NOT NULL AND "dues_waived_reason" IS NOT NULL)
);

-- 0 turns the cap off.
ALTER TABLE "business_settings" ADD CONSTRAINT "business_settings_cash_soft_cap_check" CHECK ("cash_soft_cap_paise" >= 0);

-- The dues list, the dues block at checkout and the reminder job read delivered orders that still owe money.
CREATE INDEX "orders_dues_idx" ON "orders" ("delivered_at") WHERE "status" = 'DELIVERED' AND "paid_paise" < "total_paise" AND "dues_waived_at" IS NULL;
