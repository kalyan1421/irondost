import { Logger } from '@nestjs/common';

export type JobHandler<T> = (data: T) => Promise<void>;

export interface ScheduleOptions {
  /** Run no earlier than this instant. Defaults to now. */
  startAfter?: Date;
  /** A UUID. A second job with the same id in the same queue is ignored, so recovery on boot cannot queue duplicates. */
  jobId?: string;
  /** Retries after a failed run (the handler threw). Defaults to 3, so at most 4 runs in all. */
  retryLimit?: number;
}

/**
 * Background-job port. Production uses pg-boss (jobs stored in Postgres);
 * tests swap in an in-memory implementation they can drain on demand.
 */
export interface WorkerOptions {
  /** How often an idle worker looks for jobs. Defaults to JOBS_POLL_SECONDS; use more for work that can wait. */
  pollSeconds?: number;
  /** Also run the handler on this schedule (cron syntax, UTC), with empty data. One run per tick across all instances. */
  cron?: string;
}

export abstract class JobScheduler {
  private readonly readyTasks: { name: string; task: () => Promise<void> }[] = [];
  private ready = false;

  abstract register<T extends object>(queue: string, handler: JobHandler<T>, options?: WorkerOptions): void;
  abstract schedule<T extends object>(queue: string, data: T, options?: ScheduleOptions): Promise<void>;
  /** True when a job of `queue` whose data contains `data` is waiting, due to retry, or running. */
  abstract hasLiveJob(queue: string, data: object): Promise<boolean>;

  /**
   * Runs `task` once the scheduler can take jobs: for boot-time recovery that re-queues work. Calling `schedule` from
   * `onModuleInit` is too early (the workers start in `onApplicationBootstrap`, and jobs sent before then are dropped).
   * A task added after the scheduler is ready runs straight away. A failing task is logged and does not stop the others.
   */
  whenReady(name: string, task: () => Promise<void>): void {
    if (this.ready) void this.runReadyTask({ name, task });
    else this.readyTasks.push({ name, task });
  }

  /** Called by the implementation once `schedule` works (or, with jobs switched off, once it never will). */
  protected async markReady(): Promise<void> {
    this.ready = true;
    for (const entry of this.readyTasks.splice(0)) await this.runReadyTask(entry);
  }

  private async runReadyTask({ name, task }: { name: string; task: () => Promise<void> }): Promise<void> {
    try {
      await task();
    } catch (err) {
      new Logger(JobScheduler.name).error(`Startup task ${name} failed: ${err instanceof Error ? err.stack ?? err.message : String(err)}`);
    }
  }
}
