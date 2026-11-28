import { carePhotoUrl } from './care-note.js';

/** The longest intake note, in characters (a CHECK in the database says the same). */
export const INTAKE_NOTE_MAX = 300;
/** Photos staff can attach to one pickup count. */
export const INTAKE_PHOTOS_PER_ORDER = 5;

/** Where intake photos are stored. Nothing else is stored under this prefix. */
export const intakePhotoPrefix = (orderId: string): string => `intake/${orderId}/`;

/** The public URL of a stored intake photo (same bucket and base URL as care photos). */
export function intakePhotoUrl(key: string): string {
  return carePhotoUrl(key);
}
