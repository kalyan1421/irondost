import { vi } from 'vitest';
import type { User } from '../generated/prisma/client.js';
import { OrderStatus } from '../generated/prisma/enums.js';
import type { PrismaService } from '../prisma/prisma.service.js';
import { canRate } from './rating-rules.js';
import { RatingsService } from './ratings.service.js';

const NOW = new Date('2026-12-10T10:00:00Z');
const customer = { id: 'c1' } as User;

function setup(order: Record<string, unknown> | null) {
  const upsert = vi.fn().mockImplementation(async ({ create }) => ({ ...create, createdAt: NOW, updatedAt: NOW }));
  const prisma = {
    order: { findFirst: vi.fn().mockResolvedValue(order) },
    orderRating: { upsert },
  };
  const emit = vi.fn();
  const service = new RatingsService(prisma as unknown as PrismaService, { now: () => NOW } as never, { emit } as never);
  return { service, upsert, emit, prisma };
}

const delivered = (over: Record<string, unknown> = {}) => ({
  id: 'o1',
  orderNumber: 'ID001',
  customerId: 'c1',
  status: OrderStatus.DELIVERED,
  deliveredAt: new Date('2026-12-08T10:00:00Z'),
  pickupDriverId: 'd1',
  deliveryDriverId: 'd2',
  ...over,
});

describe('canRate', () => {
  it('is open for 14 days after delivery only', () => {
    const at = new Date('2026-12-01T00:00:00Z');
    expect(canRate(OrderStatus.DELIVERED, at, new Date('2026-12-15T00:00:00Z'))).toBe(true);
    expect(canRate(OrderStatus.DELIVERED, at, new Date('2026-12-15T00:00:01Z'))).toBe(false);
    expect(canRate(OrderStatus.OUT_FOR_DELIVERY, null, at)).toBe(false);
  });
});

describe('RatingsService.rate', () => {
  it("answers 404 for someone else's order (it is looked up by owner)", async () => {
    const { service, prisma } = setup(null);
    await expect(service.rate(customer, 'o1', { stars: 5 })).rejects.toMatchObject({ code: 'NOT_FOUND' });
    expect(prisma.order.findFirst).toHaveBeenCalledWith({ where: { id: 'o1', customerId: 'c1' } });
  });

  it('refuses an order that is not delivered yet with 409', async () => {
    const { service, upsert } = setup(delivered({ status: OrderStatus.PROCESSING, deliveredAt: null }));
    const err = await service.rate(customer, 'o1', { stars: 4 }).catch((e: unknown) => e);
    expect(err).toMatchObject({ code: 'ORDER_NOT_DELIVERED', status: 409 });
    expect(upsert).not.toHaveBeenCalled();
  });

  it('closes rating after the window', async () => {
    const { service } = setup(delivered({ deliveredAt: new Date('2026-11-20T10:00:00Z') }));
    await expect(service.rate(customer, 'o1', { stars: 4 })).rejects.toMatchObject({ code: 'RATING_CLOSED' });
  });

  it('upserts, keeping the partner snapshot on create and only the rating on change', async () => {
    const { service, upsert, emit } = setup(delivered());
    const dto = await service.rate(customer, 'o1', { stars: 2, comment: '  Shirt still creased ' });
    expect(upsert).toHaveBeenCalledWith({
      where: { orderId: 'o1' },
      create: { orderId: 'o1', customerId: 'c1', stars: 2, comment: 'Shirt still creased', tags: [], pickupDriverId: 'd1', deliveryDriverId: 'd2' },
      update: { stars: 2, comment: 'Shirt still creased', tags: [] },
    });
    expect(dto).toEqual({ stars: 2, comment: 'Shirt still creased', tags: [], createdAt: NOW, updatedAt: NOW });
    expect(emit).toHaveBeenCalledWith('order.updated', expect.objectContaining({ orderId: 'o1', reason: 'details_changed' }));
  });

  it('stores an empty comment as none', async () => {
    const { service, upsert } = setup(delivered());
    await service.rate(customer, 'o1', { stars: 5, comment: '   ' });
    expect(upsert.mock.calls[0][0].update).toEqual({ stars: 5, comment: null, tags: [] });
  });

  it('saves the picked tags and returns only ones it knows', async () => {
    const { service, upsert } = setup(delivered());
    upsert.mockImplementationOnce(async ({ create }) => ({ ...create, tags: ['STAIN_LEFT', 'RETIRED_TAG'], createdAt: NOW, updatedAt: NOW }));
    const dto = await service.rate(customer, 'o1', { stars: 2, tags: ['STAIN_LEFT'] });
    expect(upsert.mock.calls[0][0].update).toEqual({ stars: 2, comment: null, tags: ['STAIN_LEFT'] });
    expect(dto.tags).toEqual(['STAIN_LEFT']);
  });

  it('drops tags that do not fit the stars, such as praise on a 2★ rating', async () => {
    const { service, upsert } = setup(delivered());
    await service.rate(customer, 'o1', { stars: 2, tags: ['ON_TIME', 'LATE'] });
    expect(upsert.mock.calls[0][0].update.tags).toEqual(['LATE']);
  });
});
