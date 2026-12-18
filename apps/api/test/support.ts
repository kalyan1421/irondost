import { JobScheduler, type JobHandler, type ScheduleOptions, type WorkerOptions } from '../src/jobs/job-scheduler.js';
import { RazorpayGateway, type GatewayPayment, type GatewayRefund } from '../src/payments/razorpay.gateway.js';

interface QueuedJob {
  queue: string;
  data: object;
  startAfter?: Date;
  jobId?: string;
}

/** In-memory jobs: tests decide when queued work runs, ignoring start times. */
export class MemoryScheduler extends JobScheduler {
  private readonly handlers = new Map<string, JobHandler<object>>();
  readonly queued: QueuedJob[] = [];
  /** Set once Nest has bootstrapped the app and the startup (recovery) tasks have run. */
  bootstrapped = false;

  /** Like PgBossScheduler: ready to take jobs once the app has bootstrapped. */
  async onApplicationBootstrap(): Promise<void> {
    await this.markReady();
    this.bootstrapped = true;
  }

  /** Queues registered with a cron schedule, and the schedule. Tests run a tick with tick(). */
  readonly crons = new Map<string, string>();

  register<T extends object>(queue: string, handler: JobHandler<T>, options: WorkerOptions = {}): void {
    this.handlers.set(queue, handler as JobHandler<object>);
    if (options.cron) this.crons.set(queue, options.cron);
  }

  /** One cron tick of `queue`. */
  async tick(queue: string): Promise<void> {
    await this.handlers.get(queue)!({});
  }

  async hasLiveJob(queue: string, data: object): Promise<boolean> {
    return this.has(queue, (d) => Object.entries(data).every(([k, v]) => d[k] === v));
  }

  async schedule<T extends object>(queue: string, data: T, options: ScheduleOptions = {}): Promise<void> {
    if (options.jobId && this.queued.some((j) => j.queue === queue && j.jobId === options.jobId)) return;
    this.queued.push({ queue, data, startAfter: options.startAfter, jobId: options.jobId });
  }

  has(queue: string, match: (data: Record<string, unknown>) => boolean = () => true): boolean {
    return this.queued.some((j) => j.queue === queue && match(j.data as Record<string, unknown>));
  }

  /** Runs (and removes) every queued job of `queue` matching `match`. */
  async run(queue: string, match: (data: Record<string, unknown>) => boolean = () => true): Promise<number> {
    const jobs = this.queued.filter((j) => j.queue === queue && match(j.data as Record<string, unknown>));
    for (const job of jobs) this.queued.splice(this.queued.indexOf(job), 1);
    for (const job of jobs) await this.handlers.get(queue)!(job.data);
    return jobs.length;
  }

  clear(): void {
    this.queued.length = 0;
  }
}

type RefundOutcome = GatewayRefund['status'] | Error;

export class FakeRazorpay extends RazorpayGateway {
  readonly keyId = 'rzp_test_key';
  readonly keySecret = 'rzp_test_secret';
  readonly webhookSecret = 'rzp_webhook_secret';
  private n = 0;
  /** Every refund Razorpay accepted, in call order. */
  readonly refunds: { id: string; paymentId: string; amountPaise: number; notes: Record<string, string> }[] = [];
  private readonly refundOutcomes: RefundOutcome[] = [];

  isConfigured(): boolean {
    return true;
  }

  async createOrder(amountPaise: number): Promise<{ id: string }> {
    this.n += 1;
    const id = `order_test_${this.n}`;
    this.orders.push({ id, amountPaise });
    return { id };
  }

  /**
   * Decides how the next refund calls go, one outcome per call: a status to
   * reply with, or an Error to throw (Razorpay refusing). Unqueued calls are processed.
   */
  queueRefunds(...outcomes: RefundOutcome[]): void {
    this.refundOutcomes.push(...outcomes);
  }

