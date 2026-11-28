import { fromDbDate, slotStart } from '../common/time.js';
import type { TimeSlot } from '../generated/prisma/enums.js';

/**
 * An order's turnaround: the slowest service in the basket. A category without its own value follows the business-wide
 * minimum. An empty basket gets the business-wide minimum.
 */
export function orderTurnaround(categories: readonly { turnaroundHours: number | null }[], defaultHours: number): number {
  if (categories.length === 0) return defaultHours;
  return Math.max(...categories.map((c) => c.turnaroundHours ?? defaultHours));
}

/** True when the booked delivery starts sooner after the pickup than the order's turnaround allows (old orders: never). */
export function deliveryTooSoon(o: {
  turnaroundHours: number | null;
  pickupDate: Date;
  pickupSlot: TimeSlot;
  deliveryDate: Date;
  deliverySlot: TimeSlot;
}): boolean {
  if (o.turnaroundHours === null) return false;
  const earliest = slotStart(fromDbDate(o.pickupDate), o.pickupSlot).getTime() + o.turnaroundHours * 3_600_000;
  return slotStart(fromDbDate(o.deliveryDate), o.deliverySlot).getTime() < earliest;
}
