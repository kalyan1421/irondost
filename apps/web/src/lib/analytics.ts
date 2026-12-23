/**
 * Website analytics: page views, and taps on the Play Store, App Store and WhatsApp links. The apps send their own events to
 * the same Google Analytics property (apps/customer/lib/features/analytics/analytics.dart).
 */

type TapEvent = "play_store_tap" | "app_store_tap" | "whatsapp_tap";
export type Tap = { event: TapEvent; params: Record<string, string> };

/**
 * The event for a link worth counting, or null. A Play Store link carries its install labels in `referrer`
 * (lib/install-links.ts), so the tap reports the same source and campaign as the install that may follow.
 */
export function tapFor(href: string): Tap | null {
  let url: URL;
  try {
    url = new URL(href);
  } catch {
    return null;
  }
  if (url.hostname === "apps.apple.com") return { event: "app_store_tap", params: {} };
  if (url.hostname === "wa.me") return { event: "whatsapp_tap", params: {} };
  if (url.hostname !== "play.google.com") return null;
  const labels = new URLSearchParams(url.searchParams.get("referrer") ?? "");
  const params: Record<string, string> = {};
  const source = labels.get("utm_source");
  const campaign = labels.get("utm_campaign");
  if (source) params.install_source = source;
  if (campaign) params.install_campaign = campaign;
  return { event: "play_store_tap", params };
}

/**
 * /r/<code> holds a friend's invite code, which contains part of their name, and /o/<id> holds an order number. Google
 * Analytics records page addresses, so it is never loaded on these pages.
 */
export function isPrivatePath(pathname: string): boolean {
  return /^\/[ro](\/|$)/.test(pathname);
}

/** Visitors here get no analytics cookies: the EU, the rest of the EEA, the UK and Switzerland require asking first. */
const COOKIE_CONSENT_REGIONS = [
  "AT", "BE", "BG", "HR", "CY", "CZ", "DK", "EE", "FI", "FR", "DE", "GR", "HU", "IE", "IT", "LV", "LT", "LU", "MT", "NL",
  "PL", "PT", "RO", "SK", "SI", "ES", "SE", "IS", "LI", "NO", "GB", "CH",
];

declare global {
  interface Window {
    dataLayer?: unknown[];
  }
}

/** Google's queue function. It must push the `arguments` object itself: the tag ignores a plain array. */
export const gtag: (...args: unknown[]) => void = function () {
  // eslint-disable-next-line prefer-rest-params
  (window.dataLayer ??= []).push(arguments);
};

/**
 * Loads the Google tag, which sends the first page view itself. Advertising use is off, as the privacy policy says.
 * Setup: https://developers.google.com/tag-platform/gtagjs (`gtag('config')` is deprecated, so settings use `set`).
 */
export function startGoogleTag(id: string) {
  const noAds = { ad_storage: "denied", ad_user_data: "denied", ad_personalization: "denied" };
  gtag("consent", "default", { ...noAds, analytics_storage: "granted" });
  gtag("consent", "default", { ...noAds, analytics_storage: "denied", region: COOKIE_CONSENT_REGIONS });
  gtag("set", "allow_google_signals", false);
  gtag("set", "allow_ad_personalization_signals", false);
  gtag("js", new Date());
  const script = document.createElement("script");
  script.async = true;
  script.src = `https://www.googletagmanager.com/gtm.js?id=${encodeURIComponent(id)}`;
  document.head.append(script);
}
