import type { Prisma } from '../generated/prisma/client.js';
import { CampaignAudience, ClientApp, Role } from '../generated/prisma/enums.js';

export interface AudienceSpec {
  audience: CampaignAudience;
  pincodes?: readonly string[];
  inactiveDays?: number | null;
}

const DAY_MS = 24 * 60 * 60 * 1000;

/**
 * The customers a campaign is meant for, whether or not they can receive a push. Customers who turned off
 * "Offers and news" (users.offers_push) are never in it.
 */
export function audienceWhere(spec: AudienceSpec, now: Date): Prisma.UserWhereInput {
  const base: Prisma.UserWhereInput = { role: Role.CUSTOMER, isActive: true, deletedAt: null, offersPush: true };
  switch (spec.audience) {
    case CampaignAudience.ALL:
      return base;
    case CampaignAudience.AREA:
      return { ...base, addresses: { some: { deletedAt: null, pincode: { in: [...(spec.pincodes ?? [])] } } } };
    case CampaignAudience.INACTIVE: {
      const since = new Date(now.getTime() - (spec.inactiveDays ?? 30) * DAY_MS);
      return { ...base, AND: [{ orders: { some: {} } }, { orders: { none: { createdAt: { gte: since } } } }] };
    }
    case CampaignAudience.NEVER_ORDERED:
      return { ...base, orders: { none: {} } };
  }
}

/** The same customers, narrowed to those with the customer app registered for push. */
export function reachableWhere(spec: AudienceSpec, now: Date): Prisma.UserWhereInput {
  return { AND: [audienceWhere(spec, now), { devices: { some: { app: ClientApp.CUSTOMER } } }] };
}

/** Accepts an in-app route ("/offers", "/orders/<id>") or an https URL. Anything else is refused. */
export function isCampaignLink(value: string): boolean {
  if (/^\/[A-Za-z0-9\-._~/?=&%]*$/.test(value)) return !value.startsWith('//');
  try {
    return new URL(value).protocol === 'https:';
  } catch {
    return false;
  }
}
