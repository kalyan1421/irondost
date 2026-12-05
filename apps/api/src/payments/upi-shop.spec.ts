import { vi } from 'vitest';
import { AppError } from '../common/errors.js';
import { isInDues } from '../dues/dues-rules.js';
import { Events } from '../events.js';
import type { User } from '../generated/prisma/client.js';
import { OrderStatus, PaymentProvider, PaymentRecordStatus, Role } from '../generated/prisma/enums.js';
import type { PrismaService } from '../prisma/prisma.service.js';
import { PaymentsService } from './payments.service.js';

const NOW = new Date('2026-12-05T10:00:00.000Z');
const driver = { id: 'driver-1', role: Role.DRIVER } as User;
const admin = { id: 'admin-1', role: Role.ADMIN } as User;

const order = (over: Record<string, unknown> = {}) => ({
  id: 'o1',
  orderNumber: 'ID001042',
  customerId: 'c1',
  pickupDriverId: null,
  deliveryDriverId: 'driver-1',
  status: OrderStatus.OUT_FOR_DELIVERY,
  totalPaise: 24800,
  paidPaise: 0,
  refundedPaise: 0,
  deliveryFeePaise: 0,
  travelChargeKept: false,
  paymentStatus: 'UNPAID',
  duesWaivedAt: null,
  ...over,
});

function setup(opts: { order?: ReturnType<typeof order> | null; pendingPaise?: number; payment?: Record<string, unknown> | null; claim?: number } = {}) {
  const current = opts.order === undefined ? order() : opts.order;
  const created: Record<string, unknown>[] = [];
  const tx = {
    $queryRaw: vi.fn().mockResolvedValue([]),
    order: {
      findFirst: vi.fn().mockResolvedValue(current),
      findUnique: vi.fn().mockResolvedValue(current),
      findUniqueOrThrow: vi.fn().mockResolvedValue(current),
      update: vi.fn().mockImplementation(async ({ data }: { data: Record<string, unknown> }) => ({
        ...current,
        ...(data.paidPaise ? { paidPaise: (current?.paidPaise ?? 0) + (data.paidPaise as { increment: number }).increment } : {}),
        ...(data.paymentStatus ? { paymentStatus: data.paymentStatus } : {}),
      })),
    },
    orderAdjustment: { findFirst: vi.fn().mockResolvedValue(null) },
    orderEvent: { create: vi.fn().mockResolvedValue({}) },
    auditLog: { create: vi.fn().mockResolvedValue({}) },
    payment: {
      aggregate: vi.fn().mockResolvedValue({ _sum: { amountPaise: opts.pendingPaise ?? 0 } }),
      create: vi.fn().mockImplementation(async ({ data }: { data: Record<string, unknown> }) => {
        created.push(data);
        return { id: 'pay-1', ...data };
      }),
      findUnique: vi.fn().mockResolvedValue(opts.payment === undefined ? null : opts.payment),
      findUniqueOrThrow: vi.fn().mockResolvedValue({ id: 'pay-1', orderId: 'o1', amountPaise: 24800, provider: PaymentProvider.UPI_SHOP, status: PaymentRecordStatus.CAPTURED }),
      updateMany: vi.fn().mockResolvedValue({ count: opts.claim ?? 1 }),
    },
  };
  const prisma = { $transaction: vi.fn(async (fn: (t: typeof tx) => unknown) => fn(tx)) };
  const events = { emit: vi.fn() };
  const service = new PaymentsService(prisma as unknown as PrismaService, {} as never, events as never, {} as never, { now: () => NOW } as never);
  return { service, tx, events, created };
}

