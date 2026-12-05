import { duesReminderCopy, paymentReceivedCopy } from './dues-copy.js';

describe('paymentReceivedCopy', () => {
  it('is the receipt: the amount and the order', () => {
    expect(paymentReceivedCopy(24800, 'ID001042')).toEqual({
      type: 'payment_received',
      title: 'Payment received',
      body: 'Payment received ₹248 for order ID001042. Thank you.',
    });
  });

  it('keeps paise when there are some', () => {
    expect(paymentReceivedCopy(24850, 'ID001042').body).toContain('₹248.50');
  });
});

describe('duesReminderCopy', () => {
  it('asks for the amount due, in English, at 24 h and 72 h', () => {
    const first = duesReminderCopy(24800, 'ID001042', 24);
    expect(first).toMatchObject({ type: 'dues_reminder', title: 'Payment due' });
    expect(first.body).toBe('₹248 is due for order ID001042, pay now. You can book your next pickup once it is paid.');
    const second = duesReminderCopy(24800, 'ID001042', 72);
    expect(second.title).toBe('Payment still due');
    expect(second.body).toContain('₹248 is still due for order ID001042');
  });
});
