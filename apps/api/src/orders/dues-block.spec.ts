import { vi } from 'vitest';
import { AppError } from '../common/errors.js';
import type { User } from '../generated/prisma/client.js';
import { OrderSource, OrderStatus, Role } from '../generated/prisma/enums.js';
import type { PrismaService } from '../prisma/prisma.service.js';
import type { DuesService } from '../dues/dues.service.js';
import type { PlaceOrderDto } from './order.dto.js';
import { OrdersService } from './orders.service.js';

const CUSTOMER_ID = '22222222-2222-2222-2222-222222222222';
const OLDEST = { orderId: '33333333-3333-3333-3333-333333333333', orderNumber: 'ID001042', duePaise: 24800 };
const clock = { now: () => new Date('2026-12-05T10:00:00.000Z') };

const user = (over: Partial<User> = {}): User =>
  ({ id: CUSTOMER_ID, role: Role.CUSTOMER, isActive: true, deletedAt: null, contactPhone: '+919000000001', phone: null, name: 'Priya', ...over }) as User;

function service(opts: { oldest?: typeof OLDEST | null; prisma?: Record<string, unknown>; settingsGet?: ReturnType<typeof vi.fn> } = {}) {
  const dues = { oldestInDues: vi.fn().mockResolvedValue(opts.oldest ?? null) };
  const settingsGet = opts.settingsGet ?? vi.fn().mockRejectedValue(new Error('past the dues check'));
  const prisma = { user: { findUnique: vi.fn().mockResolvedValue(user()) }, ...opts.prisma };
  const events = { emit: vi.fn() };
  const orders = new OrdersService(
    prisma as unknown as PrismaService,
    { get: settingsGet } as never,
    {} as never,
    events as never,
    clock as never,
    {} as never,
    undefined,
    undefined,
    dues as unknown as DuesService,
  );
  return { orders, dues, events, settingsGet, prisma };
}

describe('the dues block', () => {
  it('refuses a booking from a customer who owes money on a delivered order, naming the oldest', async () => {
    const { orders, settingsGet } = service({ oldest: OLDEST });
    const err = await orders.place(CUSTOMER_ID, {} as PlaceOrderDto, OrderSource.CUSTOMER_APP, user()).catch((e: unknown) => e);
    expect(err).toBeInstanceOf(AppError);
    expect(err).toMatchObject({ code: 'DUES_OUTSTANDING', details: OLDEST });
    expect((err as AppError).getStatus()).toBe(409);
    expect((err as AppError).message).toContain('₹248');
    expect(settingsGet).not.toHaveBeenCalled();
  });

  it('refuses a quote the same way', async () => {
    const { orders } = service({ oldest: OLDEST });
    await expect(orders.assertNoDues(CUSTOMER_ID)).rejects.toMatchObject({ code: 'DUES_OUTSTANDING', details: OLDEST });
  });

  it('lets a customer with no dues go on', async () => {
    const { orders, settingsGet } = service({ oldest: null });
    const err = await orders.place(CUSTOMER_ID, {} as PlaceOrderDto, OrderSource.CUSTOMER_APP, user()).catch((e: unknown) => e);
    expect((err as Error).message).toBe('past the dues check');
    expect(settingsGet).toHaveBeenCalled();
  });

  it('also refuses staff placing a phone order, unless they say ignoreDues', async () => {
    const blocked = service({ oldest: OLDEST });
    await expect(blocked.orders.place(CUSTOMER_ID, {} as PlaceOrderDto, OrderSource.ADMIN, user({ role: Role.ADMIN }))).rejects.toMatchObject({ code: 'DUES_OUTSTANDING' });

    const allowed = service({ oldest: OLDEST });
    const err = await allowed.orders
      .place(CUSTOMER_ID, {} as PlaceOrderDto, OrderSource.ADMIN, user({ role: Role.ADMIN }), undefined, { ignoreDues: true })
      .catch((e: unknown) => e);
    expect((err as Error).message).toBe('past the dues check');
  });

  it('ignoreDues does nothing for the customer app', async () => {
    const { orders } = service({ oldest: OLDEST });
    await expect(orders.place(CUSTOMER_ID, {} as PlaceOrderDto, OrderSource.CUSTOMER_APP, user(), undefined, { ignoreDues: true })).rejects.toMatchObject({
      code: 'DUES_OUTSTANDING',
    });
  });

  it('assertNoDues hands staff the oldest one when they may go past it', async () => {
    const { orders } = service({ oldest: OLDEST });
    expect(await orders.assertNoDues(CUSTOMER_ID, true)).toEqual(OLDEST);
  });
});

