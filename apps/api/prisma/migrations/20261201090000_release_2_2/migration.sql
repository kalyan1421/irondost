-- Release 2.2: referral, order rating, per-service turnaround, intake receipt, insights, notification settings.
-- Additive only: new enums, tables, nullable columns or columns with defaults, CHECKs and one seeded system promotion.
-- No renames, no drops. Applied at container start by `prisma migrate deploy`.

-- CreateEnum
CREATE TYPE "ReferralStatus" AS ENUM ('PENDING', 'QUALIFIED', 'REWARDED', 'VOID');

-- CreateEnum
CREATE TYPE "PromotionKind" AS ENUM ('PUBLIC', 'REFERRAL_FRIEND', 'REFERRAL_REWARD');

-- AlterTable
ALTER TABLE "users" ADD COLUMN     "is_test" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN     "offers_push" BOOLEAN NOT NULL DEFAULT true,
ADD COLUMN     "referral_code" TEXT;

-- AlterTable
ALTER TABLE "catalog_categories" ADD COLUMN     "turnaround_hours" INTEGER;

-- AlterTable
ALTER TABLE "promotions" ADD COLUMN     "kind" "PromotionKind" NOT NULL DEFAULT 'PUBLIC',
ADD COLUMN     "owner_id" UUID;

-- AlterTable
ALTER TABLE "orders" ADD COLUMN     "intake_at" TIMESTAMP(3),
ADD COLUMN     "intake_by_id" UUID,
ADD COLUMN     "intake_count" INTEGER,
ADD COLUMN     "intake_note" TEXT,
ADD COLUMN     "referral_code" TEXT,
ADD COLUMN     "turnaround_hours" INTEGER;

