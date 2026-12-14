import { OrderStatus } from '../generated/prisma/enums.js';
import { INTAKE_STATUSES } from './intake.js';

describe('pickup count from staff', () => {
  it('can be recorded from booking until processing, so staff can pick up an unassigned order', () => {
    for (const status of [OrderStatus.PENDING, OrderStatus.PICKUP_ASSIGNED, OrderStatus.PICKED_UP, OrderStatus.PROCESSING]) {
      expect(INTAKE_STATUSES).toContain(status);
    }
    for (const status of [OrderStatus.READY_FOR_DELIVERY, OrderStatus.DELIVERED, OrderStatus.CANCELLED]) {
      expect(INTAKE_STATUSES).not.toContain(status);
    }
  });
});
