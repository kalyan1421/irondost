import { toOrderDto, type OrderWithRelations } from './order.dto.js';

describe('customer payment records', () => {
  const date = new Date('2026-11-14T09:00:00Z');
  const order = {
    id: 'order',
    status: 'DELIVERED',
    pickupDate: date,
    deliveryDate: date,
    pickupSlot: 'MORNING',
    deliverySlot: 'EVENING',
    items: [],
    paidPaise: 5000,
    totalPaise: 5000,
    payments: [
      {
        id: 'captured',
        status: 'CAPTURED',
        provider: 'RAZORPAY',
        amountPaise: 5000,
        razorpayPaymentId: 'pay_confirmed',
        raw: { secret: 'private' },
        collectedById: 'staff',
        updatedAt: date,
      },
      { id: 'failed', status: 'FAILED', provider: 'RAZORPAY', amountPaise: 5000, updatedAt: date },
    ],
  } as unknown as OrderWithRelations;

  it('returns only confirmed payment facts, without provider payloads or staff identity', () => {
    expect(toOrderDto(order, 'CUSTOMER').payments).toEqual([
      { id: 'captured', provider: 'RAZORPAY', amountPaise: 5000, reference: 'pay_confirmed', capturedAt: date },
    ]);
  });

  it('does not disclose customer payment references to the delivery partner', () => {
    expect(toOrderDto(order, 'DRIVER').payments).toBeUndefined();
  });
});

describe('reschedule fields', () => {
  const date = new Date('2026-11-14T09:00:00Z');
  const order = (over: Record<string, unknown>) =>
    ({ id: 'order', status: 'PENDING', pickupDate: date, deliveryDate: date, pickupSlot: 'MORNING', deliverySlot: 'EVENING', items: [], rescheduleCount: 0, ...over }) as unknown as OrderWithRelations;

  it('tells the customer whether the time can still be changed, and how many changes are left', () => {
    expect(toOrderDto(order({}), 'CUSTOMER')).toMatchObject({ rescheduleCount: 0, reschedulesRemaining: 2, canReschedule: true });
    expect(toOrderDto(order({ status: 'PICKUP_ASSIGNED', rescheduleCount: 1 }), 'CUSTOMER')).toMatchObject({ rescheduleCount: 1, reschedulesRemaining: 1, canReschedule: true });
    expect(toOrderDto(order({ rescheduleCount: 2 }), 'CUSTOMER')).toMatchObject({ reschedulesRemaining: 0, canReschedule: false });
  });

  it('is closed once the clothes are picked up or the order is over', () => {
    for (const status of ['PICKED_UP', 'PROCESSING', 'READY_FOR_DELIVERY', 'DELIVERY_ASSIGNED', 'OUT_FOR_DELIVERY', 'DELIVERED', 'CANCELLED']) {
      expect(toOrderDto(order({ status }), 'CUSTOMER').canReschedule).toBe(false);
    }
  });

  it('is never offered to staff or partners, but they can see the count', () => {
    for (const viewer of ['ADMIN', 'DRIVER'] as const) {
      expect(toOrderDto(order({ rescheduleCount: 1 }), viewer)).toMatchObject({ canReschedule: false, rescheduleCount: 1 });
    }
  });
});

describe('intake photos by viewer', () => {
  const date = new Date('2026-12-02T09:00:00Z');
  const order = {
    id: 'order',
    status: 'PICKUP_ASSIGNED',
    pickupDriverId: 'p1',
    pickupDate: date,
    deliveryDate: date,
    pickupSlot: 'MORNING',
    deliverySlot: 'EVENING',
    items: [],
    paidPaise: 0,
    totalPaise: 5000,
    intakeCount: 3,
    intakeNote: 'torn pocket',
    intakeAt: date,
    intakePhotos: [{ key: 'intake/a.webp' }, { key: 'intake/b.webp' }],
    intakeBy: { id: 'p1', name: 'Ravi' },
  } as unknown as OrderWithRelations;

  it('gives the pickup partner the photo keys to save again, but not who recorded it', () => {
    const intake = toOrderDto(order, 'DRIVER', date, { driverId: 'p1' }).intake!;
    expect(intake.photoKeys).toEqual(['intake/a.webp', 'intake/b.webp']);
    expect(intake.photoUrls).toHaveLength(2);
    expect(intake.recordedBy).toBeUndefined();
  });

  it('keeps the keys from the customer and shows staff everything', () => {
    expect(toOrderDto(order, 'CUSTOMER', date).intake!.photoKeys).toBeUndefined();
    expect(toOrderDto(order, 'ADMIN', date).intake).toMatchObject({ photoKeys: ['intake/a.webp', 'intake/b.webp'], recordedBy: { name: 'Ravi' } });
  });
});

describe('delivery photos by viewer', () => {
  const date = new Date('2026-12-06T09:00:00Z');
  const order = (over: Record<string, unknown> = {}) =>
    ({
      id: 'order',
      status: 'DELIVERED',
      pickupDriverId: 'p1',
      deliveryDriverId: 'p2',
      pickupDate: date,
      deliveryDate: date,
      pickupSlot: 'MORNING',
      deliverySlot: 'EVENING',
      items: [],
      paidPaise: 5000,
      totalPaise: 5000,
      deliveryPhotos: [{ key: 'delivery/a.webp', createdAt: date, uploadedBy: { id: 'p2', name: 'Lakshmi' } }],
      ...over,
    }) as unknown as OrderWithRelations;

  it('shows the customer and the delivery partner the photo, and staff who took it', () => {
    expect(toOrderDto(order(), 'CUSTOMER', date).delivery).toEqual({ photos: [{ url: expect.stringContaining('delivery/a.webp'), takenAt: date }] });
    expect(toOrderDto(order(), 'DRIVER', date, { driverId: 'p2' }).delivery?.photos).toHaveLength(1);
    expect(toOrderDto(order(), 'ADMIN', date).delivery?.photos[0].takenBy).toEqual({ id: 'p2', name: 'Lakshmi' });
  });

  it('keeps it from the pickup partner, and is null without photos and absent on list rows', () => {
    expect(toOrderDto(order(), 'DRIVER', date, { driverId: 'p1' }).delivery).toBeNull();
    expect(toOrderDto(order({ deliveryPhotos: [] }), 'CUSTOMER', date).delivery).toBeNull();
    expect('delivery' in toOrderDto(order({ deliveryPhotos: undefined }), 'CUSTOMER', date)).toBe(false);
  });
});
