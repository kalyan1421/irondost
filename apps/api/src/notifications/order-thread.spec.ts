import { orderThread } from './push.service.js';

describe('orderThread', () => {
  it("groups an order's pushes by the order id", () => {
    const id = '3f1c2b9a-0d4e-4c55-9a1b-2b7e0c9d8f10';
    expect(orderThread({ type: 'order_status', orderId: id, status: 'PICKED_UP' })).toEqual({ tag: id, collapseId: id });
  });

  it('never groups pushes the customer or staff must act on', () => {
    for (const type of ['price_approval', 'issue_update', 'refund_needed', 'payment_received']) {
      expect(orderThread({ type, orderId: '3f1c2b9a-0d4e-4c55-9a1b-2b7e0c9d8f10' })).toEqual({});
    }
  });

  it('leaves pushes that are not about one order ungrouped', () => {
    expect(orderThread(undefined)).toEqual({});
    expect(orderThread({ campaignId: 'c1' })).toEqual({});
  });

  it('skips an id too long for apns-collapse-id', () => {
    expect(orderThread({ type: 'order_status', orderId: 'x'.repeat(65) })).toEqual({});
  });
});
