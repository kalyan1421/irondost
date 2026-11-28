/**
 * The launch offer shown on /get. Change it here and nowhere else.
 * OWNER TO CONFIRM: the promo code, how many orders it covers and when it ends. Until `cap` and `endsOn` are set, the page
 * leaves them out instead of guessing. The code must match the one set up in the admin, or checkout will reject it.
 */
export const launchOffer = {
  /** Release 2.2 first-order offer: FLAT ₹50, minimum order ₹200, once per customer (Admin → Promotions). */
  headline: "₹50 off your first order of ₹200 or more",
  /** The code people type at checkout. PLACEHOLDER until the owner creates the promo and confirms its code. */
  code: "FIRST50",
  /** For example "your first 2 orders". null = not shown. */
  cap: null as string | null,
  /** ISO date the offer ends, for example "2026-12-31". null = not shown. */
  endsOn: null as string | null,
} as const;
