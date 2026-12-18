import { DevicePlatform, OrderStatus } from '../generated/prisma/enums.js';
import { isFinalStatus, LIVE_STEPS, liveProgressStep } from './live-progress.js';
import { drawsProgress, progressData } from './push.service.js';

describe('liveProgressStep', () => {
  it('walks the five steps of the app timeline and gives cancelled orders none', () => {
    expect([OrderStatus.PENDING, OrderStatus.PICKED_UP, OrderStatus.READY_FOR_DELIVERY, OrderStatus.OUT_FOR_DELIVERY, OrderStatus.DELIVERED].map(liveProgressStep)).toEqual([1, 2, 3, 4, 5]);
    expect(liveProgressStep(OrderStatus.CANCELLED)).toBeNull();
    expect(LIVE_STEPS).toBe(5);
    expect(isFinalStatus(OrderStatus.CANCELLED) && isFinalStatus(OrderStatus.DELIVERED) && !isFinalStatus(OrderStatus.PROCESSING)).toBe(true);
  });
});

describe('drawsProgress', () => {
  const status = { type: 'order_status', orderId: 'o1', status: 'PROCESSING' };
  it('only for order status pushes to Android phones whose app draws them', () => {
    expect(drawsProgress({ platform: DevicePlatform.ANDROID, liveProgress: true }, status)).toBe(true);
    expect(drawsProgress({ platform: DevicePlatform.ANDROID, liveProgress: false }, status)).toBe(false);
    expect(drawsProgress({ platform: DevicePlatform.IOS, liveProgress: true }, status)).toBe(false);
    expect(drawsProgress({ platform: DevicePlatform.ANDROID, liveProgress: true }, { type: 'price_approval', orderId: 'o1' })).toBe(false);
  });

  it('carries the words and the step in the data', () => {
    expect(progressData({ title: 'Being cleaned', body: 'At the workshop', data: status })).toEqual({ ...status, title: 'Being cleaned', body: 'At the workshop', step: '3', steps: '5' });
  });
});
