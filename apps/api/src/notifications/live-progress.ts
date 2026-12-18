import { OrderStatus } from '../generated/prisma/enums.js';

/** Booked, picked up, cleaning, out for delivery, delivered: the lock screen's steps, the same as the app's order timeline. */
export const LIVE_STEPS = 5;

/** Which of the [LIVE_STEPS] an order is on, from 1. Cancelled orders have none. */
export function liveProgressStep(status: OrderStatus): number | null {
  switch (status) {
    case OrderStatus.PENDING:
    case OrderStatus.PICKUP_ASSIGNED:
      return 1;
    case OrderStatus.PICKED_UP:
      return 2;
    case OrderStatus.PROCESSING:
    case OrderStatus.READY_FOR_DELIVERY:
      return 3;
    case OrderStatus.DELIVERY_ASSIGNED:
    case OrderStatus.OUT_FOR_DELIVERY:
      return 4;
    case OrderStatus.DELIVERED:
      return 5;
    default:
      return null;
  }
}

/** Delivered or cancelled: the progress is over and comes off the lock screen. */
export function isFinalStatus(status: OrderStatus): boolean {
  return status === OrderStatus.DELIVERED || status === OrderStatus.CANCELLED;
}
