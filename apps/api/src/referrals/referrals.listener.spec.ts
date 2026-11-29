import { afterEach, vi } from 'vitest';
import type { Env } from '../config/env.js';
import { ReferralsListener } from './referrals.listener.js';

describe('ReferralsListener sweep', () => {
  afterEach(() => vi.useRealTimers());

  const setup = (NODE_ENV: Env['NODE_ENV']) => {
    const referrals = { rewardMissed: vi.fn().mockResolvedValue(0), rewardForDeliveredOrder: vi.fn(), logError: vi.fn() };
    return { referrals, listener: new ReferralsListener(referrals as never, { NODE_ENV } as Env) };
  };

  it('sweeps 5 minutes after start and then daily', async () => {
    vi.useFakeTimers();
    const { referrals, listener } = setup('production');
    listener.onApplicationBootstrap();
    await vi.advanceTimersByTimeAsync(5 * 60_000);
    expect(referrals.rewardMissed).toHaveBeenCalledTimes(1);
    await vi.advanceTimersByTimeAsync(86_400_000);
    expect(referrals.rewardMissed).toHaveBeenCalledTimes(2);
    listener.onApplicationShutdown();
    await vi.advanceTimersByTimeAsync(2 * 86_400_000);
    expect(referrals.rewardMissed).toHaveBeenCalledTimes(2);
  });

  it('starts no timers in tests', async () => {
    vi.useFakeTimers();
    const { referrals, listener } = setup('test');
    listener.onApplicationBootstrap();
    await vi.advanceTimersByTimeAsync(2 * 86_400_000);
    expect(referrals.rewardMissed).not.toHaveBeenCalled();
  });

  it('logs a failed sweep instead of throwing', async () => {
    const { referrals, listener } = setup('test');
    referrals.rewardMissed.mockRejectedValue(new Error('db down'));
    expect(await listener.sweep()).toBe(0);
    expect(referrals.logError).toHaveBeenCalled();
  });
});
