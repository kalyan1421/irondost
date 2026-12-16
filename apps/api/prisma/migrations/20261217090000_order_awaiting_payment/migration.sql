-- App orders paid online are not placed until the payment is captured. Additive only: one column with a default and an index.

-- AlterTable
ALTER TABLE "orders" ADD COLUMN     "awaiting_payment" BOOLEAN NOT NULL DEFAULT false;

-- CreateIndex
CREATE INDEX "orders_awaiting_payment_created_at_idx" ON "orders"("awaiting_payment", "created_at");
