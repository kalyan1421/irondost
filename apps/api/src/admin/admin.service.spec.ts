import { EventEmitter2 } from '@nestjs/event-emitter';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { Clock } from '../common/clock.js';
import { Events } from '../events.js';
import type { PrismaService } from '../prisma/prisma.service.js';
import { AdminService, DASHBOARD_CACHE_MS } from './admin.service.js';

/** A Prisma stand-in for the dashboard's reads that records how many queries were in flight at once. */
function fakePrisma() {
  const stats = { calls: 0, inFlight: 0, maxInFlight: 0 };
  const query = <T>(value: T) =>
    vi.fn(async () => {
      stats.calls += 1;
      stats.inFlight += 1;
      stats.maxInFlight = Math.max(stats.maxInFlight, stats.inFlight);
      await new Promise((r) => setImmediate(r));
      stats.inFlight -= 1;
      return value;
    });
  const prisma = {
    order: { groupBy: query([{ status: 'PENDING', _count: { _all: 2 } }]), count: query(1) },
    payment: { aggregate: query({ _sum: { amountPaise: 5000 } }) },
    orderIssue: { count: query(0) },
    orderAdjustment: { count: query(0) },
    pushDelivery: { count: query(0) },
    $queryRaw: query([]),
  };
  return { prisma: prisma as unknown as PrismaService, stats };
}

describe('AdminService.dashboard', () => {
  beforeEach(() => vi.useFakeTimers({ toFake: ['Date'] }));
  afterEach(() => vi.useRealTimers());

  it('never runs more than three queries at a time', async () => {
    const { prisma, stats } = fakePrisma();
    const dash = await new AdminService(prisma, new Clock()).dashboard();
    expect(stats.maxInFlight).toBeLessThanOrEqual(3);
    expect(stats.calls).toBeGreaterThanOrEqual(13);
    expect(dash).toMatchObject({ byStatus: { PENDING: 2 }, collectedTodayPaise: 5000 });
    expect(dash).not.toHaveProperty('driversOnline');
    expect(dash).not.toHaveProperty('needsAttention');
  });

  it('serves the same dashboard for 30 seconds, then reads again', async () => {
    const { prisma, stats } = fakePrisma();
    const service = new AdminService(prisma, new Clock());
    await service.dashboard();
    const once = stats.calls;
    await Promise.all([service.dashboard(), service.dashboard()]);
    vi.advanceTimersByTime(DASHBOARD_CACHE_MS - 1);
    await service.dashboard();
    expect(stats.calls).toBe(once);
    vi.advanceTimersByTime(1);
    await service.dashboard();
    expect(stats.calls).toBe(once * 2);
  });

  it('shares one computation between reads that arrive together', async () => {
    const { prisma, stats } = fakePrisma();
    const service = new AdminService(prisma, new Clock());
    await Promise.all([service.dashboard(), service.dashboard(), service.dashboard()]);
    const { prisma: single, stats: one } = fakePrisma();
    await new AdminService(single, new Clock()).dashboard();
    expect(stats.calls).toBe(one.calls);
  });

  it('reads again after an order, payment or issue changes', async () => {
    const { prisma, stats } = fakePrisma();
    const events = new EventEmitter2();
    const service = new AdminService(prisma, new Clock(), events);
    service.onModuleInit();
    await service.dashboard();
    const once = stats.calls;
    for (const [i, event] of [Events.OrderCreated, Events.PaymentCaptured, Events.IssueChanged].entries()) {
      events.emit(event, {});
      await service.dashboard();
      expect(stats.calls).toBe(once * (i + 2));
    }
  });

  it('does not keep a failed read', async () => {
    const { prisma, stats } = fakePrisma();
    const service = new AdminService(prisma, new Clock());
    vi.mocked(prisma.order.groupBy).mockRejectedValueOnce(new Error('database down'));
    await expect(service.dashboard()).rejects.toThrow('database down');
    await expect(service.dashboard()).resolves.toMatchObject({ collectedTodayPaise: 5000 });
    expect(stats.calls).toBeGreaterThan(0);
  });
});
