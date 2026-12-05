import { vi } from 'vitest';
import type { Env } from '../config/env.js';
import { Events } from '../events.js';
import { PaymentProvider, PaymentRecordStatus } from '../generated/prisma/enums.js';
import type { JobScheduler } from '../jobs/job-scheduler.js';
import type { PrismaService } from '../prisma/prisma.service.js';
import type { SettingsService } from '../settings/settings.service.js';
import { OrderEmailsService, RECEIPT_EMAIL_QUEUE } from './order-emails.service.js';
import { renderReceiptEmail } from './receipt-email.render.js';

const PAYMENT_ID = '7f1c2d3e-4b5a-4c6d-8e9f-0a1b2c3d4e5f';
const on = { RESEND_API_KEY: 're_test', ORDER_EMAIL_FROM: 'IronDost <orders@example.com>' } as Env;
const off = { RESEND_API_KEY: '', ORDER_EMAIL_FROM: '' } as Env;
const event = { orderId: 'o1', orderNumber: 'ID001042', customerId: 'c1', pickupDriverId: null, deliveryDriverId: null, amountPaise: 24800, provider: 'CASH' as const, paymentId: PAYMENT_ID };

function make(env: Env, payment: unknown = null) {
  const jobs = { register: vi.fn(), schedule: vi.fn().mockResolvedValue(undefined) };
  const prisma = { payment: { findUnique: vi.fn().mockResolvedValue(payment) } };
  const service = new OrderEmailsService(prisma as unknown as PrismaService, {} as SettingsService, jobs as unknown as JobScheduler, env);
  return { service, jobs, prisma };
}

const payment = (email: string | null, status: PaymentRecordStatus = PaymentRecordStatus.CAPTURED) => ({
  id: PAYMENT_ID,
  provider: PaymentProvider.UPI_SHOP,
  status,
  amountPaise: 24800,
  capturedAt: new Date('2026-12-05T10:00:00.000Z'),
  updatedAt: new Date(),
  order: { orderNumber: 'ID001042', totalPaise: 24800, paidPaise: 24800, customer: { name: 'Asha', email } },
});

describe('receipt emails', () => {
  afterEach(() => vi.unstubAllGlobals());

  it('queues one job per payment, keyed by the payment id', async () => {
    const { service, jobs } = make(on);
    await service.onPaymentCaptured(event);
    expect(jobs.schedule).toHaveBeenCalledWith(RECEIPT_EMAIL_QUEUE, { paymentId: PAYMENT_ID }, expect.objectContaining({ jobId: PAYMENT_ID }));
    expect(Events.PaymentCaptured).toBe('payment.captured');
  });

  it('queues nothing when email is not set up, or the event has no payment id', async () => {
    const a = make(off);
    await a.service.onPaymentCaptured(event);
    const b = make(on);
    await b.service.onPaymentCaptured({ ...event, paymentId: undefined });
    expect(a.jobs.schedule).not.toHaveBeenCalled();
    expect(b.jobs.schedule).not.toHaveBeenCalled();
  });

  it('sends nothing to a customer with no email', async () => {
    const fetchMock = vi.fn();
    vi.stubGlobal('fetch', fetchMock);
    await make(on, payment(null)).service.sendReceipt(PAYMENT_ID);
    await make(on, payment('  ')).service.sendReceipt(PAYMENT_ID);
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it('sends nothing for a payment that is not confirmed', async () => {
    const fetchMock = vi.fn();
    vi.stubGlobal('fetch', fetchMock);
    await make(on, payment('asha@example.com', PaymentRecordStatus.CREATED)).service.sendReceipt(PAYMENT_ID);
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it('emails the customer with an idempotency key for the payment', async () => {
    const fetchMock = vi.fn().mockResolvedValue({ status: 200 });
    vi.stubGlobal('fetch', fetchMock);
    await make(on, payment('asha@example.com')).service.sendReceipt(PAYMENT_ID);
    const [, init] = fetchMock.mock.calls[0] as [string, { headers: Record<string, string>; body: string }];
    expect(init.headers['Idempotency-Key']).toBe(`receipt-email/${PAYMENT_ID}`);
    const body = JSON.parse(init.body) as { to: string[]; subject: string };
    expect(body.to).toEqual(['asha@example.com']);
    expect(body.subject).toBe('Payment received ₹248 for order ID001042');
  });

  it('fails the job (so it retries) when Resend refuses', async () => {
    vi.stubGlobal('fetch', vi.fn().mockResolvedValue({ status: 500 }));
    await expect(make(on, payment('asha@example.com')).service.sendReceipt(PAYMENT_ID)).rejects.toThrow('HTTP 500');
  });

  it('does not call Resend at all when email is not set up', async () => {
    const fetchMock = vi.fn();
    vi.stubGlobal('fetch', fetchMock);
    await make(off, payment('asha@example.com')).service.sendReceipt(PAYMENT_ID);
    expect(fetchMock).not.toHaveBeenCalled();
  });
});

describe('renderReceiptEmail', () => {
  const base = { customerName: 'Asha <b>', orderNumber: 'ID001042', provider: PaymentProvider.CASH, amountPaise: 10000, paidAt: new Date('2026-12-05T10:00:00.000Z'), totalPaise: 24800, paidPaise: 10000 };

  it('shows what is still to pay and escapes the name', () => {
    const mail = renderReceiptEmail(base);
    expect(mail.text).toContain('Still to pay: ₹148');
    expect(mail.text).toContain('Paid by: Cash');
    expect(mail.html).toContain('Asha &lt;b&gt;');
    expect(mail.html).not.toContain('<b>');
  });

  it('says nothing more is due when paid in full', () => {
    expect(renderReceiptEmail({ ...base, paidPaise: 24800 }).text).toContain('Nothing more to pay');
  });
});
