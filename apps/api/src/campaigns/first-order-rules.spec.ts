import { firstOrderCopy, isReminderHour, joinedWindow } from './first-order-rules.js';

const offer = { code: 'FIRST50', discountPaise: 5000, minOrderPaise: 20000 };

describe('isReminderHour', () => {
  it('is 11:00 up to 20:00 IST', () => {
    expect(isReminderHour(new Date('2026-12-24T05:29:59.000Z'))).toBe(false); // 10:59 IST
    expect(isReminderHour(new Date('2026-12-24T05:30:00.000Z'))).toBe(true); // 11:00 IST
    expect(isReminderHour(new Date('2026-12-24T14:29:59.000Z'))).toBe(true); // 19:59 IST
    expect(isReminderHour(new Date('2026-12-24T14:30:00.000Z'))).toBe(false); // 20:00 IST
  });
});

describe('joinedWindow', () => {
  it('covers the whole IST day, so joining just before midnight still counts as yesterday', () => {
    const { from, to } = joinedWindow(1, new Date('2026-12-24T05:30:00.000Z'));
    expect(from.toISOString()).toBe('2026-12-22T18:30:00.000Z');
    expect(to.toISOString()).toBe('2026-12-23T18:30:00.000Z');
  });

  it('crosses a month', () => {
    expect(joinedWindow(3, new Date('2027-01-02T06:00:00.000Z')).from.toISOString()).toBe('2026-12-29T18:30:00.000Z');
  });
});

describe('firstOrderCopy', () => {
  it('names the offer with its own amount and minimum', () => {
    expect(firstOrderCopy(1, offer)).toEqual({
      title: '₹50 off your first order',
      body: 'Use FIRST50 on an order of ₹200 or more. We pick up from your door, iron and bring it back.',
    });
    expect(firstOrderCopy(3, { ...offer, discountPaise: 7500, minOrderPaise: 0 }).body).toBe(
      'Book a pickup in the IronDost app. FIRST50 takes ₹75 off your first order.',
    );
  });

  it('promises no discount when there is no offer', () => {
    for (const day of [1, 3] as const) {
      const { title, body } = firstOrderCopy(day, null);
      expect(`${title} ${body}`).not.toMatch(/₹|FIRST50|off /);
    }
  });
});
