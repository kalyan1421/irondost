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
  abstract register<T extends object>(queue: string, handler: JobHandler<T>, options?: WorkerOptions): void;
  abstract schedule<T extends object>(queue: string, data: T, options?: ScheduleOptions): Promise<void>;
  /** True when a job of `queue` whose data contains `data` is waiting, due to retry, or running. */
  abstract hasLiveJob(queue: string, data: object): Promise<boolean>;
}
