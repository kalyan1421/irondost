/** Where handover photos are stored. Nothing else is stored under this prefix. */
export const DELIVERY_PHOTO_PREFIX = 'delivery/';

/** Photos one delivery keeps (at least one is required to mark it delivered). */
export const DELIVERY_PHOTOS_PER_ORDER = 3;

/** Handover photos one partner can upload in a day (a guard against runaway uploads, not a working limit). */
export const DELIVERY_PHOTOS_PER_DAY = 200;

/**
 * A handover photo must be this fresh when the delivery is marked: taken for this delivery, not an old photo kept for
 * later. Twelve hours covers a long day out with a phone that went offline.
 */
export const DELIVERY_PHOTO_MAX_AGE_MS = 12 * 60 * 60 * 1000;

/** The shape of a key from POST /v1/driver/uploads/delivery-photos. */
export const DELIVERY_PHOTO_KEY = /^delivery\/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.webp$/;

/**
 * Which of the partner's uploads can go on this delivery: their own, not on any order yet, and taken since `freshFrom`.
 * Returns the keys asked for that are not usable (empty when all are fine).
 */
export function unusableDeliveryPhotos(
  keys: readonly string[],
  uploads: readonly { key: string; uploadedById: string; orderId: string | null; createdAt: Date }[],
  driverId: string,
  freshFrom: Date,
): string[] {
  const byKey = new Map(uploads.map((u) => [u.key, u]));
  return keys.filter((k) => {
    const u = byKey.get(k);
    return !u || u.uploadedById !== driverId || u.orderId !== null || u.createdAt < freshFrom;
  });
}