describe('PaymentsService.recordUpiShop', () => {
  it('records a pending UPI_SHOP payment by the partner and leaves what the order has paid alone', async () => {
    const { service, tx, created } = setup();
    const payment = await service.recordUpiShop(driver, 'o1', 24800, '432198765012');
    expect(created).toEqual([
      { orderId: 'o1', provider: PaymentProvider.UPI_SHOP, status: PaymentRecordStatus.CREATED, amountPaise: 24800, collectedById: 'driver-1', raw: { reference: '432198765012' } },
    ]);
    expect(payment.id).toBe('pay-1');
    expect(tx.order.update).not.toHaveBeenCalled();
  });

  it('works for a delivered order too (the partner records it after the handover)', async () => {
    const { service } = setup({ order: order({ status: OrderStatus.DELIVERED }) });
    await expect(service.recordUpiShop(driver, 'o1', 24800)).resolves.toBeDefined();
  });

  it('is only for the delivery partner of that order', async () => {
    const { service } = setup({ order: null });
    await expect(service.recordUpiShop(driver, 'o1', 24800)).rejects.toMatchObject({ code: 'NOT_FOUND' });
  });

  it.each([OrderStatus.DELIVERY_ASSIGNED, OrderStatus.CANCELLED, OrderStatus.PROCESSING])('is not allowed while the order is %s', async (status) => {
    const { service } = setup({ order: order({ status }) });
    await expect(service.recordUpiShop(driver, 'o1', 24800)).rejects.toMatchObject({ code: 'UPI_NOT_ALLOWED' });
  });

  it('refuses more than is due, or when nothing is due, or when waived', async () => {
    await expect(setup().service.recordUpiShop(driver, 'o1', 24801)).rejects.toMatchObject({ code: 'OVERPAYMENT' });
    await expect(setup({ order: order({ paidPaise: 24800 }) }).service.recordUpiShop(driver, 'o1', 100)).rejects.toMatchObject({ code: 'NOTHING_DUE' });
    await expect(setup({ order: order({ status: OrderStatus.DELIVERED, duesWaivedAt: NOW }) }).service.recordUpiShop(driver, 'o1', 100)).rejects.toMatchObject({ code: 'DUES_WAIVED' });
  });

  it('refuses a second payment that would push pending past what is due (a double tap)', async () => {
    const { service } = setup({ pendingPaise: 24800 });
    const err = await service.recordUpiShop(driver, 'o1', 24800).catch((e: unknown) => e);
    expect(err).toBeInstanceOf(AppError);
    expect(err).toMatchObject({ code: 'UPI_ALREADY_PENDING' });
  });

  it('accepts a part payment next to a smaller pending one', async () => {
    const { service } = setup({ pendingPaise: 10000 });
    await expect(service.recordUpiShop(driver, 'o1', 14800)).resolves.toBeDefined();
  });
});

describe('PaymentsService.confirmUpiShop', () => {
  const pending = { id: 'pay-1', orderId: 'o1', provider: PaymentProvider.UPI_SHOP, status: PaymentRecordStatus.CREATED, amountPaise: 24800, raw: null };

  it('captures it, adds it to what the order has paid, and sends the receipt event once', async () => {
    const { service, tx, events } = setup({ payment: pending, order: order({ status: OrderStatus.DELIVERED }) });
    await service.confirmUpiShop('pay-1', admin);
    expect(tx.payment.updateMany).toHaveBeenCalledWith({
      where: { id: 'pay-1', status: PaymentRecordStatus.CREATED },
      data: { status: PaymentRecordStatus.CAPTURED, capturedAt: NOW },
    });
    expect(tx.order.update).toHaveBeenCalledWith({ where: { id: 'o1' }, data: { paidPaise: { increment: 24800 } } });
    expect(tx.orderEvent.create).toHaveBeenCalledWith({ data: expect.objectContaining({ note: expect.stringContaining('confirmed'), actorId: 'admin-1' }) });
    expect(events.emit).toHaveBeenCalledTimes(1);
    expect(events.emit).toHaveBeenCalledWith(Events.PaymentCaptured, expect.objectContaining({ amountPaise: 24800, provider: 'UPI_SHOP', paymentId: 'pay-1', customerId: 'c1' }));
  });

  it('does nothing the second time (409 ALREADY_DECIDED), so no second receipt', async () => {
    const { service, tx, events } = setup({ payment: pending, claim: 0 });
    await expect(service.confirmUpiShop('pay-1', admin)).rejects.toMatchObject({ code: 'ALREADY_DECIDED' });
    expect(tx.order.update).not.toHaveBeenCalled();
    expect(events.emit).not.toHaveBeenCalled();
  });

  it('only works on shop-QR payments that exist', async () => {
    await expect(setup({ payment: null }).service.confirmUpiShop('x', admin)).rejects.toMatchObject({ code: 'NOT_FOUND' });
    await expect(setup({ payment: { ...pending, provider: PaymentProvider.CASH } }).service.confirmUpiShop('x', admin)).rejects.toMatchObject({ code: 'NOT_UPI_SHOP' });
  });
});

