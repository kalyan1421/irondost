import { vi } from 'vitest';
import { ReferralStatus } from '../generated/prisma/enums.js';
import type { PrismaService } from '../prisma/prisma.service.js';
import { ReferralsService } from './referrals.service.js';

const NOW = new Date('2026-12-10T10:00:00Z');

function setup(referral: Record<string, unknown> | null, claimCount = 1) {
  const tx = {
    referral: {
      findUnique: vi.fn().mockResolvedValue(referral),
      updateMany: vi.fn().mockResolvedValue({ count: claimCount }),
      update: vi.fn(),
    },
    promotion: {
      findUnique: vi.fn().mockResolvedValue(null),
      create: vi.fn().mockImplementation(async ({ data }) => ({ id: 'promo-1', ...data })),
    },
  };
  const prisma = { $transaction: vi.fn((fn) => fn(tx)) };
  const emit = vi.fn();
  const service = new ReferralsService(prisma as unknown as PrismaService, { now: () => NOW } as never, { emit } as never, { log: vi.fn() } as never);
  return { service, tx, emit };
}

const pending = (referrer: Record<string, unknown> = {}) => ({
  id: 'ref-1',
  status: ReferralStatus.PENDING,
  referrer: { id: 'r1', isActive: true, deletedAt: null, ...referrer },
});

describe('ReferralsService.rewardForDeliveredOrder', () => {
  it('gives the referrer a personal single-use ₹50 code for 90 days and tells them', async () => {
    const { service, tx, emit } = setup(pending());
    await service.rewardForDeliveredOrder('order-1');
    const data = tx.promotion.create.mock.calls[0][0].data;
    expect(data).toMatchObject({
      discountType: 'FLAT',
      discountValue: 5000,
      minOrderPaise: 0,
      perCustomerLimit: 1,
      maxRedemptions: 1,
      kind: 'REFERRAL_REWARD',
      ownerId: 'r1',
      validFrom: NOW,
      validTo: new Date('2027-03-10T10:00:00Z'),
    });
    expect(data.code).toMatch(/^THANKS-[A-Z2-9]{4}$/);
    expect(tx.referral.update).toHaveBeenCalledWith({
      where: { id: 'ref-1' },
      data: { status: ReferralStatus.REWARDED, rewardPromotionId: 'promo-1', rewardedAt: NOW },
    });
    expect(emit).toHaveBeenCalledWith('referral.rewarded', expect.objectContaining({ referrerId: 'r1', rewardCode: data.code, rewardPaise: 5000 }));
  });

  it('rewards once: a replayed delivery finds nothing pending', async () => {
    const { service, tx, emit } = setup({ ...pending(), status: ReferralStatus.REWARDED });
    await service.rewardForDeliveredOrder('order-1');
    expect(tx.promotion.create).not.toHaveBeenCalled();
    expect(emit).not.toHaveBeenCalled();
  });

  it('rewards once when two deliveries race for the same referral', async () => {
    const { service, tx, emit } = setup(pending(), 0);
    await service.rewardForDeliveredOrder('order-1');
    expect(tx.promotion.create).not.toHaveBeenCalled();
    expect(emit).not.toHaveBeenCalled();
  });

  it('voids the referral when the referrer has left', async () => {
    const { service, tx, emit } = setup(pending({ deletedAt: new Date('2026-12-01') }));
    await service.rewardForDeliveredOrder('order-1');
    expect(tx.referral.update).toHaveBeenCalledWith({ where: { id: 'ref-1' }, data: { status: ReferralStatus.VOID } });
    expect(tx.promotion.create).not.toHaveBeenCalled();
    expect(emit).not.toHaveBeenCalled();
  });

  it('does nothing for an order that was not a referred first order', async () => {
    const { service, tx } = setup(null);
    await service.rewardForDeliveredOrder('order-1');
    expect(tx.referral.updateMany).not.toHaveBeenCalled();
  });
});

describe('ReferralsService.check', () => {
  function checkSetup(o: { referrer?: object | null; orders?: number; asFriend?: number; byPhone?: number; promo?: object | null }) {
    const promo = o.promo === undefined ? { id: 'p', code: 'REFERRAL', kind: 'REFERRAL_FRIEND', isActive: true, validFrom: new Date(0), validTo: new Date('2036-01-01') } : o.promo;
    const prisma = {
      promotion: { findUnique: vi.fn().mockResolvedValue(promo) },
      user: { findFirst: vi.fn().mockResolvedValue(o.referrer === undefined ? { id: 'r1', phone: '+919000000002', contactPhone: null } : o.referrer) },
      order: { count: vi.fn().mockResolvedValue(o.orders ?? 0) },
      referral: { count: vi.fn().mockResolvedValueOnce(o.asFriend ?? 0).mockResolvedValueOnce(o.byPhone ?? 0) },
    };
    return new ReferralsService(prisma as unknown as PrismaService, { now: () => NOW } as never, { emit: vi.fn() } as never, {} as never);
  }
  const friend = { id: 'f1', phone: '+919000000001', contactPhone: null };

  it('matches a usable code with the friend discount and phone hash', async () => {
    const r = await checkSetup({}).check(friend, 'RAVI7K2Q');
    expect(r.error).toBeNull();
    expect(r.match).toMatchObject({ referrerId: 'r1', code: 'RAVI7K2Q', promotion: { code: 'REFERRAL' } });
    expect(r.match!.phoneHash).toMatch(/^[0-9a-f]{64}$/);
  });

  it('treats referrals switched off (REFERRAL promotion inactive) as an unknown code', async () => {
    const r = await checkSetup({ promo: { code: 'REFERRAL', kind: 'REFERRAL_FRIEND', isActive: false, validFrom: new Date(0), validTo: new Date('2036-01-01') } }).check(friend, 'RAVI7K2Q');
    expect(r).toEqual({ match: null, error: 'REFERRAL_NOT_FOUND' });
  });

  it('reports reuse of a phone that was already referred', async () => {
    expect((await checkSetup({ byPhone: 1 }).check(friend, 'RAVI7K2Q')).error).toBe('REFERRAL_PHONE_USED');
  });

  it('reports a code used after the first order', async () => {
    expect((await checkSetup({ orders: 1 }).check(friend, 'RAVI7K2Q')).error).toBe('REFERRAL_NOT_FIRST_ORDER');
  });
});

describe('ReferralsService.rewardMissed', () => {
  it('rewards pending referrals whose first order is delivered, through the same once-only path', async () => {
    const findMany = vi.fn().mockResolvedValue([{ firstOrderId: 'o1' }, { firstOrderId: 'o2' }]);
    const service = new ReferralsService({ referral: { findMany } } as unknown as PrismaService, { now: () => NOW } as never, { emit: vi.fn() } as never, {} as never);
    const reward = vi.spyOn(service, 'rewardForDeliveredOrder').mockResolvedValue();
    expect(await service.rewardMissed()).toBe(2);
    expect(findMany).toHaveBeenCalledWith({
      where: { status: ReferralStatus.PENDING, firstOrder: { status: 'DELIVERED' } },
      select: { firstOrderId: true },
      take: 200,
    });
    expect(reward.mock.calls).toEqual([['o1'], ['o2']]);
  });
});
