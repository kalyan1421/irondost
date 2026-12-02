import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { Env } from '../config/env.js';

const boss = vi.hoisted(() => ({
  started: false,
  sent: [] as { queue: string; data: object }[],
}));

vi.mock('pg-boss', () => ({
  PgBoss: class {
    on() {}
    async start() {
      boss.started = true;
    }
    async createQueue() {}
    async work() {}
    async stop() {}
    async send(queue: string, data: object) {
      boss.sent.push({ queue, data });
    }
  },
}));

const { PgBossScheduler } = await import('./pg-boss.scheduler.js');

const env = (jobs: boolean) => ({ JOBS_ENABLED: jobs, DATABASE_URL: 'postgres://x', DATABASE_POOL_MAX: 2, JOBS_POLL_SECONDS: 5 }) as unknown as Env;

describe('PgBossScheduler startup tasks', () => {
  beforeEach(() => {
    boss.started = false;
    boss.sent.length = 0;
  });

  it('drops a job queued before the workers start, which is why recovery waits for whenReady', async () => {
    const jobs = new PgBossScheduler(env(true));
    await jobs.schedule('q', { id: 1 });
    expect(boss.sent).toEqual([]);
  });

  it('runs recovery registered during module init only after pg-boss has started, so its jobs are queued', async () => {
    const jobs = new PgBossScheduler(env(true));
    jobs.register('q', async () => {});
    const seenStarted: boolean[] = [];
    // What a service's onModuleInit does.
    jobs.whenReady('recovery', async () => {
      seenStarted.push(boss.started);
      await jobs.schedule('q', { id: 1 });
    });
    expect(seenStarted).toEqual([]);
    await jobs.onApplicationBootstrap();
    expect(seenStarted).toEqual([true]);
    expect(boss.sent).toEqual([{ queue: 'q', data: { id: 1 } }]);
  });

  it('runs a task added after start straight away, and one failing task does not stop the next', async () => {
    const jobs = new PgBossScheduler(env(true));
    const ran: string[] = [];
    jobs.whenReady('broken', async () => {
      throw new Error('database down');
    });
    jobs.whenReady('fine', async () => {
      ran.push('fine');
    });
    await jobs.onApplicationBootstrap();
    expect(ran).toEqual(['fine']);
    jobs.whenReady('late', async () => {
      ran.push('late');
    });
    await vi.waitFor(() => expect(ran).toEqual(['fine', 'late']));
  });

  it('still runs the tasks with jobs switched off (their jobs are dropped, as all jobs are)', async () => {
    const jobs = new PgBossScheduler(env(false));
    const ran = vi.fn(async () => jobs.schedule('q', { id: 1 }));
    jobs.whenReady('recovery', ran);
    await jobs.onApplicationBootstrap();
    expect(ran).toHaveBeenCalledOnce();
    expect(boss.started).toBe(false);
    expect(boss.sent).toEqual([]);
  });
});
