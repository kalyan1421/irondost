import { OrderStatus } from '../generated/prisma/enums.js';

/** A delivered order can be rated, or its rating changed, for this many days after delivery. */
export const RATING_WINDOW_DAYS = 14;
/** The longest rating comment, in characters (a CHECK in the database says the same). */
export const RATING_COMMENT_MAX = 500;

/** What stood out, as quick picks under the stars: the first four for a good rating, the rest for a poor one. */
export const RATING_TAGS = ['ON_TIME', 'WELL_PRESSED', 'CLEAN', 'FRIENDLY', 'LATE', 'STAIN_LEFT', 'WRONG_COUNT', 'DAMAGED', 'CREASED'] as const;
export type RatingTag = (typeof RATING_TAGS)[number];

/** The tags that fit [stars]: praise for 4–5, problems for 1–3. */
export function ratingTagsForStars(stars: number): readonly RatingTag[] {
  return stars <= 3 ? RATING_TAGS.slice(4) : RATING_TAGS.slice(0, 4);
}

/** Stored tags as the API returns them: known ones only, so a tag retired later never breaks a client's enum. */
export function ratingTags(stored: readonly string[]): RatingTag[] {
  return stored.filter((t): t is RatingTag => (RATING_TAGS as readonly string[]).includes(t));
}

/** True while the customer may rate the order: delivered, and within the rating window. */
export function canRate(status: OrderStatus, deliveredAt: Date | null, now: Date): boolean {
  if (status !== OrderStatus.DELIVERED || !deliveredAt) return false;
  return now.getTime() - deliveredAt.getTime() <= RATING_WINDOW_DAYS * 86_400_000;
}
