-- CreateIndex
CREATE INDEX "order_items_catalog_item_id_idx" ON "order_items"("catalog_item_id");

-- CreateIndex
CREATE INDEX "orders_delivery_date_idx" ON "orders"("delivery_date");

-- CreateIndex
CREATE INDEX "orders_promotion_id_idx" ON "orders"("promotion_id");

-- CreateIndex
CREATE INDEX "payments_status_captured_at_idx" ON "payments"("status", "captured_at");

-- CreateIndex (hand-written: Prisma has no partial indexes without a preview feature; see the note on Notification)
-- Only unread rows: the unread badge count and "mark all read" for one user.
CREATE INDEX "notifications_user_id_unread_idx" ON "notifications"("user_id") WHERE "read_at" IS NULL;
