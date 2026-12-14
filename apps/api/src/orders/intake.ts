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