  /** Every Razorpay order made, in call order. */
  readonly orders: { id: string; amountPaise: number }[] = [];
  /**
   * What a payment lookup answers, by payment id. A payment not listed here cannot be looked up, as when Razorpay cannot
   * be reached: checkout then relies on the signature alone.
   */
  readonly payments = new Map<string, Omit<GatewayPayment, 'id'>>();

  async fetchPayment(paymentId: string): Promise<GatewayPayment> {
    const payment = this.payments.get(paymentId);
    if (!payment) throw new Error('fake Razorpay: unreachable');
    return { id: paymentId, ...payment };
  }

  async refund(paymentId: string, amountPaise: number, notes: Record<string, string>): Promise<GatewayRefund> {
    const outcome = this.refundOutcomes.shift() ?? 'processed';
    if (outcome instanceof Error) throw outcome;
    this.n += 1;
    const id = `rfnd_test_${this.n}`;
    this.refunds.push({ id, paymentId, amountPaise, notes });
    return { id, status: outcome };
  }
}

/** One call to the fake FCM: who it went to and what it said. */
export interface FakePush {
  tokens: string[];
  title: string;
  body: string;
  data?: Record<string, string>;
  /** notification.imageUrl, when the push carried a picture. */
  imageUrl?: string;
}

/**
 * Stands in for Firebase Cloud Messaging. Every token is delivered unless it is listed in `refusals` (token to the
 * error code FCM gives), and `throwNext` makes the next whole call fail the way a network or credentials error does.
 */
export class FakeMessaging {
  readonly sent: FakePush[] = [];
  /** Single sends: iOS Live Activity updates (the phone's token, the activity's token, and the aps payload). */
  readonly single: { token: string; liveActivityToken?: string; aps?: Record<string, unknown> }[] = [];
  readonly refusals = new Map<string, string>();
  private readonly thrown: Error[] = [];

  throwNext(code: string): void {
    this.thrown.push(Object.assign(new Error(`fake FCM failure: ${code}`), { code }));
  }

  async sendEachForMulticast(message: {
    tokens: string[];
    notification?: { title?: string; body?: string; imageUrl?: string };
    data?: Record<string, string>;
  }) {
    const failure = this.thrown.shift();
    if (failure) throw failure;
    this.sent.push({
      tokens: [...message.tokens],
      title: message.notification?.title ?? '',
      body: message.notification?.body ?? '',
      data: message.data,
      ...(message.notification?.imageUrl ? { imageUrl: message.notification.imageUrl } : {}),
    });
    const responses = message.tokens.map((token, i) => {
      const code = this.refusals.get(token);
      return code ? { success: false, error: { code, message: code } } : { success: true, messageId: `fake-${i}` };
    });
    const failureCount = responses.filter((r) => !r.success).length;
    return { successCount: responses.length - failureCount, failureCount, responses };
  }

  async send(message: { token: string; apns?: { liveActivityToken?: string; payload?: { aps?: Record<string, unknown> } } }) {
    this.single.push({ token: message.token, liveActivityToken: message.apns?.liveActivityToken, aps: message.apns?.payload?.aps });
    return `fake-single-${this.single.length}`;
  }

  reset(): void {
    this.single.length = 0;
    this.sent.length = 0;
    this.refusals.clear();
    this.thrown.length = 0;
  }
}

/** Stands in for FirebaseService: sign-in stays on the dev bypass, and push is off until `messaging` is set. */
export class FakeFirebase {
  auth = null;
  messaging: FakeMessaging | null = null;
}

/** Polls until `check` passes (event listeners run after the HTTP response). */
export async function waitFor(check: () => boolean | Promise<boolean>, timeoutMs = 3000): Promise<void> {
  const start = Date.now();
  while (!(await check())) {
    if (Date.now() - start > timeoutMs) throw new Error('waitFor timed out');
    await new Promise((r) => setTimeout(r, 20));
  }
}
