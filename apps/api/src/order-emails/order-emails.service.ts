import { Inject, Injectable, Logger, OnModuleInit } from '@nestjs/common';
import { OnEvent } from '@nestjs/event-emitter';
import { APP_ENV } from '../config/config.module.js';
import type { Env } from '../config/env.js';
import { Events, type OrderCreatedEvent, type PaymentCapturedEvent } from '../events.js';
import { JobScheduler } from '../jobs/job-scheduler.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { SettingsService } from '../settings/settings.service.js';
import { PaymentRecordStatus } from '../generated/prisma/enums.js';
import { renderOrderEmail } from './order-email.render.js';
import { renderReceiptEmail } from './receipt-email.render.js';

export const ORDER_EMAIL_QUEUE = 'order-email';
export const RECEIPT_EMAIL_QUEUE = 'receipt-email';
const RESEND_URL = 'https://api.resend.com/emails';
/** Runs of one email job in all (the first try and two retries). */
const MAX_ATTEMPTS = 3;
/** Give up on a hung request so the job can retry. */
const TIMEOUT_MS = 15_000;

interface OrderEmailJob {
  orderId: string;
}

interface ReceiptEmailJob {
  paymentId: string;
}

/** True when the server has what Resend needs: an API key and a sender. */
export function orderEmailConfigured(env: Pick<Env, 'RESEND_API_KEY' | 'ORDER_EMAIL_FROM'>): boolean {
  return env.RESEND_API_KEY !== '' && env.ORDER_EMAIL_FROM !== '';
}

/**
 * Emails the team (the recipients set in admin) for every new order, through Resend's HTTP API. The send runs as a
 * background job so a slow or failing email never delays placing the order, and a failed send is retried.
 */
@Injectable()
export class OrderEmailsService implements OnModuleInit {
  private readonly logger = new Logger(OrderEmailsService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly settings: SettingsService,
    private readonly jobs: JobScheduler,
    @Inject(APP_ENV) private readonly env: Env,
  ) {}

  onModuleInit(): void {
    this.jobs.register<OrderEmailJob>(ORDER_EMAIL_QUEUE, (job) => this.send(job.orderId));
    this.jobs.register<ReceiptEmailJob>(RECEIPT_EMAIL_QUEUE, (job) => this.sendReceipt(job.paymentId));
    if (!this.env.RESEND_API_KEY) this.logger.log('New-order emails are off: RESEND_API_KEY is not set');
    else if (!this.env.ORDER_EMAIL_FROM) this.logger.log('New-order emails are off: ORDER_EMAIL_FROM is not set');
  }

  @OnEvent(Events.OrderCreated, { async: true, suppressErrors: true })
  async onOrderCreated(e: OrderCreatedEvent): Promise<void> {
    try {
      if (!(await this.shouldSend())) return;
      // The order id doubles as the job id, so the same order is never queued twice.
      await this.jobs.schedule<OrderEmailJob>(ORDER_EMAIL_QUEUE, { orderId: e.orderId }, { jobId: e.orderId, retryLimit: MAX_ATTEMPTS - 1 });
    } catch (err) {
      this.logger.error(`Order ${e.orderNumber}: could not queue the order email: ${String(err)}`);
    }
  }

  /** A confirmed payment: queue the receipt email. The payment id doubles as the job id, so a repeated event never queues it twice. */
  @OnEvent(Events.PaymentCaptured, { async: true, suppressErrors: true })
  async onPaymentCaptured(e: PaymentCapturedEvent): Promise<void> {
    try {
      if (!e.paymentId || !orderEmailConfigured(this.env)) return;
      await this.jobs.schedule<ReceiptEmailJob>(RECEIPT_EMAIL_QUEUE, { paymentId: e.paymentId }, { jobId: e.paymentId, retryLimit: MAX_ATTEMPTS - 1 });
    } catch (err) {
      this.logger.error(`Order ${e.orderNumber}: could not queue the receipt email: ${String(err)}`);
    }
  }

