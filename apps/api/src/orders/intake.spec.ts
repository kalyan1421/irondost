import { OrderStatus } from '../generated/prisma/enums.js';
import { canAddPickupPhotos, pickupPieceCount } from './intake.js';

describe('pickup photos from the partner', () => {
  it('records the booked quantities as the count, never less than 1', () => {
    expect(pickupPieceCount([{ quantity: 4 }, { quantity: 2 }])).toBe(6);
    expect(pickupPieceCount([{ quantity: 1 }])).toBe(1);
    expect(pickupPieceCount([])).toBe(1);
  });

  it('lets only the pickup partner add them, and only before the clothes are picked up', () => {
    const order = { status: OrderStatus.PICKUP_ASSIGNED, pickupDriverId: 'p1' };
    expect(canAddPickupPhotos(order, 'p1')).toBe(true);
    expect(canAddPickupPhotos(order, 'p2')).toBe(false);
    expect(canAddPickupPhotos({ ...order, pickupDriverId: null }, 'p1')).toBe(false);
    for (const status of [OrderStatus.PENDING, OrderStatus.PICKED_UP, OrderStatus.PROCESSING, OrderStatus.CANCELLED]) {
      expect(canAddPickupPhotos({ ...order, status }, 'p1')).toBe(false);
    }
  });
});
