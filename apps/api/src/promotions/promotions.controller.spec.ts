import { onlySwitchesOnOrOff } from './promotions.controller.js';

describe('onlySwitchesOnOrOff', () => {
  it('allows switching a referral promotion on or off and nothing else', () => {
    expect(onlySwitchesOnOrOff({ isActive: false })).toBe(true);
    expect(onlySwitchesOnOrOff({})).toBe(true);
    expect(onlySwitchesOnOrOff({ isActive: true, code: undefined })).toBe(true);
    expect(onlySwitchesOnOrOff({ code: 'FREE50' })).toBe(false);
    expect(onlySwitchesOnOrOff({ isActive: true, discountValue: 100 })).toBe(false);
  });
});
