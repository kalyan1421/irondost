-- Live order progress: Android phones that draw it themselves, and iOS Live Activities per order.
ALTER TABLE "devices" ADD COLUMN "live_progress" BOOLEAN NOT NULL DEFAULT false;

CREATE TABLE "order_live_activities" (
    "order_id" UUID NOT NULL,
    "fcm_token" TEXT NOT NULL,
    "activity_token" TEXT NOT NULL,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "order_live_activities_pkey" PRIMARY KEY ("order_id","fcm_token")
);

ALTER TABLE "order_live_activities" ADD CONSTRAINT "order_live_activities_order_id_fkey" FOREIGN KEY ("order_id") REFERENCES "orders"("id") ON DELETE CASCADE ON UPDATE CASCADE;
