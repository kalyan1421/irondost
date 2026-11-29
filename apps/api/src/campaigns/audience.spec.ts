import { describe, expect, it } from 'vitest';
import { CampaignAudience, ClientApp, Role } from '../generated/prisma/enums.js';
import { audienceWhere, isCampaignLink, reachableWhere } from './audience.js';

const now = new Date('2026-11-28T12:00:00Z');
const base = { role: Role.CUSTOMER, isActive: true, deletedAt: null, offersPush: true };

describe('audienceWhere', () => {
  it('targets every active customer for ALL', () => {
    expect(audienceWhere({ audience: CampaignAudience.ALL }, now)).toEqual(base);
  });

  it('targets saved addresses in the PIN codes for AREA', () => {
    expect(audienceWhere({ audience: CampaignAudience.AREA, pincodes: ['500074'] }, now)).toEqual({
      ...base,
      addresses: { some: { deletedAt: null, pincode: { in: ['500074'] } } },
    });
  });

  it('targets past customers with no order in the window for INACTIVE', () => {
    expect(audienceWhere({ audience: CampaignAudience.INACTIVE, inactiveDays: 21 }, now)).toEqual({
      ...base,
      AND: [{ orders: { some: {} } }, { orders: { none: { createdAt: { gte: new Date('2026-11-07T12:00:00Z') } } } }],
    });
  });

  it('targets customers with no orders for NEVER_ORDERED', () => {
    expect(audienceWhere({ audience: CampaignAudience.NEVER_ORDERED }, now)).toEqual({ ...base, orders: { none: {} } });
  });

  it.each(Object.values(CampaignAudience))('leaves out customers who turned offers off (%s)', (audience) => {
    expect(audienceWhere({ audience, pincodes: ['500074'], inactiveDays: 30 }, now)).toMatchObject({ offersPush: true });
  });

  it('narrows to customer-app devices when reachable', () => {
    expect(reachableWhere({ audience: CampaignAudience.ALL }, now)).toEqual({
      AND: [base, { devices: { some: { app: ClientApp.CUSTOMER } } }],
    });
  });
});

describe('isCampaignLink', () => {
  it.each(['/offers', '/orders/7b0c', '/catalogue?service=iron', 'https://irondost.in/get'])('accepts %s', (v) => {
    expect(isCampaignLink(v)).toBe(true);
  });

  it.each(['http://irondost.in', 'javascript:alert(1)', '//evil.example', 'offers', ''])('refuses %s', (v) => {
    expect(isCampaignLink(v)).toBe(false);
  });
});
