import type { Campaign, CampaignAudience } from "@/lib/api/types";

/** Where a tap can take the customer. The app opens app routes in place, and web links in the browser. */
export const LINK_PRESETS = [
  { value: "none", label: "Nothing (just open the app)", link: null },
  { value: "/catalogue", label: "Book a pickup", link: "/catalogue" },
  { value: "/offers", label: "Offers", link: "/offers" },
  { value: "/basket", label: "Basket", link: "/basket" },
  { value: "/orders", label: "My orders", link: "/orders" },
  { value: "custom", label: "Another app screen or web link…", link: null },
] as const;
export type LinkPreset = (typeof LINK_PRESETS)[number]["value"];

export const AUDIENCES: { value: CampaignAudience; label: string; hint: string }[] = [
  { value: "ALL", label: "All customers", hint: "Everyone who has the app." },
  { value: "AREA", label: "By area (PIN code)", hint: "Customers with a saved address in these PIN codes." },
  { value: "INACTIVE", label: "Haven't ordered lately", hint: "Ordered before, but not in the last N days." },
  { value: "NEVER_ORDERED", label: "Never ordered", hint: "Signed up, but never placed an order." },
];

/** "500074, 500035 500060" → ["500074", "500035", "500060"]; null when any entry is not a 6-digit PIN code. */
export function parsePincodes(raw: string): string[] | null {
  const parts = raw.split(/[\s,]+/).filter(Boolean);
  if (parts.length === 0 || parts.some((p) => !/^\d{6}$/.test(p))) return null;
  return [...new Set(parts)];
}

/** An app route ("/offers") or an https link, as the API accepts. */
export function isCampaignLink(value: string): boolean {
  if (/^\/[A-Za-z0-9\-._~/?=&%]*$/.test(value)) return !value.startsWith("//");
  try {
    return new URL(value).protocol === "https:";
  } catch {
    return false;
  }
}

export function audienceSummary(c: Pick<Campaign, "audience" | "pincodes" | "inactiveDays">): string {
  switch (c.audience) {
    case "ALL":
      return "All customers";
    case "AREA":
      return `PIN ${c.pincodes.join(", ")}`;
    case "INACTIVE":
      return `No order in ${c.inactiveDays ?? "?"} days`;
    case "NEVER_ORDERED":
      return "Never ordered";
  }
}
