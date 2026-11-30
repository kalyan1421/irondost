import { adjustmentExpressFeePaise, expressAvailable, expressFee, expressRuleOf } from './express.js';

const rule = { surchargePercent: 50, minFeePaise: 3000 };

describe('expressFee', () => {
  it('charges half the items subtotal', () => {
    expect(expressFee(20_000, rule)).toBe(10_000); // Rs 200 → Rs 100
    expect(expressFee(45_000, rule)).toBe(22_500);
  });

  it('never charges less than the minimum', () => {
    expect(expressFee(4000, rule)).toBe(3000); // half of Rs 40 is Rs 20, so Rs 30
    expect(expressFee(6000, rule)).toBe(3000); // exactly the minimum
    expect(expressFee(0, rule)).toBe(3000);
  });

  it('rounds to the nearest paisa', () => {
    expect(expressFee(10_001, { surchargePercent: 50, minFeePaise: 0 })).toBe(5001); // 5000.5 → 5001
    expect(expressFee(10_003, { surchargePercent: 33, minFeePaise: 0 })).toBe(3301); // 3300.99 → 3301
    expect(Number.isInteger(expressFee(12_345, { surchargePercent: 37, minFeePaise: 0 }))).toBe(true);
  });

  it('follows the percent and minimum staff set', () => {
    expect(expressFee(20_000, { surchargePercent: 0, minFeePaise: 0 })).toBe(0);
    expect(expressFee(20_000, { surchargePercent: 100, minFeePaise: 3000 })).toBe(20_000);
    expect(expressFee(20_000, { surchargePercent: 10, minFeePaise: 5000 })).toBe(5000);
  });

  it('reads the rule from the settings', () => {
    expect(expressRuleOf({ expressSurchargePercent: 50, expressMinFeePaise: 3000 })).toEqual(rule);
  });
});

describe('expressAvailable', () => {
  const laundry = { expressAllowed: true };
  const ironing = { expressAllowed: true };
  const dryCleaning = { expressAllowed: false };

  it('offers Express for laundry and ironing when it is switched on', () => {
    expect(expressAvailable({ expressEnabled: true }, [laundry, ironing])).toBe(true);
  });

  it('never offers it when a basket has a service that is not Express-allowed', () => {
    expect(expressAvailable({ expressEnabled: true }, [laundry, dryCleaning])).toBe(false);
  });

  it('never offers it while it is switched off', () => {
    expect(expressAvailable({ expressEnabled: false }, [laundry])).toBe(false);
  });

  it('needs a basket to go by', () => {
    expect(expressAvailable({ expressEnabled: true }, [])).toBe(false);
  });
});

describe('adjustmentExpressFeePaise', () => {
  it('is what is left of the new total after items, coupon and travel', () => {
    expect(adjustmentExpressFeePaise({ newTotalPaise: 33_000, subtotalPaise: 20_000, discountPaise: 2000, deliveryFeePaise: 0 })).toBe(15_000);
  });

  it('is 0 on an order that is not Express', () => {
    expect(adjustmentExpressFeePaise({ newTotalPaise: 13_000, subtotalPaise: 10_000, discountPaise: 0, deliveryFeePaise: 3000 })).toBe(0);
  });
});
