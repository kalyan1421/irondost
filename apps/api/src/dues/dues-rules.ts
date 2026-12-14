import { OrderStatus, PaymentProvider } from '../generated/prisma/enums.js';

/**
 * Pay after delivery: the rules for what a customer still owes, as plain functions so they are easy to test.
 * Money is integer paise.
 */

export const DUE_STATES = ['NONE', 'PAY_AT_DELIVERY', 'DUE_AFTER_DELIVERY'] as const;
/** NONE: nothing to pay now. PAY_AT_DELIVERY: money is due and the order is not delivered yet. DUE_AFTER_DELIVERY: delivered, and still unpaid. */
export type DueState = (typeof DUE_STATES)[number];

const HOUR_MS = 60 * 60 * 1000;
const DAY_MS = 24 * HOUR_MS;

/** Hours after delivery when the reminders go out, one each. */
export const REMINDER_STAGES = [24, 72] as const;
export type ReminderStage = (typeof REMINDER_STAGES)[number];

interface Money {
  totalPaise: number;
  paidPaise: number;
}

/** Money still due: total less paid, never below 0. A refund does not add to it (it is tracked apart from paidPaise). */
export function duePaise(o: Money): number {
  return Math.max(0, o.totalPaise - o.paidPaise);
}

interface DuesOrder extends Money {
  status: OrderStatus;
  duesWaivedAt: Date | null;
}

/** In dues: delivered, money still due, and not waived. A cancelled or not yet delivered order is never in dues. */
export function isInDues(o: DuesOrder): boolean {
  return o.status === OrderStatus.DELIVERED && duePaise(o) > 0 && o.duesWaivedAt === null;
}

export function dueStateOf(o: DuesOrder & { paymentMethod?: string }): DueState {
  if (isInDues(o)) return 'DUE_AFTER_DELIVERY';
  // Cash or UPI at the door: a pay-on-delivery order that is still on its way and owes money.
  if (o.status !== OrderStatus.DELIVERED && o.status !== OrderStatus.CANCELLED && o.paymentMethod === 'COD' && duePaise(o) > 0) {
    return 'PAY_AT_DELIVERY';
  }
  return 'NONE';
}

/** Whole days since delivery (0 on the day itself). */
export function daysOverdue(deliveredAt: Date, now: Date): number {
  return Math.max(0, Math.floor((now.getTime() - deliveredAt.getTime()) / DAY_MS));
}

/** The deliveredAt cutoff for "at least N days overdue". */
export function overdueCutoff(minDaysOverdue: number, now: Date): Date {
  return new Date(now.getTime() - minDaysOverdue * DAY_MS);
}

interface Remindable extends DuesOrder {
  deliveredAt: Date | null;
  duesReminded24At: Date | null;
  duesReminded72At: Date | null;
}

/**
 * Which reminder an order is due, if any: 24 h after delivery, then 72 h, each once. When the job was late and both are
 * due at once (nothing sent yet), only the 72 h one goes (the caller marks both as sent). Orders whose payment is in
 * transit (a UPI shop payment waiting for staff) are not reminded.
 */
export function reminderStage(o: Remindable, now: Date, hasPendingUpi = false): ReminderStage | null {
  if (!isInDues(o) || !o.deliveredAt || hasPendingUpi) return null;
  const age = now.getTime() - o.deliveredAt.getTime();
  if (age >= 72 * HOUR_MS && o.duesReminded72At === null) return 72;
  if (age >= 24 * HOUR_MS && age < 72 * HOUR_MS && o.duesReminded24At === null) return 24;
  return null;
}

/** A pending UPI shop payment for the whole amount due counts as collected, so the partner can finish the delivery. */
export function upiCoversDue(duePaiseNow: number, pendingUpiPaise: number): boolean {
  return duePaiseNow > 0 && pendingUpiPaise >= duePaiseNow;
}

export const MIX_BUCKETS = ['ONLINE_BEFORE_ARRIVAL', 'UPI_AT_DOOR', 'UPI_SHOP', 'CASH', 'WAIVED'] as const;
export type MixBucket = (typeof MIX_BUCKETS)[number];

/**
 * How a confirmed payment reached us. An online (Razorpay) payment made after the partner picked the clothes up is a
 * payment at the door (the customer paid by UPI when asked); before that it came in ahead of the partner's arrival.
 */
export function mixBucket(
  payment: { provider: PaymentProvider; capturedAt: Date | null },
  order: { pickedUpAt: Date | null },
): Exclude<MixBucket, 'WAIVED'> {
  if (payment.provider === PaymentProvider.CASH) return 'CASH';
  if (payment.provider === PaymentProvider.UPI_SHOP) return 'UPI_SHOP';
  const paidAfterPickup = order.pickedUpAt !== null && payment.capturedAt !== null && payment.capturedAt > order.pickedUpAt;
  return paidAfterPickup ? 'UPI_AT_DOOR' : 'ONLINE_BEFORE_ARRIVAL';
}

/** Days from delivery to the money arriving, to one decimal. */
export function daysToCollect(deliveredAt: Date, collectedAt: Date): number {
  return Math.round(((collectedAt.getTime() - deliveredAt.getTime()) / DAY_MS) * 10) / 10;
}
