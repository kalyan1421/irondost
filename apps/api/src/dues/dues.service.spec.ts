import { vi } from 'vitest';
import { Clock } from '../common/clock.js';
import { AppError } from '../common/errors.js';
import { Events } from '../events.js';
import { OrderStatus, PaymentProvider } from '../generated/prisma/enums.js';
import type { PrismaService } from '../prisma/prisma.service.js';
import { DuesService } from './dues.service.js';

const HOUR = 60 * 60 * 1000;
const NOW = new Date('2026-12-05T10:00:00.000Z');
const clock = { now: () => NOW } as Clock;

const row = (over: Record<string, unknown> = {}) => ({
  id: 'order-1',
  orderNumber: 'ID001042',
  customerId: 'cust-1',
  pickupDriverId: null,
  deliveryDriverId: null,
  status: OrderStatus.DELIVERED,
  totalPaise: 24800,
  paidPaise: 0,
  deliveredAt: new Date(NOW.getTime() - 30 * HOUR),
  duesWaivedAt: null,
  duesReminded24At: null,
  duesReminded72At: null,
  payments: [],
  ...over,
});

function setup(orders: ReturnType<typeof row>[], claim = vi.fn().mockResolvedValue({ count: 1 })) {
  const prisma = {
    $queryRaw: vi.fn().mockResolvedValue(orders.map((o) => ({ id: o.id }))),
    order: { findMany: vi.fn().mockResolvedValue(orders), updateMany: claim },
  };
  const events = { emit: vi.fn() };
  const service = new DuesService(prisma as unknown as PrismaService, events as never, clock);
  return { service, prisma, events, claim };
}

describe('DuesService.sendReminders', () => {
  it('sends the 24 h reminder with the amount due and marks it', async () => {
    const { service, events, claim } = setup([row()]);
    expect(await service.sendReminders()).toBe(1);
    expect(claim).toHaveBeenCalledWith({
      where: { id: 'order-1', status: OrderStatus.DELIVERED, duesWaivedAt: null, duesReminded24At: null },
      data: { duesReminded24At: NOW },
    });
    expect(events.emit).toHaveBeenCalledWith(Events.DuesReminder, expect.objectContaining({ orderId: 'order-1', amountPaise: 24800, stage: 24, customerId: 'cust-1' }));
  });

  it('does not send a stage again once it is marked', async () => {
    const { service, events } = setup([row({ duesReminded24At: new Date(NOW.getTime() - HOUR) })]);
    expect(await service.sendReminders()).toBe(0);
    expect(events.emit).not.toHaveBeenCalled();
  });

  it('sends nothing when another run claimed the stage first', async () => {
    const { service, events } = setup([row()], vi.fn().mockResolvedValue({ count: 0 }));
    expect(await service.sendReminders()).toBe(0);
    expect(events.emit).not.toHaveBeenCalled();
  });

  it('sends the 72 h reminder and closes the 24 h one with it', async () => {
    const { service, events, claim } = setup([row({ deliveredAt: new Date(NOW.getTime() - 80 * HOUR) })]);
    await service.sendReminders();
    expect(claim).toHaveBeenCalledWith(expect.objectContaining({ data: { duesReminded72At: NOW, duesReminded24At: NOW } }));
    expect(events.emit).toHaveBeenCalledTimes(1);
    expect(events.emit).toHaveBeenCalledWith(Events.DuesReminder, expect.objectContaining({ stage: 72 }));
  });

  it('skips an order that was paid or has a shop UPI payment waiting for staff', async () => {
    const { service, events } = setup([
      row({ id: 'paid', paidPaise: 24800 }),
      row({ id: 'upi', payments: [{ id: 'p1' }] }),
    ]);
    expect(await service.sendReminders()).toBe(0);
    expect(events.emit).not.toHaveBeenCalled();
  });

  it('does nothing when no order is a candidate', async () => {
    const { service, prisma } = setup([]);
    expect(await service.sendReminders()).toBe(0);
    expect(prisma.order.findMany).not.toHaveBeenCalled();
  });
});

