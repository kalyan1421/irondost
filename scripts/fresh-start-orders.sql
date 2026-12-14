-- Fresh start: removes every order and what hangs off it. Keeps users, addresses, partners, catalogue, prices,
-- settings, banners, promotions and referral links.
--
-- NOT REVERSIBLE. Take a Supabase backup (Database > Backups) or a pg_dump first.
-- Run in the Supabase SQL editor on the LIVE project only on purpose. It is one transaction: if anything fails,
-- nothing is deleted. The last SELECT shows the counts left behind (all should be 0 except what is listed as kept).
-- Photo files in the storage bucket are left alone; only the database rows are removed.

BEGIN;

-- Restrict-protected children first (payments point at cash handovers; refunds, issues and payments point at orders).
DELETE FROM refunds;
DELETE FROM payments;
DELETE FROM cash_handovers;
DELETE FROM order_issue_messages;
DELETE FROM order_issues;

-- Notifications and push records about orders (push_deliveries.order_id is SET NULL, so delete them explicitly).
DELETE FROM push_deliveries WHERE order_id IS NOT NULL;
DELETE FROM notifications WHERE data ? 'orderId';

-- Audit rows about orders.
DELETE FROM audit_logs WHERE entity IN ('Order', 'order', 'orders', 'Payment', 'payment', 'CashHandover', 'OrderIssue', 'Refund');

-- Orders. Items, events, dispatch offers, adjustments, ratings and care/intake/delivery photo rows cascade;
-- referrals.first_order_id is set to null (the referral link itself stays).
DELETE FROM orders;

-- Next order is LD001001 again (sequence starts at 1001 in the first migration).
ALTER SEQUENCE order_number_seq RESTART WITH 1001;

SELECT
  (SELECT count(*) FROM orders)              AS orders,
  (SELECT count(*) FROM order_items)         AS order_items,
  (SELECT count(*) FROM order_events)        AS order_events,
  (SELECT count(*) FROM payments)            AS payments,
  (SELECT count(*) FROM cash_handovers)      AS cash_handovers,
  (SELECT count(*) FROM order_issues)        AS order_issues,
  (SELECT count(*) FROM users)               AS users_kept,
  (SELECT count(*) FROM addresses)           AS addresses_kept,
  (SELECT count(*) FROM referrals)           AS referrals_kept;

COMMIT;
