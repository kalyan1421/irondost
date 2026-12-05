import { OrderStatus, PaymentProvider } from '../generated/prisma/enums.js';
import { daysOverdue, daysToCollect, dueStateOf, duePaise, isInDues, mixBucket, overdueCutoff, reminderStage, upiCoversDue } from './dues-rules.js';

const HOUR = 60 * 60 * 1000;
const delivered = new Date('2026-12-01T10:00:00.000Z');

const order = (over: Partial<Parameters<typeof reminderStage>[0]> = {}) => ({
  status: OrderStatus.DELIVERED,
  totalPaise: 24800,
  paidPaise: 0,
  deliveredAt: delivered,
  duesWaivedAt: null,
  duesReminded24At: null,
  duesReminded72At: null,
  ...over,
});

describe('duePaise', () => {
  it('is total less paid', () => {
    expect(duePaise({ totalPaise: 24800, paidPaise: 10000 })).toBe(14800);
  });

  it('is never below 0 (an overpaid order owes nothing)', () => {
    expect(duePaise({ totalPaise: 24800, paidPaise: 30000 })).toBe(0);
  });
});

describe('isInDues', () => {
  it('is true for a delivered order with money due', () => {
    expect(isInDues(order())).toBe(true);
    expect(isInDues(order({ paidPaise: 100 }))).toBe(true);
  });

  it('is false once paid in full', () => {
    expect(isInDues(order({ paidPaise: 24800 }))).toBe(false);
  });

  it('is false for a refunded order that was paid in full (a refund does not make the customer owe)', () => {
    // paidPaise stays at what was paid; the refund is tracked apart from it.
    expect(isInDues(order({ paidPaise: 24800 }))).toBe(false);
  });

  it('is false when staff waived it', () => {
    expect(isInDues(order({ duesWaivedAt: new Date() }))).toBe(false);
  });

  it.each([OrderStatus.CANCELLED, OrderStatus.OUT_FOR_DELIVERY, OrderStatus.PROCESSING, OrderStatus.PENDING])('is false while %s', (status) => {
    expect(isInDues(order({ status }))).toBe(false);
  });
});

describe('dueStateOf', () => {
  it('says DUE_AFTER_DELIVERY for an order in dues', () => {
    expect(dueStateOf({ ...order(), paymentMethod: 'COD' })).toBe('DUE_AFTER_DELIVERY');
  });

  it('says PAY_AT_DELIVERY for a pay-on-delivery order on its way with money due', () => {
    expect(dueStateOf({ ...order({ status: OrderStatus.OUT_FOR_DELIVERY }), paymentMethod: 'COD' })).toBe('PAY_AT_DELIVERY');
  });

  it('says NONE for paid, waived, cancelled and online-payment orders', () => {
    expect(dueStateOf({ ...order({ paidPaise: 24800 }), paymentMethod: 'COD' })).toBe('NONE');
    expect(dueStateOf({ ...order({ duesWaivedAt: new Date() }), paymentMethod: 'COD' })).toBe('NONE');
    expect(dueStateOf({ ...order({ status: OrderStatus.CANCELLED }), paymentMethod: 'COD' })).toBe('NONE');
    expect(dueStateOf({ ...order({ status: OrderStatus.PROCESSING }), paymentMethod: 'ONLINE' })).toBe('NONE');
  });
});

describe('reminderStage', () => {
  const at = (hours: number) => new Date(delivered.getTime() + hours * HOUR);

  it('sends nothing before 24 hours', () => {
    expect(reminderStage(order(), at(23.9))).toBeNull();
  });

  it('sends the 24 h reminder from 24 hours, once', () => {
    expect(reminderStage(order(), at(24))).toBe(24);
    expect(reminderStage(order({ duesReminded24At: at(24) }), at(30))).toBeNull();
  });

  it('sends the 72 h reminder from 72 hours, once', () => {
    expect(reminderStage(order({ duesReminded24At: at(24) }), at(72))).toBe(72);
    expect(reminderStage(order({ duesReminded24At: at(24), duesReminded72At: at(72) }), at(200))).toBeNull();
  });

  it('sends only the 72 h one when the job was late and nothing was sent', () => {
    expect(reminderStage(order(), at(80))).toBe(72);
  });

  it('sends nothing for a paid, waived or cancelled order, or while a shop UPI payment waits for staff', () => {
    expect(reminderStage(order({ paidPaise: 24800 }), at(30))).toBeNull();
    expect(reminderStage(order({ duesWaivedAt: at(1) }), at(30))).toBeNull();
    expect(reminderStage(order({ status: OrderStatus.CANCELLED }), at(30))).toBeNull();
    expect(reminderStage(order(), at(30), true)).toBeNull();
  });
});

describe('daysOverdue', () => {
  it('counts whole days since delivery', () => {
    expect(daysOverdue(delivered, new Date(delivered.getTime() + 5 * 24 * HOUR - 1))).toBe(4);
    expect(daysOverdue(delivered, new Date(delivered.getTime() + 5 * 24 * HOUR))).toBe(5);
    expect(daysOverdue(delivered, delivered)).toBe(0);
  });

  it('never goes below 0', () => {
    expect(daysOverdue(delivered, new Date(delivered.getTime() - HOUR))).toBe(0);
  });

  it('gives the delivery cutoff for "at least N days"', () => {
    expect(overdueCutoff(3, new Date('2026-12-10T00:00:00.000Z')).toISOString()).toBe('2026-12-07T00:00:00.000Z');
  });
});

describe('upiCoversDue', () => {
  it('needs a pending UPI payment for the whole amount due', () => {
    expect(upiCoversDue(24800, 24800)).toBe(true);
    expect(upiCoversDue(24800, 30000)).toBe(true);
    expect(upiCoversDue(24800, 10000)).toBe(false);
    expect(upiCoversDue(24800, 0)).toBe(false);
  });

  it('is not about orders with nothing due', () => {
    expect(upiCoversDue(0, 0)).toBe(false);
  });
});

describe('mixBucket', () => {
  const pickedUpAt = new Date('2026-12-01T08:00:00.000Z');
  const after = new Date('2026-12-02T08:00:00.000Z');
  const before = new Date('2026-11-30T08:00:00.000Z');

  it('puts cash and the shop QR in their own buckets', () => {
    expect(mixBucket({ provider: PaymentProvider.CASH, capturedAt: after }, { pickedUpAt })).toBe('CASH');
    expect(mixBucket({ provider: PaymentProvider.UPI_SHOP, capturedAt: after }, { pickedUpAt })).toBe('UPI_SHOP');
  });

  it('splits online payments by whether they came before or after pickup', () => {
    expect(mixBucket({ provider: PaymentProvider.RAZORPAY, capturedAt: before }, { pickedUpAt })).toBe('ONLINE_BEFORE_ARRIVAL');
    expect(mixBucket({ provider: PaymentProvider.RAZORPAY, capturedAt: after }, { pickedUpAt })).toBe('UPI_AT_DOOR');
    expect(mixBucket({ provider: PaymentProvider.RAZORPAY, capturedAt: after }, { pickedUpAt: null })).toBe('ONLINE_BEFORE_ARRIVAL');
  });
});

describe('daysToCollect', () => {
  it('is days from delivery to the money, to one decimal', () => {
    expect(daysToCollect(delivered, new Date(delivered.getTime() + 36 * HOUR))).toBe(1.5);
    expect(daysToCollect(delivered, new Date(delivered.getTime() + 49 * HOUR))).toBe(2);
  });
});
