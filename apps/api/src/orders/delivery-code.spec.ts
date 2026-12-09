import { OrderStatus } from '../generated/prisma/enums.js';
import {
  attemptsLeft,
  DELIVERY_CODE_MAX_ATTEMPTS,
  DELIVERY_CODE_PATTERN,
  deliveryCodeLine,
  deliveryCodeLocked,
  newDeliveryCode,
  visibleDeliveryCode,
} from './delivery-code.js';
import { driverJobActive, toOrderDto, type OrderWithRelations } from './order.dto.js';

const S = OrderStatus;

describe('delivery code', () => {
  it('is always four digits, leading zeros kept', () => {
    for (let i = 0; i < 500; i++) expect(newDeliveryCode()).toMatch(DELIVERY_CODE_PATTERN);
    expect(DELIVERY_CODE_PATTERN.test('0042')).toBe(true);
    expect(DELIVERY_CODE_PATTERN.test('482')).toBe(false);
    expect(DELIVERY_CODE_PATTERN.test('48211')).toBe(false);
    expect(DELIVERY_CODE_PATTERN.test('48a1')).toBe(false);
  });

  it('shows staff the code always, the customer only on the way back, and partners never', () => {
    for (const status of Object.values(S)) {
      const o = { status, deliveryCode: '4821', deliveryCodeAttempts: 0 };
      expect(visibleDeliveryCode(o, 'ADMIN')).toBe('4821');
      expect(visibleDeliveryCode(o, 'DRIVER')).toBeNull();
      expect(visibleDeliveryCode(o, 'SYSTEM')).toBeNull();
      const onTheWay = status === S.READY_FOR_DELIVERY || status === S.DELIVERY_ASSIGNED || status === S.OUT_FOR_DELIVERY;
      expect(visibleDeliveryCode(o, 'CUSTOMER')).toBe(onTheWay ? '4821' : null);
    }
  });

  it('locks after five wrong codes and counts the tries left down to zero', () => {
    expect(DELIVERY_CODE_MAX_ATTEMPTS).toBe(5);
    expect(deliveryCodeLocked({ deliveryCodeAttempts: 4 })).toBe(false);
    expect(deliveryCodeLocked({ deliveryCodeAttempts: 5 })).toBe(true);
    expect([0, 1, 4, 5, 9].map(attemptsLeft)).toEqual([5, 4, 1, 0, 0]);
  });

  it('is spelled out for the out-for-delivery push', () => {
    expect(deliveryCodeLine('4821')).toBe('Your delivery code is 4821. Share it with the partner at the door.');
    expect(deliveryCodeLine('4821', false)).toBe('Your delivery code is 4821. Share it at the door.');
    expect(deliveryCodeLine('4821', false)).not.toMatch(/partner/i);
  });
});

