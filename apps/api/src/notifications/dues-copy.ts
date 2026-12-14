import { rupees } from '../common/money.js';

export interface DuesCopy {
  type: 'payment_received' | 'dues_reminder';
  title: string;
  body: string;
}

/** The receipt the customer gets when money for an order is confirmed (online, cash at the door, or the shop's UPI). */
export function paymentReceivedCopy(amountPaise: number, orderNumber: string): DuesCopy {
  return {
    type: 'payment_received',
    title: 'Payment received',
    body: `Payment received ${rupees(amountPaise)} for order ${orderNumber}. Thank you.`,
  };
}

/** The reminder for a delivered order still unpaid: 24 h after delivery, then 72 h (a little firmer). */
export function duesReminderCopy(amountPaise: number, orderNumber: string, stage: 24 | 72): DuesCopy {
  const amount = rupees(amountPaise);
  return {
    type: 'dues_reminder',
    title: stage === 24 ? 'Payment due' : 'Payment still due',
    body:
      stage === 24
        ? `${amount} is due for order ${orderNumber}, pay now. You can book your next pickup once it is paid.`
        : `${amount} is still due for order ${orderNumber}, pay now so you can book your next pickup.`,
  };
}
