import { randomInt } from 'node:crypto';
import { OrderStatus } from '../generated/prisma/enums.js';
import type { ActorKind } from './order-state.js';

/**
 * The customer's 4-digit delivery code: proof of handover. The partner types it in to mark an order Delivered.
 * Set when the order is placed; shown to the customer once the order is ready to come back, and sent in the
 * "Out for delivery" push. Partners never see it.
 */
export const DELIVERY_CODE_PATTERN = /^[0-9]{4}$/;

/** Wrong codes a partner may type before the code locks and staff must finish the delivery in admin. */
export const DELIVERY_CODE_MAX_ATTEMPTS = 5;

/** The customer sees the code from the moment the order is ready until it is delivered. */
export const DELIVERY_CODE_VISIBLE_TO_CUSTOMER: readonly OrderStatus[] = [
  OrderStatus.READY_FOR_DELIVERY,
  OrderStatus.DELIVERY_ASSIGNED,
  OrderStatus.OUT_FOR_DELIVERY,
];

/** A random code from 0000 to 9999. */
export function newDeliveryCode(): string {
  return String(randomInt(0, 10_000)).padStart(4, '0');
}

interface CodeFields {
  status: OrderStatus;
  deliveryCode: string | null;
  deliveryCodeAttempts: number;
}

/** The code as a viewer may see it: staff always, the customer only while it is on its way back, partners never. */
export function visibleDeliveryCode(o: CodeFields, viewer: ActorKind): string | null {
  if (viewer === 'ADMIN') return o.deliveryCode;
  if (viewer === 'CUSTOMER') return DELIVERY_CODE_VISIBLE_TO_CUSTOMER.includes(o.status) ? o.deliveryCode : null;
  return null;
}

export function deliveryCodeLocked(o: Pick<CodeFields, 'deliveryCodeAttempts'>): boolean {
  return o.deliveryCodeAttempts >= DELIVERY_CODE_MAX_ATTEMPTS;
}

/** Wrong tries left after `attempts` wrong codes, never below 0. */
export function attemptsLeft(attempts: number): number {
  return Math.max(0, DELIVERY_CODE_MAX_ATTEMPTS - attempts);
}

/** The line added to the customer's "Out for delivery" push. */
export function deliveryCodeLine(code: string, hasPartner = true): string {
  const share = hasPartner ? 'Share it with the partner at the door.' : 'Share it at the door.';
  return `Your delivery code is ${code}. ${share}`;
}