describe('DuesService.paymentMix', () => {
  const pickedUpAt = new Date('2026-12-01T08:00:00.000Z');
  const deliveredAt = new Date('2026-12-02T10:00:00.000Z');
  const payment = (over: Record<string, unknown>) => ({
    provider: PaymentProvider.CASH,
    amountPaise: 10000,
    capturedAt: new Date('2026-12-03T10:00:00.000Z'),
    orderId: 'o1',
    order: { pickedUpAt, deliveredAt, totalPaise: 10000, paidPaise: 10000 },
    ...over,
  });

  function mix(payments: unknown[], waived: unknown[] = []) {
    const prisma = { payment: { findMany: vi.fn().mockResolvedValue(payments) }, order: { findMany: vi.fn().mockResolvedValue(waived) } };
    return { service: new DuesService(prisma as unknown as PrismaService, { emit: vi.fn() } as never, clock), prisma };
  }

  it('counts every bucket and the days it took to collect after delivery', async () => {
    const { service } = mix(
      [
        payment({}),
        payment({ provider: PaymentProvider.UPI_SHOP, orderId: 'o2', amountPaise: 5000, order: { pickedUpAt, deliveredAt, totalPaise: 5000, paidPaise: 5000 }, capturedAt: new Date('2026-12-04T10:00:00.000Z') }),
        payment({ provider: PaymentProvider.RAZORPAY, orderId: 'o3', amountPaise: 7000, capturedAt: new Date('2026-11-30T10:00:00.000Z'), order: { pickedUpAt, deliveredAt, totalPaise: 7000, paidPaise: 7000 } }),
        payment({ provider: PaymentProvider.RAZORPAY, orderId: 'o4', amountPaise: 3000, capturedAt: new Date('2026-12-01T20:00:00.000Z'), order: { pickedUpAt, deliveredAt, totalPaise: 3000, paidPaise: 3000 } }),
      ],
      [{ totalPaise: 20000, paidPaise: 5000 }],
    );
    const result = await service.paymentMix({ from: '2026-12-01', to: '2026-12-05' });
    expect(result.buckets).toEqual([
      { bucket: 'ONLINE_BEFORE_ARRIVAL', count: 1, amountPaise: 7000 },
      { bucket: 'UPI_AT_DOOR', count: 1, amountPaise: 3000 },
      { bucket: 'UPI_SHOP', count: 1, amountPaise: 5000 },
      { bucket: 'CASH', count: 1, amountPaise: 10000 },
      { bucket: 'WAIVED', count: 1, amountPaise: 15000 },
    ]);
    // Cash came 1 day after delivery, the shop UPI 2 days after; the others were paid before delivery.
    expect(result.avgDaysToCollect).toBe(1.5);
  });

  it('has null average and zero buckets when nothing came in', async () => {
    const { service } = mix([]);
    const result = await service.paymentMix({ from: '2026-12-01', to: '2026-12-05' });
    expect(result.avgDaysToCollect).toBeNull();
    expect(result.buckets.every((b) => b.count === 0 && b.amountPaise === 0)).toBe(true);
  });

  it('defaults to the last 30 days ending today (IST)', async () => {
    const { service, prisma } = mix([]);
    const result = await service.paymentMix({});
    expect(result).toMatchObject({ from: '2026-11-06', to: '2026-12-05' });
    expect(prisma.payment.findMany).toHaveBeenCalledTimes(1);
  });

  it('refuses bad dates, backwards ranges and ranges over a year', async () => {
    const { service } = mix([]);
    for (const q of [{ from: '2026-02-30', to: '2026-12-05' }, { from: '2026-12-05', to: '2026-12-01' }, { from: '2025-01-01', to: '2026-12-05' }]) {
      const err = await service.paymentMix(q).catch((e: unknown) => e);
      expect(err).toBeInstanceOf(AppError);
    }
  });
});

describe('DuesService.oldestInDues and forCustomer', () => {
  it('maps the raw rows (due comes back as a number or bigint)', async () => {
    const prisma = {
      $queryRaw: vi
        .fn()
        .mockResolvedValueOnce([{ id: 'o1', order_number: 'ID001', due: 5000n }])
        .mockResolvedValueOnce([
          { id: 'o1', order_number: 'ID001', due: 5000n, delivered_at: new Date('2026-12-01T00:00:00.000Z') },
          { id: 'o2', order_number: 'ID002', due: 2500, delivered_at: new Date('2026-12-03T00:00:00.000Z') },
        ])
        .mockResolvedValueOnce([]),
    };
    const service = new DuesService(prisma as unknown as PrismaService, { emit: vi.fn() } as never, clock);
    expect(await service.oldestInDues('c1')).toEqual({ orderId: 'o1', orderNumber: 'ID001', duePaise: 5000 });
    const dues = await service.forCustomer('c1');
    expect(dues.totalDuePaise).toBe(7500);
    expect(dues.items.map((i) => [i.orderNumber, i.duePaise, i.waived])).toEqual([['ID001', 5000, false], ['ID002', 2500, false]]);
    expect(await service.oldestInDues('c1')).toBeNull();
  });
});
