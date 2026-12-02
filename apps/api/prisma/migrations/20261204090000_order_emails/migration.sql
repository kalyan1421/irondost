-- New-order emails to the team, sent through Resend. Additive only: three settings columns with defaults. Ships OFF
-- (order_email_enabled = false, no recipients); recipients are entered in admin after deploy. The Resend key and the
-- sender address are server environment variables, never stored here. Applied at container start by
-- `prisma migrate deploy`.

-- AlterTable
ALTER TABLE "business_settings" ADD COLUMN     "order_email_enabled" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN     "order_email_recipients" TEXT[] DEFAULT ARRAY[]::TEXT[],
ADD COLUMN     "order_email_subject" TEXT NOT NULL DEFAULT 'New order {orderNumber} · {total}';

-- ── CHECKs ──
ALTER TABLE "business_settings" ADD CONSTRAINT "business_settings_order_email_recipients_check"
  CHECK (cardinality("order_email_recipients") <= 10);
ALTER TABLE "business_settings" ADD CONSTRAINT "business_settings_order_email_subject_check"
  CHECK (char_length("order_email_subject") BETWEEN 1 AND 120);
