import { intakeCopy, pickupPhotosCopy, referralRewardCopy } from './release-2-2-copy.js';

describe('intake copy', () => {
  it('says what was counted, and mentions photos only when there are some', () => {
    expect(intakeCopy('ID001042', 14, 3)).toEqual({
      title: 'We counted 14 pieces at pickup',
      body: 'Order ID001042: 14 pieces counted when we picked up. See the photos in your order.',
    });
    expect(intakeCopy('ID001042', 1, 0).body).toBe('Order ID001042: 1 piece counted when we picked up.');
  });
});

describe('pickup photos copy', () => {
  it('mentions the photos and never a count', () => {
    expect(pickupPhotosCopy('ID001042', 3)).toEqual({
      title: 'Photos of your clothes',
      body: 'Order ID001042: your pickup partner took 3 photos of your clothes. See them in your order.',
    });
    expect(pickupPhotosCopy('ID001042', 1).body).toContain('1 photo of');
    expect(JSON.stringify(pickupPhotosCopy('ID001042', 2))).not.toMatch(/count|piece/i);
  });
});

describe('referral reward copy', () => {
  it('gives the code and the amount', () => {
    expect(referralRewardCopy('THANKS-7K2Q', 5000)).toEqual({
      title: '₹50 off your next order',
      body: "Your friend's first order is delivered. Here's ₹50 off your next order: THANKS-7K2Q",
    });
  });
});