describe('PaymentsService.rejectUpiShop', () => {
  const pending = { id: 'pay-1', orderId: 'o1', provider: PaymentProvider.UPI_SHOP, status: PaymentRecordStatus.CREATED, amountPaise: 24800, raw: { reference: 'R1' } };

  it('marks it failed with the reason, keeps the reference, and leaves the order in dues', async () => {
    const { service, tx, events } = setup({ payment: pending, order: order({ status: OrderStatus.DELIVERED }) });
    await service.rejectUpiShop('pay-1', 'Nothing in the account', admin);
    expect(tx.payment.updateMany).toHaveBeenCalledWith({
      where: { id: 'pay-1', status: PaymentRecordStatus.CREATED },
      data: { status: PaymentRecordStatus.FAILED, raw: { reference: 'R1', rejectedReason: 'Nothing in the account', rejectedById: 'admin-1' } },
    });
    expect(tx.order.update).not.toHaveBeenCalled();
    expect(tx.orderEvent.create).toHaveBeenCalledWith({ data: expect.objectContaining({ note: expect.stringContaining('rejected: Nothing in the account') }) });
    expect(events.emit).not.toHaveBeenCalled();
  });

  it('cannot reject what was already decided', async () => {
    const { service } = setup({ payment: pending, claim: 0 });
    await expect(service.rejectUpiShop('pay-1', 'Nothing', admin)).rejects.toMatchObject({ code: 'ALREADY_DECIDED' });
  });
});

describe('payment receipts are sent once', () => {
  it('a webhook retry of an already captured payment emits no second PaymentCaptured', async () => {
    const tx = {
      $queryRaw: vi.fn().mockResolvedValue([]),
      payment: { updateMany: vi.fn().mockResolvedValueOnce({ count: 1 }).mockResolvedValueOnce({ count: 0 }) },
      order: {
        findUniqueOrThrow: vi.fn().mockResolvedValue(order({ status: OrderStatus.DELIVERED })),
        update: vi.fn().mockResolvedValue(order({ status: OrderStatus.DELIVERED })),
      },
      auditLog: { create: vi.fn() },
    };
    const prisma = { $transaction: vi.fn(async (fn: (t: typeof tx) => unknown) => fn(tx)) };
    const events = { emit: vi.fn() };
    const service = new PaymentsService(prisma as unknown as PrismaService, {} as never, events as never, {} as never, { now: () => NOW } as never);
    const payment = { id: 'pay-r', orderId: 'o1' };
    const capture = (service as unknown as { capture: (p: unknown, id: string, amount: number, raw: unknown) => Promise<unknown> }).capture.bind(service);
    await capture(payment, 'rzp_1', 24800, {});
    await capture(payment, 'rzp_1', 24800, {});
    expect(events.emit).toHaveBeenCalledTimes(1);
    expect(events.emit).toHaveBeenCalledWith(Events.PaymentCaptured, expect.objectContaining({ provider: 'RAZORPAY', paymentId: 'pay-r' }));
  });

  it('settling the balance in cash clears the dues', async () => {
    const delivered = order({ status: OrderStatus.DELIVERED, paidPaise: 4800 });
    const { service, tx } = setup({ order: delivered });
    expect(isInDues(delivered as never)).toBe(true);
    await service.recordCash('o1', 20000, admin);
    expect(tx.order.update).toHaveBeenCalledWith({ where: { id: 'o1' }, data: { paidPaise: { increment: 20000 } } });
    expect(isInDues({ ...delivered, paidPaise: 4800 + 20000 } as never)).toBe(false);
  });

  it('a cash entry carries its payment id, so the emailed receipt has a unique job id', async () => {
    const { service, events } = setup({ order: order({ status: OrderStatus.DELIVERED }) });
    await service.recordCash('o1', 24800, admin);
    expect(events.emit).toHaveBeenCalledWith(Events.PaymentCaptured, expect.objectContaining({ provider: 'CASH', paymentId: 'pay-1', amountPaise: 24800 }));
  });
});