  /** The job: emails the receipt of one confirmed payment to the customer, when they have an email address. Throws on a failed send so the job retries. */
  async sendReceipt(paymentId: string): Promise<void> {
    if (!orderEmailConfigured(this.env)) return;
    const payment = await this.prisma.payment.findUnique({
      where: { id: paymentId },
      include: { order: { select: { orderNumber: true, totalPaise: true, paidPaise: true, customer: { select: { name: true, email: true } } } } },
    });
    if (!payment || payment.status !== PaymentRecordStatus.CAPTURED) return;
    const to = payment.order.customer.email?.trim();
    if (!to) return;
    const email = renderReceiptEmail({
      customerName: payment.order.customer.name,
      orderNumber: payment.order.orderNumber,
      provider: payment.provider,
      amountPaise: payment.amountPaise,
      paidAt: payment.capturedAt ?? payment.updatedAt,
      totalPaise: payment.order.totalPaise,
      paidPaise: payment.order.paidPaise,
    });
    let status: number;
    try {
      const res = await fetch(RESEND_URL, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${this.env.RESEND_API_KEY}`,
          'Content-Type': 'application/json',
          // Resend drops a repeat of the same key, so a retry after a lost response cannot send twice.
          'Idempotency-Key': `receipt-email/${payment.id}`,
        },
        body: JSON.stringify({ from: this.env.ORDER_EMAIL_FROM, to: [to], ...email }),
        signal: AbortSignal.timeout(TIMEOUT_MS),
      });
      status = res.status;
    } catch (err) {
      this.logger.warn(`Order ${payment.order.orderNumber}: receipt email request failed (${err instanceof Error ? err.name : 'error'})`);
      throw new Error(`Receipt email for ${payment.order.orderNumber} failed: no response`);
    }
    if (status < 200 || status >= 300) {
      this.logger.warn(`Order ${payment.order.orderNumber}: Resend answered ${status} for the receipt`);
      throw new Error(`Receipt email for ${payment.order.orderNumber} failed: HTTP ${status}`);
    }
    this.logger.log(`Order ${payment.order.orderNumber}: receipt email sent (HTTP ${status})`);
  }

  private async shouldSend(): Promise<boolean> {
    if (!orderEmailConfigured(this.env)) return false;
    const s = await this.settings.get();
    return s.orderEmailEnabled && s.orderEmailRecipients.length > 0;
  }

  /** The job: renders and sends one order's email. Throws on a failed send so the job retries. */
  async send(orderId: string): Promise<void> {
    if (!orderEmailConfigured(this.env)) return;
    // Settings may have changed since the order was queued: read them fresh.
    const s = await this.settings.getFresh();
    if (!s.orderEmailEnabled || s.orderEmailRecipients.length === 0) return;
    const order = await this.prisma.order.findUnique({
      where: { id: orderId },
      include: {
        customer: { select: { name: true, phone: true, contactPhone: true } },
        items: { orderBy: { name: 'asc' }, include: { catalogItem: { select: { category: { select: { name: true } } } } } },
      },
    });
    if (!order) return;

    const email = renderOrderEmail(order, s.orderEmailSubject, this.env.ADMIN_APP_URL);
    let status: number;
    try {
      const res = await fetch(RESEND_URL, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${this.env.RESEND_API_KEY}`,
          'Content-Type': 'application/json',
          // Resend drops a repeat of the same key, so a retry after a lost response cannot send twice.
          'Idempotency-Key': `order-email/${order.id}`,
        },
        body: JSON.stringify({ from: this.env.ORDER_EMAIL_FROM, to: s.orderEmailRecipients, ...email }),
        signal: AbortSignal.timeout(TIMEOUT_MS),
      });
      status = res.status;
    } catch (err) {
      this.logger.warn(`Order ${order.orderNumber}: order email request failed (${err instanceof Error ? err.name : 'error'})`);
      throw new Error(`Order email for ${order.orderNumber} failed: no response`);
    }
    if (status < 200 || status >= 300) {
      this.logger.warn(`Order ${order.orderNumber}: Resend answered ${status}`);
      throw new Error(`Order email for ${order.orderNumber} failed: HTTP ${status}`);
    }
    this.logger.log(`Order ${order.orderNumber}: order email sent (HTTP ${status})`);
  }
}
