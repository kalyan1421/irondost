/** A referral code as typed or carried in a link: letters, digits, "-" or "_", up to 32 characters (sent uppercase). */
export const REFERRAL_CODE_PATTERN = /^[A-Z0-9_-]{1,32}$/;

/** The system promotion (seeded in the 2.2 migration) a friend's referral code applies. */
export const REFERRAL_PROMO_CODE = 'REFERRAL';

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