-- CreateTable
CREATE TABLE "referrals" (
    "id" UUID NOT NULL,
    "referrer_id" UUID NOT NULL,
    "referred_id" UUID NOT NULL,
    "referred_phone_hash" TEXT NOT NULL,
    "code" TEXT NOT NULL,
    "first_order_id" UUID,
    "status" "ReferralStatus" NOT NULL DEFAULT 'PENDING',
    "reward_promotion_id" UUID,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "rewarded_at" TIMESTAMP(3),

    CONSTRAINT "referrals_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "order_ratings" (
    "id" UUID NOT NULL,
    "order_id" UUID NOT NULL,
    "customer_id" UUID NOT NULL,
    "stars" INTEGER NOT NULL,
    "comment" TEXT,
    "pickup_driver_id" UUID,
    "delivery_driver_id" UUID,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "order_ratings_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "order_intake_photos" (
    "id" UUID NOT NULL,
    "order_id" UUID,
    "uploaded_by_id" UUID NOT NULL,
    "key" TEXT NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "order_intake_photos_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "referrals_referred_id_key" ON "referrals"("referred_id");

-- CreateIndex
CREATE UNIQUE INDEX "referrals_referred_phone_hash_key" ON "referrals"("referred_phone_hash");

-- CreateIndex
CREATE UNIQUE INDEX "referrals_first_order_id_key" ON "referrals"("first_order_id");

-- CreateIndex
CREATE UNIQUE INDEX "referrals_reward_promotion_id_key" ON "referrals"("reward_promotion_id");

-- CreateIndex
CREATE INDEX "referrals_referrer_id_idx" ON "referrals"("referrer_id");

-- CreateIndex
CREATE UNIQUE INDEX "order_ratings_order_id_key" ON "order_ratings"("order_id");

-- CreateIndex
CREATE INDEX "order_ratings_created_at_idx" ON "order_ratings"("created_at" DESC);

-- CreateIndex
CREATE INDEX "order_ratings_stars_idx" ON "order_ratings"("stars");

-- CreateIndex
CREATE UNIQUE INDEX "order_intake_photos_key_key" ON "order_intake_photos"("key");

-- CreateIndex
CREATE INDEX "order_intake_photos_order_id_idx" ON "order_intake_photos"("order_id");

-- CreateIndex
CREATE UNIQUE INDEX "users_referral_code_key" ON "users"("referral_code");

-- CreateIndex
CREATE INDEX "promotions_owner_id_idx" ON "promotions"("owner_id");

-- CreateIndex
CREATE INDEX "orders_delivered_at_idx" ON "orders"("delivered_at");

-- AddForeignKey
ALTER TABLE "promotions" ADD CONSTRAINT "promotions_owner_id_fkey" FOREIGN KEY ("owner_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "orders" ADD CONSTRAINT "orders_intake_by_id_fkey" FOREIGN KEY ("intake_by_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "referrals" ADD CONSTRAINT "referrals_referrer_id_fkey" FOREIGN KEY ("referrer_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "referrals" ADD CONSTRAINT "referrals_referred_id_fkey" FOREIGN KEY ("referred_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "referrals" ADD CONSTRAINT "referrals_first_order_id_fkey" FOREIGN KEY ("first_order_id") REFERENCES "orders"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "referrals" ADD CONSTRAINT "referrals_reward_promotion_id_fkey" FOREIGN KEY ("reward_promotion_id") REFERENCES "promotions"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_ratings" ADD CONSTRAINT "order_ratings_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "orders"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_ratings" ADD CONSTRAINT "order_ratings_customer_id_fkey" FOREIGN KEY ("customer_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_ratings" ADD CONSTRAINT "order_ratings_pickup_driver_id_fkey" FOREIGN KEY ("pickup_driver_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_ratings" ADD CONSTRAINT "order_ratings_delivery_driver_id_fkey" FOREIGN KEY ("delivery_driver_id") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_intake_photos" ADD CONSTRAINT "order_intake_photos_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "orders"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "order_intake_photos" ADD CONSTRAINT "order_intake_photos_uploaded_by_id_fkey" FOREIGN KEY ("uploaded_by_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;


-- Campaigns: a retried "send" request carries the same id and gets the campaign it already created.
ALTER TABLE "campaigns" ADD COLUMN "client_request_id" UUID;
CREATE UNIQUE INDEX "campaigns_client_request_id_key" ON "campaigns"("client_request_id");

-- ── CHECKs ──
ALTER TABLE "catalog_categories" ADD CONSTRAINT "catalog_categories_turnaround_hours_check"
  CHECK ("turnaround_hours" IS NULL OR "turnaround_hours" BETWEEN 1 AND 168);
ALTER TABLE "orders" ADD CONSTRAINT "orders_turnaround_hours_check"
  CHECK ("turnaround_hours" IS NULL OR "turnaround_hours" BETWEEN 1 AND 168);
ALTER TABLE "orders" ADD CONSTRAINT "orders_intake_count_check"
  CHECK ("intake_count" IS NULL OR "intake_count" >= 0);
ALTER TABLE "orders" ADD CONSTRAINT "orders_intake_note_check"
  CHECK ("intake_note" IS NULL OR char_length("intake_note") <= 300);
ALTER TABLE "orders" ADD CONSTRAINT "orders_referral_code_check"
  CHECK ("referral_code" IS NULL OR char_length("referral_code") BETWEEN 1 AND 32);
ALTER TABLE "users" ADD CONSTRAINT "users_referral_code_check"
  CHECK ("referral_code" IS NULL OR "referral_code" ~ '^[A-Z0-9_-]{4,32}$');
ALTER TABLE "order_ratings" ADD CONSTRAINT "order_ratings_stars_check" CHECK ("stars" BETWEEN 1 AND 5);
ALTER TABLE "order_ratings" ADD CONSTRAINT "order_ratings_comment_check"
  CHECK ("comment" IS NULL OR char_length("comment") <= 500);
ALTER TABLE "referrals" ADD CONSTRAINT "referrals_not_self_check" CHECK ("referrer_id" <> "referred_id");
-- A personal reward code always has an owner; a public code never has one.
ALTER TABLE "promotions" ADD CONSTRAINT "promotions_owner_kind_check"
  CHECK (("kind" = 'REFERRAL_REWARD') = ("owner_id" IS NOT NULL));

-- ── Seed: the system promotion a friend's referral code applies (₹50 off a first order of ₹200 or more). ──
-- Not listed in Offers (kind REFERRAL_FRIEND). Its code has a hyphen, which admin-made codes cannot (A–Z0–9 only), so it
-- never collides with or takes over a promotion staff created. Staff may switch it off in admin.
INSERT INTO "promotions" (
  "id", "code", "title", "description", "discount_type", "discount_value", "min_order_paise",
  "per_customer_limit", "valid_from", "valid_to", "is_active", "kind", "created_at", "updated_at"
) VALUES (
  gen_random_uuid(), 'REFERRAL-FRIEND', 'Friend''s referral: ₹50 off', '₹50 off your first order of ₹200 or more, through a friend''s code.',
  'FLAT', 5000, 20000, 1, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP + INTERVAL '10 years', true, 'REFERRAL_FRIEND',
  CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
) ON CONFLICT ("code") DO NOTHING;
