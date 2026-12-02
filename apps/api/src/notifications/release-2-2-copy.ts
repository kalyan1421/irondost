import { rupees } from '../common/money.js';

/** "We counted 14 pieces at pickup". */
/**
 * The pickup partner photographed the clothes at the door. Partners don't count pieces (the workshop does), so this never
 * mentions a count.
 */
export function pickupPhotosCopy(orderNumber: string, photoCount: number): { title: string; body: string } {
  const photos = `${photoCount} photo${photoCount === 1 ? '' : 's'}`;
  return { title: 'Photos of your clothes', body: `Order ${orderNumber}: your pickup partner took ${photos} of your clothes. See them in your order.` };
}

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
