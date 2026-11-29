-- AlterTable: an optional cap on how many times a promo code can be used across all customers ("first 200 homes").
-- Additive: existing promotions have no cap.
ALTER TABLE "promotions" ADD COLUMN "max_redemptions" INTEGER;
ALTER TABLE "promotions" ADD CONSTRAINT "promotions_max_redemptions_check" CHECK ("max_redemptions" IS NULL OR "max_redemptions" > 0);
