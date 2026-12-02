import { photoKeyFromUrl, photoUrl } from '../uploads/photo-links.js';

/** The longest care note, in characters (a CHECK in the database says the same). */
export const CARE_NOTE_MAX = 500;
/** Photos that can go with one order. */
export const CARE_PHOTOS_PER_ORDER = 3;
/** Care photos one customer can upload in a day (report photos allow 20 a day). */
export const CARE_PHOTOS_PER_DAY = 20;

/** Where a customer's care photos are stored. Nothing else is stored under this prefix. */
export const carePhotoPrefix = (userId: string): string => `care/${userId}/`;

/** The URL the apps get for a stored care photo: a short-lived signed link when private photos have their own bucket. */
export function carePhotoUrl(key: string): string {
  return photoUrl(key);
}

/** The care note as stored: trimmed, and null when there is nothing to say. */
export function careNoteOf(dto: { careNote?: string | null }): string | null {
  return dto.careNote?.trim() || null;
}

/**
 * The storage key behind a care photo URL (the public URL or a signed photo link), or null when the URL is not one of this
 * customer's care photo URLs (another account's, another kind of file, or a made-up address).
 */
export function carePhotoKey(userId: string, url: string): string | null {
  const key = photoKeyFromUrl(url) ?? '';
  const prefix = carePhotoPrefix(userId);
  const name = key.startsWith(prefix) ? key.slice(prefix.length) : '';
  return /^[0-9a-f-]{36}\.webp$/.test(name) ? `${prefix}${name}` : null;
}