describe('OrdersService.waiveDues', () => {
  const delivered = { id: 'o1', status: OrderStatus.DELIVERED, totalPaise: 24800, paidPaise: 4800, duesWaivedAt: null };
  const actor = user({ id: 'admin-1', role: Role.ADMIN });

  function waive(order: Record<string, unknown> | null) {
    const tx = {
      $queryRaw: vi.fn().mockResolvedValue([]),
      order: { findUnique: vi.fn().mockResolvedValue(order), update: vi.fn().mockResolvedValue({}) },
      orderEvent: { create: vi.fn().mockResolvedValue({}) },
    };
    const prisma = { $transaction: vi.fn(async (fn: (t: typeof tx) => unknown) => fn(tx)) };
    const { orders, events } = service({ prisma });
    const placed = { id: 'o1', orderNumber: 'ID001042', customerId: CUSTOMER_ID, pickupDriverId: null, deliveryDriverId: null };
    vi.spyOn(orders, 'getById').mockResolvedValue(placed as never);
    return { orders, tx, events };
  }

  it('records the waiver on the order and in its history, with who and why', async () => {
    const { orders, tx, events } = waive(delivered);
    const result = await orders.waiveDues('o1', 'Customer is a regular, paid by phone', actor);
    expect(result.waivedPaise).toBe(20000);
    expect(tx.order.update).toHaveBeenCalledWith({
      where: { id: 'o1' },
      data: { duesWaivedAt: new Date('2026-12-05T10:00:00.000Z'), duesWaivedById: 'admin-1', duesWaivedReason: 'Customer is a regular, paid by phone' },
    });
    expect(tx.orderEvent.create).toHaveBeenCalledWith({
      data: expect.objectContaining({ orderId: 'o1', fromStatus: 'DELIVERED', toStatus: 'DELIVERED', actorId: 'admin-1', note: expect.stringContaining('₹200 waived: Customer is a regular') }),
    });
    expect(events.emit).toHaveBeenCalled();
  });

  it.each([
    ['not delivered', { ...delivered, status: OrderStatus.OUT_FOR_DELIVERY }],
    ['cancelled', { ...delivered, status: OrderStatus.CANCELLED }],
    ['already paid', { ...delivered, paidPaise: 24800 }],
    ['already waived', { ...delivered, duesWaivedAt: new Date() }],
  ])('refuses an order that is %s', async (_, order) => {
    const { orders, tx } = waive(order);
    await expect(orders.waiveDues('o1', 'reason', actor)).rejects.toMatchObject({ code: 'NOT_IN_DUES' });
    expect(tx.order.update).not.toHaveBeenCalled();
  });

  it('404s an order that does not exist', async () => {
    const { orders } = waive(null);
    await expect(orders.waiveDues('o1', 'reason', actor)).rejects.toMatchObject({ code: 'NOT_FOUND' });
  });
});

