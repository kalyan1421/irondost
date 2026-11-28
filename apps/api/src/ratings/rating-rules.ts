import { OrderStatus } from '../generated/prisma/enums.js';

/** A delivered order can be rated, or its rating changed, for this many days after delivery. */
export const RATING_WINDOW_DAYS = 14;
/** The longest rating comment, in characters (a CHECK in the database says the same). */
export const RATING_COMMENT_MAX = 500;

/** True while the customer may rate the order: delivered, and within the rating window. */
export function canRate(status: OrderStatus, deliveredAt: Date | null, now: Date): boolean {
  if (status !== OrderStatus.DELIVERED || !deliveredAt) return false;
  return now.getTime() - deliveredAt.getTime() <= RATING_WINDOW_DAYS * 86_400_000;
}
