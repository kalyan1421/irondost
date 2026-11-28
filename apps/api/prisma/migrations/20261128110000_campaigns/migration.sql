-- CreateEnum
CREATE TYPE "CampaignAudience" AS ENUM ('ALL', 'AREA', 'INACTIVE', 'NEVER_ORDERED');

-- CreateEnum
CREATE TYPE "CampaignStatus" AS ENUM ('SCHEDULED', 'SENDING', 'SENT', 'FAILED', 'CANCELLED');

-- CreateTable: push campaigns an admin sends to a group of customers, with an optional image and a link.
CREATE TABLE "campaigns" (
    "id" UUID NOT NULL,
    "title" TEXT NOT NULL,
    "body" TEXT NOT NULL,
    "image_url" TEXT,
    "link" TEXT,
    "audience" "CampaignAudience" NOT NULL,
    "pincodes" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "inactive_days" INTEGER,
    "status" "CampaignStatus" NOT NULL DEFAULT 'SCHEDULED',
    "scheduled_at" TIMESTAMP(3) NOT NULL,
    "started_at" TIMESTAMP(3),
    "sent_at" TIMESTAMP(3),
    "recipient_count" INTEGER NOT NULL DEFAULT 0,
    "delivered_count" INTEGER NOT NULL DEFAULT 0,
    "failed_count" INTEGER NOT NULL DEFAULT 0,
    "no_device_count" INTEGER NOT NULL DEFAULT 0,
    "error" TEXT,
    "created_by_id" UUID NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "campaigns_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "campaigns_title_check" CHECK (char_length("title") BETWEEN 1 AND 65),
    CONSTRAINT "campaigns_body_check" CHECK (char_length("body") BETWEEN 1 AND 240),
    CONSTRAINT "campaigns_area_check" CHECK ("audience" <> 'AREA' OR cardinality("pincodes") > 0),
    CONSTRAINT "campaigns_inactive_check" CHECK ("audience" <> 'INACTIVE' OR "inactive_days" > 0)
);

-- CreateIndex
CREATE INDEX "campaigns_created_at_idx" ON "campaigns"("created_at" DESC);

-- AddForeignKey
ALTER TABLE "campaigns" ADD CONSTRAINT "campaigns_created_by_id_fkey" FOREIGN KEY ("created_by_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