describe('order as each viewer sees it', () => {
  const date = new Date('2026-11-30T09:00:00Z');
  const address = {
    label: 'Home',
    formatted: 'Flat 302, Road No. 12, Banjara Hills, Hyderabad',
    houseNo: 'Flat 302',
    building: 'Lotus',
    street: 'Road No. 12',
    area: 'Banjara Hills',
    landmark: 'Near the temple',
    city: 'Hyderabad',
    state: 'Telangana',
    pincode: '500034',
    latitude: 17.41,
    longitude: 78.45,
    contactName: 'Priya',
    contactPhone: '+919333333333',
  };
  const order = (over: Record<string, unknown>) =>
    ({
      id: 'order',
      status: S.OUT_FOR_DELIVERY,
      pickupDate: date,
      deliveryDate: date,
      pickupSlot: 'MORNING',
      deliverySlot: 'EVENING',
      pickupAddress: address,
      deliveryAddress: address,
      items: [{ id: 'i', catalogItemId: 'c', name: 'Shirt', unit: 'PIECE', unitPricePaise: 1500, quantity: 4, lineTotalPaise: 6000 }],
      totalPaise: 6000,
      paidPaise: 1000,
      isExpress: false,
      rescheduleCount: 0,
      deliveryCode: '4821',
      deliveryCodeAttempts: 0,
      deliveredWithoutCodeReason: null,
      pickupDriverId: 'p1',
      deliveryDriverId: 'p2',
      customer: { id: 'c1', name: 'Priya', phone: '+919333333333', contactPhone: null },
      ...over,
    }) as unknown as OrderWithRelations;

  it('gives the delivery code and lock state to staff, and no code to the partner', () => {
    expect(toOrderDto(order({ deliveryCodeAttempts: 5 }), 'ADMIN')).toMatchObject({ deliveryCode: '4821', deliveryCodeLocked: true, deliveredWithoutCodeReason: null });
    const partner = toOrderDto(order({}), 'DRIVER', date, { driverId: 'p2' });
    expect(partner.deliveryCode).toBeNull();
    expect(partner.deliveryCodeLocked).toBe(false);
    expect(partner).not.toHaveProperty('deliveredWithoutCodeReason');
  });

  it('gives the customer the code only while the order is on its way back, and no lock state', () => {
    expect(toOrderDto(order({}), 'CUSTOMER').deliveryCode).toBe('4821');
    expect(toOrderDto(order({ status: S.PROCESSING }), 'CUSTOMER').deliveryCode).toBeNull();
    expect(toOrderDto(order({ status: S.DELIVERED }), 'CUSTOMER').deliveryCode).toBeNull();
    expect(toOrderDto(order({}), 'CUSTOMER')).not.toHaveProperty('deliveryCodeLocked');
  });

  it('gives the partner everything for an active job card', () => {
    const dto = toOrderDto(order({}), 'DRIVER', date, { driverId: 'p2' });
    expect(dto).toMatchObject({
      customer: { id: 'c1', name: 'Priya', phone: '+919333333333' },
      deliveryAddress: { houseNo: 'Flat 302', latitude: 17.41, longitude: 78.45, contactPhone: '+919333333333' },
      amountDuePaise: 5000,
      isExpress: false,
      items: [{ name: 'Shirt', quantity: 4 }],
    });
  });

  it('keeps only the area of a finished job, without the customer name, phone or door', () => {
    const dto = toOrderDto(order({ status: S.DELIVERED }), 'DRIVER', date, { driverId: 'p2' });
    expect(dto.customer).toEqual({ id: 'c1', name: null, phone: null });
    expect(dto.deliveryAddress).toMatchObject({
      formatted: 'Banjara Hills, Hyderabad',
      houseNo: '',
      street: '',
      landmark: null,
      latitude: null,
      longitude: null,
      contactName: null,
      contactPhone: '',
      pincode: '500034',
    });
    // The pickup partner once the clothes are at the workshop: their job is done even though the order is not.
    expect(toOrderDto(order({ status: S.PROCESSING }), 'DRIVER', date, { driverId: 'p1' }).customer?.phone).toBeNull();
    // Staff and the customer always see everything.
    expect(toOrderDto(order({ status: S.DELIVERED }), 'ADMIN').customer?.phone).toBe('+919333333333');
  });

  it("counts only the partner's own active legs", () => {
    const o = { status: S.PICKED_UP, pickupDriverId: 'p1', deliveryDriverId: null };
    expect(driverJobActive(o, 'p1')).toBe(true);
    expect(driverJobActive(o, 'p2')).toBe(false);
    expect(driverJobActive({ ...o, status: S.PROCESSING }, 'p1')).toBe(false);
    expect(driverJobActive({ status: S.DELIVERY_ASSIGNED, pickupDriverId: 'p1', deliveryDriverId: 'p2' }, 'p1')).toBe(false);
    expect(driverJobActive({ status: S.DELIVERY_ASSIGNED, pickupDriverId: 'p1', deliveryDriverId: 'p2' })).toBe(true);
    expect(driverJobActive({ status: S.PICKED_UP, pickupDriverId: null, deliveryDriverId: null })).toBe(false);
    expect(driverJobActive({ status: S.OUT_FOR_DELIVERY, pickupDriverId: null, deliveryDriverId: null })).toBe(false);
  });
});
