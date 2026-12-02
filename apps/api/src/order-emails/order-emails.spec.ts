import type { Env } from '../config/env.js';
import { PaymentMethod, TimeSlot } from '../generated/prisma/enums.js';
import type { JobScheduler } from '../jobs/job-scheduler.js';
import type { PrismaService } from '../prisma/prisma.service.js';
import type { SettingsService } from '../settings/settings.service.js';
import { escapeHtml, renderOrderEmail, renderSubject, type OrderEmailOrder } from './order-email.render.js';
import { ORDER_EMAIL_QUEUE, OrderEmailsService, orderEmailConfigured } from './order-emails.service.js';

const ORDER_ID = '7f1c2d3e-4b5a-4c6d-8e9f-0a1b2c3d4e5f';

function order(overrides: Partial<OrderEmailOrder> = {}): OrderEmailOrder {
  return {
    id: ORDER_ID,
    orderNumber: 'ID001042',
    // 2026-12-02 09:30 UTC = 3:00 pm IST
    createdAt: new Date('2026-12-02T09:30:00.000Z'),
    paymentMethod: PaymentMethod.COD,
    totalPaise: 24800,
    isExpress: false,
    pickupDate: new Date('2026-12-03T00:00:00.000Z'),
    pickupSlot: TimeSlot.MORNING,
    deliveryDate: new Date('2026-12-05T00:00:00.000Z'),
    deliverySlot: TimeSlot.EVENING,
    pickupAddress: {
      houseNo: '12-3',
      building: 'Lake View',
      street: 'Road No. 5',
      area: 'Banjara Hills',
      landmark: null,
      city: 'Hyderabad',
      pincode: '500034',
      contactName: 'Asha',
      contactPhone: '+919876543210',
    },
    instructions: null,
    careNote: null,
    customer: { name: 'Asha', phone: '+919876543210', contactPhone: null },
    items: [
      { name: 'Shirt', quantity: 3, lineTotalPaise: 6000, catalogItem: { category: { name: 'Ironing' } } },
      { name: 'Saree', quantity: 1, lineTotalPaise: 18800, catalogItem: { category: { name: 'Dry cleaning' } } },
    ],
    ...overrides,
  };
}

describe('renderSubject', () => {
  const values = { orderNumber: 'ID001042', total: '₹248', customerName: 'Asha', area: 'Banjara Hills', pickupSlot: 'Thu, 3 Dec, 07:00–11:00' };

  it('fills every placeholder', () => {
    expect(renderSubject('{orderNumber} {total} {customerName} {area} {pickupSlot}', values)).toBe(
      'ID001042 ₹248 Asha Banjara Hills Thu, 3 Dec, 07:00–11:00',
    );
  });

  it('keeps unknown placeholders as typed and drops line breaks', () => {
    expect(renderSubject('New {orderNumber} {unknown}\r\nX', values)).toBe('New ID001042 {unknown} X');
  });
});

describe('renderOrderEmail', () => {
  it('has the order facts in the HTML and the text', () => {
    const e = renderOrderEmail(order({ isExpress: true, paymentMethod: PaymentMethod.ONLINE }), 'New order {orderNumber} · {total}', 'https://admin.example.com');
    expect(e.subject).toBe('New order ID001042 · ₹248');
    for (const body of [e.html, e.text]) {
      expect(body).toContain('ID001042');
      expect(body).toContain('IST');
      expect(body).toContain('Online');
      expect(body).toContain('₹248');
      expect(body).toContain('Express');
      expect(body).toContain('+919876543210');
      expect(body).toContain('Road No. 5');
      expect(body).toContain('500034');
      expect(body).toContain('07:00–11:00');
      expect(body).toContain('16:00–20:00');
      expect(body).toContain('Dry cleaning');
      expect(body).toContain('Saree');
      expect(body).toContain(`https://admin.example.com/orders/${ORDER_ID}`);
    }
    expect(e.html).toContain('Open in admin');
    expect(e.text).toContain('Shirt × 3 = ₹60');
  });

  it('says cash, leaves out Express and the admin button when they do not apply', () => {
    const e = renderOrderEmail(order(), 'x', '');
    expect(e.text).toContain('Payment: Cash');
    expect(e.text).not.toContain('Express');
    expect(e.html).not.toContain('Open in admin');
    expect(e.text).not.toContain('Open in admin');
  });

  it('shows the pickup and care notes', () => {
    const e = renderOrderEmail(order({ instructions: 'Ring twice', careNote: 'Coffee stain on the saree' }), 'x', '');
    expect(e.text).toContain('Pickup note: Ring twice');
    expect(e.text).toContain('Care note: Coffee stain on the saree');
    expect(e.html).toContain('Coffee stain on the saree');
  });

  it('escapes what customers typed, so markup shows as text', () => {
    const e = renderOrderEmail(
      order({
        pickupAddress: { ...(order().pickupAddress as object), contactName: '<script>alert(1)</script>', street: '<b>Main</b> & "Co"' },
        instructions: '<img src=x onerror=alert(1)>',
        careNote: "it's <i>silk</i>",
      }),
      'x',
      '',
    );
    expect(e.html).not.toContain('<script>');
    expect(e.html).not.toContain('<img');
    expect(e.html).not.toContain('<b>Main');
    expect(e.html).not.toContain('<i>silk');
    expect(e.html).toContain('&lt;script&gt;alert(1)&lt;/script&gt;');
    expect(e.html).toContain('&lt;b&gt;Main&lt;/b&gt; &amp; &quot;Co&quot;');
    expect(e.html).toContain('it&#39;s &lt;i&gt;silk&lt;/i&gt;');
    expect(escapeHtml('<a href="x">\'&')).toBe('&lt;a href=&quot;x&quot;&gt;&#39;&amp;');
  });
});

