export const LIVE_SITE_URL = "https://irondost.in";

/** The site's origin without a trailing slash: the configured one, else localhost in `next dev`, else the live domain. */
export function siteUrl(configured: string | undefined, nodeEnv: string | undefined): string {
  const url = configured?.trim() || (nodeEnv === "development" ? "http://localhost:3002" : LIVE_SITE_URL);
  return url.replace(/\/+$/, "");
}

/** Facts about the business that appear on more than one page. Change them here. */
export const site = {
  name: "IronDost",
  tagline: "Fresh clothes, back at your door.",
  description:
    "IronDost picks up your laundry from your door in Hyderabad, washes and irons it in our own machines, and brings it back. Ironing and dry cleaning too. Priced per piece; pay online or in cash.",
  company: "IRON DOST",
  area: "Hyderabad",
  phone: { display: "+91 79934 34932", tel: "+917993434932" },
  /** Support mailbox (owner decision for 2.2). Also in packages/legal/legal.json and the app fallback. */
  email: "irondost5@gmail.com",
  /** Social profiles. Used in the homepage JSON-LD sameAs and the footer. */
  instagramUrl: "https://www.instagram.com/iron_dost/",
  youtubeUrl: "https://www.youtube.com/@irondost-m3z",
  /** The shop's public address. Used in the homepage JSON-LD. */
  address: {
    streetAddress: "1-201, Kala Nagar, New Vivek Nagar Colony, Jillalguda",
    addressLocality: "Hyderabad",
    addressRegion: "Telangana",
    postalCode: "500097",
    addressCountry: "IN",
  },
  /** Map pin for structured data, copied from the Google Business Profile (18 Dec 2026). */
  geo: { latitude: 17.331456, longitude: 78.5260431 } as { latitude: number; longitude: number } | null,
  /** The Google Business Profile on Maps. Used in the homepage JSON-LD (hasMap, sameAs). */
  mapsUrl: "https://maps.google.com/maps?cid=9118670919417665076",
  /**
   * Where the site is served, used for sharing previews, robots.txt and the sitemap. Unset, a build uses the live
   * domain, so a plain `next build` can never publish localhost links; only `next dev` falls back to localhost.
   */
  url: siteUrl(process.env.NEXT_PUBLIC_SITE_URL, process.env.NODE_ENV),
  /** Live IronDost listings (Play: com.irondost.customer; App Store id 6819166862, India). */
  playStoreUrl:
    process.env.NEXT_PUBLIC_PLAY_STORE_URL ?? "https://play.google.com/store/apps/details?id=com.irondost.customer",
  /** Set to "" to show "coming soon" instead of the App Store button. */
  appStoreUrl:
    process.env.NEXT_PUBLIC_APP_STORE_URL ?? "https://apps.apple.com/in/app/irondost-laundry-ironing/id6819166862",
  /**
   * Google Analytics measurement ID (G-…) of the website's stream in the apps' property (Firebase project irondost-app).
   * Only production builds count visits. Set it to "" to load no analytics.
   */
  gaId: process.env.NEXT_PUBLIC_GA_ID ?? (process.env.NODE_ENV === "production" ? "G-X6TM4CTCX8" : ""),
} as const;
