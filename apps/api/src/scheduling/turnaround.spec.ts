import { vi } from 'vitest';
import { toDbDate } from '../common/time.js';
import { TimeSlot } from '../generated/prisma/enums.js';
import { categoriesForIds, categoriesForItems, deliveryTooSoon, orderTurnaround, turnaroundForCategories, turnaroundForItems, type TurnaroundReader } from './turnaround.js';

describe('orderTurnaround', () => {
  it('takes the slowest service in a mixed basket', () => {
    expect(orderTurnaround([{ turnaroundHours: 20 }, { turnaroundHours: 72 }, { turnaroundHours: 48 }], 20)).toBe(72);
  });

  it('uses the business-wide minimum for a category without its own value', () => {
    expect(orderTurnaround([{ turnaroundHours: null }, { turnaroundHours: 12 }], 20)).toBe(20);
  });

  it('lets a category be quicker than the business-wide minimum', () => {
    expect(orderTurnaround([{ turnaroundHours: 12 }], 20)).toBe(12);
  });

  it('uses the minimum for an empty basket', () => {
    expect(orderTurnaround([], 20)).toBe(20);
  });
});

describe('deliveryTooSoon', () => {
  const order = (turnaroundHours: number | null, deliveryDate: string, deliverySlot: TimeSlot) => ({
    turnaroundHours,
    pickupDate: toDbDate('2026-12-01'),
    pickupSlot: TimeSlot.MORNING,
    deliveryDate: toDbDate(deliveryDate),
    deliverySlot,
  });

  it('flags a delivery that now comes before the turnaround', () => {
    // Pickup 1 Dec 07:00 IST; 72 h later is 4 Dec 07:00. 3 Dec evening is too soon.
    expect(deliveryTooSoon(order(72, '2026-12-03', TimeSlot.EVENING))).toBe(true);
    expect(deliveryTooSoon(order(72, '2026-12-04', TimeSlot.MORNING))).toBe(false);
  });

  it('never flags an order booked before per-service turnaround', () => {
    expect(deliveryTooSoon(order(null, '2026-12-01', TimeSlot.EVENING))).toBe(false);
  });
});

describe('turnaround lookups', () => {
  const db = (categories: (number | null)[]) =>
    ({
      catalogCategory: { findMany: vi.fn().mockResolvedValue(categories.map((turnaroundHours) => ({ turnaroundHours }))) },
      catalogItem: { findMany: vi.fn().mockResolvedValue(categories.map((turnaroundHours) => ({ category: { turnaroundHours } }))) },
    }) satisfies TurnaroundReader;

  it('reads the categories behind the items', async () => {
    const reader = db([20, 72]);
    expect(await turnaroundForItems(reader, ['a', 'b', 'a'], 20)).toBe(72);
    expect(reader.catalogItem.findMany).toHaveBeenCalledWith(expect.objectContaining({ where: { id: { in: ['a', 'b'] } } }));
  });

  it('reads whether each service in the basket can be done Express', async () => {
    const reader = {
      catalogCategory: { findMany: vi.fn().mockResolvedValue([{ turnaroundHours: 48, expressAllowed: true }, { turnaroundHours: 96, expressAllowed: false }]) },
      catalogItem: { findMany: vi.fn().mockResolvedValue([{ category: { turnaroundHours: 24, expressAllowed: true } }]) },
    } satisfies TurnaroundReader;
    expect(await categoriesForIds(reader, ['laundry', 'dry'])).toEqual([{ turnaroundHours: 48, expressAllowed: true }, { turnaroundHours: 96, expressAllowed: false }]);
    expect(reader.catalogCategory.findMany).toHaveBeenCalledWith({ where: { id: { in: ['laundry', 'dry'] } }, select: { turnaroundHours: true, expressAllowed: true } });
    expect(await categoriesForItems(reader, ['shirt'])).toEqual([{ turnaroundHours: 24, expressAllowed: true }]);
    expect(await categoriesForItems(reader, [])).toEqual([]);
    expect(reader.catalogItem.findMany).toHaveBeenCalledTimes(1);
  });

  it('ignores unknown category ids and needs no query for none', async () => {
    const reader = db([]);
    expect(await turnaroundForCategories(reader, ['unknown'], 20)).toBe(20);
    expect(await turnaroundForCategories(reader, [], 24)).toBe(24);
    expect(reader.catalogCategory.findMany).toHaveBeenCalledTimes(1);
  });
});