describe('OrderEmailsService', () => {
  const configuredEnv = { RESEND_API_KEY: 're_test_key', ORDER_EMAIL_FROM: 'IronDost Orders <orders@example.com>', ADMIN_APP_URL: 'https://admin.example.com' };
  const recipients = ['ops@example.com', 'owner@example.com'];

  function setup(opts: { env?: Partial<typeof configuredEnv>; enabled?: boolean; recipients?: string[]; found?: boolean } = {}) {
    const settingsRow = {
      orderEmailEnabled: opts.enabled ?? true,
      orderEmailRecipients: opts.recipients ?? recipients,
      orderEmailSubject: 'New order {orderNumber} · {total} · {customerName}',
    };
    const settings = { get: vi.fn(async () => settingsRow), getFresh: vi.fn(async () => settingsRow) };
    const prisma = { order: { findUnique: vi.fn(async () => (opts.found === false ? null : order())) } };
    const jobs = { register: vi.fn(), schedule: vi.fn(async () => undefined) };
    const env = { ...configuredEnv, ...opts.env } as Env;
    const service = new OrderEmailsService(prisma as unknown as PrismaService, settings as unknown as SettingsService, jobs as unknown as JobScheduler, env);
    return { service, jobs, prisma };
  }

  const fetchMock = vi.fn();
  beforeEach(() => {
    fetchMock.mockReset();
    fetchMock.mockResolvedValue(new Response('{"id":"email_1"}', { status: 200 }));
    vi.stubGlobal('fetch', fetchMock);
  });
  afterEach(() => vi.unstubAllGlobals());

  const event = { orderId: ORDER_ID, orderNumber: 'ID001042', customerId: 'c', pickupDriverId: null, deliveryDriverId: null, status: 'PENDING' as const };

  it('is configured only with both a key and a sender', () => {
    expect(orderEmailConfigured(configuredEnv)).toBe(true);
    expect(orderEmailConfigured({ ...configuredEnv, RESEND_API_KEY: '' })).toBe(false);
    expect(orderEmailConfigured({ ...configuredEnv, ORDER_EMAIL_FROM: '' })).toBe(false);
  });

  it('queues one job per new order, keyed by the order', async () => {
    const { service, jobs } = setup();
    await service.onOrderCreated(event);
    expect(jobs.schedule).toHaveBeenCalledWith(ORDER_EMAIL_QUEUE, { orderId: ORDER_ID }, { jobId: ORDER_ID, retryLimit: 2 });
  });

  it('sends to every recipient with the rendered subject', async () => {
    const { service } = setup();
    await service.send(ORDER_ID);
    expect(fetchMock).toHaveBeenCalledTimes(1);
    const [url, init] = fetchMock.mock.calls[0] as [string, RequestInit];
    expect(url).toBe('https://api.resend.com/emails');
    expect(init.method).toBe('POST');
    expect((init.headers as Record<string, string>).Authorization).toBe('Bearer re_test_key');
    const body = JSON.parse(init.body as string);
    expect(body.from).toBe('IronDost Orders <orders@example.com>');
    expect(body.to).toEqual(recipients);
    expect(body.subject).toBe('New order ID001042 · ₹248 · Asha');
    expect(body.html).toContain('ID001042');
    expect(body.text).toContain('ID001042');
  });

  it.each([
    ['the setting is off', { enabled: false }],
    ['there are no recipients', { recipients: [] }],
    ['there is no API key', { env: { RESEND_API_KEY: '' } }],
    ['there is no sender', { env: { ORDER_EMAIL_FROM: '' } }],
  ])('does nothing when %s', async (_label, opts) => {
    const { service, jobs } = setup(opts);
    await service.onOrderCreated(event);
    await service.send(ORDER_ID);
    expect(jobs.schedule).not.toHaveBeenCalled();
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it('skips an order that no longer exists', async () => {
    const { service } = setup({ found: false });
    await expect(service.send(ORDER_ID)).resolves.toBeUndefined();
    expect(fetchMock).not.toHaveBeenCalled();
  });

  it('throws on a non-2xx answer so the job retries', async () => {
    fetchMock.mockResolvedValue(new Response('{"message":"invalid from"}', { status: 422 }));
    const { service } = setup();
    await expect(service.send(ORDER_ID)).rejects.toThrow(/HTTP 422/);
  });

  it('throws when Resend cannot be reached', async () => {
    fetchMock.mockRejectedValue(new TypeError('fetch failed'));
    const { service } = setup();
    await expect(service.send(ORDER_ID)).rejects.toThrow(/no response/);
  });
});
