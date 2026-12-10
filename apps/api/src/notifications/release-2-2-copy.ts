import { rupees } from '../common/money.js';

/** "We counted 14 pieces at pickup". */
export function intakeCopy(orderNumber: string, count: number, photoCount: number): { title: string; body: string } {
  const pieces = `${count} piece${count === 1 ? '' : 's'}`;
  const photos = photoCount ? ' See the photos in your order.' : '';
  return { title: `We counted ${pieces} at pickup`, body: `Order ${orderNumber}: ${pieces} counted when we picked up.${photos}` };
}

/** The referrer's reward: "Your friend's first order is delivered. Here's ₹50 off your next order: THANKS-XXXX". */
export function referralRewardCopy(code: string, rewardPaise: number): { title: string; body: string } {
  return {
    title: `${rupees(rewardPaise)} off your next order`,
    body: `Your friend's first order is delivered. Here's ${rupees(rewardPaise)} off your next order: ${code}`,
  };
}
