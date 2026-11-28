import { createHash } from 'node:crypto';

/** A referral code as typed or carried in a link: letters, digits, "-" or "_", up to 32 characters (sent uppercase). */
export const REFERRAL_CODE_PATTERN = /^[A-Z0-9_-]{1,32}$/;

/**
 * The system promotion (seeded in the 2.2 migration) a friend's referral code applies. The hyphen keeps it out of reach of
 * admin-made codes (A–Z and 0–9 only).
 */
export const REFERRAL_PROMO_CODE = 'REFERRAL-FRIEND';

/** Why a referral code sent with a quote or order was not used. None of them blocks the order. */
export const REFERRAL_ERRORS = [
  'REFERRAL_NOT_FOUND',
  'REFERRAL_SELF',
  'REFERRAL_NOT_FIRST_ORDER',
  'REFERRAL_PHONE_USED',
] as const;
export type ReferralError = (typeof REFERRAL_ERRORS)[number];

/** The link a customer shares. The website and app both open /r/<code>. */
export const referralShareUrl = (code: string): string => `https://irondost.in/r/${encodeURIComponent(code)}`;

/** What the referrer earns per friend, in paise (the friend's discount is the seeded REFERRAL promotion). */
export const REFERRAL_REWARD_PAISE = 5000;
/** How long a reward code stays usable. */
export const REFERRAL_REWARD_VALID_DAYS = 90;
/** Reward codes start with this, e.g. THANKS-7K2Q. */
export const REFERRAL_REWARD_PREFIX = 'THANKS-';

/** Letters and digits that are hard to misread when a code is said aloud or typed (no 0/O, 1/I/L). */
const ALPHABET = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

/** `n` random characters from the unambiguous alphabet. `random` returns [0, 1) and is replaceable in tests. */
export function randomCodeChars(n: number, random: () => number = Math.random): string {
  let out = '';
  for (let i = 0; i < n; i++) out += ALPHABET[Math.floor(random() * ALPHABET.length)];
  return out;
}

/**
 * A customer's invite code: up to 4 letters of their name and 4 random characters, e.g. RAVI7K2Q. Without a usable name the
 * prefix is IRON.
 */
export function newReferralCode(name: string | null, random: () => number = Math.random): string {
  const letters = (name ?? '').normalize('NFKD').toUpperCase().replace(/[^A-Z]/g, '').slice(0, 4);
  return `${letters.length >= 2 ? letters : 'IRON'}${randomCodeChars(4, random)}`;
}

/** SHA-256 of an E.164 number: one reward per phone, kept after the account is deleted. */
export function phoneHash(e164: string): string {
  return createHash('sha256').update(e164).digest('hex');
}

export interface ReferralPerson {
  id: string;
  phone: string | null;
  contactPhone: string | null;
}

export interface ReferralFacts {
  friend: ReferralPerson;
  /** The owner of the code; null when no active customer has it (or referrals are switched off). */
  referrer: ReferralPerson | null;
  /** The friend has a non-cancelled order already. */
  friendHasOrder: boolean;
  /** The friend is already someone's referral. */
  friendAlreadyReferred: boolean;
  /** Another account with the friend's number was already referred. */
  phoneAlreadyReferred: boolean;
}

/** Why a referral code cannot be used for this friend's order, or null when it can. Checked in this order. */
export function referralError(f: ReferralFacts): ReferralError | null {
  if (!f.referrer) return 'REFERRAL_NOT_FOUND';
  const numbers = (p: ReferralPerson) => [p.phone, p.contactPhone].filter((n): n is string => !!n);
  const referrerNumbers = new Set(numbers(f.referrer));
  if (f.referrer.id === f.friend.id || numbers(f.friend).some((n) => referrerNumbers.has(n))) return 'REFERRAL_SELF';
  if (f.friendHasOrder || f.friendAlreadyReferred) return 'REFERRAL_NOT_FIRST_ORDER';
  // Without a number the one-reward-per-phone rule cannot be checked, so the code is not accepted.
  if (!f.friend.phone && !f.friend.contactPhone) return 'REFERRAL_PHONE_USED';
  if (f.phoneAlreadyReferred) return 'REFERRAL_PHONE_USED';
  return null;
}

/** The message a customer shares. */
export function referralShareText(code: string, friendDiscountPaise: number, friendMinOrderPaise: number): string {
  const r = (p: number) => `₹${(p / 100).toFixed(p % 100 === 0 ? 0 : 2)}`;
  const min = friendMinOrderPaise > 0 ? ` of ${r(friendMinOrderPaise)} or more` : '';
  return `Get ${r(friendDiscountPaise)} off your first IronDost order${min}. We pick up, wash, iron and deliver. Use my code ${code}: ${referralShareUrl(code)}`;
}
