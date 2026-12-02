// IronDost staging load test (k6). See README.md in this folder. Never point it at the live API.
// Run: k6 run -e BASE=http://localhost:4020 customer-flow.js
import http from 'k6/http';
import { check, sleep, group } from 'k6';
import { Trend, Counter } from 'k6/metrics';

const BASE = __ENV.BASE || 'http://localhost:4020';
const PEAK = Number(__ENV.PEAK || 50);
const ORDER_SHARE = Number(__ENV.ORDER_SHARE || 0.2); // share of visits that place an order

const tOpen = new Trend('t_app_open', true);
const tBrowse = new Trend('t_browse', true);
const tSlots = new Trend('t_slots', true);
const tQuote = new Trend('t_quote', true);
const tOrder = new Trend('t_place_order', true);
const orders = new Counter('orders_placed');
const slotFull = new Counter('order_slot_unavailable');

export const options = {
  scenarios: {
    c10: { executor: 'constant-vus', vus: 10, duration: '2m', tags: { stage: 'c10' } },
    c25: { executor: 'constant-vus', vus: 25, duration: '2m', startTime: '2m15s', tags: { stage: 'c25' } },
    c50: { executor: 'constant-vus', vus: 50, duration: '2m', startTime: '4m30s', tags: { stage: 'c50' } },
  },
  thresholds: {
    http_req_failed: ['rate<0.01'],
    http_req_duration: ['p(95)<2000'],
    'http_req_duration{stage:c10}': ['p(95)<2000'],
    'http_req_duration{stage:c25}': ['p(95)<2000'],
    'http_req_duration{stage:c50}': ['p(95)<2000'],
    'http_req_failed{stage:c10}': ['rate<0.01'],
    'http_req_failed{stage:c25}': ['rate<0.01'],
    'http_req_failed{stage:c50}': ['rate<0.01'],
  },
  summaryTrendStats: ['avg', 'med', 'p(90)', 'p(95)', 'max'],
};

const json = { 'content-type': 'application/json' };
const run = Date.now() % 100000;

function auth(vu) {
  // +91 91 + 3-digit run + 5-digit user: unique per run and user.
  const phone = `+9191${String(run % 1000).padStart(3, '0')}${String(vu).padStart(5, '0')}`;
  return { Authorization: `Bearer dev:${phone}`, 'X-Forwarded-For': `10.${run % 250}.${Math.floor(vu / 250)}.${vu % 250}`, ...json };
}

let ready = false;
let addressId = null;
let catalog = null;

function setUp(h) {
  const s = http.post(`${BASE}/v1/auth/session`, JSON.stringify({ app: 'CUSTOMER' }), { headers: h, tags: { name: 'session' } });
  check(s, { 'session 2xx': (r) => r.status < 300 });
  const a = http.post(
    `${BASE}/v1/me/addresses`,
    JSON.stringify({ label: 'Home', houseNo: `${__VU}-1`, street: 'Kala Nagar', area: 'LB Nagar', city: 'Hyderabad', state: 'Telangana', pincode: '500074', latitude: 17.3466, longitude: 78.5504, isPrimary: true }),
    { headers: h, tags: { name: 'address' } },
  );
  check(a, { 'address 2xx': (r) => r.status < 300 });
  addressId = a.status < 300 ? a.json('id') : null;
  ready = true;
}

export default function () {
  const h = auth(__VU);
  if (!ready) setUp(h);

  group('app open', () => {
    const t0 = Date.now();
    const res = http.batch([
      ['GET', `${BASE}/v1/config`, null, { headers: h, tags: { name: 'config' } }],
      ['GET', `${BASE}/v1/me`, null, { headers: h, tags: { name: 'me' } }],
      ['GET', `${BASE}/v1/orders`, null, { headers: h, tags: { name: 'orders' } }],
      ['GET', `${BASE}/v1/me/notifications`, null, { headers: h, tags: { name: 'notifications' } }],
    ]);
    res.forEach((r) => check(r, { 'open 2xx': (x) => x.status < 300 }));
    tOpen.add(Date.now() - t0);
  });
  sleep(1 + Math.random() * 2);

  group('browse', () => {
    const t0 = Date.now();
    const r = http.get(`${BASE}/v1/catalog`, { headers: h, tags: { name: 'catalog' } });
    check(r, { 'catalog 2xx': (x) => x.status < 300 });
    if (r.status < 300 && !catalog) catalog = r.json();
    tBrowse.add(Date.now() - t0);
  });
  sleep(2 + Math.random() * 3);
  if (!catalog || !addressId) return;

  const dc = catalog.find((c) => c.slug === 'dry-cleaning') || catalog[0];
  const wf = catalog.find((c) => c.slug === 'wash-and-fold') || catalog[0];
  const items = [
    { catalogItemId: dc.items[__ITER % dc.items.length].id, quantity: 1 + (__ITER % 3) },
    { catalogItemId: wf.items[__VU % wf.items.length].id, quantity: 2 },
  ];

  let quoteOk = false;
  group('quote', () => {
    const t0 = Date.now();
    const q = http.post(`${BASE}/v1/orders/quote`, JSON.stringify({ items }), { headers: h, tags: { name: 'quote' } });
    quoteOk = check(q, { 'quote 2xx': (x) => x.status < 300 });
    tQuote.add(Date.now() - t0);
  });
  sleep(1 + Math.random() * 2);

  let pickup = null;
  let delivery = null;
  group('slots', () => {
    const t0 = Date.now();
    const p = http.get(`${BASE}/v1/schedule/pickup-slots?days=7`, { headers: h, tags: { name: 'pickup-slots' } });
    check(p, { 'pickup slots 2xx': (x) => x.status < 300 });
    const open = p.status < 300 ? p.json().filter((s) => s.available) : [];
    if (open.length) {
      pickup = open[Math.floor(Math.random() * open.length)];
      const cats = `${dc.id},${wf.id}`;
      const d = http.get(`${BASE}/v1/schedule/delivery-slots?pickupDate=${pickup.date}&pickupSlot=${pickup.slot}&categoryIds=${cats}&days=7`, { headers: h, tags: { name: 'delivery-slots' } });
      check(d, { 'delivery slots 2xx': (x) => x.status < 300 });
      const dOpen = d.status < 300 ? d.json().filter((s) => s.available) : [];
      delivery = dOpen[0] || null;
    }
    tSlots.add(Date.now() - t0);
  });
  sleep(2 + Math.random() * 3);

  if (quoteOk && pickup && delivery && Math.random() < ORDER_SHARE) {
    group('place order', () => {
      const t0 = Date.now();
      const o = http.post(
        `${BASE}/v1/orders`,
        JSON.stringify({ items, pickupDate: pickup.date, pickupSlot: pickup.slot, deliveryDate: delivery.date, deliverySlot: delivery.slot, pickupAddressId: addressId, paymentMethod: 'COD' }),
        { headers: h, tags: { name: 'place-order' }, responseCallback: http.expectedStatuses({ min: 200, max: 299 }, 409) },
      );
      // 409 = the slot filled up between listing and booking: real behaviour under load, counted separately.
      if (o.status === 409) slotFull.add(1);
      else if (check(o, { 'order 2xx': (x) => x.status < 300 })) orders.add(1);
      tOrder.add(Date.now() - t0);
    });
  }
  sleep(3 + Math.random() * 4);
}
