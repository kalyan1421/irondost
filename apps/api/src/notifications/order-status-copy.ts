import { OrderStatus } from '../generated/prisma/enums.js';
import { deliveryCodeLine } from '../orders/delivery-code.js';

export interface OrderStatusCopyOptions {
  hasPickupPartner?: boolean;
  hasDeliveryPartner?: boolean;
  deliveryCode?: string | null;
}

/** Customer-facing copy for each status change. Statuses that send nothing return null. */
export function orderStatusCopy(
  status: OrderStatus,
  orderNumber: string,
  opts: OrderStatusCopyOptions = {},
): { title: string; body: string } | null {
  const hasPickupPartner = opts.hasPickupPartner ?? true;
  const hasDeliveryPartner = opts.hasDeliveryPartner ?? true;
  switch (status) {
    case OrderStatus.PICKUP_ASSIGNED:
      return { title: 'Pickup partner assigned', body: `A partner will collect order ${orderNumber} in your pickup slot.` };
    case OrderStatus.PICKED_UP:
      return {
        title: 'Clothes picked up',
        body: hasPickupPartner
          ? `We have your clothes for order ${orderNumber}.`
          : `IronDost picked up your clothes for order ${orderNumber}.`,
      };
    case OrderStatus.PROCESSING:
      return { title: 'Being cleaned', body: `Order ${orderNumber} is at our workshop: washing, ironing or dry cleaning.` };
    // Moving an order to READY_FOR_DELIVERY is the owner's hand check (the admin button says so), so the customer is told.
    case OrderStatus.READY_FOR_DELIVERY:
      return {
        title: 'Checked and ready',
        body: `Order ${orderNumber} has been checked by hand and is ready. We will deliver it in your slot.`,
      };
    case OrderStatus.OUT_FOR_DELIVERY: {
      const lead = hasDeliveryPartner
        ? `Order ${orderNumber} is on its way.`
        : `IronDost is on the way with your clothes for order ${orderNumber}.`;
      const body = opts.deliveryCode ? `${lead} ${deliveryCodeLine(opts.deliveryCode, hasDeliveryPartner)}` : lead;
      return { title: 'Out for delivery', body };
    }
    case OrderStatus.DELIVERED:
      return { title: 'Delivered', body: `Order ${orderNumber} delivered. How did we do? Tap to rate.` };
    case OrderStatus.CANCELLED:
      return { title: 'Order cancelled', body: `Order ${orderNumber} was cancelled.` };
    default:
      return null;
  }
}
