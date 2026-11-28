/**
 * The launch offer shown on /get. Change it here and nowhere else.
 * Owner decision (2.2): code FIRST50, no end date or cap shown. The code must match the promo in the admin, or checkout
 * will reject it.
 */
export const launchOffer = {
  /** Release 2.2 first-order offer: FLAT ₹50, minimum order ₹200, once per customer (Admin → Promotions). */
  headline: "₹50 off your first order of ₹200 or more",
  /** The code people type at checkout (Admin → Promotions: FLAT ₹50, minimum ₹200, once per customer). */
  code: "FIRST50",
  /** For example "your first 2 orders". null = not shown. */
  cap: null as string | null,
  /** ISO date the offer ends, for example "2026-12-31". null = not shown. */
  endsOn: null as string | null,
} as const;
