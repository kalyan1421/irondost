import { OrderStatus } from '../generated/prisma/enums.js';
import { orderStatusCopy } from './order-status-copy.js';

describe('order status customer copy', () => {
  it('uses IronDost copy with no partner wording when picked up or out for delivery without a partner', () => {
    const pickedUp = orderStatusCopy(OrderStatus.PICKED_UP, 'ID001042', { hasPickupPartner: false });
    expect(pickedUp).toEqual({
      title: 'Clothes picked up',
      body: 'IronDost picked up your clothes for order ID001042.',
    });
    expect(JSON.stringify(pickedUp)).not.toMatch(/partner/i);

    const outForDelivery = orderStatusCopy(OrderStatus.OUT_FOR_DELIVERY, 'ID001042', {
      hasDeliveryPartner: false,
      deliveryCode: '4821',
    });
    expect(outForDelivery).toEqual({
      title: 'Out for delivery',
      body: 'IronDost is on the way with your clothes for order ID001042. Your delivery code is 4821. Share it at the door.',
    });
    expect(JSON.stringify(outForDelivery)).not.toMatch(/partner/i);
  });

  it('keeps existing partner wording when a partner is assigned', () => {
    expect(orderStatusCopy(OrderStatus.PICKED_UP, 'ID001042', { hasPickupPartner: true })).toEqual({
      title: 'Clothes picked up',
      body: 'We have your clothes for order ID001042.',
    });
    expect(
      orderStatusCopy(OrderStatus.OUT_FOR_DELIVERY, 'ID001042', {
        hasDeliveryPartner: true,
        deliveryCode: '4821',
      }),
    ).toEqual({
      title: 'Out for delivery',
      body: 'Order ID001042 is on its way. Your delivery code is 4821. Share it with the partner at the door.',
    });
  });

  it('returns null for statuses that do not notify the customer directly', () => {
    expect(orderStatusCopy(OrderStatus.PENDING, 'ID001042')).toBeNull();
    expect(orderStatusCopy(OrderStatus.DELIVERY_ASSIGNED, 'ID001042')).toBeNull();
  });
});
