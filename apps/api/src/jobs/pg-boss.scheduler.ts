import { Inject, Injectable, Logger, OnApplicationBootstrap, OnApplicationShutdown } from '@nestjs/common';
import { PgBoss } from 'pg-boss';
import { APP_ENV } from '../config/config.module.js';
import type { Env } from '../config/env.js';
import { JobScheduler, type JobHandler, type ScheduleOptions, type WorkerOptions } from './job-scheduler.js';

/** pg-boss keeps jobs in the `pgboss` schema of the main database, so there is no Redis to run. */
@Injectable()
export class PgBossScheduler extends JobScheduler implements OnApplicationBootstrap, OnApplicationShutdown {
  private readonly logger = new Logger(PgBossScheduler.name);
  private readonly handlers = new Map<string, { handler: JobHandler<object>; options: WorkerOptions }>();
  private boss: PgBoss | null = null;

  constructor(@Inject(APP_ENV) private readonly env: Env) {
    super();
  }

  register<T extends object>(queue: string, handler: JobHandler<T>, options: WorkerOptions = {}): void {
    this.handlers.set(queue, { handler: handler as JobHandler<object>, options });
  }

  async onApplicationBootstrap(): Promise<void> {
    if (!this.env.JOBS_ENABLED) {
      this.logger.warn('Background jobs disabled (JOBS_ENABLED=false)');
      // The startup tasks still run (they also tidy rows); what they queue is dropped, as with any job now.
      await this.markReady();
      return;
    }
    const boss = new PgBoss({ connectionString: this.env.DATABASE_URL, schema: 'pgboss', max: this.env.JOBS_POOL_MAX });
    boss.on('error', (err: unknown) => this.logger.error(`pg-boss: ${String(err)}`));
    await boss.start();
    for (const [queue, { handler, options }] of this.handlers) {
      await boss.createQueue(queue);
      const pollingIntervalSeconds = Math.max(options.pollSeconds ?? 0, this.env.JOBS_POLL_SECONDS);
      await boss.work<object>(queue, { pollingIntervalSeconds }, async (jobs) => {
        for (const job of jobs) await handler(job.data);
      });
      if (options.cron) await boss.schedule(queue, options.cron, {}, { tz: 'UTC' });
    }
    this.boss = boss;
    this.logger.log(`Job workers started: ${[...this.handlers.keys()].join(', ')}`);
    // Only now can boot-time recovery queue jobs.
    await this.markReady();
  }

  async onApplicationShutdown(): Promise<void> {
    await this.boss?.stop({ graceful: true, timeout: 10_000 });
  }

  async hasLiveJob(queue: string, data: object): Promise<boolean> {
    // Without workers nothing can be queued anyway; say yes so callers do not try.
    if (!this.boss) return true;
    const jobs = await this.boss.findJobs(queue, { data });
    return jobs.some((j) => j.state === 'created' || j.state === 'retry' || j.state === 'active');
  }

  async schedule<T extends object>(queue: string, data: T, options: ScheduleOptions = {}): Promise<void> {
    if (!this.boss) {
      this.logger.warn(`Job ${queue} dropped: job workers are not running`);
      return;
    }
    await this.boss.send(queue, data, {
      startAfter: options.startAfter,
      id: options.jobId,
      retryLimit: options.retryLimit ?? 3,
      retryDelay: 5,
    });
  }
}
