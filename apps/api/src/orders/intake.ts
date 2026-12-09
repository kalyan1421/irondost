import { OrderStatus } from '../generated/prisma/enums.js';
import { carePhotoUrl } from './care-note.js';

/** When staff can record the pickup count: from booking (staff pick up unassigned orders themselves) until the clothes are being processed. */
export const INTAKE_STATUSES: readonly OrderStatus[] = [OrderStatus.PENDING, OrderStatus.PICKUP_ASSIGNED, OrderStatus.PICKED_UP, OrderStatus.PROCESSING];

/** The longest intake note, in characters (a CHECK in the database says the same). */
export const INTAKE_NOTE_MAX = 300;
/** Photos staff can attach to one pickup count. */
export const INTAKE_PHOTOS_PER_ORDER = 5;

/** Intake photos one staff member can upload in a day (a guard against runaway uploads, not a working limit). */
export const INTAKE_PHOTOS_PER_DAY = 200;

/** Where intake photos are stored. Nothing else is stored under this prefix. */
export const INTAKE_PHOTO_PREFIX = 'intake/';

/** The URL the apps get for a stored intake photo (stored like care photos: private when a private bucket is set). */
export function intakePhotoUrl(key: string): string {
  return carePhotoUrl(key);
}

/**
 * The count a pickup partner's photos record: the booked quantities added up, at least 1. The partner corrects the items
 * themselves (PUT /v1/driver/orders/:id/items); the photos do not count anything on their own.
 */
export function pickupPieceCount(items: readonly { quantity: number }[]): number {
  return Math.max(1, items.reduce((sum, i) => sum + i.quantity, 0));
}

/** Only the order's pickup partner adds photos, and only before the clothes are picked up. */
export function canAddPickupPhotos(order: { status: OrderStatus; pickupDriverId: string | null }, driverId: string): boolean {
  return order.pickupDriverId === driverId && order.status === OrderStatus.PICKUP_ASSIGNED;
}
