-- Express (next-day) orders: settings, a per-category "Express allowed" flag, and the Express flag and charge on orders.
-- Additive only: columns with defaults and CHECKs. Express ships OFF (express_enabled = false) and no category allows it,
-- so nothing changes for existing orders or for apps that never send `express`. Applied at container start by
-- `prisma migrate deploy`.

-- AlterTable
ALTER TABLE "business_settings" ADD COLUMN     "express_enabled" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN     "express_min_fee_paise" INTEGER NOT NULL DEFAULT 3000,
ADD COLUMN     "express_surcharge_percent" INTEGER NOT NULL DEFAULT 50,
ADD COLUMN     "express_turnaround_hours" INTEGER NOT NULL DEFAULT 24;

-- AlterTable
ALTER TABLE "catalog_categories" ADD COLUMN     "express_allowed" BOOLEAN NOT NULL DEFAULT false;

-- AlterTable
ALTER TABLE "orders" ADD COLUMN     "express_fee_paise" INTEGER NOT NULL DEFAULT 0,
ADD COLUMN     "is_express" BOOLEAN NOT NULL DEFAULT false;

-- ── CHECKs ──
ALTER TABLE "business_settings" ADD CONSTRAINT "business_settings_express_turnaround_hours_check"
  CHECK ("express_turnaround_hours" BETWEEN 1 AND 168);
ALTER TABLE "business_settings" ADD CONSTRAINT "business_settings_express_surcharge_percent_check"
  CHECK ("express_surcharge_percent" BETWEEN 0 AND 300);
ALTER TABLE "business_settings" ADD CONSTRAINT "business_settings_express_min_fee_paise_check"
  CHECK ("express_min_fee_paise" >= 0);
ALTER TABLE "orders" ADD CONSTRAINT "orders_express_fee_paise_check" CHECK ("express_fee_paise" >= 0);
-- Only an Express order carries an Express charge.
ALTER TABLE "orders" ADD CONSTRAINT "orders_express_fee_only_when_express_check"
  CHECK ("is_express" OR "express_fee_paise" = 0);

-- ── Data: laundry and ironing can be Express; dry cleaning and home & bulky never. ──
-- Matches on the live catalogue's slugs; a database without them (a fresh one) is simply not changed. Express itself stays
-- off (express_enabled = false) until staff switch it on in admin.
UPDATE "catalog_categories" SET "express_allowed" = true WHERE "slug" IN ('wash-and-iron', 'wash-and-fold', 'ironing');