describe('OrdersService.deliverWithDues', () => {
  const actor = user({ id: 'admin-1', role: Role.ADMIN });

  function deliver(opts: { due: number; deliveryCode?: string | null }) {
    const tx = { order: { findUniqueOrThrow: vi.fn().mockResolvedValue({ totalPaise: 10000, paidPaise: 10000 - opts.due }) } };
    const prisma = { order: { findUnique: vi.fn().mockResolvedValue({ totalPaise: 10000, paidPaise: 10000 - opts.due }) } };
    const { orders } = service({ prisma });
    const transition = vi.spyOn(orders, 'transition').mockImplementation(async (_id, _to, _actor, o) => {
      await o?.inTx?.(tx as never, { deliveryCode: opts.deliveryCode ?? '4821', deliveryCodeAttempts: 0 } as never);
      return { id: 'o1' } as never;
    });
    const claimPhotos = vi.spyOn(orders, 'claimDeliveryPhotosInTx').mockImplementation(async (_tx, _id, _uploader, keys) => new Set(keys).size);
    return { orders, transition, tx, claimPhotos };
  }

  it('delivers with the right code while money is due, and keeps the reason on the history line', async () => {
    const { orders, transition } = deliver({ due: 5000 });
    const result = await orders.deliverWithDues('o1', { reason: 'Pays at the shop on Friday', code: '4821' }, actor);
    expect(result.duePaise).toBe(5000);
    expect(transition).toHaveBeenCalledWith('o1', OrderStatus.DELIVERED, expect.objectContaining({ id: 'admin-1', kind: 'ADMIN' }), expect.objectContaining({
      note: 'Delivered with ₹50 still due: Pays at the shop on Friday',
      deliveredWithoutCodeReason: undefined,
    }));
  });

  it('keeps the code rules: a wrong code is refused', async () => {
    const { orders } = deliver({ due: 5000 });
    await expect(orders.deliverWithDues('o1', { reason: 'Pays Friday', code: '0000' }, actor)).rejects.toMatchObject({ code: 'DELIVERY_CODE_WRONG' });
  });

  it('keeps the code rules: without a code a reason of at least 3 letters is needed, and is stored', async () => {
    const none = deliver({ due: 5000 });
    await expect(none.orders.deliverWithDues('o1', { reason: 'Pays Friday' }, actor)).rejects.toMatchObject({ code: 'REASON_REQUIRED' });

    const ok = deliver({ due: 5000 });
    await ok.orders.deliverWithDues('o1', { reason: 'Pays Friday', withoutCodeReason: 'Customer unreachable' }, actor);
    expect(ok.transition).toHaveBeenCalledWith('o1', OrderStatus.DELIVERED, expect.anything(), expect.objectContaining({
      deliveredWithoutCodeReason: 'Customer unreachable',
      note: expect.stringContaining('Delivered without code: Customer unreachable'),
    }));
  });

  it('refuses when nothing is due', async () => {
    const { orders, claimPhotos } = deliver({ due: 0 });
    await expect(orders.deliverWithDues('o1', { reason: 'Pays Friday', code: '4821', photoKeys: ['delivery/admin-1/a.webp'] }, actor)).rejects.toMatchObject({
      code: 'NOTHING_DUE',
    });
    expect(claimPhotos).not.toHaveBeenCalled();
  });

  it('attaches the handover photos inside the delivery, as the ordinary delivery does', async () => {
    const { orders, tx, claimPhotos } = deliver({ due: 5000 });
    const keys = ['delivery/admin-1/a.webp', 'delivery/admin-1/b.webp'];
    const result = await orders.deliverWithDues('o1', { reason: 'Pays Friday', code: '4821', photoKeys: keys }, actor);
    expect(claimPhotos).toHaveBeenCalledWith(tx, 'o1', 'admin-1', keys);
    expect(result.deliveryPhotos).toBe(2);
  });

  it('claims no photos when none are sent, or after a wrong code', async () => {
    const none = deliver({ due: 5000 });
    expect((await none.orders.deliverWithDues('o1', { reason: 'Pays Friday', code: '4821' }, actor)).deliveryPhotos).toBe(0);
    expect(none.claimPhotos).not.toHaveBeenCalled();

    const wrong = deliver({ due: 5000 });
    await expect(wrong.orders.deliverWithDues('o1', { reason: 'Pays Friday', code: '0000', photoKeys: ['delivery/admin-1/a.webp'] }, actor)).rejects.toMatchObject({
      code: 'DELIVERY_CODE_WRONG',
    });
    expect(wrong.claimPhotos).not.toHaveBeenCalled();
  });
});
