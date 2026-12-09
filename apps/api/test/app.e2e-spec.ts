import { createHash, createHmac, randomUUID } from 'node:crypto';
import { existsSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import sharp from 'sharp';
import type { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import { inject } from 'vitest';
import { AdminService } from '../src/admin/admin.service.js';
import { AppModule } from '../src/app.module.js';
import { configureApp } from '../src/app.setup.js';
import { FirebaseService } from '../src/auth/firebase.service.js';
import { addDays, istDate, slotEnd, slotStart, toDbDate } from '../src/common/time.js';
import { TimeSlot } from '../src/generated/prisma/enums.js';
import { configurePhotoLinks, photoUrl } from '../src/uploads/photo-links.js';
import { JobScheduler } from '../src/jobs/job-scheduler.js';
import { RazorpayGateway } from '../src/payments/razorpay.gateway.js';
import { PrismaService } from '../src/prisma/prisma.service.js';
import { CampaignsService } from '../src/campaigns/campaigns.service.js';
import { DuesService } from '../src/dues/dues.service.js';
import { ReferralsListener } from '../src/referrals/referrals.listener.js';
import { ReferralsService } from '../src/referrals/referrals.service.js';
import { SettingsService } from '../src/settings/settings.service.js';
import { FakeFirebase, FakeMessaging, FakeRazorpay, MemoryScheduler, waitFor } from './support.js';

const PHONES = {
  superAdmin: '9000000000',
  admin: '9000000001',
  driver1: '9111111111',
  driver2: '9222222222',
  customer: '9333333333',
  otherCustomer: '9444444444',
  leaver: '9555555555',
  asked: '9666666666',
};
const bearer = (phone: string) => ({ Authorization: `Bearer dev:${phone}` });

describe('Laundry API (e2e)', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  const jobs = new MemoryScheduler();
  const razorpay = new FakeRazorpay();
  const firebase = new FakeFirebase();
  const fcm = new FakeMessaging();
  let http: ReturnType<typeof request>;

  const uploadDir = mkdtempSync(join(tmpdir(), 'irondost-uploads-'));
  const tomorrow = addDays(istDate(new Date()), 1);
  const dayAfter = addDays(tomorrow, 1);

  // Shared state across the sequential steps below.
  let shirtId: string;
  let sareeId: string;
  let driver1Id: string;
  let driver2Id: string;
  let addressId: string;
  let order1Id: string;

  beforeAll(async () => {
    Object.assign(process.env, {
      NODE_ENV: 'test',
      DATABASE_URL: inject('databaseUrl'),
      AUTH_DEV_BYPASS: 'true',
      LOG_LEVEL: 'silent',
      ORDER_NUMBER_PREFIX: 'TS',
      FIREBASE_SERVICE_ACCOUNT_BASE64: '',
      STORAGE_DRIVER: 'local',
      STORAGE_LOCAL_DIR: uploadDir,
      STORAGE_PUBLIC_BASE_URL: 'http://localhost:4999/uploads',
    });
    const moduleRef = await Test.createTestingModule({ imports: [AppModule] })
      .overrideProvider(JobScheduler)
      .useValue(jobs)
      .overrideProvider(RazorpayGateway)
      .useValue(razorpay)
      .overrideProvider(FirebaseService)
      .useValue(firebase)
      .compile();
    app = moduleRef.createNestApplication({ rawBody: true, logger: false });
    configureApp(app);
    // One server on a fixed loopback address for the whole run. Letting supertest open a new ephemeral port for every
    // request made the suite flaky on a busy machine (stray resets and 404s from whatever else answered).
    await app.listen(0, '127.0.0.1');
    prisma = app.get(PrismaService);
    http = request(app.getHttpServer());

    await prisma.user.create({ data: { phone: `+91${PHONES.superAdmin}`, name: 'Owner', role: 'SUPER_ADMIN' } });
    // The suite books many orders into the same windows; the capacity rules have their own section below, which sets a cap.
    await prisma.businessSettings.update({ where: { id: 1 }, data: { dispatchBatchSize: 3, pickupCapacityPerSlot: null } });
  });

  afterAll(async () => {
    await app?.close();
    rmSync(uploadDir, { recursive: true, force: true });
  });

  /** The admin dashboard, read fresh: the suite writes rows directly, which the 30 s dashboard cache would not see. */
  const dashboard = () => {
    app.get(AdminService).clearDashboardCache();
    return http.get('/v1/admin/dashboard');
  };

  const session = (phone: string, appName: 'CUSTOMER' | 'PARTNER' | 'ADMIN') =>
    http.post('/v1/auth/session').set(bearer(phone)).send({ app: appName });

  /** Places an order for the main customer and runs its first dispatch round. */
  async function placeAndDispatch(items: { catalogItemId: string; quantity: number }[]) {
    const res = await http
      .post('/v1/orders')
      .set(bearer(PHONES.customer))
      .send({
        items,
        pickupDate: tomorrow,
        pickupSlot: 'MORNING',
        deliveryDate: dayAfter,
        deliverySlot: 'EVENING',
        pickupAddressId: addressId,
        paymentMethod: 'COD',
      })
      .expect(201);
    const orderId = res.body.id as string;
    await waitFor(() => jobs.has('dispatch-round', (d) => d.orderId === orderId));
    // Order emails are switched on in settings, but the suite has no Resend key or sender, so none is queued.
    expect(jobs.has('order-email')).toBe(false);
    await jobs.run('dispatch-round', (d) => d.orderId === orderId);
    return res.body;
  }

  /** The customer's delivery code, as staff see it. */
  async function deliveryCodeOf(orderId: string): Promise<string> {
    const res = await http.get(`/v1/admin/orders/${orderId}`).set(bearer(PHONES.superAdmin)).expect(200);
    expect(res.body.deliveryCode).toMatch(/^\d{4}$/);
    return res.body.deliveryCode as string;
  }

  /** A photo of the clothes on the order, as its pickup partner saves one in the partner app before Picked up. */
  async function photographed(orderId: string): Promise<void> {
    const order = await prisma.order.findUniqueOrThrow({ where: { id: orderId } });
    await prisma.orderIntakePhoto.create({ data: { orderId, uploadedById: order.pickupDriverId!, key: `intake/${randomUUID()}.webp` } });
  }

  /** A handover photo the partner just took at the door (a fresh upload of theirs), as the partner app sends with Delivered. */
  async function handoverPhoto(driverId: string): Promise<string> {
    const key = `delivery/${randomUUID()}.webp`;
    await prisma.orderDeliveryPhoto.create({ data: { uploadedById: driverId, key } });
    return key;
  }

  async function offerFor(phone: string, orderId: string): Promise<string> {
    const res = await http.get('/v1/driver/offers').set(bearer(phone)).expect(200);
    const offer = res.body.find((o: { orderId: string }) => o.orderId === orderId);
    expect(offer).toBeDefined();
    return offer.offerId as string;
  }

  describe('sign-in', () => {
    it('requires a token and a session', async () => {
      await http.get('/v1/me').expect(401);
      const res = await http.get('/v1/me').set(bearer(PHONES.customer)).expect(401);
      expect(res.body.code).toBe('SESSION_REQUIRED');
    });

    it('creates customers on first sign-in but not staff', async () => {
      const res = await session(PHONES.customer, 'CUSTOMER').expect(200);
      expect(res.body).toMatchObject({ phone: `+91${PHONES.customer}`, phoneVerified: true, role: 'CUSTOMER', isProfileComplete: false });
      const denied = await session(PHONES.driver1, 'PARTNER').expect(403);
      expect(denied.body.code).toBe('NOT_REGISTERED');
    });

    it('keeps each role in its own app', async () => {
      const res = await session(PHONES.customer, 'ADMIN').expect(403);
      expect(res.body.code).toBe('WRONG_APP');
      await session(PHONES.superAdmin, 'ADMIN').expect(200);
    });

    it('blocks customers from admin routes', async () => {
      const res = await http.get('/v1/admin/orders').set(bearer(PHONES.customer)).expect(403);
      expect(res.body.code).toBe('FORBIDDEN_ROLE');
    });
  });

  describe('admin setup', () => {
    it('builds the catalogue', async () => {
      const cat = await http
        .post('/v1/admin/catalog/categories')
        .set(bearer(PHONES.superAdmin))
        .send({ name: 'Ironing', slug: 'ironing' })
        .expect(201);
      const shirt = await http
        .post('/v1/admin/catalog/items')
        .set(bearer(PHONES.superAdmin))
        .send({ categoryId: cat.body.id, name: 'Shirt', pricePaise: 1500 })
        .expect(201);
      const saree = await http
        .post('/v1/admin/catalog/items')
        .set(bearer(PHONES.superAdmin))
        .send({ categoryId: cat.body.id, name: 'Saree', pricePaise: 5000, offerPricePaise: 4000 })
        .expect(201);
      shirtId = shirt.body.id;
      sareeId = saree.body.id;
      expect(saree.body.effectivePricePaise).toBe(4000);

      const bad = await http
        .post('/v1/admin/catalog/items')
        .set(bearer(PHONES.superAdmin))
        .send({ categoryId: cat.body.id, name: 'Kurta', pricePaise: 2000, offerPricePaise: 2500 })
        .expect(400);
      expect(bad.body.code).toBe('INVALID_OFFER_PRICE');

      const pub = await http.get('/v1/catalog').expect(200);
      expect(pub.body[0].items.map((i: { name: string }) => i.name)).toEqual(['Saree', 'Shirt']);
      expect(pub.headers['cache-control']).toBe('public, max-age=60');
    });

    it('serves the public catalogue from memory, and shows an admin price change at once', async () => {
      const shirt = () => http.get('/v1/catalog').expect(200).then((r) => r.body[0].items.find((i: { id: string }) => i.id === shirtId));
      const before = await shirt();
      // Written behind the API's back: the cached catalogue does not see it.
      await prisma.catalogItem.update({ where: { id: shirtId }, data: { name: 'Shirt (renamed directly)' } });
      expect((await shirt()).name).toBe('Shirt');
      // Through the admin API: the cache is dropped, so the new price (and the direct rename) show straight away.
      await http.patch(`/v1/admin/catalog/items/${shirtId}`).set(bearer(PHONES.superAdmin)).send({ name: 'Shirt', pricePaise: before.pricePaise + 100 }).expect(200);
      expect(await shirt()).toMatchObject({ name: 'Shirt', pricePaise: before.pricePaise + 100 });
      // Quotes read prices from the database, never from the cache.
      await prisma.catalogItem.update({ where: { id: shirtId }, data: { pricePaise: before.pricePaise + 200 } });
      const quote = await http.post('/v1/orders/quote').set(bearer(PHONES.customer)).send({ items: [{ catalogItemId: shirtId, quantity: 1 }] });
      expect(quote.body.lines[0].unitPricePaise).toBe((before.offerPricePaise ?? before.pricePaise + 200));
      await http.patch(`/v1/admin/catalog/items/${shirtId}`).set(bearer(PHONES.superAdmin)).send({ pricePaise: before.pricePaise }).expect(200);
      expect((await shirt()).pricePaise).toBe(before.pricePaise);
    });

    it('adds staff and delivery partners who can then sign in', async () => {
      await http
        .post('/v1/admin/staff')
        .set(bearer(PHONES.superAdmin))
        .send({ phone: PHONES.admin, name: 'Ops', role: 'ADMIN' })
        .expect(201);
      await session(PHONES.admin, 'ADMIN').expect(200);
      const d1 = await http
        .post('/v1/admin/drivers')
        .set(bearer(PHONES.admin))
        .send({ phone: PHONES.driver1, name: 'Ravi', vehicleNumber: 'TS09AB1234' })
        .expect(201);
      const d2 = await http
        .post('/v1/admin/drivers')
        .set(bearer(PHONES.admin))
        .send({ phone: `+91 ${PHONES.driver2}`, name: 'Suresh' })
        .expect(201);
      driver1Id = d1.body.id;
      driver2Id = d2.body.id;
      expect(d2.body.phone).toBe(`+91${PHONES.driver2}`);

      for (const phone of [PHONES.driver1, PHONES.driver2]) {
        await session(phone, 'PARTNER').expect(200);
        await http.put('/v1/driver/online').set(bearer(phone)).send({ isOnline: true }).expect(204);
      }
      // Driver 1 is closer to the customer than driver 2.
      await http.put('/v1/driver/location').set(bearer(PHONES.driver1)).send({ latitude: 17.41, longitude: 78.45 }).expect(204);
      await http.put('/v1/driver/location').set(bearer(PHONES.driver2)).send({ latitude: 17.5, longitude: 78.6 }).expect(204);
    });

    it('only lets super admins change settings', async () => {
      await http.patch('/v1/admin/settings').set(bearer(PHONES.admin)).send({ deliveryFeePaise: 0 }).expect(403);
      await http.patch('/v1/admin/settings').set(bearer(PHONES.superAdmin)).send({ deliveryFeePaise: 0 }).expect(200);
    });

    it('saves the order email settings, cleaned up, and refuses bad ones', async () => {
      const owner = bearer(PHONES.superAdmin);
      const before = (await http.get('/v1/admin/settings').set(bearer(PHONES.admin)).expect(200)).body;
      expect(before).toMatchObject({
        orderEmailEnabled: false,
        orderEmailRecipients: [],
        orderEmailSubject: 'New order {orderNumber} · {total}',
        // The suite runs without a Resend key or sender.
        orderEmailConfigured: false,
      });
      await http.patch('/v1/admin/settings').set(bearer(PHONES.admin)).send({ orderEmailEnabled: true }).expect(403);

      const bad = await http.patch('/v1/admin/settings').set(owner).send({ orderEmailRecipients: ['ops@example.com', 'not-an-email'] }).expect(400);
      expect(JSON.stringify(bad.body.message)).toContain('valid email address');
      const many = Array.from({ length: 11 }, (_, i) => `team${i}@example.com`);
      const tooMany = await http.patch('/v1/admin/settings').set(owner).send({ orderEmailRecipients: many }).expect(400);
      expect(JSON.stringify(tooMany.body.message)).toContain('at most 10');
      await http.patch('/v1/admin/settings').set(owner).send({ orderEmailSubject: 'x'.repeat(121) }).expect(400);
      await http.patch('/v1/admin/settings').set(owner).send({ orderEmailSubject: '   ' }).expect(400);

      const saved = await http
        .patch('/v1/admin/settings')
        .set(owner)
        .send({ orderEmailEnabled: true, orderEmailRecipients: [' Ops@Example.com ', 'ops@example.com', 'owner@example.com'], orderEmailSubject: ' {orderNumber} for {customerName} ' })
        .expect(200);
      expect(saved.body).toMatchObject({
        orderEmailEnabled: true,
        orderEmailRecipients: ['ops@example.com', 'owner@example.com'],
        orderEmailSubject: '{orderNumber} for {customerName}',
        orderEmailConfigured: false,
      });
      // Left on for the rest of the suite: without the key and sender no email job is ever queued (checked when ordering).
    });
  });

  describe('customer ordering', () => {
    it('saves the name when the app also sends "phone": null (the generated client writes every field)', async () => {
      const res = await http.patch('/v1/me').set(bearer(PHONES.customer)).send({ name: 'Priya', email: null, phone: null }).expect(200);
      expect(res.body.name).toBe('Priya');
    });

    it('completes the profile and saves an address', async () => {
      await http.patch('/v1/me').set(bearer(PHONES.customer)).send({ name: 'Priya' }).expect(200);
      const res = await http
        .post('/v1/me/addresses')
        .set(bearer(PHONES.customer))
        .send({
          houseNo: 'Flat 302',
          street: 'Road No. 12',
          area: 'Banjara Hills',
          city: 'Hyderabad',
          state: 'Telangana',
          pincode: '500034',
          latitude: 17.4126,
          longitude: 78.4482,
        })
        .expect(201);
      addressId = res.body.id;
      expect(res.body.isPrimary).toBe(true);
      await http.post('/v1/me/addresses').set(bearer(PHONES.customer)).send({ houseNo: '1', street: 'x', city: 'Hyderabad', state: 'TS', pincode: '012345' }).expect(400);
    });

    it('quotes on the server, with promo codes', async () => {
      await http
        .post('/v1/admin/promotions')
        .set(bearer(PHONES.admin))
        .send({
          code: 'first10',
          title: '10% off',
          discountType: 'PERCENT',
          discountValue: 10,
          minOrderPaise: 5000,
          validFrom: new Date(Date.now() - 60_000).toISOString(),
          validTo: new Date(Date.now() + 86_400_000).toISOString(),
        })
        .expect(201);

      const items = [
        { catalogItemId: shirtId, quantity: 4 },
        { catalogItemId: sareeId, quantity: 1 },
      ];
      const plain = await http.post('/v1/orders/quote').set(bearer(PHONES.customer)).send({ items }).expect(200);
      expect(plain.body).toMatchObject({ subtotalPaise: 10000, discountPaise: 0, totalPaise: 10000, canPlaceOrder: true });

      const promo = await http.post('/v1/orders/quote').set(bearer(PHONES.customer)).send({ items, promoCode: 'FIRST10' }).expect(200);
      expect(promo.body).toMatchObject({ discountPaise: 1000, totalPaise: 9000, promoCode: 'FIRST10', promoError: null });

      const small = await http
        .post('/v1/orders/quote')
        .set(bearer(PHONES.customer))
        .send({ items: [{ catalogItemId: shirtId, quantity: 1 }], promoCode: 'FIRST10' })
        .expect(200);
      expect(small.body).toMatchObject({ promoError: 'PROMO_MIN_ORDER', promoShortfallPaise: 3500, canPlaceOrder: false });

      const unknown = await http.post('/v1/orders/quote').set(bearer(PHONES.customer)).send({ items, promoCode: 'NOPE' }).expect(200);
      expect(unknown.body.promoError).toBe('PROMO_NOT_FOUND');
    });

    it('rejects closed slots and short turnarounds', async () => {
      const base = { items: [{ catalogItemId: shirtId, quantity: 1 }], pickupAddressId: addressId, paymentMethod: 'COD' };
      const past = await http
        .post('/v1/orders')
        .set(bearer(PHONES.customer))
        .send({ ...base, pickupDate: addDays(tomorrow, -2), pickupSlot: 'MORNING', deliveryDate: tomorrow, deliverySlot: 'EVENING' })
        .expect(400);
      expect(past.body.code).toBe('PICKUP_SLOT_CLOSED');
      const rushed = await http
        .post('/v1/orders')
        .set(bearer(PHONES.customer))
        .send({ ...base, pickupDate: tomorrow, pickupSlot: 'MORNING', deliveryDate: tomorrow, deliverySlot: 'EVENING' })
        .expect(400);
      expect(rushed.body.code).toBe('DELIVERY_TOO_SOON');
    });

    it('places an order and offers it to the nearest drivers', async () => {
      const res = await http
        .post('/v1/orders')
        .set(bearer(PHONES.customer))
        .send({
          items: [
            { catalogItemId: shirtId, quantity: 4 },
            { catalogItemId: sareeId, quantity: 1 },
          ],
          promoCode: 'FIRST10',
          pickupDate: tomorrow,
          pickupSlot: 'MORNING',
          deliveryDate: dayAfter,
          deliverySlot: 'MORNING',
          pickupAddressId: addressId,
          paymentMethod: 'COD',
          instructions: 'Ring the bell twice',
        })
        .expect(201);
      order1Id = res.body.id;
      expect(res.body).toMatchObject({ status: 'PENDING', totalPaise: 9000, amountDuePaise: 9000, paymentStatus: 'UNPAID' });
      expect(res.body.orderNumber).toMatch(/^TS\d{6}$/);
      expect(res.body.pickupAddress).toMatchObject({ contactName: 'Priya', area: 'Banjara Hills' });

      await waitFor(() => jobs.has('dispatch-round', (d) => d.orderId === order1Id));
      await jobs.run('dispatch-round', (d) => d.orderId === order1Id);

      const offers = await http.get('/v1/driver/offers').set(bearer(PHONES.driver1)).expect(200);
      expect(offers.body).toHaveLength(1);
      expect(offers.body[0]).toMatchObject({ orderId: order1Id, leg: 'PICKUP', area: 'Banjara Hills, Hyderabad', itemCount: 5 });
      expect(offers.body[0].distanceKm).toBeLessThan(1);
      // Offers show the area only, never the customer's phone or full address.
      expect(JSON.stringify(offers.body[0])).not.toContain(PHONES.customer);
      expect(jobs.has('dispatch-expire', (d) => d.orderId === order1Id)).toBe(true);
    });

    it('assigns the pickup to the driver who accepts', async () => {
      const offer2 = await offerFor(PHONES.driver2, order1Id);
      await http.post(`/v1/driver/offers/${offer2}/reject`).set(bearer(PHONES.driver2)).expect(204);
      const offer1 = await offerFor(PHONES.driver1, order1Id);
      const res = await http.post(`/v1/driver/offers/${offer1}/accept`).set(bearer(PHONES.driver1)).expect(200);
      expect(res.body).toMatchObject({ status: 'PICKUP_ASSIGNED', pickupDriver: { id: driver1Id } });

      const again = await http.post(`/v1/driver/offers/${offer2}/accept`).set(bearer(PHONES.driver2)).expect(409);
      expect(again.body.code).toBe('OFFER_CLOSED');

      const tasks = await http.get('/v1/driver/tasks').set(bearer(PHONES.driver1)).expect(200);
      expect(tasks.body.map((o: { id: string }) => o.id)).toContain(order1Id);
      await http.get(`/v1/driver/orders/${order1Id}`).set(bearer(PHONES.driver2)).expect(404);
    });

    it('lets exactly one driver win when two accept at once', async () => {
      const order = await placeAndDispatch([{ catalogItemId: shirtId, quantity: 2 }]);
      const [o1, o2] = await Promise.all([offerFor(PHONES.driver1, order.id), offerFor(PHONES.driver2, order.id)]);
      const results = await Promise.all([
        http.post(`/v1/driver/offers/${o1}/accept`).set(bearer(PHONES.driver1)),
        http.post(`/v1/driver/offers/${o2}/accept`).set(bearer(PHONES.driver2)),
      ]);
      expect(results.map((r) => r.status).sort()).toEqual([200, 409]);
      const loser = results.find((r) => r.status === 409)!;
      expect(['OFFER_TAKEN', 'OFFER_CLOSED']).toContain(loser.body.code);
    });

    it('does not leave an order stuck when every driver declines', async () => {
      const order = await placeAndDispatch([{ catalogItemId: shirtId, quantity: 1 }]);
      for (const phone of [PHONES.driver1, PHONES.driver2]) {
        const id = await offerFor(phone, order.id);
        await http.post(`/v1/driver/offers/${id}/reject`).set(bearer(phone)).expect(204);
      }
      // The last rejection starts the next round at once; nobody is left, so admins are alerted.
      const flagged = await http.get('/v1/admin/orders?dispatchFailed=true').set(bearer(PHONES.admin)).expect(200);
      expect(flagged.body.items.map((o: { id: string }) => o.id)).toContain(order.id);
      expect(jobs.has('dispatch-round', (d) => d.orderId === order.id)).toBe(true); // retry queued
      await waitFor(async () =>
        (await prisma.notification.count({ where: { type: 'dispatch_failed', data: { path: ['orderId'], equals: order.id } } })) > 0,
      );

      const assigned = await http
        .post(`/v1/admin/orders/${order.id}/assign`)
        .set(bearer(PHONES.admin))
        .send({ leg: 'PICKUP', driverId: driver2Id })
        .expect(200);
      expect(assigned.body).toMatchObject({ status: 'PICKUP_ASSIGNED', dispatchFailedAt: null, pickupDriver: { id: driver2Id } });

      const dash = await dashboard().set(bearer(PHONES.admin)).expect(200);
      expect(dash.body.needsAttention).toBe(0);
      expect(dash.body.driversOnline).toBe(2);
    });
  });

  describe('order lifecycle', () => {
    it('recounts items at pickup and reprices', async () => {
      const res = await http
        .put(`/v1/driver/orders/${order1Id}/items`)
        .set(bearer(PHONES.driver1))
        .send({ items: [{ catalogItemId: shirtId, quantity: 5 }, { catalogItemId: sareeId, quantity: 1 }], note: '1 extra shirt' })
        .expect(200);
      const request = res.body.adjustments.find((a: { status: string }) => a.status === 'PENDING_CUSTOMER');
      expect(request).toBeDefined();
      const accepted = await http.post(`/v1/orders/${order1Id}/adjustments/${request.id}/approve`).set(bearer(PHONES.customer)).expect(200);
      // 5×1500 + 4000 = 11500, minus 10% = 10350
      expect(accepted.body).toMatchObject({ subtotalPaise: 11500, discountPaise: 1150, totalPaise: 10350 });
    });

    it('moves through pickup and the workshop', async () => {
      await photographed(order1Id);
      await http.post(`/v1/driver/orders/${order1Id}/picked-up`).set(bearer(PHONES.driver2)).expect(403);
      await http.post(`/v1/driver/orders/${order1Id}/picked-up`).set(bearer(PHONES.driver1)).expect(200);

      const cancel = await http.post(`/v1/orders/${order1Id}/cancel`).set(bearer(PHONES.customer)).send({}).expect(409);
      expect(cancel.body.code).toBe('INVALID_TRANSITION');

      const skip = await http.post(`/v1/admin/orders/${order1Id}/status`).set(bearer(PHONES.admin)).send({ status: 'DELIVERED' }).expect(409);
      expect(skip.body.code).toBe('INVALID_TRANSITION');

      await http.post(`/v1/admin/orders/${order1Id}/status`).set(bearer(PHONES.admin)).send({ status: 'PROCESSING' }).expect(200);
      jobs.clear();
      const ready = await http.post(`/v1/admin/orders/${order1Id}/status`).set(bearer(PHONES.admin)).send({ status: 'READY_FOR_DELIVERY' }).expect(200);
      expect(ready.body.allowedNextStatuses).toEqual(expect.arrayContaining(['DELIVERY_ASSIGNED', 'CANCELLED']));
    });

    it('dispatches the delivery leg and collects cash on delivery', async () => {
      await waitFor(() => jobs.has('dispatch-round', (d) => d.orderId === order1Id && d.leg === 'DELIVERY'));
      await jobs.run('dispatch-round', (d) => d.orderId === order1Id);

      // Driver 2 holds one pickup; driver 1 holds two. Both can still take more.
      const offer = await offerFor(PHONES.driver2, order1Id);
      const accepted = await http.post(`/v1/driver/offers/${offer}/accept`).set(bearer(PHONES.driver2)).expect(200);
      expect(accepted.body).toMatchObject({ status: 'DELIVERY_ASSIGNED', deliveryDriver: { id: driver2Id } });

      await http.post(`/v1/driver/orders/${order1Id}/out-for-delivery`).set(bearer(PHONES.driver2)).expect(200);
      const code = await deliveryCodeOf(order1Id);
      const noCode = await http.post(`/v1/driver/orders/${order1Id}/delivered`).set(bearer(PHONES.driver2)).send({}).expect(400);
      expect(JSON.stringify(noCode.body.message)).toContain('code must be exactly 4 digits');
      const due = await http.post(`/v1/driver/orders/${order1Id}/delivered`).set(bearer(PHONES.driver2)).send({ code }).expect(400);
      expect(due.body).toMatchObject({ code: 'PAYMENT_DUE', details: { amountDuePaise: 10350 } });
      // A photo of the handover is required too; nothing is recorded without it.
      const noPhoto = await http.post(`/v1/driver/orders/${order1Id}/delivered`).set(bearer(PHONES.driver2)).send({ code, collectedCash: true }).expect(400);
      expect(noPhoto.body).toMatchObject({ code: 'DELIVERY_PHOTO_REQUIRED', message: 'Take a photo of the handover. No photo step? Close and reopen the partner app to update it.' });
      expect(await prisma.payment.count({ where: { orderId: order1Id, provider: 'CASH' } })).toBe(0);

      const photo = await handoverPhoto(driver2Id);
      const done = await http
        .post(`/v1/driver/orders/${order1Id}/delivered`)
        .set(bearer(PHONES.driver2))
        .send({ code, collectedCash: true, photoKeys: [photo] })
        .expect(200);
      expect(done.body).toMatchObject({ status: 'DELIVERED', paymentStatus: 'PAID', paidPaise: 10350, amountDuePaise: 0 });
      expect(done.body.delivery.photos).toEqual([{ url: expect.stringContaining(photo), takenAt: expect.any(String) }]);
      const seen = await http.get(`/v1/orders/${order1Id}`).set(bearer(PHONES.customer)).expect(200);
      expect(seen.body.delivery.photos).toHaveLength(1);
    });

    it('shows the customer a full timeline and notifications', async () => {
      const res = await http.get(`/v1/orders/${order1Id}`).set(bearer(PHONES.customer)).expect(200);
      expect(res.body.events.map((e: { toStatus: string }) => e.toStatus)).toEqual([
        'PENDING',
        'PICKUP_ASSIGNED',
        'PICKUP_ASSIGNED', // proposed count, accepted bill unchanged
        'PICKUP_ASSIGNED', // customer approved the proposed bill
        'PICKED_UP',
        'PROCESSING',
        'READY_FOR_DELIVERY',
        'DELIVERY_ASSIGNED',
        'OUT_FOR_DELIVERY',
        'DELIVERED',
      ]);
      await waitFor(async () => {
        const inbox = await http.get('/v1/me/notifications').set(bearer(PHONES.customer));
        return inbox.body.items.some((n: { type: string }) => n.type === 'payment_received');
      });
    });

    it('hides other customers’ orders', async () => {
      await session(PHONES.otherCustomer, 'CUSTOMER').expect(200);
      await http.get(`/v1/orders/${order1Id}`).set(bearer(PHONES.otherCustomer)).expect(404);
      const mine = await http.get('/v1/orders').set(bearer(PHONES.otherCustomer)).expect(200);
      expect(mine.body.total).toBe(0);
    });
  });

  describe('dispatch safety net', () => {
    const minutesAgo = (m: number) => new Date(Date.now() - m * 60_000);
    async function lostOrder(createdAt: Date) {
      const customerId = (await prisma.user.findUniqueOrThrow({ where: { phone: `+91${PHONES.customer}` } })).id;
      const address = { label: 'Home', formatted: 'Banjara Hills, Hyderabad', houseNo: '1', street: 'Road 1', city: 'Hyderabad', state: 'Telangana', pincode: '500034' };
      // Saved straight to the database: no order-created event, so no round was ever queued (as after a crash).
      return prisma.order.create({
        data: {
          orderNumber: `TSSW${randomUUID().slice(0, 8)}`, customerId, status: 'PENDING', createdAt,
          pickupDate: toDbDate(tomorrow), pickupSlot: 'MORNING', deliveryDate: toDbDate(dayAfter), deliverySlot: 'EVENING',
          pickupAddress: address, deliveryAddress: address, subtotalPaise: 1500, totalPaise: 1500, paymentMethod: 'COD',
        },
      });
    }
    const roundsFor = (orderId: string) => jobs.queued.filter((j) => j.queue === 'dispatch-round' && (j.data as { orderId: string }).orderId === orderId);

    it('runs every minute and queues a pickup round for a pending order that never got one, once', async () => {
      expect(jobs.crons.get('dispatch-sweep')).toBe('* * * * *');
      const lost = await lostOrder(minutesAgo(3));
      const fresh = await lostOrder(minutesAgo(1));
      const queued = await lostOrder(minutesAgo(3));
      await jobs.schedule('dispatch-round', { orderId: queued.id, leg: 'PICKUP', window: `${tomorrow}|MORNING` });

      await jobs.tick('dispatch-sweep');
      expect(roundsFor(lost.id)).toEqual([expect.objectContaining({ data: { orderId: lost.id, leg: 'PICKUP', window: `${tomorrow}|MORNING` } })]);
      expect(roundsFor(fresh.id)).toEqual([]);
      expect(roundsFor(queued.id)).toHaveLength(1);

      // Idempotent: the next tick finds the job and adds nothing.
      await jobs.tick('dispatch-sweep');
      expect(roundsFor(lost.id)).toHaveLength(1);

      // The round then runs as usual: offers go out, or the order is flagged for staff.
      await jobs.run('dispatch-round', (d) => d.orderId === lost.id);
      const after = await prisma.order.findUniqueOrThrow({ where: { id: lost.id }, include: { offers: true } });
      expect(after.offers.length > 0 || after.dispatchFailedAt !== null).toBe(true);
      // While its offers are live, or its retry is queued, the sweep leaves it alone.
      const jobsFor = (orderId: string) => jobs.queued.filter((j) => (j.data as { orderId: string }).orderId === orderId).length;
      const before = jobsFor(lost.id);
      expect(before).toBeGreaterThan(0);
      await jobs.tick('dispatch-sweep');
      expect(jobsFor(lost.id)).toBe(before);

      for (const o of [lost, fresh, queued]) {
        await prisma.dispatchOffer.deleteMany({ where: { orderId: o.id } });
        await prisma.order.update({ where: { id: o.id }, data: { status: 'CANCELLED', cancelledAt: new Date() } });
        await jobs.run('dispatch-round', (d) => d.orderId === o.id);
        await jobs.run('dispatch-expire', (d) => d.orderId === o.id);
      }
    });
  });

  describe('online payments', () => {
    let orderId: string;
    let total: number;

    it('creates a Razorpay order for the amount due and verifies the signature', async () => {
      const order = await placeAndDispatch([{ catalogItemId: sareeId, quantity: 2 }]);
      orderId = order.id;
      total = order.totalPaise;
      const checkout = await http.post(`/v1/orders/${orderId}/payments/razorpay`).set(bearer(PHONES.customer)).expect(201);
      expect(checkout.body).toMatchObject({ keyId: 'rzp_test_key', amountPaise: total, currency: 'INR' });

      const rpOrder = checkout.body.razorpayOrderId as string;
      const forged = await http
        .post('/v1/payments/razorpay/verify')
        .set(bearer(PHONES.customer))
        .send({ razorpayOrderId: rpOrder, razorpayPaymentId: 'pay_1', razorpaySignature: 'f'.repeat(64) })
        .expect(400);
      expect(forged.body.code).toBe('INVALID_SIGNATURE');

      const signature = createHmac('sha256', razorpay.keySecret).update(`${rpOrder}|pay_1`).digest('hex');
      const ok = await http
        .post('/v1/payments/razorpay/verify')
        .set(bearer(PHONES.customer))
        .send({ razorpayOrderId: rpOrder, razorpayPaymentId: 'pay_1', razorpaySignature: signature })
        .expect(200);
      expect(ok.body.paymentStatus).toBe('PAID');

      // The webhook for the same payment changes nothing.
      const body = JSON.stringify({
        event: 'payment.captured',
        payload: { payment: { entity: { id: 'pay_1', order_id: rpOrder, amount: total, status: 'captured' } } },
      });
      const webhookSig = createHmac('sha256', razorpay.webhookSecret).update(body).digest('hex');
      await http.post('/v1/webhooks/razorpay').set('content-type', 'application/json').set('x-razorpay-signature', webhookSig).send(body).expect(200);
      await http.post('/v1/webhooks/razorpay').set('content-type', 'application/json').set('x-razorpay-signature', 'bad').send(body).expect(401);

      const after = await http.get(`/v1/orders/${orderId}`).set(bearer(PHONES.customer)).expect(200);
      expect(after.body).toMatchObject({ paidPaise: total, paymentStatus: 'PAID' });
      const nothingDue = await http.post(`/v1/orders/${orderId}/payments/razorpay`).set(bearer(PHONES.customer)).expect(409);
      expect(nothingDue.body.code).toBe('NOTHING_DUE');
    });

    const placeOnline = async () => {
      const res = await http
        .post('/v1/orders')
        .set(bearer(PHONES.customer))
        .send({
          items: [{ catalogItemId: sareeId, quantity: 1 }],
          pickupDate: tomorrow,
          pickupSlot: 'MORNING',
          deliveryDate: dayAfter,
          deliverySlot: 'EVENING',
          pickupAddressId: addressId,
          paymentMethod: 'ONLINE',
        })
        .expect(201);
      return res.body as { id: string; paymentMethod: string };
    };

    const payInFull = async (orderId: string, paymentId: string) => {
      const checkout = await http.post(`/v1/orders/${orderId}/payments/razorpay`).set(bearer(PHONES.customer)).expect(201);
      const rpOrder = checkout.body.razorpayOrderId as string;
      const signature = createHmac('sha256', razorpay.keySecret).update(`${rpOrder}|${paymentId}`).digest('hex');
      await http
        .post('/v1/payments/razorpay/verify')
        .set(bearer(PHONES.customer))
        .send({ razorpayOrderId: rpOrder, razorpayPaymentId: paymentId, razorpaySignature: signature })
        .expect(200);
    };

    it('lets an unpaid online order become cash on delivery, but not a paid one or someone else\'s', async () => {
      const unpaid = await placeOnline();
      expect(unpaid.paymentMethod).toBe('ONLINE');

      await http.post(`/v1/orders/${unpaid.id}/pay-on-delivery`).set(bearer(PHONES.otherCustomer)).expect(404);

      const switched = await http.post(`/v1/orders/${unpaid.id}/pay-on-delivery`).set(bearer(PHONES.customer)).expect(200);
      expect(switched.body).toMatchObject({ paymentMethod: 'COD', paymentStatus: 'UNPAID', paidPaise: 0 });
      expect(switched.body.events.at(-1).note).toBe('Customer chose to pay cash on delivery');

      // Asking again changes nothing and adds no second event.
      const again = await http.post(`/v1/orders/${unpaid.id}/pay-on-delivery`).set(bearer(PHONES.customer)).expect(200);
      expect(again.body.events).toHaveLength(switched.body.events.length);

      // An online order that has been paid cannot be switched.
      const paid = await placeOnline();
      await payInFull(paid.id, 'pay_2');
      const refused = await http.post(`/v1/orders/${paid.id}/pay-on-delivery`).set(bearer(PHONES.customer)).expect(409);
      expect(refused.body.code).toBe('ALREADY_PAID');
    });

    it('tells staff a refund is owed when a paid order is cancelled', async () => {
      const order = await placeOnline();
      await payInFull(order.id, 'pay_3');
      await http.post(`/v1/orders/${order.id}/cancel`).set(bearer(PHONES.customer)).send({ reason: 'Changed my mind' }).expect(200);

      // Notifications are written by an event handler, a moment after the response.
      let found = false;
      for (let attempt = 0; attempt < 20 && !found; attempt++) {
        const inbox = await http.get('/v1/me/notifications').set(bearer(PHONES.admin)).expect(200);
        found = inbox.body.items.some((n: { type: string; data: { orderId?: string } }) => n.type === 'refund_needed' && n.data.orderId === order.id);
        if (!found) await new Promise((resolve) => setTimeout(resolve, 50));
      }
      expect(found).toBe(true);
    });

    const webhook = (event: string, entity: Record<string, unknown>) => {
      const body = JSON.stringify({ event, payload: { payment: { entity } } });
      const signature = createHmac('sha256', razorpay.webhookSecret).update(body).digest('hex');
      return { body, signature };
    };

    it('pays the order from the webhook alone when the app never comes back (killed during UPI)', async () => {
      const order = await placeOnline();
      const checkout = await http.post(`/v1/orders/${order.id}/payments/razorpay`).set(bearer(PHONES.customer)).expect(201);
      const rpOrder = checkout.body.razorpayOrderId as string;
      const amount = checkout.body.amountPaise as number;

      // First attempt fails (UPI declined): the order stays unpaid.
      const failed = webhook('payment.failed', { id: 'pay_fail_1', order_id: rpOrder, amount, status: 'failed' });
      await http.post('/v1/webhooks/razorpay').set('content-type', 'application/json').set('x-razorpay-signature', failed.signature).send(failed.body).expect(200);
      const unpaid = await http.get(`/v1/orders/${order.id}`).set(bearer(PHONES.customer)).expect(200);
      expect(unpaid.body).toMatchObject({ paidPaise: 0, paymentStatus: 'UNPAID' });

      // Second attempt succeeds, but the phone killed the app: only Razorpay's webhook arrives.
      const captured = webhook('payment.captured', { id: 'pay_ok_1', order_id: rpOrder, amount, status: 'captured' });
      await http.post('/v1/webhooks/razorpay').set('content-type', 'application/json').set('x-razorpay-signature', captured.signature).send(captured.body).expect(200);
      const paid = await http.get(`/v1/orders/${order.id}`).set(bearer(PHONES.customer)).expect(200);
      expect(paid.body).toMatchObject({ paidPaise: amount, paymentStatus: 'PAID' });

      // A late failure event for the earlier attempt does not undo the payment.
      await http.post('/v1/webhooks/razorpay').set('content-type', 'application/json').set('x-razorpay-signature', failed.signature).send(failed.body).expect(200);
      const still = await http.get(`/v1/orders/${order.id}`).set(bearer(PHONES.customer)).expect(200);
      expect(still.body).toMatchObject({ paidPaise: amount, paymentStatus: 'PAID' });
    });

    it('refuses unsigned webhooks, ignores unknown Razorpay orders, and hides payments from other customers', async () => {
      const unknown = webhook('payment.captured', { id: 'pay_x', order_id: 'order_unknown', amount: 100, status: 'captured' });
      await http.post('/v1/webhooks/razorpay').set('content-type', 'application/json').send(unknown.body).expect(401);
      await http.post('/v1/webhooks/razorpay').set('content-type', 'application/json').set('x-razorpay-signature', unknown.signature).send(unknown.body).expect(200);

      const order = await placeOnline();
      const checkout = await http.post(`/v1/orders/${order.id}/payments/razorpay`).set(bearer(PHONES.customer)).expect(201);
      const rpOrder = checkout.body.razorpayOrderId as string;
      const signature = createHmac('sha256', razorpay.keySecret).update(`${rpOrder}|pay_other`).digest('hex');
      await http
        .post('/v1/payments/razorpay/verify')
        .set(bearer(PHONES.otherCustomer))
        .send({ razorpayOrderId: rpOrder, razorpayPaymentId: 'pay_other', razorpaySignature: signature })
        .expect(404);
      const untouched = await http.get(`/v1/orders/${order.id}`).set(bearer(PHONES.customer)).expect(200);
      expect(untouched.body.paidPaise).toBe(0);
    });
  });


  describe('online payments: retries, confirmation and overpayment', () => {
    const customer = bearer(PHONES.customer);
    const sign = (rpOrder: string, paymentId: string) => createHmac('sha256', razorpay.keySecret).update(`${rpOrder}|${paymentId}`).digest('hex');
    const verify = (rpOrder: string, paymentId: string) =>
      http.post('/v1/payments/razorpay/verify').set(customer).send({ razorpayOrderId: rpOrder, razorpayPaymentId: paymentId, razorpaySignature: sign(rpOrder, paymentId) });
    const webhook = (event: string, entity: Record<string, unknown>) => {
      const body = JSON.stringify({ event, payload: { payment: { entity } } });
      return http.post('/v1/webhooks/razorpay').set('content-type', 'application/json')
        .set('x-razorpay-signature', createHmac('sha256', razorpay.webhookSecret).update(body).digest('hex')).send(body);
    };
    const placeOnline = async () =>
      (await http.post('/v1/orders').set(customer).send({
        items: [{ catalogItemId: sareeId, quantity: 1 }], pickupDate: tomorrow, pickupSlot: 'MORNING', deliveryDate: dayAfter,
        deliverySlot: 'EVENING', pickupAddressId: addressId, paymentMethod: 'ONLINE',
      }).expect(201)).body as { id: string; totalPaise: number };

    it('hands out the same open Razorpay order when checkout is retried for the same amount', async () => {
      const order = await placeOnline();
      const made = razorpay.orders.length;
      const first = await http.post(`/v1/orders/${order.id}/payments/razorpay`).set(customer).expect(201);
      const again = await http.post(`/v1/orders/${order.id}/payments/razorpay`).set(customer).expect(201);
      expect(again.body.razorpayOrderId).toBe(first.body.razorpayOrderId);
      expect(razorpay.orders.length).toBe(made + 1);
      expect(await prisma.payment.count({ where: { orderId: order.id } })).toBe(1);

      // A failed attempt is not reused, and neither is one for another amount.
      await webhook('payment.failed', { id: 'pay_failed_1', order_id: first.body.razorpayOrderId, amount: order.totalPaise, status: 'failed' }).expect(200);
      const afterFailure = await http.post(`/v1/orders/${order.id}/payments/razorpay`).set(customer).expect(201);
      expect(afterFailure.body.razorpayOrderId).not.toBe(first.body.razorpayOrderId);
      await prisma.payment.update({ where: { razorpayOrderId: afterFailure.body.razorpayOrderId }, data: { amountPaise: order.totalPaise - 100 } });
      const otherAmount = await http.post(`/v1/orders/${order.id}/payments/razorpay`).set(customer).expect(201);
      expect(otherAmount.body.razorpayOrderId).not.toBe(afterFailure.body.razorpayOrderId);
      expect(razorpay.orders.length).toBe(made + 3);
    });

    it('records a checkout only once Razorpay says the payment is captured, for the amount it captured', async () => {
      const order = await placeOnline();
      const rpOrder = (await http.post(`/v1/orders/${order.id}/payments/razorpay`).set(customer).expect(201)).body.razorpayOrderId as string;

      razorpay.payments.set('pay_auth_1', { orderId: rpOrder, amountPaise: order.totalPaise, status: 'authorized' });
      expect((await verify(rpOrder, 'pay_auth_1').expect(200)).body.paymentStatus).toBe('UNPAID');
      expect((await prisma.order.findUniqueOrThrow({ where: { id: order.id } })).paidPaise).toBe(0);

      // A payment of another Razorpay order is refused, whatever its signature.
      razorpay.payments.set('pay_elsewhere', { orderId: 'order_someone_else', amountPaise: order.totalPaise, status: 'captured' });
      expect((await verify(rpOrder, 'pay_elsewhere').expect(400)).body.code).toBe('INVALID_SIGNATURE');

      razorpay.payments.set('pay_auth_1', { orderId: rpOrder, amountPaise: order.totalPaise, status: 'captured' });
      expect((await verify(rpOrder, 'pay_auth_1').expect(200)).body.paymentStatus).toBe('PAID');
      const payment = await prisma.payment.findUniqueOrThrow({ where: { razorpayOrderId: rpOrder } });
      expect(payment).toMatchObject({ status: 'CAPTURED', razorpayPaymentId: 'pay_auth_1', amountPaise: order.totalPaise });
    });

    it('keeps money captured twice for one order and flags it for a refund, never losing a payment', async () => {
      const order = await placeOnline();
      // Two Razorpay orders opened before reuse existed (or from two devices), both paid.
      for (const n of [1, 2]) {
        await prisma.payment.create({ data: { orderId: order.id, provider: 'RAZORPAY', status: 'CREATED', amountPaise: order.totalPaise, razorpayOrderId: `order_dup_${order.id}_${n}` } });
      }
      for (const n of [1, 2]) {
        await webhook('payment.captured', { id: `pay_dup_${order.id}_${n}`, order_id: `order_dup_${order.id}_${n}`, amount: order.totalPaise, status: 'captured' }).expect(200);
      }
      const stored = await prisma.order.findUniqueOrThrow({ where: { id: order.id } });
      expect(stored).toMatchObject({ paidPaise: 2 * order.totalPaise, paymentStatus: 'PAID' });
      expect(await prisma.payment.count({ where: { orderId: order.id, status: 'CAPTURED' } })).toBe(2);
      const flags = await prisma.auditLog.findMany({ where: { action: 'payment.overpaid', entityId: order.id } });
      expect(flags).toHaveLength(1);
      expect(flags[0].data).toMatchObject({ excessPaise: order.totalPaise });
      const due = await http.get('/v1/admin/orders').set(bearer(PHONES.admin)).query({ refundDue: true, pageSize: 100 }).expect(200);
      expect(due.body.items.map((o: { id: string }) => o.id)).toContain(order.id);
      // The same webhook again changes nothing.
      await webhook('payment.captured', { id: `pay_dup_${order.id}_2`, order_id: `order_dup_${order.id}_2`, amount: order.totalPaise, status: 'captured' }).expect(200);
      expect((await prisma.order.findUniqueOrThrow({ where: { id: order.id } })).paidPaise).toBe(2 * order.totalPaise);
    });
  });

  describe('service area, order filters and retries', () => {
    // Hub at Banjara Hills with an 8 km radius.
    const HUB = { serviceCenterLatitude: 17.4126, serviceCenterLongitude: 78.4482, serviceRadiusKm: 8 };
    const gachibowli = { latitude: 17.4401, longitude: 78.3489 }; // ~11 km away
    const jubileeHills = { latitude: 17.4325, longitude: 78.4071 }; // ~5 km away
    // Signed in by the "hides other customers’ orders" test, with no orders yet.
    const customer = bearer(PHONES.otherCustomer);
    let farAddressId: string;
    let nearAddressId: string;
    let retriedOrderId: string;

    const order = (pickupAddressId: string, quantity = 3) => ({
      items: [{ catalogItemId: shirtId, quantity }],
      pickupDate: tomorrow,
      pickupSlot: 'MORNING',
      deliveryDate: dayAfter,
      deliverySlot: 'EVENING',
      pickupAddressId,
      paymentMethod: 'COD',
    });

    it('lets super admins set the area, all of the radius or none of it', async () => {
      const partial = await http.patch('/v1/admin/settings').set(bearer(PHONES.superAdmin)).send({ serviceRadiusKm: 8 }).expect(400);
      expect(partial.body.code).toBe('SERVICE_AREA_INCOMPLETE');
      const res = await http.patch('/v1/admin/settings').set(bearer(PHONES.superAdmin)).send(HUB).expect(200);
      expect(res.body).toMatchObject({ ...HUB, servicePincodes: [] });
    });

    it('answers "do you serve here?" without sign-in', async () => {
      const far = await http.get('/v1/service-area/check').query(gachibowli).expect(200);
      expect(far.body).toMatchObject({ serviceable: false, reason: 'OUTSIDE_RADIUS' });
      expect(far.body.distanceKm).toBeGreaterThan(8);
      const near = await http.get('/v1/service-area/check').query({ ...jubileeHills, pincode: '500033' }).expect(200);
      expect(near.body).toMatchObject({ serviceable: true, reason: null });
      await http.get('/v1/service-area/check').query({ latitude: 17.4 }).expect(400);
      await http.get('/v1/service-area/check').expect(400);
    });

    it('saves an address outside the area but refuses pickups there', async () => {
      await http.patch('/v1/me').set(customer).send({ name: 'Arjun' }).expect(200);
      const address = { houseNo: '12', street: 'ISB Road', city: 'Hyderabad', state: 'Telangana' };
      const far = await http.post('/v1/me/addresses').set(customer).send({ ...address, pincode: '500032', ...gachibowli }).expect(201);
      expect(far.body).toMatchObject({ serviceable: false, notServiceableReason: 'OUTSIDE_RADIUS' });
      farAddressId = far.body.id;

      const refused = await http.post('/v1/orders').set(customer).send(order(farAddressId)).expect(400);
      expect(refused.body).toMatchObject({ code: 'ADDRESS_NOT_SERVICEABLE', details: { addressId: farAddressId, reason: 'OUTSIDE_RADIUS' } });

      // Staff can still take a phone order there, once they type why (the full rules are in "staff phone orders and capacity" below).
      const me = await http.get('/v1/me').set(customer).expect(200);
      const noReason = await http.post('/v1/admin/orders').set(bearer(PHONES.admin)).send({ ...order(farAddressId), customerId: me.body.id }).expect(400);
      expect(noReason.body.code).toBe('ADDRESS_NOT_SERVICEABLE');
      await http.post('/v1/admin/orders').set(bearer(PHONES.admin)).send({ ...order(farAddressId), customerId: me.body.id, outsideAreaReason: 'Regular customer, partner passes there' }).expect(201);

      const near = await http.post('/v1/me/addresses').set(customer).send({ ...address, street: 'Road No. 36', pincode: '500033', ...jubileeHills }).expect(201);
      expect(near.body.serviceable).toBe(true);
      nearAddressId = near.body.id;
    });

    it('places an order once however often the app retries', async () => {
      const key = { 'Idempotency-Key': 'checkout-7f3a9c21' };
      const first = await http.post('/v1/orders').set(customer).set(key).send(order(nearAddressId)).expect(201);
      expect(first.headers['idempotent-replayed']).toBeUndefined();
      retriedOrderId = first.body.id;

      const retry = await http.post('/v1/orders').set(customer).set(key).send(order(nearAddressId)).expect(201);
      expect(retry.headers['idempotent-replayed']).toBe('true');
      expect(retry.body).toMatchObject({ id: retriedOrderId, orderNumber: first.body.orderNumber });

      const changed = await http.post('/v1/orders').set(customer).set(key).send(order(nearAddressId, 5)).expect(409);
      expect(changed.body.code).toBe('IDEMPOTENCY_KEY_REUSED');
      const bad = await http.post('/v1/orders').set(customer).set('Idempotency-Key', 'x').send(order(nearAddressId)).expect(400);
      expect(bad.body.code).toBe('INVALID_IDEMPOTENCY_KEY');

      // Two taps at once still make one order.
      const race = { 'Idempotency-Key': 'checkout-race-0001' };
      const [a, b] = await Promise.all([
        http.post('/v1/orders').set(customer).set(race).send(order(nearAddressId, 2)),
        http.post('/v1/orders').set(customer).set(race).send(order(nearAddressId, 2)),
      ]);
      expect([a.status, b.status]).toEqual([201, 201]);
      expect(a.body.id).toBe(b.body.id);
      expect(await prisma.order.count({ where: { idempotencyKey: { in: ['checkout-7f3a9c21', 'checkout-race-0001'] } } })).toBe(2);
    });

    it('splits orders into active and past', async () => {
      const all = await http.get('/v1/orders').set(customer).expect(200);
      expect(all.body.total).toBe(3);
      await http.post(`/v1/orders/${retriedOrderId}/cancel`).set(customer).send({ reason: 'Changed plans' }).expect(200);

      const active = await http.get('/v1/orders').query({ scope: 'active' }).set(customer).expect(200);
      const past = await http.get('/v1/orders').query({ scope: 'past' }).set(customer).expect(200);
      expect(active.body.total).toBe(2);
      expect(past.body.items.map((o: { id: string; status: string }) => [o.id, o.status])).toEqual([[retriedOrderId, 'CANCELLED']]);
      await http.get('/v1/orders').query({ scope: 'old' }).set(customer).expect(400);
    });

    it('serves everywhere again once the area is cleared', async () => {
      await http
        .patch('/v1/admin/settings')
        .set(bearer(PHONES.superAdmin))
        .send({ serviceCenterLatitude: null, serviceCenterLongitude: null, serviceRadiusKm: null })
        .expect(200);
      const addresses = await http.get('/v1/me/addresses').set(customer).expect(200);
      expect(addresses.body.every((a: { serviceable: boolean }) => a.serviceable)).toBe(true);
    });
  });

  it('replays a committed staff order and refuses a changed draft with the same key', async () => {
    const me = await http.get('/v1/me').set(bearer(PHONES.customer)).expect(200);
    const draft = { customerId: me.body.id, items: [{ catalogItemId: shirtId, quantity: 2 }],
      pickupDate: tomorrow, pickupSlot: 'MORNING', deliveryDate: dayAfter, deliverySlot: 'EVENING', pickupAddressId: addressId, paymentMethod: 'COD' };
    const send = (quantity = 2) => http.post('/v1/admin/orders').set(bearer(PHONES.admin)).set('Idempotency-Key', 'staff-response-loss-1')
      .send({ ...draft, items: [{ catalogItemId: shirtId, quantity }] });
    const first = await send().expect(201);
    const replay = await send().expect(201);
    expect(replay.body.id).toBe(first.body.id);
    expect(replay.headers['idempotent-replayed']).toBe('true');
    expect((await send(3).expect(409)).body.code).toBe('IDEMPOTENCY_KEY_REUSED');
  });

  describe('customer-approved bill changes', () => {
    const draft = () => ({ items: [{ catalogItemId: shirtId, quantity: 2 }], pickupDate: tomorrow, pickupSlot: 'MORNING',
      deliveryDate: dayAfter, deliverySlot: 'EVENING', pickupAddressId: addressId, paymentMethod: 'COD' });
    const create = () => http.post('/v1/orders').set(bearer(PHONES.customer)).send(draft()).expect(201);
    const edit = (id: string, revision: number, quantity = 3) => http.put(`/v1/admin/orders/${id}/items`).set(bearer(PHONES.admin))
      .send({ items: [{ catalogItemId: shirtId, quantity }], expectedRevision: revision, note: 'One extra shirt counted' });
    const decide = (id: string, requestId: string, decision = 'approve', phone = PHONES.customer) =>
      http.post(`/v1/orders/${id}/adjustments/${requestId}/${decision}`).set(bearer(phone));

    it('freezes rates, requests approval, checks ownership and blocks collection until decided', async () => {
      const placed = await create();
      const originalRate = await prisma.catalogItem.findUniqueOrThrow({ where: { id: shirtId } });
      await prisma.catalogItem.update({ where: { id: shirtId }, data: { pricePaise: originalRate.pricePaise + 1000 } });
      try {
        const proposed = await edit(placed.body.id, placed.body.revision).expect(200);
        const adjustment = proposed.body.adjustments[0];
        expect(proposed.body.totalPaise).toBe(placed.body.totalPaise);
        expect(proposed.body.items[0].quantity).toBe(2);
        expect(adjustment.itemsAfter[0].unitPricePaise).toBe(originalRate.pricePaise);
        expect(adjustment.newTotalPaise).toBe(originalRate.pricePaise * 3);
        await decide(placed.body.id, adjustment.id, 'approve', PHONES.otherCustomer).expect(404);
        expect((await http.post(`/v1/admin/orders/${placed.body.id}/payments/cash`).set(bearer(PHONES.admin)).send({ amountPaise: 100 }).expect(409)).body.code).toBe('APPROVAL_PENDING');
        await http.post(`/v1/orders/${placed.body.id}/payments/razorpay`).set(bearer(PHONES.customer)).expect(409);
        await edit(placed.body.id, proposed.body.revision).expect(409);
        const accepted = await decide(placed.body.id, adjustment.id).expect(200);
        expect(accepted.body.totalPaise).toBe(adjustment.newTotalPaise);
        expect(accepted.body.items[0].quantity).toBe(3);
        const replay = await decide(placed.body.id, adjustment.id).expect(200);
        expect(replay.body.revision).toBe(accepted.body.revision);
        expect((await edit(placed.body.id, placed.body.revision, 1).expect(409)).body.code).toBe('ORDER_CHANGED');
      } finally {
        await prisma.catalogItem.update({ where: { id: shirtId }, data: { pricePaise: originalRate.pricePaise } });
      }
    });

    it('decline and expiry preserve the original bill; decreases apply immediately', async () => {
      const placed = await create();
      const proposed = await edit(placed.body.id, placed.body.revision).expect(200);
      const declined = await decide(placed.body.id, proposed.body.adjustments[0].id, 'decline').expect(200);
      expect(declined.body.totalPaise).toBe(placed.body.totalPaise);
      await decide(placed.body.id, proposed.body.adjustments[0].id, 'decline').expect(200);
      await decide(placed.body.id, proposed.body.adjustments[0].id).expect(409);
      const second = await edit(placed.body.id, declined.body.revision).expect(200);
      await prisma.orderAdjustment.update({ where: { id: second.body.adjustments[0].id }, data: { expiresAt: new Date(Date.now() - 1000) } });
      await jobs.run('adjustments-expire');
      const expired = await http.get(`/v1/orders/${placed.body.id}`).set(bearer(PHONES.customer)).expect(200);
      expect(expired.body.adjustments[0].status).toBe('EXPIRED');
      expect(expired.body.totalPaise).toBe(placed.body.totalPaise);
      const decreased = await edit(placed.body.id, expired.body.revision, 1).expect(200);
      expect(decreased.body.totalPaise).toBe(placed.body.totalPaise / 2);
    });

    it('allows only one concurrent replacement of a displayed revision', async () => {
      const placed = await create();
      const responses = await Promise.all([edit(placed.body.id, placed.body.revision), edit(placed.body.id, placed.body.revision, 4)]);
      expect(responses.map((r) => r.status).sort()).toEqual([200, 409]);
      expect(await prisma.orderAdjustment.count({ where: { orderId: placed.body.id, status: 'PENDING_CUSTOMER' } })).toBe(1);
    });
  });

  describe('travel charge and the Rs 200 rule', () => {
    // Travel costs Rs 30 under Rs 200 of clothes (counted before any coupon) and is free from Rs 200. Prices: saree Rs 40, shirt Rs 15.
    const setRule = (body: { deliveryFeePaise: number; freeDeliveryAbovePaise: number | null }) =>
      http.patch('/v1/admin/settings').set(bearer(PHONES.superAdmin)).send(body).expect(200);
    const items = (sarees: number, shirts = 0) => [
      ...(sarees ? [{ catalogItemId: sareeId, quantity: sarees }] : []),
      ...(shirts ? [{ catalogItemId: shirtId, quantity: shirts }] : []),
    ];
    const quote = async (lines: ReturnType<typeof items>, promoCode?: string) =>
      (await http.post('/v1/orders/quote').set(bearer(PHONES.customer)).send({ items: lines, promoCode }).expect(200)).body;
    // A window of their own, so these orders never fill the pickup window other sections book into (each window holds a few pickups).
    const placed: string[] = [];
    const place = async (lines: ReturnType<typeof items>) => {
      const order = (await http.post('/v1/orders').set(bearer(PHONES.customer)).send({ items: lines, pickupDate: addDays(tomorrow, 11), pickupSlot: 'NOON',
        deliveryDate: addDays(tomorrow, 12), deliverySlot: 'EVENING', pickupAddressId: addressId, paymentMethod: 'COD' }).expect(201)).body;
      placed.push(order.id);
      return order;
    };
    const orderPath = (id: string) => `/v1/admin/orders/${id}`;
    const editItems = (id: string, lines: ReturnType<typeof items>, revision: number) =>
      http.put(`${orderPath(id)}/items`).set(bearer(PHONES.admin)).send({ items: lines, expectedRevision: revision, note: 'Recounted at pickup' });
    const payCash = (id: string, amountPaise: number) => http.post(`${orderPath(id)}/payments/cash`).set(bearer(PHONES.admin)).send({ amountPaise }).expect(204);
    const cancel = (id: string, body: Record<string, unknown> = {}) => http.post(`${orderPath(id)}/status`).set(bearer(PHONES.admin)).send({ status: 'CANCELLED', ...body });
    const refundDueIds = async () => (await http.get('/v1/admin/orders').set(bearer(PHONES.admin)).query({ refundDue: 'true', pageSize: 100 }).expect(200)).body.items.map((o: { id: string }) => o.id);

    beforeAll(async () => {
      await setRule({ deliveryFeePaise: 3000, freeDeliveryAbovePaise: 20_000 });
      await http.post('/v1/admin/promotions').set(bearer(PHONES.admin)).send({ code: 'TRAVEL10', title: '10% off', discountType: 'PERCENT', discountValue: 10,
        minOrderPaise: 0, validFrom: new Date(Date.now() - 60_000).toISOString(), validTo: new Date(Date.now() + 86_400_000).toISOString() }).expect(201);
    });
    afterAll(async () => {
      await setRule({ deliveryFeePaise: 0, freeDeliveryAbovePaise: null });
      await prisma.order.updateMany({ where: { id: { in: placed }, status: { in: ['PENDING', 'PICKUP_ASSIGNED'] } }, data: { status: 'CANCELLED' } });
    });

    it('quotes the charge and how much more of clothes makes travel free', async () => {
      expect(await quote(items(1))).toMatchObject({ subtotalPaise: 4000, deliveryFeePaise: 3000, totalPaise: 7000, freeTravelShortfallPaise: 16_000, canPlaceOrder: true });
      expect(await quote(items(5))).toMatchObject({ subtotalPaise: 20_000, deliveryFeePaise: 0, totalPaise: 20_000, freeTravelShortfallPaise: null });
      expect(await quote(items(4, 1))).toMatchObject({ subtotalPaise: 17_500, deliveryFeePaise: 3000, freeTravelShortfallPaise: 2500 }); // Rs 175
    });

    it('counts the items total before the coupon', async () => {
      // Rs 210 of clothes less 10% is Rs 189 after the coupon, yet travel stays free.
      const bigger = await quote(items(3, 6), 'TRAVEL10');
      expect(bigger).toMatchObject({ subtotalPaise: 21_000, discountPaise: 2100, deliveryFeePaise: 0, totalPaise: 18_900, freeTravelShortfallPaise: null, promoError: null });
      // Rs 190 of clothes is charged, with or without the coupon.
      expect(await quote(items(1, 10))).toMatchObject({ subtotalPaise: 19_000, deliveryFeePaise: 3000, totalPaise: 22_000, freeTravelShortfallPaise: 1000 });
      expect(await quote(items(1, 10), 'TRAVEL10')).toMatchObject({ discountPaise: 1900, deliveryFeePaise: 3000, totalPaise: 20_100, freeTravelShortfallPaise: 1000 });
    });

    it('does not block a small order, and leaves the hard minimum to its own setting', async () => {
      expect(await quote(items(0, 1))).toMatchObject({ minOrderShortfallPaise: null, canPlaceOrder: true });
      await http.patch('/v1/admin/settings').set(bearer(PHONES.superAdmin)).send({ minOrderPaise: 5000 }).expect(200);
      try {
        expect(await quote(items(0, 1))).toMatchObject({ minOrderShortfallPaise: 3500, canPlaceOrder: false });
      } finally {
        await http.patch('/v1/admin/settings').set(bearer(PHONES.superAdmin)).send({ minOrderPaise: 0 }).expect(200);
      }
    });

    it('freezes the rule on the order, so later settings changes never alter it', async () => {
      const placed = await place(items(1));
      expect(placed).toMatchObject({ subtotalPaise: 4000, deliveryFeePaise: 3000, totalPaise: 7000, travelChargeKept: false });
      const row = await prisma.order.findUniqueOrThrow({ where: { id: placed.id } });
      expect(row).toMatchObject({ travelChargePaiseRule: 3000, travelFreeFromPaiseRule: 20_000 });

      await setRule({ deliveryFeePaise: 5000, freeDeliveryAbovePaise: 10_000 });
      try {
        const same = await http.get(`/v1/orders/${placed.id}`).set(bearer(PHONES.customer)).expect(200);
        expect(same.body).toMatchObject({ deliveryFeePaise: 3000, totalPaise: 7000 });
        // Rs 120 of clothes would be free under today's settings (free from Rs 100); the order keeps its booked rule (free from Rs 200).
        const preview = await http.post(`${orderPath(placed.id)}/items/quote`).set(bearer(PHONES.admin)).send({ items: items(3) }).expect(200);
        expect(preview.body).toMatchObject({ subtotalPaise: 12_000, deliveryFeePaise: 3000, oldDeliveryFeePaise: 3000, newTotalPaise: 15_000 });
      } finally {
        await setRule({ deliveryFeePaise: 3000, freeDeliveryAbovePaise: 20_000 });
      }
    });

    it('re-checks the charge on the counted items, both ways, and asks the customer only for a net increase', async () => {
      const placed = await place(items(5)); // Rs 200, free
      expect(placed).toMatchObject({ deliveryFeePaise: 0, totalPaise: 20_000 });

      // Counted as 4 at pickup: Rs 160 plus the Rs 30 charge is Rs 190, less than Rs 200, so it applies at once.
      const preview = await http.post(`${orderPath(placed.id)}/items/quote`).set(bearer(PHONES.admin)).send({ items: items(4), expectedRevision: placed.revision }).expect(200);
      expect(preview.body).toMatchObject({ oldDeliveryFeePaise: 0, deliveryFeePaise: 3000, oldTotalPaise: 20_000, newTotalPaise: 19_000, requiresApproval: false });
      const fewer = await editItems(placed.id, items(4), placed.revision).expect(200);
      expect(fewer.body).toMatchObject({ subtotalPaise: 16_000, deliveryFeePaise: 3000, totalPaise: 19_000 });
      expect(fewer.body.adjustments).toHaveLength(0);
      await waitFor(async () => (await prisma.notification.count({ where: { type: 'order_updated', data: { path: ['orderId'], equals: placed.id } } })) === 1);
      const notice = await prisma.notification.findFirstOrThrow({ where: { type: 'order_updated', data: { path: ['orderId'], equals: placed.id } } });
      expect(notice.body).toContain('includes a ₹30 travel charge');

      // Counted back up to 5: Rs 200 and free again is Rs 200, more than Rs 190, so the customer decides, and sees the charge go.
      const more = await editItems(placed.id, items(5), fewer.body.revision).expect(200);
      expect(more.body).toMatchObject({ deliveryFeePaise: 3000, totalPaise: 19_000 }); // not applied until approved
      const request = more.body.adjustments[0];
      expect(request).toMatchObject({ status: 'PENDING_CUSTOMER', oldTotalPaise: 19_000, newTotalPaise: 20_000, subtotalPaise: 20_000, deliveryFeePaise: 0 });
      const approved = await http.post(`/v1/orders/${placed.id}/adjustments/${request.id}/approve`).set(bearer(PHONES.customer)).expect(200);
      expect(approved.body).toMatchObject({ deliveryFeePaise: 0, totalPaise: 20_000 });
    });

    it('lets an order booked before the rule keep its stored fee', async () => {
      const placed = await place(items(1));
      await prisma.order.update({ where: { id: placed.id }, data: { travelChargePaiseRule: null, travelFreeFromPaiseRule: null } });
      const bigger = await editItems(placed.id, items(5), placed.revision).expect(200); // Rs 200 would be free under the rule
      expect(bigger.body.adjustments[0]).toMatchObject({ deliveryFeePaise: 3000, newTotalPaise: 23_000 });
      const preview = await http.post(`${orderPath(placed.id)}/items/quote`).set(bearer(PHONES.admin)).send({ items: items(0, 1) }).expect(200);
      expect(preview.body).toMatchObject({ oldDeliveryFeePaise: 3000, deliveryFeePaise: 3000 });
    });

    describe('cancelling', () => {
      const paidAndCancelled = async (body: Record<string, unknown>, paid = 7000) => {
        const placed = await place(items(1)); // Rs 40 plus the Rs 30 charge
        if (paid > 0) await payCash(placed.id, paid);
        return { placed, response: await cancel(placed.id, body) };
      };

      it('refunds everything paid by default, the travel charge included', async () => {
        const { placed, response } = await paidAndCancelled({ note: 'Changed their mind' });
        expect(response.status).toBe(200);
        expect(response.body).toMatchObject({ status: 'CANCELLED', travelChargeKept: false, paidPaise: 7000, refundablePaise: 7000 });
        expect(await refundDueIds()).toContain(placed.id);
        const customerView = await http.get(`/v1/orders/${placed.id}`).set(bearer(PHONES.customer)).expect(200);
        expect(customerView.body.travelChargeKept).toBe(false);

        await http.post(`${orderPath(placed.id)}/refunds`).set(bearer(PHONES.admin)).send({ amountPaise: 7000, method: 'CASH', note: 'Returned in cash' }).expect(201);
        const done = await http.get(orderPath(placed.id)).set(bearer(PHONES.admin)).expect(200);
        expect(done.body).toMatchObject({ paymentStatus: 'REFUNDED', refundedPaise: 7000, refundablePaise: 0 });
        expect(await refundDueIds()).not.toContain(placed.id);
      });

      it('keeps the charge when staff say the partner had already travelled', async () => {
        const { placed, response } = await paidAndCancelled({ note: 'Nobody home', keepTravelCharge: true });
        expect(response.status).toBe(200);
        expect(response.body).toMatchObject({ status: 'CANCELLED', travelChargeKept: true, deliveryFeePaise: 3000, paidPaise: 7000, refundablePaise: 4000, paymentStatus: 'PAID' });
        const history = await http.get(orderPath(placed.id)).set(bearer(PHONES.admin)).expect(200);
        expect(history.body.events.at(-1)).toMatchObject({ toStatus: 'CANCELLED', note: 'Nobody home. Travel charge kept: partner had already travelled' });
        const stored = await prisma.order.findUniqueOrThrow({ where: { id: placed.id } });
        expect(stored.travelChargeKept).toBe(true);

        // The customer's own view says why.
        const customerView = await http.get(`/v1/orders/${placed.id}`).set(bearer(PHONES.customer)).expect(200);
        expect(customerView.body).toMatchObject({ travelChargeKept: true, status: 'CANCELLED' });

        // The refund due is Rs 40, on the list and on the dashboard, and the staff alert says Rs 40.
        const due = await http.get('/v1/admin/orders').set(bearer(PHONES.admin)).query({ refundDue: 'true', pageSize: 100 }).expect(200);
        expect(due.body.items.map((o: { id: string }) => o.id)).toContain(placed.id);
        expect((await dashboard().set(bearer(PHONES.admin)).expect(200)).body.refundsDue).toBe(due.body.total);
        await waitFor(async () => (await prisma.notification.count({ where: { type: 'refund_needed', data: { path: ['orderId'], equals: placed.id } } })) > 0);
        const alert = await prisma.notification.findFirstOrThrow({ where: { type: 'refund_needed', data: { path: ['orderId'], equals: placed.id } } });
        expect(alert.body).toContain('₹40');
        expect(alert.body).not.toContain('₹70');

        // A refund cannot take the charge back; the rest can go, and then the order is refunded and off the list.
        const tooMuch = await http.post(`${orderPath(placed.id)}/refunds`).set(bearer(PHONES.admin)).send({ amountPaise: 7000, method: 'CASH', note: 'All of it' }).expect(409);
        expect(tooMuch.body).toMatchObject({ code: 'REFUND_EXCEEDS_PAID', details: { refundablePaise: 4000 } });
        await http.post(`${orderPath(placed.id)}/refunds`).set(bearer(PHONES.admin)).send({ amountPaise: 4000, method: 'CASH', note: 'Clothes charge returned' }).expect(201);
        const done = await http.get(orderPath(placed.id)).set(bearer(PHONES.admin)).expect(200);
        expect(done.body).toMatchObject({ paymentStatus: 'REFUNDED', refundedPaise: 4000, refundablePaise: 0, travelChargeKept: true });
        expect(await refundDueIds()).not.toContain(placed.id);
        expect((await http.post(`${orderPath(placed.id)}/refunds`).set(bearer(PHONES.admin)).send({ amountPaise: 100, method: 'CASH', note: 'More' }).expect(409)).body.code).toBe('NOTHING_TO_REFUND');
      });

      it('owes nothing when no more than the kept charge was paid, or nothing at all', async () => {
        const small = await paidAndCancelled({ keepTravelCharge: true }, 1000);
        expect(small.response.body).toMatchObject({ travelChargeKept: true, paidPaise: 1000, refundablePaise: 0 });
        const unpaid = await paidAndCancelled({ keepTravelCharge: true }, 0);
        expect(unpaid.response.body).toMatchObject({ travelChargeKept: true, paidPaise: 0, refundablePaise: 0 });
        const due = await refundDueIds();
        expect(due).not.toContain(small.placed.id);
        expect(due).not.toContain(unpaid.placed.id);
      });

      it('only keeps a charge there is, and only on a cancellation', async () => {
        const free = await place(items(5));
        expect((await cancel(free.id, { keepTravelCharge: true }).expect(400)).body.code).toBe('NO_TRAVEL_CHARGE');
        expect((await http.get(orderPath(free.id)).set(bearer(PHONES.admin)).expect(200)).body.status).toBe('PENDING');

        const charged = await place(items(1));
        const wrong = await http.post(`${orderPath(charged.id)}/status`).set(bearer(PHONES.admin)).send({ status: 'PROCESSING', keepTravelCharge: true }).expect(400);
        expect(wrong.body.code).toBe('KEEP_ONLY_WITH_CANCEL');
      });

      it('never keeps the charge when the customer cancels', async () => {
        const placed = await place(items(1));
        await payCash(placed.id, 7000);
        const res = await http.post(`/v1/orders/${placed.id}/cancel`).set(bearer(PHONES.customer)).send({ reason: 'Changed my mind' }).expect(200);
        expect(res.body).toMatchObject({ status: 'CANCELLED', travelChargeKept: false });
        expect((await http.get(orderPath(placed.id)).set(bearer(PHONES.admin)).expect(200)).body.refundablePaise).toBe(7000);
      });
    });
  });

  describe('order-linked problem reports', () => {
    let reportId: string;
    let ownPhoto: string;
    it('accepts a cleaned customer image and refuses another customer’s photo or order', async () => {
      const image = await sharp({ create: { width: 30, height: 20, channels: 3, background: '#123456' } }).png().toBuffer();
      const uploaded = await http.post('/v1/me/uploads/images').set(bearer(PHONES.customer)).attach('file', image, 'garment.png').expect(201);
      ownPhoto = uploaded.body.url;
      expect(ownPhoto).toContain('/issues/');
      await http.post('/v1/me/uploads/images').set(bearer(PHONES.customer)).attach('file', Buffer.from('not an image'), 'fake.jpg').expect(400);
      await http.post(`/v1/orders/${order1Id}/issues`).set(bearer(PHONES.otherCustomer)).send({ category: 'MISSING_ITEM', description: 'Not mine' }).expect(404);
      const reportBody = { category: 'MISSING_ITEM', description: 'One shirt is missing', photoUrls: [ownPhoto] };
      const reportKey = 'missing-shirt-20261115';
      const created = await http.post(`/v1/orders/${order1Id}/issues`).set(bearer(PHONES.customer)).set('Idempotency-Key', reportKey)
        .send(reportBody).expect(201);
      reportId = created.body.id;
      expect(created.body).toMatchObject({ status: 'OPEN', firstResponseDueAt: null, description: 'One shirt is missing', photoUrls: [ownPhoto], messages: [] });
      const replay = await http.post(`/v1/orders/${order1Id}/issues`).set(bearer(PHONES.customer)).set('Idempotency-Key', reportKey)
        .send(reportBody).expect(201);
      expect(replay.body.id).toBe(reportId);
      expect(replay.headers['idempotent-replayed']).toBe('true');
      expect(await prisma.orderIssue.count({ where: { orderId: order1Id, requestKey: reportKey } })).toBe(1);
      await http.post(`/v1/orders/${order1Id}/issues`).set(bearer(PHONES.customer)).set('Idempotency-Key', reportKey)
        .send({ ...reportBody, description: 'A different report' }).expect(409);
      await http.get(`/v1/me/issues/${reportId}`).set(bearer(PHONES.otherCustomer)).expect(404);
      await http.post(`/v1/me/issues/${reportId}/messages`).set(bearer(PHONES.otherCustomer)).send({ body: 'Not mine' }).expect(404);
      expect((await http.get('/v1/me/issues').set(bearer(PHONES.otherCustomer)).expect(200)).body.items).toEqual([]);
      const other = await prisma.user.findUniqueOrThrow({ where: { phone: `+91${PHONES.otherCustomer}` } });
      const badUrl = ownPhoto.replace((await prisma.user.findUniqueOrThrow({ where: { phone: `+91${PHONES.customer}` } })).id, other.id);
      await http.post(`/v1/orders/${order1Id}/issues`).set(bearer(PHONES.customer)).send({ category: 'DAMAGED', description: 'Check', photoUrls: [badUrl] }).expect(400);
      await http.get('/v1/admin/issues').set(bearer(PHONES.customer)).expect(403);
    });
    it('keeps a two-way thread, requires a resolution and preserves ownership', async () => {
      const reply = await http.post(`/v1/admin/issues/${reportId}/messages`).set(bearer(PHONES.admin)).send({ body: 'We are checking the intake count.' }).expect(200);
      expect(reply.body.status).toBe('ACKNOWLEDGED');
      expect(reply.body.messages[0]).toMatchObject({ fromStaff: true, body: 'We are checking the intake count.' });
      expect(reply.body.handledById).toBeTruthy();
      const mine = await http.post(`/v1/me/issues/${reportId}/messages`).set(bearer(PHONES.customer)).send({ body: 'It is a blue shirt.' }).expect(200);
      expect(mine.body.messages).toHaveLength(2);
      expect(mine.body.handledById).toBeUndefined();
      await http.patch(`/v1/admin/issues/${reportId}`).set(bearer(PHONES.admin)).send({ status: 'RESOLVED' }).expect(400);
      const resolved = await http.patch(`/v1/admin/issues/${reportId}`).set(bearer(PHONES.admin)).send({ status: 'RESOLVED', resolutionNote: 'Shirt located and returned to the customer.' }).expect(200);
      expect(resolved.body.resolvedAt).toBeTruthy();
      await http.post(`/v1/me/issues/${reportId}/messages`).set(bearer(PHONES.customer)).send({ body: 'Closed' }).expect(409);
    });
    it('only schedules and publishes a response clock when explicitly configured', async () => {
      await http.patch('/v1/admin/settings').set(bearer(PHONES.superAdmin)).send({ issueFirstResponseHours: 1 }).expect(200);
      const issue = await http.post(`/v1/orders/${order1Id}/issues`).set(bearer(PHONES.customer)).send({ category: 'QUALITY', description: 'Please check the finish.' }).expect(201);
      expect(issue.body.firstResponseDueAt).toBeTruthy();
      await prisma.orderIssue.update({ where: { id: issue.body.id }, data: { firstResponseDueAt: new Date(Date.now() - 1000) } });
      await jobs.run('issues-first-response');
      const overdue = await http.get('/v1/admin/issues').set(bearer(PHONES.admin)).query({ overdue: true }).expect(200);
      expect(overdue.body.items.map((i: { id: string }) => i.id)).toContain(issue.body.id);
      await http.patch('/v1/admin/settings').set(bearer(PHONES.superAdmin)).send({ issueFirstResponseHours: null }).expect(200);
    });
    it('records the agreed remedy and links a refund made on the same order', async () => {
      const report = await http.post(`/v1/orders/${order1Id}/issues`).set(bearer(PHONES.customer))
        .send({ category: 'DAMAGED', description: 'A button came off.' }).expect(201);
      const url = `/v1/admin/issues/${report.body.id}`;
      // A remedy belongs to a resolved report.
      await http.patch(url).set(bearer(PHONES.admin)).send({ status: 'ACKNOWLEDGED', compensationPaise: 5000 }).expect(400);
      // A refund from another order cannot be linked.
      const otherOrder = await prisma.order.findFirstOrThrow({ where: { NOT: { id: order1Id } } });
      const foreign = await prisma.refund.create({ data: { orderId: otherOrder.id, method: 'CASH', status: 'PROCESSED', amountPaise: 3000, note: 'Not this order' } });
      await http.patch(url).set(bearer(PHONES.admin)).send({ status: 'RESOLVED', resolutionNote: 'Button refunded.', compensationPaise: 3000, refundId: foreign.id }).expect(400);
      // The refund may not exceed the remedy.
      const own = await prisma.refund.create({ data: { orderId: order1Id, method: 'CASH', status: 'PROCESSED', amountPaise: 5000, note: 'Button repair' } });
      await http.patch(url).set(bearer(PHONES.admin)).send({ status: 'RESOLVED', resolutionNote: 'Button refunded.', compensationPaise: 4000, refundId: own.id }).expect(400);
      const resolved = await http.patch(url).set(bearer(PHONES.admin))
        .send({ status: 'RESOLVED', resolutionNote: 'Button refunded.', compensationPaise: 5000, refundId: own.id }).expect(200);
      expect(resolved.body).toMatchObject({ compensationPaise: 5000, refundId: own.id });
      // The customer sees the amount, not the staff-side link.
      const mine = await http.get(`/v1/me/issues/${report.body.id}`).set(bearer(PHONES.customer)).expect(200);
      expect(mine.body.compensationPaise).toBe(5000);
      expect(mine.body.refundId).toBeUndefined();
      // Reopening clears the remedy with the resolution.
      const reopened = await http.patch(url).set(bearer(PHONES.admin)).send({ status: 'ACKNOWLEDGED' }).expect(200);
      expect(reopened.body).toMatchObject({ compensationPaise: null, refundId: null });
      // These refunds were inserted directly; remove them so the refund tests below start from the same books.
      await prisma.refund.deleteMany({ where: { id: { in: [foreign.id, own.id] } } });
    });
    it('allows a billing report after an order is cancelled', async () => {
      const placed = await http.post('/v1/orders').set(bearer(PHONES.customer)).send({
        items: [{ catalogItemId: shirtId, quantity: 1 }], pickupDate: tomorrow, pickupSlot: 'NOON',
        deliveryDate: dayAfter, deliverySlot: 'EVENING', pickupAddressId: addressId, paymentMethod: 'COD',
      }).expect(201);
      await http.post(`/v1/admin/orders/${placed.body.id}/status`).set(bearer(PHONES.admin))
        .send({ status: 'CANCELLED', note: 'Customer requested cancellation' }).expect(200);
      const report = await http.post(`/v1/orders/${placed.body.id}/issues`).set(bearer(PHONES.customer))
        .send({ category: 'BILLING', description: 'Please check the cancellation balance.' }).expect(201);
      expect(report.body).toMatchObject({ orderId: placed.body.id, category: 'BILLING', status: 'OPEN' });
    });
  });

  describe('refunds', () => {
    // The main customer pays online in two goes for an order that is then cancelled.
    let onlineOrderId: string;
    const refunds = (orderId: string) => `/v1/admin/orders/${orderId}/refunds`;
    const placeFor = (items: { catalogItemId: string; quantity: number }[], paymentMethod: 'COD' | 'ONLINE') =>
      http
        .post('/v1/orders')
        .set(bearer(PHONES.customer))
        .send({ items, pickupDate: tomorrow, pickupSlot: 'NOON', deliveryDate: dayAfter, deliverySlot: 'EVENING', pickupAddressId: addressId, paymentMethod })
        .expect(201);

    async function payOnline(orderId: string, razorpayPaymentId: string) {
      const checkout = await http.post(`/v1/orders/${orderId}/payments/razorpay`).set(bearer(PHONES.customer)).expect(201);
      const razorpayOrderId = checkout.body.razorpayOrderId as string;
      const razorpaySignature = createHmac('sha256', razorpay.keySecret).update(`${razorpayOrderId}|${razorpayPaymentId}`).digest('hex');
      await http
        .post('/v1/payments/razorpay/verify')
        .set(bearer(PHONES.customer))
        .send({ razorpayOrderId, razorpayPaymentId, razorpaySignature })
        .expect(200);
    }

    /** Refund events carry the payment too; the refund is what they are about. */
    function refundWebhook(event: 'refund.processed' | 'refund.failed', refund: { id: string; paymentId: string; amountPaise: number }) {
      const body = JSON.stringify({
        event,
        payload: {
          refund: { entity: { id: refund.id, entity: 'refund', payment_id: refund.paymentId, amount: refund.amountPaise, status: event.slice(7) } },
          payment: { entity: { id: refund.paymentId, order_id: 'order_unrelated', amount: refund.amountPaise, status: 'refunded' } },
        },
      });
      const signature = createHmac('sha256', razorpay.webhookSecret).update(body).digest('hex');
      return http.post('/v1/webhooks/razorpay').set('content-type', 'application/json').set('x-razorpay-signature', signature).send(body).expect(200);
    }

    const notificationCount = (type: string, to: 'customer' | 'staff', orderId: string) =>
      prisma.notification.count({
        where: {
          type,
          data: { path: ['orderId'], equals: orderId },
          user: to === 'customer' ? { phone: `+91${PHONES.customer}` } : { role: { in: ['ADMIN', 'SUPER_ADMIN'] } },
        },
      });

    it('refunds part of an online payment, newest payment first', async () => {
      const placed = await placeFor([{ catalogItemId: sareeId, quantity: 1 }], 'ONLINE');
      onlineOrderId = placed.body.id;
      expect(placed.body).toMatchObject({ totalPaise: 4000, refundedPaise: 0, refunds: [] });
      await payOnline(onlineOrderId, 'pay_refund_a');
      // Two more sarees counted; the customer pays the difference online.
      const proposed = await http.put(`/v1/admin/orders/${onlineOrderId}/items`).set(bearer(PHONES.admin)).send({ items: [{ catalogItemId: sareeId, quantity: 3 }] }).expect(200);
      await http.post(`/v1/orders/${onlineOrderId}/adjustments/${proposed.body.adjustments[0].id}/approve`).set(bearer(PHONES.customer)).expect(200);
      await payOnline(onlineOrderId, 'pay_refund_b');
      const cancelled = await http
        .post(`/v1/admin/orders/${onlineOrderId}/status`)
        .set(bearer(PHONES.admin))
        .send({ status: 'CANCELLED', note: 'Workshop closed for repairs' })
        .expect(200);
      expect(cancelled.body).toMatchObject({ paidPaise: 12000, refundedPaise: 0, refundablePaise: 12000, paymentStatus: 'PAID', refunds: [] });

      razorpay.queueRefunds('pending');
      const sentBefore = razorpay.refunds.length;
      const res = await http
        .post(refunds(onlineOrderId))
        .set(bearer(PHONES.admin))
        .send({ amountPaise: 1000, method: 'RAZORPAY', note: '  Sorry, our workshop was closed.  ' })
        .expect(201);
      const sent = razorpay.refunds.slice(sentBefore);
      expect(sent).toEqual([expect.objectContaining({ paymentId: 'pay_refund_b', amountPaise: 1000 })]);
      expect(res.body).toMatchObject({ status: 'CANCELLED', refundedPaise: 1000, refundablePaise: 11000, paymentStatus: 'PAID' });
      expect(res.body.refunds).toEqual([
        expect.objectContaining({
          amountPaise: 1000,
          method: 'RAZORPAY',
          status: 'PENDING',
          note: 'Sorry, our workshop was closed.',
          processedAt: null,
          failureReason: null,
          createdBy: expect.objectContaining({ name: 'Ops' }),
        }),
      ]);
      expect(sent[0].notes).toMatchObject({ orderId: onlineOrderId, orderNumber: placed.body.orderNumber, refundId: res.body.refunds[0].id });
      await waitFor(async () => (await notificationCount('refund_started', 'customer', onlineOrderId)) === 1);

      // Razorpay confirms it; a replayed webhook changes nothing.
      await refundWebhook('refund.processed', { id: sent[0].id, paymentId: 'pay_refund_b', amountPaise: 1000 });
      await refundWebhook('refund.processed', { id: sent[0].id, paymentId: 'pay_refund_b', amountPaise: 1000 });
      const after = await http.get(`/v1/admin/orders/${onlineOrderId}`).set(bearer(PHONES.admin)).expect(200);
      expect(after.body.refundedPaise).toBe(1000);
      expect(after.body.refunds[0]).toMatchObject({ status: 'PROCESSED', processedAt: expect.any(String) });
      await waitFor(async () => (await notificationCount('refund_processed', 'customer', onlineOrderId)) > 0);
      expect(await notificationCount('refund_processed', 'customer', onlineOrderId)).toBe(1);
    });

    it('refuses more than was paid, a missing note, and customers', async () => {
      const tooMuch = await http
        .post(refunds(onlineOrderId))
        .set(bearer(PHONES.admin))
        .send({ amountPaise: 11001, method: 'RAZORPAY', note: 'Full refund' })
        .expect(409);
      expect(tooMuch.body).toMatchObject({ code: 'REFUND_EXCEEDS_PAID', details: { refundablePaise: 11000 } });
      await http.post(refunds(onlineOrderId)).set(bearer(PHONES.admin)).send({ amountPaise: 100, method: 'CASH', note: '  ' }).expect(400);
      await http.post(refunds(onlineOrderId)).set(bearer(PHONES.admin)).send({ amountPaise: 0, method: 'CASH', note: 'Nothing' }).expect(400);
      await http.post(refunds(onlineOrderId)).set(bearer(PHONES.admin)).send({ amountPaise: 100, method: 'UPI', note: 'Sent' }).expect(400);
      const customer = await http
        .post(refunds(onlineOrderId))
        .set(bearer(PHONES.customer))
        .send({ amountPaise: 100, method: 'CASH', note: 'Give it back' })
        .expect(403);
      expect(customer.body.code).toBe('FORBIDDEN_ROLE');
      expect(await prisma.refund.count({ where: { orderId: onlineOrderId } })).toBe(1);
    });

    it('splits the rest across both payments and marks the order refunded', async () => {
      razorpay.queueRefunds('processed', 'pending');
      const sentBefore = razorpay.refunds.length;
      const res = await http
        .post(refunds(onlineOrderId))
        .set(bearer(PHONES.superAdmin))
        .send({ amountPaise: 11000, method: 'RAZORPAY', note: 'Refunding the rest of your order.' })
        .expect(201);
      expect(razorpay.refunds.slice(sentBefore).map((r) => [r.paymentId, r.amountPaise])).toEqual([
        ['pay_refund_b', 7000],
        ['pay_refund_a', 4000],
      ]);
      expect(res.body).toMatchObject({ refundedPaise: 12000, refundablePaise: 0, paymentStatus: 'REFUNDED' });
      expect(res.body.refunds.map((r: { amountPaise: number; status: string }) => [r.amountPaise, r.status])).toEqual([
        [1000, 'PROCESSED'],
        [7000, 'PROCESSED'],
        [4000, 'PENDING'],
      ]);
      // One notification for the whole request.
      await waitFor(async () => (await notificationCount('refund_started', 'customer', onlineOrderId)) === 2);
      const inbox = await http.get('/v1/me/notifications').set(bearer(PHONES.customer)).expect(200);
      const latest = inbox.body.items.find((n: { type: string }) => n.type === 'refund_started');
      expect(latest).toMatchObject({ title: 'Refund of ₹110 started' });
      expect(latest.body).toContain(res.body.orderNumber);
      expect(latest.body).toMatch(/Note: Refunding the rest of your order\.$/);

      const again = await http.post(refunds(onlineOrderId)).set(bearer(PHONES.admin)).send({ amountPaise: 1, method: 'CASH', note: 'One more' }).expect(409);
      expect(again.body).toMatchObject({ code: 'NOTHING_TO_REFUND', details: { refundablePaise: 0 } });
    });

    it('counts a refund Razorpay fails as not refunded', async () => {
      const failed = razorpay.refunds.at(-1)!;
      expect(failed).toMatchObject({ paymentId: 'pay_refund_a', amountPaise: 4000 });
      await refundWebhook('refund.failed', { id: failed.id, paymentId: failed.paymentId, amountPaise: 4000 });
      await refundWebhook('refund.failed', { id: failed.id, paymentId: failed.paymentId, amountPaise: 4000 });
      const res = await http.get(`/v1/admin/orders/${onlineOrderId}`).set(bearer(PHONES.admin)).expect(200);
      expect(res.body).toMatchObject({ refundedPaise: 8000, refundablePaise: 4000, paymentStatus: 'PAID' });
      expect(res.body.refunds[2]).toMatchObject({ amountPaise: 4000, status: 'FAILED', failureReason: expect.any(String) });
      await waitFor(async () => (await notificationCount('refund_failed', 'customer', onlineOrderId)) > 0);
      await waitFor(async () => (await notificationCount('refund_failed', 'staff', onlineOrderId)) > 0);
      expect(await notificationCount('refund_failed', 'customer', onlineOrderId)).toBe(1);
    });

    it('saves nothing when Razorpay refuses, then records a bank transfer instead', async () => {
      razorpay.queueRefunds(new Error('The refund amount provided is greater than amount captured'));
      const refused = await http
        .post(refunds(onlineOrderId))
        .set(bearer(PHONES.admin))
        .send({ amountPaise: 4000, method: 'RAZORPAY', note: 'Trying again' })
        .expect(502);
      expect(refused.body).toMatchObject({ code: 'REFUND_GATEWAY_ERROR', message: 'The refund amount provided is greater than amount captured' });
      expect(await prisma.refund.count({ where: { orderId: onlineOrderId } })).toBe(3);
      expect((await prisma.order.findUniqueOrThrow({ where: { id: onlineOrderId } })).refundedPaise).toBe(8000);

      const bank = await http
        .post(refunds(onlineOrderId))
        .set(bearer(PHONES.admin))
        .send({ amountPaise: 4000, method: 'BANK_TRANSFER', note: 'Sent to your UPI ID.' })
        .expect(201);
      expect(bank.body).toMatchObject({ refundedPaise: 12000, refundablePaise: 0, paymentStatus: 'REFUNDED' });
      expect(bank.body.refunds.at(-1)).toMatchObject({ method: 'BANK_TRANSFER', status: 'PROCESSED', processedAt: expect.any(String) });
    });

    it('records cash returned by hand', async () => {
      const placed = await placeFor([{ catalogItemId: shirtId, quantity: 2 }], 'COD');
      const orderId = placed.body.id as string;
      const unpaid = await http.post(refunds(orderId)).set(bearer(PHONES.admin)).send({ amountPaise: 100, method: 'CASH', note: 'Goodwill' }).expect(409);
      expect(unpaid.body.code).toBe('NOTHING_TO_REFUND');

      await http.post(`/v1/admin/orders/${orderId}/payments/cash`).set(bearer(PHONES.admin)).send({ amountPaise: 3000 }).expect(204);
      const online = await http.post(refunds(orderId)).set(bearer(PHONES.admin)).send({ amountPaise: 1000, method: 'RAZORPAY', note: 'Back to card' }).expect(409);
      expect(online.body.code).toBe('NO_ONLINE_PAYMENT');

      const res = await http
        .post(refunds(orderId))
        .set(bearer(PHONES.admin))
        .send({ amountPaise: 3000, method: 'CASH', note: 'Returned at the door.' })
        .expect(201);
      expect(res.body).toMatchObject({ paidPaise: 3000, refundedPaise: 3000, paymentStatus: 'REFUNDED', amountDuePaise: 0 });
      expect(res.body.refunds).toEqual([
        expect.objectContaining({ amountPaise: 3000, method: 'CASH', status: 'PROCESSED', processedAt: expect.any(String) }),
      ]);
      await waitFor(async () => (await prisma.auditLog.count({ where: { action: 'order.refunded', entityId: orderId } })) === 1);
      await waitFor(async () => (await notificationCount('refund_processed', 'customer', orderId)) === 1);
      const inbox = await http.get('/v1/me/notifications').set(bearer(PHONES.customer)).expect(200);
      const sent = inbox.body.items.find((n: { type: string; data: { orderId?: string } }) => n.type === 'refund_processed' && n.data.orderId === orderId);
      expect(sent).toMatchObject({
        title: '₹30 refunded',
        body: `We've returned ₹30 for order ${placed.body.orderNumber} by cash.\nNote: Returned at the door.`,
      });
    });

    it('shows the customer each refund with its note', async () => {
      const res = await http.get(`/v1/orders/${onlineOrderId}`).set(bearer(PHONES.customer)).expect(200);
      expect(res.body).toMatchObject({ refundedPaise: 12000, paymentStatus: 'REFUNDED' });
      expect(res.body.refundablePaise).toBeUndefined();
      expect(res.body.refunds.map((r: { amountPaise: number; method: string; status: string; note: string }) => [r.amountPaise, r.method, r.status, r.note])).toEqual([
        [1000, 'RAZORPAY', 'PROCESSED', 'Sorry, our workshop was closed.'],
        [7000, 'RAZORPAY', 'PROCESSED', 'Refunding the rest of your order.'],
        [4000, 'RAZORPAY', 'FAILED', 'Refunding the rest of your order.'],
        [4000, 'BANK_TRANSFER', 'PROCESSED', 'Sent to your UPI ID.'],
      ]);
      // Staff names stay in the admin.
      expect(res.body.refunds.every((r: object) => !('createdBy' in r))).toBe(true);
      const list = await http.get('/v1/orders').query({ scope: 'past' }).set(bearer(PHONES.customer)).expect(200);
      expect(list.body.items.find((o: { id: string }) => o.id === onlineOrderId).refunds).toHaveLength(4);
    });

    it('keeps list rows light: no money records or intake recorder on admin and partner lists, and at most 50 a page', async () => {
      const detail = (await http.get(`/v1/admin/orders/${onlineOrderId}`).set(bearer(PHONES.admin)).expect(200)).body;
      const page = await http.get('/v1/admin/orders').query({ pageSize: 100 }).set(bearer(PHONES.admin)).expect(200);
      expect(page.body.pageSize).toBe(50);
      expect(page.body.items.length).toBeLessThanOrEqual(50);
      const row = (await http.get('/v1/admin/orders').query({ search: detail.orderNumber }).set(bearer(PHONES.admin)).expect(200)).body.items[0];
      expect(row).not.toHaveProperty('refunds');
      expect(row).not.toHaveProperty('payments');
      expect(row).not.toHaveProperty('events');
      // Everything a list row shows matches the order's own page.
      for (const key of ['orderNumber', 'status', 'totalPaise', 'paidPaise', 'refundedPaise', 'customer', 'pickupDriver', 'deliveryDriver', 'items', 'carePhotoUrls', 'rating', 'deliveryCode']) {
        expect([key, row[key]]).toEqual([key, detail[key]]);
      }
      expect(row.customer.phone).toEqual(expect.any(String));
      const mine = await http.get('/v1/orders').query({ pageSize: 100 }).set(bearer(PHONES.customer)).expect(200);
      expect(mine.body.pageSize).toBe(50);
    });
  });

  describe('rescheduling a pickup', () => {
    // Windows well ahead of today, each delivery at least the turnaround after its pickup.
    const A = { pickupDate: addDays(tomorrow, 2), pickupSlot: 'NOON', deliveryDate: addDays(tomorrow, 3), deliverySlot: 'MORNING' };
    const B = { pickupDate: addDays(tomorrow, 3), pickupSlot: 'MORNING', deliveryDate: addDays(tomorrow, 4), deliverySlot: 'EVENING' };
    const C = { pickupDate: addDays(tomorrow, 4), pickupSlot: 'EVENING', deliveryDate: addDays(tomorrow, 6), deliverySlot: 'NOON' };
    const windowOf = (w: { pickupDate: string; pickupSlot: string }) => `${w.pickupDate}|${w.pickupSlot}`;
    const BOOKED = windowOf({ pickupDate: tomorrow, pickupSlot: 'MORNING' });
    const items = () => [{ catalogItemId: shirtId, quantity: 2 }];

    const book = async () =>
      (
        await http
          .post('/v1/orders')
          .set(bearer(PHONES.customer))
          .send({ items: items(), pickupDate: tomorrow, pickupSlot: 'MORNING', deliveryDate: dayAfter, deliverySlot: 'EVENING', pickupAddressId: addressId, paymentMethod: 'COD' })
          .expect(201)
      ).body as { id: string; orderNumber: string; totalPaise: number; subtotalPaise: number };
    const move = (id: string, to: object, key?: string, phone = PHONES.customer) => {
      const req = http.post(`/v1/orders/${id}/reschedule`).set(bearer(phone));
      if (key) req.set('Idempotency-Key', key);
      return req.send(to);
    };
    const mine = async (id: string) => (await http.get(`/v1/orders/${id}`).set(bearer(PHONES.customer)).expect(200)).body;
    const staffView = async (id: string) => (await http.get(`/v1/admin/orders/${id}`).set(bearer(PHONES.admin)).expect(200)).body;
    const queuedFor = (id: string, window?: string) => jobs.queued.filter((j) => j.queue === 'dispatch-round' && (j.data as { orderId: string; window?: string }).orderId === id && (window === undefined || (j.data as { window?: string }).window === window));
    const assign = (id: string, driverId: string) =>
      http.post(`/v1/admin/orders/${id}/assign`).set(bearer(PHONES.admin)).send({ leg: 'PICKUP', driverId }).expect(200);
    const cleanUp = (...ids: string[]) =>
      Promise.all(ids.map((id) => http.post(`/v1/admin/orders/${id}/status`).set(bearer(PHONES.admin)).send({ status: 'CANCELLED', note: 'test over' }).expect(200)));

    it('moves the times, keeps the prices, and tells staff', async () => {
      const placed = await book();
      await waitFor(() => queuedFor(placed.id, BOOKED).length === 1);

      const res = await move(placed.id, A, 'resched-first-0001').expect(200);
      expect(res.body).toMatchObject({
        status: 'PENDING',
        pickupDate: A.pickupDate,
        pickupSlot: 'NOON',
        pickupSlotLabel: '11:00–16:00',
        deliveryDate: A.deliveryDate,
        deliverySlot: 'MORNING',
        rescheduleCount: 1,
        reschedulesRemaining: 1,
        canReschedule: true,
        totalPaise: placed.totalPaise,
        subtotalPaise: placed.subtotalPaise,
        paymentStatus: 'UNPAID',
      });
      expect(res.headers['idempotent-replayed']).toBeUndefined();
      // The response is the order as the customer reads it later, history included.
      expect(await mine(placed.id)).toMatchObject({ pickupDate: A.pickupDate, rescheduleCount: 1 });

      const staff = await staffView(placed.id);
      const last = staff.events.at(-1);
      expect(last).toMatchObject({ fromStatus: 'PENDING', toStatus: 'PENDING', actorRole: 'CUSTOMER' });
      expect(last.note).toMatch(/^Rescheduled by customer: pickup \w{3} \d{1,2} \w{3} 7–11 AM to \w{3} \d{1,2} \w{3} 11 AM–4 PM; delivery /);
      expect(staff).toMatchObject({ canReschedule: false, rescheduleCount: 1 }); // the customer's control, not staff's

      await waitFor(async () => (await prisma.auditLog.count({ where: { action: 'order.rescheduled', entityId: placed.id } })) === 1);
      await waitFor(async () => (await prisma.notification.count({ where: { type: 'order_rescheduled', data: { path: ['orderId'], equals: placed.id } } })) >= 1);
      const alert = await prisma.notification.findFirstOrThrow({ where: { type: 'order_rescheduled', data: { path: ['orderId'], equals: placed.id } }, include: { user: true } });
      expect(['ADMIN', 'SUPER_ADMIN']).toContain(alert.user.role);
      expect(alert.title).toBe('Pickup time changed');
      await cleanUp(placed.id);
    });

    it('queues dispatch for the new window, and the old window\'s jobs offer nothing', async () => {
      const placed = await placeAndDispatch(items());
      const oldOffer = await offerFor(PHONES.driver1, placed.id);

      await move(placed.id, A).expect(200);
      // Offers made for the old time are void: no partner can accept one and land on the new time.
      const stale = await http.post(`/v1/driver/offers/${oldOffer}/accept`).set(bearer(PHONES.driver1)).expect(409);
      expect(stale.body.code).toBe('OFFER_CLOSED');
      expect((await http.get('/v1/driver/offers').set(bearer(PHONES.driver2)).expect(200)).body.some((o: { orderId: string }) => o.orderId === placed.id)).toBe(false);

      // A fresh job for the new window, due the lead time before it starts (not at once: it is days away).
      await waitFor(() => queuedFor(placed.id, windowOf(A)).length === 1);
      const settings = await prisma.businessSettings.findUniqueOrThrow({ where: { id: 1 } });
      expect(queuedFor(placed.id, windowOf(A))[0].startAfter).toEqual(new Date(slotStart(A.pickupDate, TimeSlot.NOON).getTime() - settings.dispatchLeadMinutes * 60_000));

      // The round-1 expiry job and anything else made for the old window do nothing...
      await jobs.run('dispatch-expire', (d) => d.orderId === placed.id);
      expect((await http.get('/v1/driver/offers').set(bearer(PHONES.driver2)).expect(200)).body.some((o: { orderId: string }) => o.orderId === placed.id)).toBe(false);
      expect(await prisma.dispatchOffer.count({ where: { orderId: placed.id, round: 2 } })).toBe(0);

      // ...and the new window's job offers the order, to the same drivers (what they were offered before does not count).
      await jobs.run('dispatch-round', (d) => d.orderId === placed.id && d.window === windowOf(A));
      const offers = await http.get('/v1/driver/offers').set(bearer(PHONES.driver2)).expect(200);
      expect(offers.body.find((o: { orderId: string }) => o.orderId === placed.id)).toMatchObject({ leg: 'PICKUP', date: A.pickupDate, slot: 'NOON', slotLabel: '11:00–16:00' });
      expect((await staffView(placed.id)).dispatchFailedAt).toBeNull();
      await cleanUp(placed.id);
    });

    it('releases the partner who accepted, puts the order back to PENDING, and offers the new window', async () => {
      // A partner takes it from an offer, as they do: both partners were offered it a moment ago.
      const placed = await placeAndDispatch(items());
      const offer = await offerFor(PHONES.driver1, placed.id);
      await http.post(`/v1/driver/offers/${offer}/accept`).set(bearer(PHONES.driver1)).expect(200);
      expect((await http.get('/v1/driver/tasks').set(bearer(PHONES.driver1)).expect(200)).body.map((o: { id: string }) => o.id)).toContain(placed.id);
      await prisma.order.update({ where: { id: placed.id }, data: { dispatchFailedAt: new Date() } });
      jobs.clear();

      const res = await move(placed.id, B, 'resched-assigned-001').expect(200);
      expect(res.body).toMatchObject({ status: 'PENDING', pickupDriver: null, pickupDate: B.pickupDate, pickupSlot: 'MORNING', rescheduleCount: 1, dispatchFailedAt: null });
      const staff = await staffView(placed.id);
      expect(staff.events.at(-1)).toMatchObject({ fromStatus: 'PICKUP_ASSIGNED', toStatus: 'PENDING', actorRole: 'CUSTOMER' });
      expect(staff.pickupDriver).toBeNull();

      // The partner no longer has it, and is told why.
      expect((await http.get('/v1/driver/tasks').set(bearer(PHONES.driver1)).expect(200)).body.map((o: { id: string }) => o.id)).not.toContain(placed.id);
      await http.get(`/v1/driver/orders/${placed.id}`).set(bearer(PHONES.driver1)).expect(404);
      await waitFor(async () => (await prisma.notification.count({ where: { userId: driver1Id, type: 'task_removed', data: { path: ['orderId'], equals: placed.id } } })) === 1);
      const told = await prisma.notification.findFirstOrThrow({ where: { userId: driver1Id, type: 'task_removed', data: { path: ['orderId'], equals: placed.id } } });
      expect(told).toMatchObject({ title: 'Pickup time changed' });
      expect(told.body).toContain(placed.orderNumber);
      // The staff alert is written by its own async listener, so wait for it too rather than racing it.
      await waitFor(async () => (await prisma.notification.count({ where: { type: 'order_rescheduled', data: { path: ['orderId'], equals: placed.id } } })) > 0);
      const alert = await prisma.notification.findFirstOrThrow({ where: { type: 'order_rescheduled', data: { path: ['orderId'], equals: placed.id } } });
      expect(alert.body).toContain('The assigned partner was released');

      // Dispatch reads the new dates: one job for the new window only (the order was not unassigned "now").
      await waitFor(() => queuedFor(placed.id).length === 1);
      expect(queuedFor(placed.id)[0].data).toMatchObject({ window: windowOf(B), leg: 'PICKUP' });
      await jobs.run('dispatch-round', (d) => d.orderId === placed.id);
      const offered = await http.get('/v1/driver/offers').set(bearer(PHONES.driver2)).expect(200);
      expect(offered.body.find((o: { orderId: string }) => o.orderId === placed.id)).toMatchObject({ date: B.pickupDate, slot: 'MORNING' });
      // Being offered it a moment ago for the old time does not rule a partner out for the new one, the released partner included.
      expect(await prisma.dispatchOffer.count({ where: { orderId: placed.id, round: 2, driverId: { in: [driver1Id, driver2Id] } } })).toBe(2);
      await cleanUp(placed.id);
    });

    it('can be assigned again after it moved', async () => {
      const placed = await book();
      await assign(placed.id, driver1Id);
      await move(placed.id, C).expect(200);
      await assign(placed.id, driver2Id);
      const taken = await mine(placed.id);
      expect(taken).toMatchObject({ status: 'PICKUP_ASSIGNED', pickupDriver: { id: driver2Id }, pickupDate: C.pickupDate, rescheduleCount: 1 });
      await cleanUp(placed.id);
    });

    it('keeps the partner when only the delivery time moves', async () => {
      const placed = await book();
      await assign(placed.id, driver1Id);
      jobs.clear();
      const res = await move(placed.id, { pickupDate: tomorrow, pickupSlot: 'MORNING', deliveryDate: addDays(dayAfter, 1), deliverySlot: 'NOON' }).expect(200);
      expect(res.body).toMatchObject({ status: 'PICKUP_ASSIGNED', pickupDriver: { id: driver1Id }, deliveryDate: addDays(dayAfter, 1), deliverySlot: 'NOON', rescheduleCount: 1 });
      expect((await staffView(placed.id)).events.at(-1).note).toMatch(/^Rescheduled by customer: delivery /);
      await new Promise((r) => setTimeout(r, 100));
      expect(queuedFor(placed.id)).toHaveLength(0);
      await cleanUp(placed.id);
    });

    it('allows two changes and then refuses, leaving the order as it was', async () => {
      const placed = await book();
      expect((await move(placed.id, A).expect(200)).body).toMatchObject({ rescheduleCount: 1, reschedulesRemaining: 1, canReschedule: true });
      expect((await move(placed.id, B).expect(200)).body).toMatchObject({ rescheduleCount: 2, reschedulesRemaining: 0, canReschedule: false });
      const refused = await move(placed.id, C).expect(409);
      expect(refused.body.code).toBe('RESCHEDULE_LIMIT');
      expect(await mine(placed.id)).toMatchObject({ pickupDate: B.pickupDate, pickupSlot: 'MORNING', rescheduleCount: 2, canReschedule: false });
      await cleanUp(placed.id);
    });

    it('only allows two when two changes arrive at once', async () => {
      const placed = await book();
      await move(placed.id, A).expect(200);
      const results = await Promise.all([move(placed.id, B), move(placed.id, C)]);
      expect(results.map((r) => r.status).sort()).toEqual([200, 409]);
      expect(results.find((r) => r.status === 409)!.body.code).toBe('RESCHEDULE_LIMIT');
      expect((await mine(placed.id)).rescheduleCount).toBe(2);
      await cleanUp(placed.id);
    });

    it('is closed once the clothes are picked up, and for finished orders', async () => {
      const pickedUp = await book();
      await assign(pickedUp.id, driver1Id);
      await photographed(pickedUp.id);
      await http.post(`/v1/driver/orders/${pickedUp.id}/picked-up`).set(bearer(PHONES.driver1)).expect(200);
      const late = await move(pickedUp.id, A).expect(409);
      expect(late.body.code).toBe('RESCHEDULE_NOT_ALLOWED');
      expect(await mine(pickedUp.id)).toMatchObject({ status: 'PICKED_UP', pickupDate: tomorrow, rescheduleCount: 0, canReschedule: false });

      const cancelled = await book();
      await http.post(`/v1/orders/${cancelled.id}/cancel`).set(bearer(PHONES.customer)).send({}).expect(200);
      expect((await move(cancelled.id, A).expect(409)).body.code).toBe('RESCHEDULE_NOT_ALLOWED');
      await cleanUp(pickedUp.id);
    });

    it('applies the booking rules to the new times, and counts nothing when it refuses', async () => {
      const placed = await book();
      const past = await move(placed.id, { ...A, pickupDate: addDays(tomorrow, -3) }).expect(400);
      expect(past.body.code).toBe('PICKUP_SLOT_CLOSED');
      const far = await move(placed.id, { ...A, pickupDate: addDays(tomorrow, 60), deliveryDate: addDays(tomorrow, 61) }).expect(400);
      expect(far.body.code).toBe('PICKUP_TOO_FAR_AHEAD');
      // The delivery must follow the new pickup by the turnaround: it is checked even when the customer keeps it.
      const rushed = await move(placed.id, { ...A, deliveryDate: A.pickupDate, deliverySlot: 'EVENING' }).expect(400);
      expect(rushed.body.code).toBe('DELIVERY_TOO_SOON');
      const same = await move(placed.id, { pickupDate: tomorrow, pickupSlot: 'MORNING', deliveryDate: dayAfter, deliverySlot: 'EVENING' }).expect(400);
      expect(same.body.code).toBe('RESCHEDULE_UNCHANGED');
      await move(placed.id, { pickupDate: 'tomorrow', pickupSlot: 'MORNING', deliveryDate: dayAfter, deliverySlot: 'EVENING' }).expect(400);
      await move(placed.id, { pickupDate: tomorrow, pickupSlot: 'LATE', deliveryDate: dayAfter, deliverySlot: 'EVENING' }).expect(400);
      expect(await mine(placed.id)).toMatchObject({ pickupDate: tomorrow, deliveryDate: dayAfter, rescheduleCount: 0, canReschedule: true, reschedulesRemaining: 2 });
      await cleanUp(placed.id);
    });

    it('counts a retry with the same key once, and refuses the key for a different change', async () => {
      const placed = await book();
      const first = await move(placed.id, A, 'resched-retry-key-1').expect(200);
      const history = (await staffView(placed.id)).events.length;

      const retry = await move(placed.id, A, 'resched-retry-key-1').expect(200);
      expect(retry.headers['idempotent-replayed']).toBe('true');
      expect(retry.body).toMatchObject({ id: first.body.id, rescheduleCount: 1, pickupDate: A.pickupDate });
      expect((await staffView(placed.id)).events).toHaveLength(history);
      expect(await prisma.auditLog.count({ where: { action: 'order.rescheduled', entityId: placed.id } })).toBe(1);

      const reused = await move(placed.id, B, 'resched-retry-key-1').expect(409);
      expect(reused.body.code).toBe('IDEMPOTENCY_KEY_REUSED');
      expect((await move(placed.id, A, 'bad key!').expect(400)).body.code).toBe('INVALID_IDEMPOTENCY_KEY');

      // A new key is a new change.
      expect((await move(placed.id, B, 'resched-retry-key-2').expect(200)).body).toMatchObject({ rescheduleCount: 2, pickupDate: B.pickupDate });
      expect((await mine(placed.id)).rescheduleCount).toBe(2);
      await cleanUp(placed.id);
    });

    it('keeps the count between 0 and 10, and a key with its fingerprint, in the database itself', async () => {
      const placed = await book();
      for (const data of [{ rescheduleCount: 11 }, { rescheduleCount: -1 }, { rescheduleKey: 'a-key-with-no-fingerprint' }, { rescheduleHash: 'a-fingerprint-with-no-key' }]) {
        await expect(prisma.order.update({ where: { id: placed.id }, data })).rejects.toThrow();
      }
      await prisma.order.update({ where: { id: placed.id }, data: { rescheduleCount: 10, rescheduleKey: 'both-or-neither', rescheduleHash: 'both-or-neither' } });
      await cleanUp(placed.id);
    });

    it('is a 404 for another customer\'s order, and closed to staff', async () => {
      const placed = await book();
      const other = await move(placed.id, A, undefined, PHONES.otherCustomer).expect(404);
      expect(other.body.code).toBe('NOT_FOUND');
      await move('00000000-0000-4000-8000-000000000000', A).expect(404);
      await move(placed.id, A, undefined, PHONES.admin).expect(403);
      await http.post(`/v1/orders/${placed.id}/reschedule`).send(A).expect(401);
      expect(await mine(placed.id)).toMatchObject({ pickupDate: tomorrow, rescheduleCount: 0 });
      await cleanUp(placed.id);
    });
  });

  describe('service area rules, capacity and the waiting list', () => {
    // Customers are created directly: the session endpoint is rate limited and this suite has used its share.
    const HUB = { serviceCenterLatitude: 17.4126, serviceCenterLongitude: 78.4482, serviceRadiusKm: 6 };
    const LISTED = ['500033', '500034'];
    const admin = bearer(PHONES.admin);
    const superAdmin = bearer(PHONES.superAdmin);
    /** A map position `km` north of the centre, so its distance is known without trusting a second formula. */
    const km = (n: number) => ({ latitude: 17.4126 + n / 111.195, longitude: 78.4482 });

    let seq = 0;
    const customers: string[] = [];
    async function customer(name: string, extra: { contactPhone?: string } = {}): Promise<{ id: string; auth: { Authorization: string }; phone: string }> {
      seq += 1;
      const digits = `98010${String(seq).padStart(5, '0')}`;
      const user = await prisma.user.create({ data: { firebaseUid: `dev-91${digits}`, phone: `+91${digits}`, name, role: 'CUSTOMER', ...extra } });
      customers.push(user.id);
      return { id: user.id, auth: bearer(digits), phone: `+91${digits}` };
    }
    async function addressFor(who: { auth: { Authorization: string } }, place: { pincode: string; area?: string; latitude?: number; longitude?: number }) {
      const res = await http
        .post('/v1/me/addresses')
        .set(who.auth)
        .send({ houseNo: '12', street: 'Main Road', area: place.area, city: 'Hyderabad', state: 'Telangana', ...place })
        .expect(201);
      return res.body as { id: string; serviceable: boolean; notServiceableReason: string | null };
    }
    const setArea = (data: object) => http.patch('/v1/admin/settings').set(superAdmin).send(data).expect(200);
    const draft = (addressId: string, w: { pickupDate: string; pickupSlot: string }, extra: object = {}) => ({
      items: [{ catalogItemId: shirtId, quantity: 3 }],
      pickupDate: w.pickupDate,
      pickupSlot: w.pickupSlot,
      deliveryDate: addDays(w.pickupDate, 2),
      deliverySlot: 'NOON',
      pickupAddressId: addressId,
      paymentMethod: 'COD',
      ...extra,
    });
    const orderRow = (id: string) => prisma.order.findUniqueOrThrow({ where: { id } });
    const auditOf = async (action: string, entityId: string) => {
      await waitFor(async () => (await prisma.auditLog.count({ where: { action, entityId } })) > 0);
      return prisma.auditLog.findFirstOrThrow({ where: { action, entityId } });
    };

    afterAll(async () => {
      // Leave the shared settings and orders as the later sections expect them. Through the API, which also refreshes the
      // settings the server keeps for a few seconds.
      await setArea({ serviceCenterLatitude: null, serviceCenterLongitude: null, serviceRadiusKm: null, servicePincodes: [], pickupCapacityPerSlot: null });
      await prisma.order.updateMany({ where: { customerId: { in: customers } }, data: { status: 'CANCELLED' } });
    });

    describe('staff phone orders', () => {
      const W = () => ({ pickupDate: addDays(tomorrow, 5), pickupSlot: 'MORNING' });
      let who: Awaited<ReturnType<typeof customer>>;
      let pinned: { id: string }; // inside, with a map pin
      let pinOnly: { id: string }; // no pin, served PIN code
      let blind: { id: string }; // no pin, PIN code not on the list
      let far: { id: string }; // outside by distance
      const place = (addressId: string, extra: object = {}) =>
        http.post('/v1/admin/orders').set(admin).send({ customerId: who.id, ...draft(addressId, W()), ...extra });

      beforeAll(async () => {
        who = await customer('Phone Caller');
        await setArea({ ...HUB, servicePincodes: LISTED });
        pinned = await addressFor(who, { pincode: '500033', area: 'Jubilee Hills', ...km(4) });
        pinOnly = await addressFor(who, { pincode: '500034', area: 'Banjara Hills' });
        blind = await addressFor(who, { pincode: '500099', area: 'Elsewhere' });
        far = await addressFor(who, { pincode: '500033', area: 'Gachibowli', ...km(11) });
      });

      it('takes an address with a map pin inside the area, or a served PIN code with no pin, and stores no reason', async () => {
        for (const address of [pinned, pinOnly]) {
          const res = await place(address.id).expect(201);
          const row = await orderRow(res.body.id);
          expect(row.areaOverrideReason).toBeNull();
          expect(row.capacityOverrideReason).toBeNull();
          expect(res.body).toMatchObject({ areaOverrideReason: null, capacityOverrideReason: null });
        }
      });

      it('needs a map pin or a served PIN code: neither is ADDRESS_LOCATION_REQUIRED, and a reason does not help', async () => {
        await setArea({ servicePincodes: [] });
        const noList = await place(pinOnly.id).expect(400);
        expect(noList.body).toMatchObject({ code: 'ADDRESS_LOCATION_REQUIRED', details: { addressId: pinOnly.id } });
        const withReason = await place(pinOnly.id, { outsideAreaReason: 'A perfectly good reason' }).expect(400);
        expect(withReason.body.code).toBe('ADDRESS_LOCATION_REQUIRED');
        // The same address passes once its PIN code is on the list.
        await setArea({ servicePincodes: LISTED });
        await place(pinOnly.id).expect(201);
        // With no area set at all, a map pin is still required.
        await setArea({ serviceCenterLatitude: null, serviceCenterLongitude: null, serviceRadiusKm: null, servicePincodes: [] });
        expect((await place(pinOnly.id).expect(400)).body.code).toBe('ADDRESS_LOCATION_REQUIRED');
        await place(pinned.id).expect(201);
        await setArea({ ...HUB, servicePincodes: LISTED });
      });

      it('refuses an address outside the area until staff type a reason, then stores it on the order and in the audit log', async () => {
        for (const address of [far, blind]) {
          const refused = await place(address.id).expect(400);
          expect(refused.body).toMatchObject({ code: 'ADDRESS_NOT_SERVICEABLE', details: { addressId: address.id, canOverride: true } });
        }
        expect((await place(far.id).expect(400)).body.details).toMatchObject({ reason: 'OUTSIDE_RADIUS', distanceKm: 11 });
        expect((await place(blind.id).expect(400)).body.details).toMatchObject({ reason: 'PINCODE_NOT_SERVED' });

        // Too short (or only spaces) is a validation error: nothing is placed.
        await place(far.id, { outsideAreaReason: 'abc' }).expect(400);
        await place(far.id, { outsideAreaReason: '     ' }).expect(400);
        const before = await prisma.order.count({ where: { customerId: who.id } });

        const res = await place(far.id, { outsideAreaReason: '  Regular customer, our partner passes there daily  ' }).expect(201);
        expect(await prisma.order.count({ where: { customerId: who.id } })).toBe(before + 1);
        expect(res.body.areaOverrideReason).toBe('Regular customer, our partner passes there daily');
        expect((await orderRow(res.body.id)).areaOverrideReason).toBe('Regular customer, our partner passes there daily');
        const log = await auditOf('order.placed_for_customer', res.body.id);
        expect(log.data).toMatchObject({ outsideAreaReason: 'Regular customer, our partner passes there daily' });
        expect(log.data).not.toHaveProperty('capacityOverrideReason');

        // Staff see it on the order; the customer does not.
        expect((await http.get(`/v1/admin/orders/${res.body.id}`).set(admin).expect(200)).body.areaOverrideReason).toBe('Regular customer, our partner passes there daily');
        const asCustomer = (await http.get(`/v1/orders/${res.body.id}`).set(who.auth).expect(200)).body;
        expect(asCustomer).not.toHaveProperty('areaOverrideReason');
        expect(asCustomer).not.toHaveProperty('capacityOverrideReason');
      });

      it('keeps no reason when the address turns out to be inside', async () => {
        const res = await place(pinned.id, { outsideAreaReason: 'Not needed for this one' }).expect(201);
        expect(res.body.areaOverrideReason).toBeNull();
        expect((await orderRow(res.body.id)).areaOverrideReason).toBeNull();
      });

      it('checks the delivery address too', async () => {
        const res = await place(pinned.id, { deliveryAddressId: far.id }).expect(400);
        expect(res.body).toMatchObject({ code: 'ADDRESS_NOT_SERVICEABLE', details: { addressId: far.id } });
        await place(pinned.id, { deliveryAddressId: far.id, outsideAreaReason: 'Delivering to the office there' }).expect(201);
      });

      it('leaves customers as they were: outside is refused, and they cannot send either override', async () => {
        const refused = await http.post('/v1/orders').set(who.auth).send(draft(far.id, W())).expect(400);
        expect(refused.body).toMatchObject({ code: 'ADDRESS_NOT_SERVICEABLE', details: { addressId: far.id, reason: 'OUTSIDE_RADIUS' } });
        expect(refused.body.details).not.toHaveProperty('canOverride');
        await http.post('/v1/orders').set(who.auth).send(draft(far.id, W(), { outsideAreaReason: 'Please let me' })).expect(400);
        await http.post('/v1/orders').set(who.auth).send(draft(pinned.id, W(), { capacityOverrideReason: 'Please let me' })).expect(400);
        // An address with no map pin and a PIN code off the list is still just "not served" for a customer.
        expect((await http.post('/v1/orders').set(who.auth).send(draft(blind.id, W())).expect(400)).body.code).toBe('ADDRESS_NOT_SERVICEABLE');
      });

      it('keeps a reason of at least 5 characters in the database itself', async () => {
        const res = await place(pinned.id).expect(201);
        for (const data of [{ areaOverrideReason: 'abc' }, { areaOverrideReason: '   ab   ' }, { capacityOverrideReason: 'four' }]) {
          await expect(prisma.order.update({ where: { id: res.body.id }, data })).rejects.toThrow();
        }
        await prisma.order.update({ where: { id: res.body.id }, data: { areaOverrideReason: 'five!', capacityOverrideReason: 'also fine' } });
      });
    });

    describe('checking an address from settings', () => {
      const check = (body: object, auth = admin) => http.post('/v1/admin/settings/check-address').set(auth).send(body);
      beforeAll(async () => {
        await setArea({ ...HUB, servicePincodes: LISTED });
      });

      it('says served, with the distance, for a map position inside the radius', async () => {
        const res = await check({ ...km(4.5) }).expect(200);
        expect(res.body).toEqual({ served: true, reason: null, distanceKm: 4.5, verified: true });
      });

      it('says why not, with the distance, outside the radius or off the PIN list', async () => {
        expect((await check({ ...km(7.2) }).expect(200)).body).toEqual({ served: false, reason: 'OUTSIDE_RADIUS', distanceKm: 7.2, verified: true });
        // Inside the radius but on a PIN code we do not serve: refused, and the distance is still shown.
        expect((await check({ ...km(3), pincode: '500099' }).expect(200)).body).toEqual({ served: false, reason: 'PINCODE_NOT_SERVED', distanceKm: 3, verified: true });
        expect((await check({ ...km(3), pincode: '500033' }).expect(200)).body).toEqual({ served: true, reason: null, distanceKm: 3, verified: true });
      });

      it('answers for a PIN code alone, and says when nothing could be checked', async () => {
        expect((await check({ pincode: '500034' }).expect(200)).body).toEqual({ served: true, reason: null, distanceKm: null, verified: true });
        expect((await check({ pincode: '500099' }).expect(200)).body).toMatchObject({ served: false, reason: 'PINCODE_NOT_SERVED', distanceKm: null });
        await setArea({ servicePincodes: [] });
        expect((await check({ pincode: '500034' }).expect(200)).body).toEqual({ served: true, reason: null, distanceKm: null, verified: false });
        await setArea({ servicePincodes: LISTED });
      });

      it('uses the settings as they are saved now', async () => {
        expect((await check({ ...km(7.2) }).expect(200)).body.served).toBe(false);
        await setArea({ serviceRadiusKm: 8 });
        expect((await check({ ...km(7.2) }).expect(200)).body).toMatchObject({ served: true, distanceKm: 7.2 });
        await setArea({ serviceRadiusKm: 6 });
        expect((await check({ ...km(7.2) }).expect(200)).body.served).toBe(false);
      });

      it('wants a position or a PIN code, a full position, and real values', async () => {
        expect((await check({}).expect(400)).body.code).toBe('INVALID_LOCATION');
        expect((await check({ latitude: 17.4 }).expect(400)).body.code).toBe('INVALID_LOCATION');
        await check({ pincode: '12345' }).expect(400);
        await check({ latitude: 95, longitude: 78 }).expect(400);
        await check({ pincode: '500033', extra: 1 }).expect(400);
      });

      it('is for staff only, and any staff member (not just the owner)', async () => {
        await check({ pincode: '500033' }, who().auth).expect(403);
        await http.post('/v1/admin/settings/check-address').send({ pincode: '500033' }).expect(401);
        await check({ pincode: '500033' }, superAdmin).expect(200);
      });

      function who() {
        return { auth: bearer(PHONES.otherCustomer) };
      }
    });

    describe('the waiting list', () => {
      let cohort: Record<string, { who: Awaited<ReturnType<typeof customer>>; address: { id: string; serviceable: boolean } }>;
      const register = (auth: { Authorization: string }, addressId: string) => http.post('/v1/me/area-interest').set(auth).send({ addressId });
      const overview = (query: object = {}) => http.get('/v1/admin/area-interest').set(admin).query(query);

      beforeAll(async () => {
        await setArea({ ...HUB, servicePincodes: LISTED });
        const spec: [string, { pincode: string; area: string; latitude?: number; longitude?: number }][] = [
          ['a', { pincode: '500032', area: 'Gachibowli', ...km(11) }],
          ['b', { pincode: '500032', area: 'Gachibowli', ...km(10.4) }],
          ['c', { pincode: '500032', area: 'Gachibowli', ...km(8.4) }],
          ['d', { pincode: '500036', area: 'Malakpet', ...km(6.5) }],
          ['e', { pincode: '500028', area: 'Mehdipatnam', ...km(3) }],
          ['f', { pincode: '500099', area: 'Somewhere' }],
        ];
        cohort = {};
        for (const [key, place] of spec) {
          const who = await customer(`Waiting ${key.toUpperCase()}`);
          cohort[key] = { who, address: await addressFor(who, place) };
        }
      });

      it('records a request for an address outside the area, from the saved address and the signed-in number', async () => {
        const { who, address } = cohort.a;
        // 11 km out and on a PIN code off the list: either rule alone would refuse it.
        expect(address.serviceable).toBe(false);
        const res = await register(who.auth, address.id).expect(200);
        expect(res.body).toMatchObject({ pincode: '500032', locality: 'Gachibowli' });
        expect(Object.keys(res.body).sort()).toEqual(['createdAt', 'id', 'locality', 'pincode']);
        const row = await prisma.areaInterest.findUniqueOrThrow({ where: { id: res.body.id } });
        expect(row).toMatchObject({ userId: who.id, addressId: address.id, pincode: '500032', locality: 'Gachibowli', distanceKm: 11, notifiedAt: null });
        expect(row.latitude).toBeCloseTo(km(11).latitude, 6);
        expect(row.longitude).toBeCloseTo(km(11).longitude, 6);
      });

      it('is idempotent: the same address, another address on the same PIN code, and many taps at once are one request', async () => {
        const { who, address } = cohort.a;
        const first = await prisma.areaInterest.findFirstOrThrow({ where: { userId: who.id } });
        const again = await register(who.auth, address.id).expect(200);
        expect(again.body.id).toBe(first.id);
        const sameCode = await addressFor(who, { pincode: '500032', area: 'Gachibowli Phase 2', ...km(11.5) });
        expect((await register(who.auth, sameCode.id).expect(200)).body.id).toBe(first.id);
        const taps = await Promise.all([1, 2, 3, 4, 5].map(() => register(who.auth, address.id)));
        expect(taps.map((t) => t.status)).toEqual([200, 200, 200, 200, 200]);
        expect(new Set(taps.map((t) => t.body.id))).toEqual(new Set([first.id]));
        expect(await prisma.areaInterest.count({ where: { userId: who.id } })).toBe(1);
        // Another PIN code is another request.
        const other = await addressFor(who, { pincode: '500081', area: 'Madhapur', ...km(14) });
        expect((await register(who.auth, other.id).expect(200)).body.id).not.toBe(first.id);
        expect(await prisma.areaInterest.count({ where: { userId: who.id } })).toBe(2);
        await prisma.areaInterest.deleteMany({ where: { userId: who.id, pincode: '500081' } });
      });

      it('never takes a place from the client, and only for the customer\'s own saved address', async () => {
        const { who } = cohort.b;
        const mine = cohort.b.address.id;
        await http.post('/v1/me/area-interest').set(who.auth).send({ addressId: mine, latitude: 17.4126, longitude: 78.4482, pincode: '500033' }).expect(400);
        const res = await register(who.auth, mine).expect(200);
        expect(await prisma.areaInterest.findUniqueOrThrow({ where: { id: res.body.id } })).toMatchObject({ pincode: '500032', distanceKm: 10.4 });

        expect((await register(who.auth, cohort.c.address.id).expect(404)).body.code).toBe('NOT_FOUND');
        await register(who.auth, '00000000-0000-4000-8000-000000000000').expect(404);
        await http.post('/v1/me/area-interest').set(who.auth).send({ addressId: 'not-a-uuid' }).expect(400);
        await http.post('/v1/me/area-interest').set(who.auth).send({}).expect(400);
      });

      it('refuses an address that is served, a signed-out caller, staff, and a customer with no number', async () => {
        const insider = await customer('Inside Ira');
        const inside = await addressFor(insider, { pincode: '500033', area: 'Jubilee Hills', ...km(4) });
        expect((await register(insider.auth, inside.id).expect(400)).body.code).toBe('ADDRESS_SERVICEABLE');
        expect(await prisma.areaInterest.count({ where: { userId: insider.id } })).toBe(0);

        await http.post('/v1/me/area-interest').send({ addressId: cohort.a.address.id }).expect(401);
        await register(admin, cohort.a.address.id).expect(403);

        // Signed in with Google and no number on the account: staff would have nobody to call.
        const google = { Authorization: 'Bearer dev-google:nonumber@example.com' };
        const noNumber = await prisma.user.create({ data: { firebaseUid: 'dev-google-nonumber@example.com', phone: null, email: 'nonumber@example.com', name: 'No Number', role: 'CUSTOMER' } });
        customers.push(noNumber.id);
        const theirs = await addressFor({ auth: google }, { pincode: '500032', area: 'Gachibowli', ...km(11) });
        expect((await register(google, theirs.id).expect(400)).body.code).toBe('PHONE_REQUIRED');
        // A number typed at checkout is enough: that is the number staff would call.
        await prisma.user.update({ where: { id: noNumber.id }, data: { contactPhone: '+919123456789' } });
        await register(google, theirs.id).expect(200);
        await prisma.areaInterest.deleteMany({ where: { userId: noNumber.id } });
      });

      it('lets a customer who has been told ask again', async () => {
        const { who, address } = cohort.e;
        const first = (await register(who.auth, address.id).expect(200)).body.id as string;
        await http.post(`/v1/admin/area-interest/${first}/told`).set(admin).expect(200);
        const second = (await register(who.auth, address.id).expect(200)).body.id as string;
        expect(second).not.toBe(first);
        await http.post(`/v1/admin/area-interest/${second}/told`).set(admin).expect(200);
        await register(who.auth, address.id).expect(200);
        // Left open for the counts below; the told ones stay in the list as history.
        expect(await prisma.areaInterest.count({ where: { userId: who.id } })).toBe(3);
        await prisma.areaInterest.deleteMany({ where: { userId: who.id } });
      });

      it('counts open requests by PIN code, locality and distance band, most first', async () => {
        for (const key of ['a', 'b', 'c', 'd', 'e', 'f']) await register(cohort[key].who.auth, cohort[key].address.id).expect(200);
        const res = await overview().expect(200);
        expect(res.body.openTotal).toBe(6);
        expect(res.body.bands).toEqual([
          { band: 'UNDER_6', count: 1 },
          { band: 'KM_6_8', count: 1 },
          { band: 'KM_8_10', count: 1 },
          { band: 'KM_10_PLUS', count: 2 },
          { band: 'UNKNOWN', count: 1 },
        ]);
        expect(res.body.areas).toHaveLength(5);
        expect(res.body.areas[0]).toMatchObject({ pincode: '500032', locality: 'Gachibowli', band: 'KM_10_PLUS', count: 2, nearestKm: 10.4 });
        const rest = res.body.areas.slice(1).map((a: { pincode: string; locality: string; band: string; count: number; nearestKm: number | null }) => [a.pincode, a.locality, a.band, a.count, a.nearestKm]);
        expect(rest).toEqual(expect.arrayContaining([
          ['500032', 'Gachibowli', 'KM_8_10', 1, 8.4],
          ['500036', 'Malakpet', 'KM_6_8', 1, 6.5],
          ['500028', 'Mehdipatnam', 'UNDER_6', 1, 3],
          ['500099', 'Somewhere', 'UNKNOWN', 1, null],
        ]));
        for (const a of res.body.areas) expect(Number.isNaN(Date.parse(a.newestAt))).toBe(false);
      });

      it('puts each band edge in the band the list is read in', async () => {
        const edges: [number | null, string][] = [[5.9, 'UNDER_6'], [6, 'KM_6_8'], [7.9, 'KM_6_8'], [8, 'KM_8_10'], [9.9, 'KM_8_10'], [10, 'KM_10_PLUS'], [null, 'UNKNOWN']];
        const user = await customer('Edge Eddie');
        const rows: { id: string }[] = [];
        for (const [i, [distance]] of edges.entries()) {
          rows.push(await prisma.areaInterest.create({ data: { userId: user.id, pincode: `5990${i}0`, locality: `Edge ${i}`, distanceKm: distance } }));
        }
        const res = await overview({ pageSize: 100 }).expect(200);
        for (const [i, [, band]] of edges.entries()) {
          expect(res.body.areas.find((a: { locality: string }) => a.locality === `Edge ${i}`)).toMatchObject({ band, count: 1 });
          expect(res.body.items.find((it: { id: string }) => it.id === rows[i].id)).toMatchObject({ band });
        }
        await prisma.areaInterest.deleteMany({ where: { userId: user.id } });
      });

      it('lists requests newest first with the customer\'s name and number, a page at a time', async () => {
        const first = await overview({ pageSize: 4 }).expect(200);
        expect(first.body).toMatchObject({ page: 1, pageSize: 4, total: 6 });
        expect(first.body.items.map((i: { customerName: string }) => i.customerName)).toEqual(['Waiting F', 'Waiting E', 'Waiting D', 'Waiting C']);
        expect(first.body.items[0]).toMatchObject({
          customerId: cohort.f.who.id,
          customerPhone: cohort.f.who.phone,
          pincode: '500099',
          locality: 'Somewhere',
          distanceKm: null,
          band: 'UNKNOWN',
          notifiedAt: null,
        });
        const second = await overview({ pageSize: 4, page: 2 }).expect(200);
        expect(second.body.items.map((i: { customerName: string }) => i.customerName)).toEqual(['Waiting B', 'Waiting A']);
        // The counts are the whole waiting list, not the page.
        expect(second.body.openTotal).toBe(6);
        await overview({ pageSize: 0 }).expect(400);
        await overview({ status: 'SOON' }).expect(400);
      });

      it('shows the customer\'s name and number to staff only', async () => {
        await http.get('/v1/admin/area-interest').set(cohort.a.who.auth).expect(403);
        await http.get('/v1/admin/area-interest').expect(401);
        await http.post(`/v1/admin/area-interest/${(await prisma.areaInterest.findFirstOrThrow()).id}/told`).set(cohort.a.who.auth).expect(403);
        const mine = await register(cohort.a.who.auth, cohort.a.address.id).expect(200);
        expect(JSON.stringify(mine.body)).not.toContain(cohort.a.who.phone);
      });

      it('marks one as told once, leaving the open counts, and says so in the audit log', async () => {
        const target = await prisma.areaInterest.findFirstOrThrow({ where: { userId: cohort.d.who.id } });
        const told = await http.post(`/v1/admin/area-interest/${target.id}/told`).set(admin).expect(200);
        expect(told.body).toMatchObject({ id: target.id, customerName: 'Waiting D', band: 'KM_6_8' });
        expect(told.body.notifiedAt).not.toBeNull();
        const log = await auditOf('area_interest.told', target.id);
        expect(log.data).toMatchObject({ customerId: cohort.d.who.id, pincode: '500036', locality: 'Malakpet' });
        expect(JSON.stringify(log.data)).not.toContain(cohort.d.who.phone);

        // Telling again changes nothing and logs nothing more.
        const again = await http.post(`/v1/admin/area-interest/${target.id}/told`).set(admin).expect(200);
        expect(again.body.notifiedAt).toBe(told.body.notifiedAt);
        expect(await prisma.auditLog.count({ where: { action: 'area_interest.told', entityId: target.id } })).toBe(1);

        const open = await overview().expect(200);
        expect(open.body.openTotal).toBe(5);
        expect(open.body.areas.some((a: { locality: string }) => a.locality === 'Malakpet')).toBe(false);
        expect(open.body.total).toBe(5);
        expect(open.body.items.some((i: { id: string }) => i.id === target.id)).toBe(false);
        const toldList = await overview({ status: 'TOLD' }).expect(200);
        expect(toldList.body.items.map((i: { id: string }) => i.id)).toEqual([target.id]);
        expect((await overview({ status: 'ALL' }).expect(200)).body.total).toBe(6);

        await http.post('/v1/admin/area-interest/00000000-0000-4000-8000-000000000000/told').set(admin).expect(404);
        await http.post('/v1/admin/area-interest/nope/told').set(admin).expect(400);
      });

      it('holds one open request per customer and PIN code in the database itself, and a position is both numbers or neither', async () => {
        const { who } = cohort.b;
        await expect(prisma.areaInterest.create({ data: { userId: who.id, pincode: '500032', locality: 'Gachibowli' } })).rejects.toThrow();
        await expect(prisma.areaInterest.create({ data: { userId: who.id, pincode: '500777', locality: 'X', latitude: 17.4 } })).rejects.toThrow();
        await expect(prisma.areaInterest.create({ data: { userId: who.id, pincode: '500778', locality: 'X', distanceKm: -1 } })).rejects.toThrow();
        // Once told, the same customer and PIN code can be open again.
        const done = await prisma.areaInterest.create({ data: { userId: who.id, pincode: '500779', locality: 'X', notifiedAt: new Date() } });
        await prisma.areaInterest.create({ data: { userId: who.id, pincode: '500779', locality: 'X' } });
        expect(done.notifiedAt).not.toBeNull();
        await prisma.areaInterest.deleteMany({ where: { userId: who.id, pincode: '500779' } });
      });

      it('is erased with the customer\'s account', async () => {
        const leaving = await customer('Leaving Lena');
        const address = await addressFor(leaving, { pincode: '500032', area: 'Gachibowli', ...km(11) });
        await register(leaving.auth, address.id).expect(200);
        expect(await prisma.areaInterest.count({ where: { userId: leaving.id } })).toBe(1);
        await http.delete('/v1/me').set(leaving.auth).expect(204);
        expect(await prisma.areaInterest.count({ where: { userId: leaving.id } })).toBe(0);
        const list = await overview({ pageSize: 100, status: 'ALL' }).expect(200);
        expect(list.body.items.some((i: { customerId: string }) => i.customerId === leaving.id)).toBe(false);
        // The account-deletion section counts erased accounts: leave no extra one behind.
        await prisma.user.delete({ where: { id: leaving.id } });
      });

      afterAll(async () => {
        await prisma.areaInterest.deleteMany({});
        await setArea({ serviceCenterLatitude: null, serviceCenterLongitude: null, serviceRadiusKm: null, servicePincodes: [] });
      });
    });

    describe('pickup capacity', () => {
      // Each test uses its own windows, far enough ahead not to meet the orders of the sections above.
      const win = (days: number, slot = 'MORNING') => ({ pickupDate: addDays(tomorrow, days), pickupSlot: slot });
      let who: Awaited<ReturnType<typeof customer>>;
      let home: { id: string };
      const used = (w: { pickupDate: string; pickupSlot: string }) =>
        prisma.order.count({ where: { pickupDate: new Date(`${w.pickupDate}T00:00:00.000Z`), pickupSlot: w.pickupSlot as never, status: { in: ['PENDING', 'PICKUP_ASSIGNED'] } } });
      const book = (w: { pickupDate: string; pickupSlot: string }, extra: object = {}, auth = who.auth, addressId = home.id) =>
        http.post('/v1/orders').set(auth).send(draft(addressId, w, extra));
      const phoneOrder = (w: { pickupDate: string; pickupSlot: string }, extra: object = {}) =>
        http.post('/v1/admin/orders').set(admin).send({ customerId: who.id, ...draft(home.id, w, extra) });
      const slots = async () => (await http.get('/v1/schedule/pickup-slots').query({ days: 31 }).expect(200)).body as { date: string; slot: string; available: boolean; reason: string | null }[];
      const slotOf = (all: Awaited<ReturnType<typeof slots>>, w: { pickupDate: string; pickupSlot: string }) => all.find((s) => s.date === w.pickupDate && s.slot === w.pickupSlot)!;

      beforeAll(async () => {
        who = await customer('Capacity Cara');
        home = await addressFor(who, { pincode: '500033', area: 'Jubilee Hills', ...km(4) });
        await setArea({ pickupCapacityPerSlot: 2 });
      });

      it('is a setting: 8 to start, empty for no cap, and never zero', async () => {
        expect((await prisma.$queryRaw<{ column_default: string }[]>`SELECT column_default FROM information_schema.columns WHERE table_name = 'business_settings' AND column_name = 'pickup_capacity_per_slot'`)[0].column_default).toBe('8');
        expect((await http.get('/v1/admin/settings').set(admin).expect(200)).body.pickupCapacityPerSlot).toBe(2);
        expect((await setArea({ pickupCapacityPerSlot: null })).body.pickupCapacityPerSlot).toBeNull();
        expect((await setArea({ pickupCapacityPerSlot: 5 })).body.pickupCapacityPerSlot).toBe(5);
        for (const bad of [0, -1, 1.5, '8', 1001]) await http.patch('/v1/admin/settings').set(superAdmin).send({ pickupCapacityPerSlot: bad }).expect(400);
        await http.patch('/v1/admin/settings').set(admin).send({ pickupCapacityPerSlot: 3 }).expect(403);
        await expect(prisma.businessSettings.update({ where: { id: 1 }, data: { pickupCapacityPerSlot: 0 } })).rejects.toThrow();
        await setArea({ pickupCapacityPerSlot: 2 });
      });

      it('counts a window\'s waiting orders, refuses the next booking with SLOT_FULL, and shows the window as FULL', async () => {
        const w = win(12);
        await book(w).expect(201);
        expect(slotOf(await slots(), w)).toMatchObject({ available: true, reason: null });
        await book(w).expect(201);

        const full = slotOf(await slots(), w);
        expect(full).toMatchObject({ available: false, reason: 'FULL' });
        // Other windows are untouched, including the same slot on other days and other slots on this day.
        const all = await slots();
        expect(slotOf(all, win(12, 'NOON'))).toMatchObject({ available: true, reason: null });
        expect(slotOf(all, win(13))).toMatchObject({ available: true, reason: null });

        const refused = await book(w).expect(409);
        expect(refused.body).toMatchObject({ code: 'SLOT_FULL', details: { date: w.pickupDate, slot: 'MORNING' } });
        expect(await used(w)).toBe(2);
        // The order number was not used up by the refusal.
        const a = await book(win(12, 'NOON')).expect(201);
        const b = await book(win(12, 'NOON')).expect(201);
        expect(Number(b.body.orderNumber.replace(/\D/g, ''))).toBe(Number(a.body.orderNumber.replace(/\D/g, '')) + 1);
      });

      it('keeps the old fields for old apps and gives new apps the reason', async () => {
        const all = await slots();
        for (const s of all) {
          expect(typeof s.available).toBe('boolean');
          expect([null, 'FULL']).toContain(s.reason);
          if (s.reason === 'FULL') expect(s.available).toBe(false);
        }
        // Closed windows are closed, not full; delivery windows never are.
        expect(all[0].reason).toBeNull();
        const delivery = (await http.get('/v1/schedule/delivery-slots').query({ pickupDate: addDays(tomorrow, 12), pickupSlot: 'MORNING', days: 7 }).expect(200)).body as { reason: string | null }[];
        expect(delivery.every((s) => s.reason === null)).toBe(true);
        // Anyone can look, signed in or not.
        await http.get('/v1/schedule/pickup-slots').expect(200);
      });

      it('frees a place when an order is cancelled or picked up, and counts one a partner has accepted', async () => {
        const w = win(14);
        const first = await book(w).expect(201);
        const second = await book(w).expect(201);
        await book(w).expect(409);

        await prisma.order.update({ where: { id: first.body.id }, data: { status: 'PICKUP_ASSIGNED' } });
        await book(w).expect(409);
        await prisma.order.update({ where: { id: first.body.id }, data: { status: 'CANCELLED' } });
        expect(slotOf(await slots(), w)).toMatchObject({ available: true, reason: null });
        const third = await book(w).expect(201);
        await book(w).expect(409);

        await prisma.order.update({ where: { id: second.body.id }, data: { status: 'PICKED_UP' } });
        expect(slotOf(await slots(), w).available).toBe(true);
        await book(w).expect(201);
        await book(w).expect(409);
        expect(third.body.status).toBe('PENDING');
      });

      it('has no limit when the setting is empty', async () => {
        await setArea({ pickupCapacityPerSlot: null });
        const w = win(15);
        for (let i = 0; i < 4; i++) await book(w).expect(201);
        expect(slotOf(await slots(), w)).toMatchObject({ available: true, reason: null });
        await setArea({ pickupCapacityPerSlot: 2 });
        // Over the new cap already: full, and the orders already booked stay.
        expect(slotOf(await slots(), w)).toMatchObject({ available: false, reason: 'FULL' });
        expect(await used(w)).toBe(4);
      });

      it('gives the last place to one of many bookings made at the same moment', async () => {
        await setArea({ pickupCapacityPerSlot: 3 });
        const w = win(16);
        await book(w).expect(201);
        await book(w).expect(201);
        const rivals = await Promise.all(Array.from({ length: 6 }, () => book(w)));
        const outcomes = rivals.map((r) => r.status).sort();
        expect(outcomes).toEqual([201, 409, 409, 409, 409, 409]);
        for (const r of rivals.filter((x) => x.status === 409)) expect(r.body.code).toBe('SLOT_FULL');
        expect(await used(w)).toBe(3);

        // Different windows do not wait for each other: one place each, all at once.
        await setArea({ pickupCapacityPerSlot: 1 });
        const apart = await Promise.all([win(17), win(17, 'NOON'), win(17, 'EVENING'), win(18)].map((x) => book(x)));
        expect(apart.map((r) => r.status)).toEqual([201, 201, 201, 201]);
        await setArea({ pickupCapacityPerSlot: 2 });
      });

      it('never goes over the cap when customer and phone bookings race, and each booking returns the full order', async () => {
        await setArea({ pickupCapacityPerSlot: 2 });
        const w = win(13, 'EVENING');
        const racers = await Promise.all([
          ...Array.from({ length: 5 }, () => book(w)),
          ...Array.from({ length: 3 }, () => phoneOrder(w)),
        ]);
        const won = racers.filter((r) => r.status === 201);
        expect(won).toHaveLength(2);
        for (const r of racers.filter((x) => x.status !== 201)) expect(r.body.code).toBe('SLOT_FULL');
        expect(await used(w)).toBe(2);
        // The order is read after the transaction commits, with everything the apps show on the confirmation screen.
        for (const r of won) {
          expect(r.body.items.length).toBeGreaterThan(0);
          expect(r.body).toMatchObject({ status: 'PENDING', pickupDate: w.pickupDate, pickupSlot: 'EVENING' });
          expect(r.body.orderNumber).toEqual(expect.any(String));
        }
      });

      it('treats a retry of the booking that took the last place as that booking, not as a second one', async () => {
        await setArea({ pickupCapacityPerSlot: 1 });
        const w = win(19);
        const key1 = { 'Idempotency-Key': 'capacity-last-place-1' };
        const both = await Promise.all([book(w).set(key1), book(w).set(key1)]);
        expect(both.map((r) => r.status)).toEqual([201, 201]);
        expect(both[0].body.id).toBe(both[1].body.id);
        expect(await used(w)).toBe(1);
        // Someone else asking for that place is refused.
        await book(w).expect(409);
        // A retry later, after the window filled, still returns the order.
        expect((await book(w).set(key1).expect(201)).headers['idempotent-replayed']).toBe('true');
        await setArea({ pickupCapacityPerSlot: 2 });
      });

      describe('rescheduling', () => {
        const move = (id: string, to: { pickupDate: string; pickupSlot: string }, auth = who.auth) =>
          http.post(`/v1/orders/${id}/reschedule`).set(auth).send({ ...to, deliveryDate: addDays(to.pickupDate, 2), deliverySlot: 'NOON' });
        const mine = async (id: string) => (await http.get(`/v1/orders/${id}`).set(who.auth).expect(200)).body;

        it('refuses a move into a full window with SLOT_FULL, changing and counting nothing', async () => {
          const full = win(21);
          await book(full).expect(201);
          await book(full).expect(201);
          const order = (await book(win(22)).expect(201)).body;

          const refused = await move(order.id, full).expect(409);
          expect(refused.body).toMatchObject({ code: 'SLOT_FULL', details: { date: full.pickupDate, slot: 'MORNING' } });
          expect(await mine(order.id)).toMatchObject({ pickupDate: win(22).pickupDate, rescheduleCount: 0, reschedulesRemaining: 2, status: 'PENDING' });
          expect(await used(full)).toBe(2);
          expect(await prisma.auditLog.count({ where: { action: 'order.rescheduled', entityId: order.id } })).toBe(0);

          // The moment a place opens, the same move works.
          await prisma.order.updateMany({ where: { pickupDate: new Date(`${full.pickupDate}T00:00:00.000Z`), pickupSlot: 'MORNING', customerId: who.id }, data: { status: 'CANCELLED' } });
          await move(order.id, full).expect(200);
          expect(await mine(order.id)).toMatchObject({ pickupDate: full.pickupDate, rescheduleCount: 1 });
        });

        it('does not count the order against itself: keeping the pickup window and moving only the delivery works in a full window', async () => {
          const w = win(23);
          const one = (await book(w).expect(201)).body;
          await book(w).expect(201);
          expect(slotOf(await slots(), w).reason).toBe('FULL');
          const res = await http
            .post(`/v1/orders/${one.id}/reschedule`)
            .set(who.auth)
            .send({ pickupDate: w.pickupDate, pickupSlot: 'MORNING', deliveryDate: addDays(w.pickupDate, 3), deliverySlot: 'EVENING' })
            .expect(200);
          expect(res.body).toMatchObject({ pickupDate: w.pickupDate, deliveryDate: addDays(w.pickupDate, 3), rescheduleCount: 1 });
          expect(await used(w)).toBe(2);
        });

        it('lets a partner-accepted order move into a window with room, releasing its old place', async () => {
          const from = win(24);
          const to = win(25);
          const order = (await book(from).expect(201)).body;
          await book(from).expect(201);
          await prisma.order.update({ where: { id: order.id }, data: { status: 'PICKUP_ASSIGNED' } });
          await move(order.id, to).expect(200);
          expect(await used(from)).toBe(1);
          expect(await used(to)).toBe(1);
          // The place it left is free for someone else.
          await book(from).expect(201);
          await book(from).expect(409);
        });

        it('gives the last place to one of two moves made at the same moment', async () => {
          await setArea({ pickupCapacityPerSlot: 3 });
          const target = win(26);
          await book(target).expect(201);
          await book(target).expect(201);
          const x = (await book(win(27)).expect(201)).body;
          const y = (await book(win(28)).expect(201)).body;
          const results = await Promise.all([move(x.id, target), move(y.id, target)]);
          expect(results.map((r) => r.status).sort()).toEqual([200, 409]);
          expect(results.find((r) => r.status === 409)!.body.code).toBe('SLOT_FULL');
          expect(await used(target)).toBe(3);
          // The one that lost kept its place and its change.
          const loser = results[0].status === 409 ? x : y;
          expect(await mine(loser.id)).toMatchObject({ rescheduleCount: 0 });
          await setArea({ pickupCapacityPerSlot: 2 });
        });

        it('lets a move and a booking compete fairly for the last place', async () => {
          await setArea({ pickupCapacityPerSlot: 2 });
          const target = win(29);
          await book(target).expect(201);
          const mover = (await book(win(20)).expect(201)).body;
          const [moved, booked] = await Promise.all([move(mover.id, target), book(target)]);
          // One got the place; the other was told SLOT_FULL.
          expect([moved.status === 200, booked.status === 201].filter(Boolean)).toHaveLength(1);
          expect([moved.status, booked.status].filter((code) => code === 409)).toHaveLength(1);
          expect(await used(target)).toBe(2);
        });
      });

      describe('staff overrides', () => {
        let full: { pickupDate: string; pickupSlot: string };
        beforeAll(async () => {
          full = win(8, 'EVENING');
          await setArea({ pickupCapacityPerSlot: 2 });
          await book(full).expect(201);
          await book(full).expect(201);
        });

        it('refuses a phone order into a full window until staff type a reason, then stores it on the order and in the audit log', async () => {
          expect((await phoneOrder(full).expect(409)).body.code).toBe('SLOT_FULL');
          await phoneOrder(full, { capacityOverrideReason: 'abc' }).expect(400);
          await phoneOrder(full, { capacityOverrideReason: '      ' }).expect(400);
          expect(await used(full)).toBe(2);

          const res = await phoneOrder(full, { capacityOverrideReason: '  Customer is away on the other days  ' }).expect(201);
          expect(res.body.capacityOverrideReason).toBe('Customer is away on the other days');
          expect((await orderRow(res.body.id)).capacityOverrideReason).toBe('Customer is away on the other days');
          expect((await orderRow(res.body.id)).areaOverrideReason).toBeNull();
          const log = await auditOf('order.placed_for_customer', res.body.id);
          expect(log.data).toMatchObject({ capacityOverrideReason: 'Customer is away on the other days' });
          expect(log.data).not.toHaveProperty('outsideAreaReason');
          expect(await used(full)).toBe(3);
          // It is over the cap now: still full for everyone else.
          expect(slotOf(await slots(), full)).toMatchObject({ available: false, reason: 'FULL' });
          expect((await book(full).expect(409)).body.code).toBe('SLOT_FULL');
        });

        it('keeps no reason when the window has room, and a customer cannot send one', async () => {
          const room = win(9, 'EVENING');
          const res = await phoneOrder(room, { capacityOverrideReason: 'Not needed here at all' }).expect(201);
          expect(res.body.capacityOverrideReason).toBeNull();
          expect((await orderRow(res.body.id)).capacityOverrideReason).toBeNull();
          await book(full, { capacityOverrideReason: 'Please let me in' }).expect(400);
          expect(await used(full)).toBe(3);
        });

        it('can use both overrides on one order', async () => {
          await setArea({ ...HUB, servicePincodes: LISTED });
          const farAddress = await addressFor(who, { pincode: '500033', area: 'Gachibowli', ...km(11) });
          const res = await http
            .post('/v1/admin/orders')
            .set(admin)
            .send({ customerId: who.id, ...draft(farAddress.id, full), outsideAreaReason: 'Regular customer there', capacityOverrideReason: 'Customer is away on other days' })
            .expect(201);
          expect(res.body).toMatchObject({ areaOverrideReason: 'Regular customer there', capacityOverrideReason: 'Customer is away on other days' });
          const log = await auditOf('order.placed_for_customer', res.body.id);
          expect(log.data).toMatchObject({ outsideAreaReason: 'Regular customer there', capacityOverrideReason: 'Customer is away on other days' });
          await setArea({ serviceCenterLatitude: null, serviceCenterLongitude: null, serviceRadiusKm: null, servicePincodes: [] });
        });

        it('replays a committed phone order without asking for the reason again', async () => {
          const room = win(10, 'MORNING');
          await book(room).expect(201);
          await book(room).expect(201);
          const send = () => phoneOrder(room, { capacityOverrideReason: 'Customer is away on other days' }).set('Idempotency-Key', 'staff-capacity-override-1');
          const first = await send().expect(201);
          const replay = await send().expect(201);
          expect(replay.body.id).toBe(first.body.id);
          expect(replay.headers['idempotent-replayed']).toBe('true');
          expect(await used(room)).toBe(3);
        });
      });
    });
  });

  describe('image uploads', () => {
    it('stores a cleaned, resized WebP and serves it to other origins', async () => {
      const png = await sharp({ create: { width: 2400, height: 1200, channels: 3, background: '#0f3057' } }).png().toBuffer();
      const res = await http
        .post('/v1/admin/uploads/images')
        .set(bearer(PHONES.admin))
        .field('purpose', 'banner')
        .attach('file', png, { filename: 'offer.png', contentType: 'image/png' })
        .expect(201);
      expect(res.body).toMatchObject({ width: 1600, height: 800 });
      expect(res.body.url).toMatch(/^http:\/\/localhost:4999\/uploads\/banner\/\d{4}\/\d{2}\/[0-9a-f-]+\.webp$/);

      const path = new URL(res.body.url).pathname;
      const file = await http.get(path).expect(200);
      expect(file.headers['content-type']).toBe('image/webp');
      expect(file.headers['cross-origin-resource-policy']).toBe('cross-origin');

      // The uploaded URL is accepted where image links go.
      await http.post('/v1/admin/banners').set(bearer(PHONES.admin)).send({ imageUrl: res.body.url }).expect(201);
      await http.post('/v1/admin/banners').set(bearer(PHONES.admin)).send({ imageUrl: 'http://example.com/x.png' }).expect(400);
    });

    it('rejects non-images and non-admins', async () => {
      const fake = await http
        .post('/v1/admin/uploads/images')
        .set(bearer(PHONES.admin))
        .field('purpose', 'catalog')
        .attach('file', Buffer.from('not really an image'), { filename: 'shirt.png', contentType: 'image/png' })
        .expect(400);
      expect(fake.body.code).toBe('INVALID_IMAGE');
      await http.post('/v1/admin/uploads/images').set(bearer(PHONES.admin)).field('purpose', 'catalog').expect(400);
      await http.post('/v1/admin/uploads/images').set(bearer(PHONES.admin)).field('purpose', 'avatar').attach('file', Buffer.from('x'), 'a.png').expect(400);
      await http.post('/v1/admin/uploads/images').set(bearer(PHONES.customer)).field('purpose', 'catalog').expect(403);
    });
  });

  describe('account deletion', () => {
    it('blocks deletion while orders are in progress', async () => {
      const res = await http.delete('/v1/me').set(bearer(PHONES.customer)).expect(409);
      expect(res.body.code).toBe('ACTIVE_ORDERS');
    });

    it('erases personal data and frees the phone number', async () => {
      await session(PHONES.leaver, 'CUSTOMER').expect(200);
      await http.patch('/v1/me').set(bearer(PHONES.leaver)).send({ name: 'Temp', email: 'temp@example.com' }).expect(200);
      await http.delete('/v1/me').set(bearer(PHONES.leaver)).expect(204);
      await http.get('/v1/me').set(bearer(PHONES.leaver)).expect(401);
      const again = await session(PHONES.leaver, 'CUSTOMER').expect(200);
      expect(again.body).toMatchObject({ name: null, email: null });
      const erased = await prisma.user.count({ where: { deletedAt: { not: null }, name: null, phone: { startsWith: 'deleted:' } } });
      expect(erased).toBe(1);
    });

    it('scrubs the contact and door details from past orders and addresses, and deletes the customer\'s photos', async () => {
      const user = await prisma.user.create({
        data: { firebaseUid: 'dev-919000000007', phone: '+919000000007', name: 'Leaving Customer', email: 'leaving@example.com', role: 'CUSTOMER' },
      });
      const address = await prisma.address.create({
        data: {
          userId: user.id, label: "Amma's house", houseNo: 'Flat 4B', building: 'Lotus Residency', street: 'Road No. 12', area: 'Banjara Hills',
          landmark: 'Opposite the park', city: 'Hyderabad', state: 'Telangana', pincode: '500034', latitude: 17.41, longitude: 78.44,
        },
      });
      const snapshot = {
        label: "Amma's house", formatted: 'Flat 4B, Lotus Residency, Road No. 12, Banjara Hills, Hyderabad 500034', houseNo: 'Flat 4B',
        building: 'Lotus Residency', street: 'Road No. 12', area: 'Banjara Hills', landmark: 'Opposite the park', city: 'Hyderabad',
        state: 'Telangana', pincode: '500034', latitude: 17.41, longitude: 78.44, contactName: 'Leaving Customer', contactPhone: '+919000000007',
      };
      const order = await prisma.order.create({
        data: {
          orderNumber: `TSDEL${Date.now() % 100000}`, customerId: user.id, status: 'DELIVERED', pickupDate: toDbDate(tomorrow), pickupSlot: 'MORNING',
          deliveryDate: toDbDate(dayAfter), deliverySlot: 'EVENING', pickupAddressId: address.id, pickupAddress: snapshot, deliveryAddress: snapshot,
          pickupLatitude: 17.41, pickupLongitude: 78.44, deliveryLatitude: 17.41, deliveryLongitude: 78.44, instructions: 'Gate code 4410, call Amma',
          subtotalPaise: 3000, totalPaise: 3000, paymentMethod: 'COD',
        },
      });
      const keys = [`care/${user.id}/${randomUUID()}.webp`, `issues/${user.id}/${randomUUID()}.webp`, `intake/${randomUUID()}.webp`, `delivery/${randomUUID()}.webp`];
      for (const key of keys) {
        mkdirSync(dirname(join(uploadDir, key)), { recursive: true });
        writeFileSync(join(uploadDir, key), 'img');
      }
      await prisma.orderCarePhoto.create({ data: { userId: user.id, orderId: order.id, key: keys[0] } });
      await prisma.issuePhoto.create({ data: { userId: user.id, key: keys[1] } });
      await prisma.orderIntakePhoto.create({ data: { orderId: order.id, uploadedById: driver1Id, key: keys[2] } });
      await prisma.orderDeliveryPhoto.create({ data: { orderId: order.id, uploadedById: driver1Id, key: keys[3] } });
      const issue = await prisma.orderIssue.create({
        data: { orderId: order.id, customerId: user.id, category: 'DAMAGED', description: 'Torn sleeve', photoUrls: [`http://localhost:4999/uploads/${keys[1]}`] },
      });
      // Someone else's photo stays.
      const otherKey = `intake/${randomUUID()}.webp`;
      writeFileSync(join(uploadDir, otherKey), 'img');

      await http.delete(`/v1/admin/customers/${user.id}`).set(bearer(PHONES.admin)).expect(204);

      const kept = await prisma.order.findUniqueOrThrow({ where: { id: order.id } });
      const erased = {
        label: 'Other', formatted: 'Banjara Hills, Hyderabad', houseNo: '', building: null, street: '', area: 'Banjara Hills', landmark: null,
        city: 'Hyderabad', state: 'Telangana', pincode: '500034', latitude: null, longitude: null, contactName: 'Deleted customer', contactPhone: '',
      };
      expect(kept).toMatchObject({
        pickupAddress: erased, deliveryAddress: erased, pickupLatitude: null, pickupLongitude: null, deliveryLatitude: null, deliveryLongitude: null,
        instructions: null, totalPaise: 3000, status: 'DELIVERED',
      });
      expect(JSON.stringify(kept)).not.toMatch(/Flat 4B|Lotus|Road No|Opposite|Amma|Leaving|9000000007/);
      expect(await prisma.address.findUniqueOrThrow({ where: { id: address.id } })).toMatchObject({
        houseNo: '', building: null, street: '', landmark: null, latitude: null, longitude: null, area: 'Banjara Hills', pincode: '500034',
        isPrimary: false, deletedAt: expect.any(Date),
      });
      expect(await prisma.orderCarePhoto.count({ where: { key: keys[0] } })).toBe(0);
      expect(await prisma.issuePhoto.count({ where: { key: keys[1] } })).toBe(0);
      expect(await prisma.orderIntakePhoto.count({ where: { key: keys[2] } })).toBe(0);
      expect(await prisma.orderDeliveryPhoto.count({ where: { key: keys[3] } })).toBe(0);
      expect((await prisma.orderIssue.findUniqueOrThrow({ where: { id: issue.id } })).photoUrls).toEqual([]);
      for (const key of keys) expect(existsSync(join(uploadDir, key))).toBe(false);
      expect(existsSync(join(uploadDir, otherKey))).toBe(true);
      // Staff still see the order for the books, with the area only.
      const seen = await http.get(`/v1/admin/orders/${order.id}`).set(bearer(PHONES.admin)).expect(200);
      expect(seen.body).toMatchObject({ pickupAddress: { contactName: 'Deleted customer', pincode: '500034' }, carePhotoUrls: [], totalPaise: 3000 });
    });

    describe('on a customer\'s request (website: delete-account)', () => {
      it('lets an administrator delete a customer who cannot open the app, and records who did it', async () => {
        // Created by staff, as for a phone order: the session endpoint is rate limited and this suite has used its share.
        const me = await http
          .post('/v1/admin/customers')
          .set(bearer(PHONES.admin))
          .send({ phone: PHONES.asked, name: 'Requested', email: 'asked@example.com' })
          .expect(201);

        await http.delete(`/v1/admin/customers/${me.body.id}`).set(bearer(PHONES.admin)).expect(204);
        const gone = await prisma.user.findUniqueOrThrow({ where: { id: me.body.id } });
        expect(gone).toMatchObject({ name: null, email: null, isActive: false });
        expect(gone.phone).toBe(`deleted:${me.body.id}`);
        const log = await prisma.auditLog.findFirstOrThrow({ where: { action: 'account.deleted', entityId: me.body.id } });
        const admin = await prisma.user.findFirstOrThrow({ where: { phone: '+919000000001' } });
        expect(log.actorId).toBe(admin.id);

        // Already gone: not found, not a second deletion.
        await http.delete(`/v1/admin/customers/${me.body.id}`).set(bearer(PHONES.admin)).expect(404);
      });

      it('refuses while the customer has orders in progress, and to anyone but staff', async () => {
        const me = await http.get('/v1/me').set(bearer(PHONES.customer)).expect(200);
        const res = await http.delete(`/v1/admin/customers/${me.body.id}`).set(bearer(PHONES.admin)).expect(409);
        expect(res.body.code).toBe('ACTIVE_ORDERS');
        await http.delete(`/v1/admin/customers/${me.body.id}`).set(bearer(PHONES.customer)).expect(403);
        await http.delete(`/v1/admin/customers/${me.body.id}`).expect(401);
      });
    });
  });

  describe("changing a customer's sign-in number", () => {
    it('is for a super admin only, is audited, and a clash does not reveal column names', async () => {
      const created = await http.post('/v1/admin/customers').set(bearer(PHONES.admin)).send({ phone: '9000000008', name: 'Moving Number' }).expect(201);
      const path = `/v1/admin/customers/${created.body.id}`;

      const denied = await http.patch(path).set(bearer(PHONES.admin)).send({ phone: '9000000009' }).expect(403);
      expect(denied.body.code).toBe('SUPER_ADMIN_ONLY');
      expect((await prisma.user.findUniqueOrThrow({ where: { id: created.body.id } })).phone).toBe('+919000000008');
      // Other edits, and sending the same number back, are still fine for an admin.
      await http.patch(path).set(bearer(PHONES.admin)).send({ name: 'Moving Number S', phone: '9000000008' }).expect(200);

      const moved = await http.patch(path).set(bearer(PHONES.superAdmin)).send({ phone: '9000000009' }).expect(200);
      expect(moved.body.phone).toBe('+919000000009');
      const audited = () => prisma.auditLog.findFirst({ where: { action: 'customer.phone_changed', entityId: created.body.id } });
      await waitFor(async () => (await audited()) !== null);
      expect((await audited())!.data).toEqual({ from: '+919000000008', to: '+919000000009' });

      const clash = await http.patch(path).set(bearer(PHONES.superAdmin)).send({ phone: PHONES.otherCustomer }).expect(409);
      expect(clash.body).toEqual({ statusCode: 409, code: 'ALREADY_EXISTS', message: 'A record with these details already exists' });
    });
  });

  describe('undelivered alerts', () => {
    type Delivery = Awaited<ReturnType<typeof prisma.pushDelivery.findMany>>[number];
    const DAY_MS = 24 * 60 * 60 * 1000;
    const sarees = () => [{ catalogItemId: sareeId, quantity: 1 }];
    const base = '/v1/admin/notification-deliveries';
    const list = (phone: string, query: Record<string, string | number> = {}) => http.get(base).set(bearer(phone)).query({ pageSize: 100, ...query });
    const retry = (id: string, phone = PHONES.admin) => http.post(`${base}/${id}/retry`).set(bearer(phone));
    const followedUp = (id: string, phone = PHONES.admin) => http.post(`${base}/${id}/handled`).set(bearer(phone));
    const userIdOf = async (phone: string) => (await prisma.user.findFirstOrThrow({ where: { phone: `+91${phone}` } })).id;
    const dashboardCount = async () => (await dashboard().set(bearer(PHONES.admin)).expect(200)).body.undeliveredAlerts as number;
    const ids = (res: { body: { items: { id: string }[] } }) => res.body.items.map((i) => i.id);
    const fresh = async (userId: string, extra: Record<string, unknown> = {}) =>
      prisma.pushDelivery.create({
        data: { userId, app: 'CUSTOMER', type: 'order_status', title: 'Out for delivery', status: 'FAILED', deviceCount: 1, failedCount: 1, errorCode: 'unknown', ...extra },
      });

    let customerId: string;
    let opsId: string;
    let ownerId: string;
    let orderA: { id: string; orderNumber: string };
    let orderB: { id: string; orderNumber: string };
    let orderC: { id: string; orderNumber: string };
    /** Who got which alert, per order: the customer's "order placed" and the two admins' "new order". */
    const rows: Record<'a' | 'b' | 'c', { customer?: Delivery; ops?: Delivery; owner?: Delivery }> = { a: {}, b: {}, c: {} };

    /** Places an order and waits for its three alerts to be written down (one customer, two admins). */
    async function placeAndRecord(order: 'a' | 'b' | 'c') {
      const placed = await placeAndDispatch(sarees());
      await waitFor(async () => (await prisma.pushDelivery.count({ where: { orderId: placed.id } })) >= 3);
      const all = await prisma.pushDelivery.findMany({ where: { orderId: placed.id } });
      rows[order] = {
        customer: all.find((d) => d.userId === customerId),
        ops: all.find((d) => d.userId === opsId),
        owner: all.find((d) => d.userId === ownerId),
      };
      return placed as { id: string; orderNumber: string };
    }

    beforeAll(async () => {
      [customerId, opsId, ownerId] = await Promise.all([userIdOf(PHONES.customer), userIdOf(PHONES.admin), userIdOf(PHONES.superAdmin)]);
    });

    afterAll(() => {
      firebase.messaging = null;
      fcm.reset();
    });

    it('records nothing while push is not set up, so local development shows no false failures', async () => {
      const order = await placeAndDispatch(sarees());
      await waitFor(async () => (await prisma.notification.count({ where: { type: 'new_order', data: { path: ['orderId'], equals: order.id } } })) === 2);
      await new Promise((r) => setTimeout(r, 150));
      expect(await prisma.pushDelivery.count()).toBe(0);
      expect(fcm.sent).toHaveLength(0);
      expect(await dashboardCount()).toBe(0);
    });

    it('records a delivery per person: sent, partly sent and no device', async () => {
      firebase.messaging = fcm;
      await prisma.device.create({ data: { userId: customerId, fcmToken: 'tok-customer-1', platform: 'ANDROID', app: 'CUSTOMER' } });
      await prisma.device.createMany({
        data: [
          { userId: opsId, fcmToken: 'tok-ops-good', platform: 'ANDROID', app: 'ADMIN' },
          { userId: opsId, fcmToken: 'tok-ops-bad', platform: 'IOS', app: 'ADMIN' },
          // A phone registered for another app does not count as a device for admin alerts.
          { userId: ownerId, fcmToken: 'tok-owner-customer-app', platform: 'ANDROID', app: 'CUSTOMER' },
        ],
      });
      fcm.refusals.set('tok-ops-bad', 'messaging/internal-error');

      orderA = await placeAndRecord('a');
      const { customer, ops, owner } = rows.a;
      expect(customer).toMatchObject({ status: 'SENT', app: 'CUSTOMER', type: 'order_placed', title: 'Order placed', deviceCount: 1, failedCount: 0, errorCode: null, handledAt: null, orderId: orderA.id });
      expect(ops).toMatchObject({ status: 'PARTIAL', app: 'ADMIN', type: 'new_order', deviceCount: 2, failedCount: 1, errorCode: 'messaging/internal-error' });
      expect(owner).toMatchObject({ status: 'NO_DEVICE', app: 'ADMIN', deviceCount: 0, failedCount: 0, errorCode: null });

      // Each delivery points at the inbox row it was for.
      const inbox = await prisma.notification.findUniqueOrThrow({ where: { id: customer!.notificationId! } });
      expect(inbox).toMatchObject({ userId: customerId, type: 'order_placed', title: 'Order placed' });

      // Sending itself is unchanged: customers get their own alert, admins get theirs on both phones, only on the right app.
      const toCustomer = fcm.sent.find((s) => s.tokens.includes('tok-customer-1'));
      expect(toCustomer).toMatchObject({ tokens: ['tok-customer-1'], title: 'Order placed', data: { type: 'order_placed', orderId: orderA.id } });
      const toAdmins = fcm.sent.find((s) => s.tokens.includes('tok-ops-good'));
      expect(toAdmins?.tokens.sort()).toEqual(['tok-ops-bad', 'tok-ops-good']);
      expect(fcm.sent.some((s) => s.tokens.includes('tok-owner-customer-app'))).toBe(false);
      // A device that refused for a passing reason is kept; offers to partners are never recorded.
      expect(await prisma.device.count({ where: { fcmToken: 'tok-ops-bad' } })).toBe(1);
      expect(await prisma.pushDelivery.count({ where: { app: 'PARTNER' } })).toBe(0);
    });

    it('records a failure when every phone refuses, and still removes phones Firebase says are gone', async () => {
      fcm.refusals.set('tok-customer-1', 'messaging/registration-token-not-registered');
      orderB = await placeAndRecord('b');
      expect(rows.b.customer).toMatchObject({ status: 'FAILED', deviceCount: 1, failedCount: 1, errorCode: 'messaging/registration-token-not-registered' });
      expect(rows.b.ops?.status).toBe('PARTIAL');
      expect(rows.b.owner?.status).toBe('NO_DEVICE');
      expect(await prisma.device.count({ where: { fcmToken: 'tok-customer-1' } })).toBe(0);
    });

    it('records a failure when the whole send call fails, and keeps the phone', async () => {
      await prisma.device.create({ data: { userId: customerId, fcmToken: 'tok-customer-2', platform: 'ANDROID', app: 'CUSTOMER' } });
      fcm.throwNext('messaging/server-unavailable');
      orderC = await placeAndRecord('c');
      expect(rows.c.customer).toMatchObject({ status: 'FAILED', deviceCount: 1, failedCount: 1, errorCode: 'messaging/server-unavailable' });
      expect(await prisma.device.count({ where: { fcmToken: 'tok-customer-2' } })).toBe(1);
      // The inbox row is there whatever happened to the push.
      expect(await prisma.notification.count({ where: { id: rows.c.customer!.notificationId! } })).toBe(1);
    });

    it('lists only alerts that did not fully arrive, with who, what, why and which order', async () => {
      const res = await list(PHONES.admin).expect(200);
      const open = ids(res);
      expect(open).toEqual(expect.arrayContaining([rows.a.ops!.id, rows.a.owner!.id, rows.b.customer!.id, rows.b.ops!.id, rows.b.owner!.id, rows.c.customer!.id]));
      expect(open).not.toContain(rows.a.customer!.id);
      expect(res.body.items.every((i: { status: string }) => i.status !== 'SENT')).toBe(true);
      const times = res.body.items.map((i: { createdAt: string }) => Date.parse(i.createdAt));
      expect(times).toEqual([...times].sort((x, y) => y - x));

      const failed = res.body.items.find((i: { id: string }) => i.id === rows.b.customer!.id);
      expect(failed).toMatchObject({
        status: 'FAILED',
        app: 'CUSTOMER',
        type: 'order_placed',
        title: 'Order placed',
        deviceCount: 1,
        failedCount: 1,
        errorCode: 'messaging/registration-token-not-registered',
        reason: 'Their phone no longer accepts alerts (app removed or notifications turned off)',
        recipient: { id: customerId, name: 'Priya', phone: '+919333333333' },
        orderId: orderB.id,
        orderNumber: orderB.orderNumber,
        handledAt: null,
        handledByName: null,
        canRetry: true,
        retryBlockedReason: null,
      });
      const none = res.body.items.find((i: { id: string }) => i.id === rows.b.owner!.id);
      expect(none).toMatchObject({ status: 'NO_DEVICE', reason: 'Has not allowed notifications on the app yet', recipient: { id: ownerId, name: 'Owner' } });
      const thrown = res.body.items.find((i: { id: string }) => i.id === rows.c.customer!.id);
      expect(thrown.reason).toMatch(/briefly unavailable/);
    });

    it('filters by outcome, app, order number and date, and pages', async () => {
      const noDevice = await list(PHONES.admin, { status: 'NO_DEVICE' }).expect(200);
      expect(noDevice.body.items.every((i: { status: string }) => i.status === 'NO_DEVICE')).toBe(true);
      expect(ids(noDevice)).toContain(rows.a.owner!.id);
      expect(ids(noDevice)).not.toContain(rows.b.customer!.id);

      const sent = await list(PHONES.admin, { status: 'SENT' }).expect(200);
      expect(ids(sent)).toContain(rows.a.customer!.id);
      expect(sent.body.items.every((i: { status: string }) => i.status === 'SENT')).toBe(true);

      const customerApp = await list(PHONES.admin, { app: 'CUSTOMER' }).expect(200);
      expect(customerApp.body.items.every((i: { app: string }) => i.app === 'CUSTOMER')).toBe(true);
      expect(ids(customerApp)).toEqual(expect.arrayContaining([rows.b.customer!.id, rows.c.customer!.id]));
      expect(ids(customerApp)).not.toContain(rows.b.ops!.id);

      const byOrder = await list(PHONES.admin, { orderNumber: ` ${orderB.orderNumber.toLowerCase()} ` }).expect(200);
      expect(ids(byOrder).sort()).toEqual([rows.b.customer!.id, rows.b.ops!.id, rows.b.owner!.id].sort());

      const today = istDate(new Date());
      expect((await list(PHONES.admin, { from: addDays(today, 1) }).expect(200)).body.total).toBe(0);
      expect((await list(PHONES.admin, { to: addDays(today, -1) }).expect(200)).body.total).toBe(0);
      expect(ids(await list(PHONES.admin, { from: today, to: today }).expect(200))).toContain(rows.b.customer!.id);

      const all = await list(PHONES.admin).expect(200);
      const page2 = await list(PHONES.admin, { pageSize: 2, page: 2 }).expect(200);
      expect(page2.body).toMatchObject({ page: 2, pageSize: 2, total: all.body.total });
      expect(ids(page2)).toEqual(ids(all).slice(2, 4));

      await list(PHONES.admin, { status: 'BOGUS' }).expect(400);
      await list(PHONES.admin, { from: 'yesterday' }).expect(400);
    });

    it('retries an alert, records it as a new delivery and marks the old one followed up', async () => {
      const before = fcm.sent.length;
      const res = await retry(rows.b.customer!.id).expect(200);
      expect(res.body).toMatchObject({ status: 'SENT', reason: 'Delivered', orderNumber: orderB.orderNumber, recipient: { id: customerId }, canRetry: false, handledAt: null });
      expect(res.body.id).not.toBe(rows.b.customer!.id);
      // The same alert goes to the phone they have now.
      expect(fcm.sent).toHaveLength(before + 1);
      expect(fcm.sent.at(-1)).toMatchObject({
        tokens: ['tok-customer-2'],
        title: 'Order placed',
        data: { type: 'order_placed', orderId: orderB.id, orderNumber: orderB.orderNumber },
      });
      const original = await prisma.pushDelivery.findUniqueOrThrow({ where: { id: rows.b.customer!.id } });
      expect(original).toMatchObject({ status: 'FAILED', handledById: opsId });
      expect(original.handledAt).not.toBeNull();
      const retried = await prisma.pushDelivery.findUniqueOrThrow({ where: { id: res.body.id } });
      expect(retried.notificationId).toBe(original.notificationId);

      expect(ids(await list(PHONES.admin).expect(200))).not.toContain(rows.b.customer!.id);
      await waitFor(async () => (await prisma.auditLog.count({ where: { action: 'notification_delivery.retried', entityId: rows.b.customer!.id, actorId: opsId } })) === 1);

      // Already delivered: neither the old attempt nor the new one can be sent again, and nothing more goes out.
      expect((await retry(rows.b.customer!.id).expect(409)).body.code).toBe('ALREADY_DELIVERED');
      expect((await retry(res.body.id).expect(409)).body.code).toBe('ALREADY_DELIVERED');
      expect((await retry(rows.a.customer!.id).expect(409)).body.code).toBe('ALREADY_DELIVERED');
      expect(fcm.sent).toHaveLength(before + 1);
    });

    it('keeps one open row per alert when a retry fails again, and stops after a few tries', async () => {
      let latest = rows.a.ops!.id;
      for (let i = 0; i < 3; i += 1) {
        const res = await retry(latest).expect(200);
        expect(res.body).toMatchObject({ status: 'PARTIAL', failedCount: 1, errorCode: 'messaging/internal-error', canRetry: i < 2 });
        latest = res.body.id;
      }
      const last = await list(PHONES.admin, { orderNumber: orderA.orderNumber }).expect(200);
      const opsRows = last.body.items.filter((i: { recipient: { id: string } }) => i.recipient.id === opsId);
      expect(opsRows.map((i: { id: string }) => i.id)).toEqual([latest]);
      expect(opsRows[0].retryBlockedReason).toMatch(/most times allowed/);

      const everything = await list(PHONES.admin, { orderNumber: orderA.orderNumber, followUp: 'ALL' }).expect(200);
      expect(everything.body.items.filter((i: { recipient: { id: string } }) => i.recipient.id === opsId)).toHaveLength(4);
      const done = await list(PHONES.admin, { orderNumber: orderA.orderNumber, followUp: 'DONE' }).expect(200);
      expect(ids(done)).toContain(rows.a.ops!.id);
      expect(done.body.items.find((i: { id: string }) => i.id === rows.a.ops!.id)?.handledByName).toBe('Ops');

      expect((await retry(latest).expect(409)).body.code).toBe('RETRY_LIMIT');
      expect((await retry(rows.a.ops!.id).expect(409)).body.code).toBe('ALREADY_RETRIED');
    });

    it('sends only once when the button is pressed twice at the same moment', async () => {
      const sentTo = () => fcm.sent.filter((s) => s.tokens.includes('tok-customer-2') && s.data?.orderId === orderC.id).length;
      expect(sentTo()).toBe(0);
      const results = await Promise.all([retry(rows.c.customer!.id), retry(rows.c.customer!.id)]);
      expect(results.map((r) => r.status).sort()).toEqual([200, 409]);
      expect(results.find((r) => r.status === 409)!.body.code).toMatch(/^(RETRY_IN_PROGRESS|ALREADY_RETRIED)$/);
      expect(sentTo()).toBe(1);
      expect(await prisma.pushDelivery.count({ where: { notificationId: rows.c.customer!.notificationId } })).toBe(2);
    });

    it('refuses to retry when the notification is gone or push is not set up, and retries a person who has since allowed alerts', async () => {
      // The notification was deleted: nothing to resend, and the list says so.
      await prisma.notification.delete({ where: { id: rows.b.owner!.notificationId! } });
      const gone = await list(PHONES.admin, { orderNumber: orderB.orderNumber, followUp: 'ALL' }).expect(200);
      expect(gone.body.items.find((i: { id: string }) => i.id === rows.b.owner!.id)).toMatchObject({ canRetry: false, retryBlockedReason: expect.stringMatching(/deleted/) });
      expect((await retry(rows.b.owner!.id).expect(409)).body.code).toBe('NOTIFICATION_GONE');
      expect(await prisma.pushDelivery.findUniqueOrThrow({ where: { id: rows.b.owner!.id } })).toMatchObject({ notificationId: null, status: 'NO_DEVICE' });

      firebase.messaging = null;
      const off = await retry(rows.a.owner!.id).expect(503);
      expect(off.body.code).toBe('PUSH_NOT_CONFIGURED');
      firebase.messaging = fcm;
      expect(await prisma.pushDelivery.count({ where: { notificationId: rows.a.owner!.notificationId } })).toBe(1);

      // Still no phone: it is recorded again as no device.
      const still = await retry(rows.a.owner!.id).expect(200);
      expect(still.body).toMatchObject({ status: 'NO_DEVICE', reason: 'Has not allowed notifications on the app yet', canRetry: true });

      // They allow notifications later: the retry gets through.
      await prisma.device.create({ data: { userId: ownerId, fcmToken: 'tok-owner-admin', platform: 'ANDROID', app: 'ADMIN' } });
      const ok = await retry(rows.c.owner!.id).expect(200);
      expect(ok.body).toMatchObject({ status: 'SENT', deviceCount: 1, failedCount: 0 });
      expect(fcm.sent.at(-1)).toMatchObject({ tokens: ['tok-owner-admin'], title: 'New order', data: { orderId: orderC.id } });
    });

    it('marks an alert as followed up once, and only for alerts that did not arrive', async () => {
      const target = rows.b.ops!;
      const res = await followedUp(target.id).expect(200);
      expect(res.body).toMatchObject({ id: target.id, status: 'PARTIAL', handledByName: 'Ops' });
      expect(res.body.handledAt).not.toBeNull();

      // A second person pressing it changes nothing.
      const again = await followedUp(target.id, PHONES.superAdmin).expect(200);
      expect(again.body).toMatchObject({ handledAt: res.body.handledAt, handledByName: 'Ops' });
      await waitFor(async () => (await prisma.auditLog.count({ where: { action: 'notification_delivery.handled', entityId: target.id } })) === 1);

      expect(ids(await list(PHONES.admin).expect(200))).not.toContain(target.id);
      expect(ids(await list(PHONES.admin, { followUp: 'DONE' }).expect(200))).toContain(target.id);
      expect(ids(await list(PHONES.admin, { followUp: 'ALL' }).expect(200))).toContain(target.id);

      expect((await followedUp(rows.a.customer!.id).expect(409)).body.code).toBe('ALREADY_DELIVERED');
      await followedUp('00000000-0000-4000-8000-000000000000').expect(404);
      await followedUp('not-a-uuid').expect(400);
    });

    it('is for admins and super admins only', async () => {
      const target = rows.c.ops!;
      for (const phone of [PHONES.customer, PHONES.driver1]) {
        expect((await list(phone).expect(403)).body.code).toBe('FORBIDDEN_ROLE');
        await followedUp(target.id, phone).expect(403);
      }
      await retry(target.id, PHONES.customer).expect(403);
      await http.get(base).expect(401);
      await http.post(`${base}/${target.id}/handled`).expect(401);
      await list(PHONES.superAdmin).expect(200);
      await list(PHONES.admin).expect(200);
      // Nothing was changed by the refused calls.
      expect(await prisma.pushDelivery.findUniqueOrThrow({ where: { id: target.id } })).toMatchObject({ handledAt: null });
      expect(await prisma.pushDelivery.count({ where: { notificationId: target.notificationId } })).toBe(1);
    });

    it('counts unhandled alerts from the last 14 days on the dashboard', async () => {
      const unhandled = await prisma.pushDelivery.count({
        where: { status: { not: 'SENT' }, handledAt: null, createdAt: { gte: new Date(Date.now() - 14 * DAY_MS) } },
      });
      const count = await dashboardCount();
      expect(count).toBeGreaterThan(0);
      expect(count).toBe(unhandled);

      // Older than 14 days: still listed for follow-up, but not counted.
      const old = await fresh(customerId, { createdAt: new Date(Date.now() - 20 * DAY_MS) });
      expect(await dashboardCount()).toBe(count);
      expect(ids(await list(PHONES.admin).expect(200))).toContain(old.id);
      expect(ids(await list(PHONES.admin, { from: addDays(istDate(new Date()), -14) }).expect(200))).not.toContain(old.id);

      const recent = await fresh(customerId);
      expect(await dashboardCount()).toBe(count + 1);
      await followedUp(recent.id).expect(200);
      expect(await dashboardCount()).toBe(count);
      // A delivered alert is never counted.
      await prisma.pushDelivery.create({ data: { userId: customerId, app: 'CUSTOMER', type: 'order_status', title: 'Delivered', status: 'SENT', deviceCount: 1, failedCount: 0 } });
      expect(await dashboardCount()).toBe(count);
    });

    it('keeps status and counts consistent in the database', async () => {
      const bad = (status: 'SENT' | 'PARTIAL' | 'FAILED' | 'NO_DEVICE', deviceCount: number, failedCount: number) =>
        prisma.pushDelivery.create({ data: { userId: customerId, app: 'CUSTOMER', type: 't', title: 't', status, deviceCount, failedCount } });
      await expect(bad('SENT', 0, 0)).rejects.toThrow();
      await expect(bad('SENT', 2, 1)).rejects.toThrow();
      await expect(bad('PARTIAL', 2, 2)).rejects.toThrow();
      await expect(bad('PARTIAL', 2, 0)).rejects.toThrow();
      await expect(bad('FAILED', 2, 1)).rejects.toThrow();
      await expect(bad('NO_DEVICE', 1, 0)).rejects.toThrow();
      await expect(bad('FAILED', 1, 2)).rejects.toThrow();
      await expect(bad('NO_DEVICE', 0, 0)).resolves.toBeDefined();
    });

    it('is erased with the customer\'s account', async () => {
      const gone = await http.post('/v1/admin/customers').set(bearer(PHONES.admin)).send({ phone: '9888888888', name: 'Short stay' }).expect(201);
      const note = await prisma.notification.create({ data: { userId: gone.body.id, type: 'order_status', title: 'Delivered', body: 'Thanks' } });
      await fresh(gone.body.id, { notificationId: note.id, status: 'NO_DEVICE', deviceCount: 0, failedCount: 0, errorCode: null });
      await http.delete(`/v1/admin/customers/${gone.body.id}`).set(bearer(PHONES.admin)).expect(204);
      expect(await prisma.pushDelivery.count({ where: { userId: gone.body.id } })).toBe(0);
    });
  });

  describe('Google customers', () => {
    // Created directly: the session endpoint is rate limited and this suite has used its share. The sign-in paths
    // (creating the account, linking a verified number, refusing staff apps) are covered by the AuthService unit tests.
    const google = { Authorization: 'Bearer dev-google:gina@example.com' };
    const orderBody = () => ({
      items: [{ catalogItemId: shirtId, quantity: 2 }],
      pickupDate: tomorrow,
      pickupSlot: 'MORNING',
      deliveryDate: dayAfter,
      deliverySlot: 'EVENING',
      pickupAddressId: googleAddressId,
      paymentMethod: 'COD',
    });
    let googleAddressId: string;
    let googleCustomerId: string;

    it('can browse and quote with no number, but not order, and admins can still see them', async () => {
      const user = await prisma.user.create({
        data: { firebaseUid: 'dev-google-gina@example.com', phone: null, email: 'gina@example.com', name: 'Gina', role: 'CUSTOMER' },
      });
      googleCustomerId = user.id;
      const me = await http.get('/v1/me').set(google).expect(200);
      expect(me.body).toMatchObject({ phone: null, email: 'gina@example.com', isProfileComplete: true });

      const address = await http
        .post('/v1/me/addresses')
        .set(google)
        .send({ houseNo: '9', street: 'Road 5', area: 'Jubilee Hills', city: 'Hyderabad', state: 'Telangana', pincode: '500033', latitude: 17.4126, longitude: 78.4482 })
        .expect(201);
      googleAddressId = address.body.id;
      await http.post('/v1/orders/quote').set(google).send({ items: orderBody().items }).expect(200);

      const refused = await http.post('/v1/orders').set(google).send(orderBody()).expect(400);
      expect(refused.body.code).toBe('PHONE_REQUIRED');
      expect(await prisma.order.count({ where: { customerId: googleCustomerId } })).toBe(0);

      const listed = await http.get('/v1/admin/customers').set(bearer(PHONES.admin)).query({ search: 'gina' }).expect(200);
      expect(listed.body.items[0]).toMatchObject({ email: 'gina@example.com', phone: null });
      await http.get(`/v1/admin/customers/${googleCustomerId}`).set(bearer(PHONES.admin)).expect(200);
    });

    it('takes the order once they type a number, with no SMS code, and gives the partner that number', async () => {
      const bad = await http.patch('/v1/me').set(google).send({ phone: '12345' }).expect(400);
      expect(bad.body.code).toBe('INVALID_PHONE');

      const saved = await http.patch('/v1/me').set(google).send({ phone: '97777 77777' }).expect(200);
      expect(saved.body).toMatchObject({ phone: '+919777777777', phoneVerified: false });
      // Kept apart from the unique sign-in number, so a mistyped number cannot take over someone else's account.
      expect(await prisma.user.findUnique({ where: { phone: '+919777777777' } })).toBeNull();
      expect((await http.get('/v1/me').set(google).expect(200)).body.phone).toBe('+919777777777');

      const placed = await http.post('/v1/orders').set(google).send(orderBody()).expect(201);
      expect(placed.body.pickupAddress.contactPhone).toBe('+919777777777');
      const detail = await http.get(`/v1/admin/orders/${placed.body.id}`).set(bearer(PHONES.admin)).expect(200);
      expect(detail.body.customer).toMatchObject({ id: googleCustomerId, phone: '+919777777777' });

      const found = await http.get('/v1/admin/customers').set(bearer(PHONES.admin)).query({ search: '9777777777' }).expect(200);
      expect(found.body.items.map((c: { id: string }) => c.id)).toEqual([googleCustomerId]);
    });

    it('lets two customers share a contact number, and keeps a code-verified number as it is', async () => {
      await prisma.user.create({
        data: { firebaseUid: 'dev-google-hari@example.com', phone: null, email: 'hari@example.com', name: 'Hari', role: 'CUSTOMER' },
      });
      const shared = await http
        .patch('/v1/me')
        .set({ Authorization: 'Bearer dev-google:hari@example.com' })
        .send({ phone: '9777777777' })
        .expect(200);
      expect(shared.body.phone).toBe('+919777777777');

      const swap = await http.patch('/v1/me').set(bearer(PHONES.customer)).send({ phone: '9777777777' }).expect(400);
      expect(swap.body.code).toBe('PHONE_VERIFIED');
      const verified = await prisma.user.findUniqueOrThrow({ where: { phone: `+91${PHONES.customer}` } });
      expect(verified.contactPhone).toBeNull();
    });
  });

  describe('staff-run delivery, refunds due and the audit log', () => {
    const orderPath = (id: string) => `/v1/admin/orders/${id}`;
    const status = (id: string, body: Record<string, unknown>) => http.post(`${orderPath(id)}/status`).set(bearer(PHONES.admin)).send(body);
    const assign = (id: string, leg: 'PICKUP' | 'DELIVERY') =>
      http.post(`${orderPath(id)}/assign`).set(bearer(PHONES.admin)).send({ leg, driverId: driver1Id }).expect(200);

    /** What staff do when nobody uses the partner app: every step from the admin. */
    async function walkToOutForDelivery(id: string) {
      await assign(id, 'PICKUP');
      for (const next of ['PICKED_UP', 'PROCESSING', 'READY_FOR_DELIVERY']) await status(id, { status: next }).expect(200);
      await assign(id, 'DELIVERY');
      await status(id, { status: 'OUT_FOR_DELIVERY' }).expect(200);
    }

    const sarees = () => [{ catalogItemId: sareeId, quantity: 1 }];

    it('records the cash with the delivery when staff say it was collected', async () => {
      const order = await placeAndDispatch(sarees());
      await walkToOutForDelivery(order.id);

      const wrongStatus = await status(order.id, { status: 'READY_FOR_DELIVERY', collectedCash: true }).expect(400);
      expect(wrongStatus.body.code).toBe('CASH_ONLY_WITH_DELIVERY');

      const done = await status(order.id, { status: 'DELIVERED', collectedCash: true, code: await deliveryCodeOf(order.id) }).expect(200);
      expect(done.body).toMatchObject({ status: 'DELIVERED', paymentStatus: 'PAID', paidPaise: 4000, amountDuePaise: 0, deliveredWithoutCodeReason: null });

      const payments = await prisma.payment.findMany({ where: { orderId: order.id } });
      expect(payments).toEqual([expect.objectContaining({ provider: 'CASH', status: 'CAPTURED', amountPaise: 4000 })]);
      const staff = await prisma.user.findFirstOrThrow({ where: { phone: `+91${PHONES.admin}` } });
      expect(payments[0].collectedById).toBe(staff.id);
      await waitFor(async () => (await prisma.notification.count({ where: { type: 'payment_received', data: { path: ['orderId'], equals: order.id } } })) === 1);
    });

    it('still lets staff deliver first and take the payment afterwards', async () => {
      const order = await placeAndDispatch(sarees());
      await walkToOutForDelivery(order.id);
      const done = await status(order.id, { status: 'DELIVERED', reason: 'Customer paid later; code not to hand' }).expect(200);
      expect(done.body).toMatchObject({ status: 'DELIVERED', paymentStatus: 'UNPAID', amountDuePaise: 4000, dueState: 'DUE_AFTER_DELIVERY' });
      expect(await prisma.payment.count({ where: { orderId: order.id } })).toBe(0);
      // Pay after delivery: the order is in dues and blocks the customer until the cash is taken.
      const owed = await http.get('/v1/me/dues').set(bearer(PHONES.customer)).expect(200);
      expect(owed.body).toMatchObject({ totalDuePaise: 4000, items: [expect.objectContaining({ orderId: order.id, duePaise: 4000, waived: false })] });
      await http.post('/v1/orders/quote').set(bearer(PHONES.customer)).send({ items: [{ catalogItemId: sarees()[0].catalogItemId, quantity: 1 }] }).expect(409);
      // Staff take the payment afterwards: it clears the dues.
      await http.post(`${orderPath(order.id)}/payments/cash`).set(bearer(PHONES.admin)).send({ amountPaise: 4000 }).expect(204);
      expect((await http.get('/v1/me/dues').set(bearer(PHONES.customer)).expect(200)).body).toEqual({ items: [], totalDuePaise: 0 });
    });

    describe('pay after delivery', () => {
      const customerAuth = bearer(PHONES.customer);
      const adminAuth = bearer(PHONES.admin);
      const placeBody = () => ({
        items: sarees(),
        pickupDate: tomorrow,
        pickupSlot: 'MORNING',
        deliveryDate: dayAfter,
        deliverySlot: 'EVENING',
        pickupAddressId: addressId,
        paymentMethod: 'COD',
      });

      /** Delivered by staff with the money still due: the order is in dues. */
      async function deliveredWithDues() {
        const order = await placeAndDispatch(sarees());
        await walkToOutForDelivery(order.id);
        const code = await deliveryCodeOf(order.id);
        const res = await http
          .post(`${orderPath(order.id)}/deliver-with-dues`)
          .set(adminAuth)
          .send({ reason: 'Customer will pay at the shop', code })
          .expect(200);
        return { order, res };
      }

      it('delivers with dues on a reason, blocks the customer, reminds them once per stage, and lets staff waive it', async () => {
        // Other orders delivered unpaid earlier in the run (other customers) are in dues too: compare with what was there.
        const base = (await http.get('/v1/admin/dues/summary').set(adminAuth).expect(200)).body as { totalDuePaise: number; count: number };
        const { order, res } = await deliveredWithDues();
        expect(res.body).toMatchObject({ status: 'DELIVERED', amountDuePaise: 4000, dueState: 'DUE_AFTER_DELIVERY' });
        const events = await prisma.orderEvent.findMany({ where: { orderId: order.id, toStatus: 'DELIVERED' } });
        expect(events[0].note).toBe('Delivered with ₹40 still due: Customer will pay at the shop');
        await waitFor(async () => (await prisma.auditLog.count({ where: { action: 'order.delivered_with_dues', entityId: order.id } })) === 1);

        // The reason is needed, and a second delivery is not a thing.
        await http.post(`${orderPath(order.id)}/deliver-with-dues`).set(adminAuth).send({}).expect(400);
        await http.post(`${orderPath(order.id)}/deliver-with-dues`).set(adminAuth).send({ reason: 'Again please', code: '0000' }).expect(409);

        // The customer cannot quote or book while it is unpaid.
        const blocked = await http.post('/v1/orders').set(customerAuth).send(placeBody()).expect(409);
        expect(blocked.body).toMatchObject({ code: 'DUES_OUTSTANDING', details: { orderId: order.id, orderNumber: order.orderNumber, duePaise: 4000 } });
        await http.post('/v1/orders/quote').set(customerAuth).send({ items: sarees() }).expect(409);
        // Staff phone orders are refused too, unless they say they know, and then the audit log says so.
        const adminBody = { ...placeBody(), customerId: (await prisma.user.findFirstOrThrow({ where: { phone: `+91${PHONES.customer}` } })).id };
        expect((await http.post('/v1/admin/orders').set(adminAuth).send(adminBody).expect(409)).body.code).toBe('DUES_OUTSTANDING');
        const phoneOrder = await http.post('/v1/admin/orders').set(adminAuth).send({ ...adminBody, ignoreDues: true, ignoreDuesReason: '  Pays monthly in cash  ' }).expect(201);
        await waitFor(async () => (await prisma.auditLog.count({ where: { action: 'order.placed_for_customer', entityId: phoneOrder.body.id, data: { path: ['ignoreDues'], equals: true } } })) === 1);
        const placedLog = await prisma.auditLog.findFirstOrThrow({ where: { action: 'order.placed_for_customer', entityId: phoneOrder.body.id } });
        expect(placedLog.data).toMatchObject({ ignoreDuesReason: 'Pays monthly in cash' });
        await status(phoneOrder.body.id, { status: 'CANCELLED' }).expect(200);

        // Admin lists.
        const listed = await http.get('/v1/admin/dues').set(adminAuth).query({ customer: '9333333333' }).expect(200);
        expect(listed.body.items).toEqual([
          expect.objectContaining({ orderId: order.id, duePaise: 4000, daysOverdue: 0, waived: false, pendingUpi: false, remindedAt24: null, customer: expect.objectContaining({ phone: `+91${PHONES.customer}` }) }),
        ]);
        expect(listed.body).toMatchObject({ total: 1, totalDuePaise: 4000 });
        expect((await http.get('/v1/admin/dues').set(adminAuth).query({ minDaysOverdue: 1 }).expect(200)).body.items).toEqual([]);
        expect((await http.get('/v1/admin/dues').set(adminAuth).query({ customer: 'no-such-person%' }).expect(200)).body.total).toBe(0);
        expect((await http.get('/v1/admin/dues/summary').set(adminAuth).expect(200)).body).toMatchObject({
          totalDuePaise: base.totalDuePaise + 4000,
          count: base.count + 1,
        });

        // 25 hours after delivery: the 24 h reminder goes out once.
        await prisma.order.update({ where: { id: order.id }, data: { deliveredAt: new Date(Date.now() - 25 * 60 * 60 * 1000) } });
        const dues = app.get(DuesService);
        expect(await dues.sendReminders()).toBeGreaterThanOrEqual(1);
        expect(await dues.sendReminders()).toBe(0);
        await waitFor(async () => (await prisma.notification.count({ where: { type: 'dues_reminder', data: { path: ['orderId'], equals: order.id } } })) === 1);
        const later = await http.get('/v1/admin/dues').set(adminAuth).query({ minDaysOverdue: 1 }).expect(200);
        expect(later.body.items[0]).toMatchObject({ orderId: order.id, daysOverdue: 1, remindedAt24: expect.any(String), remindedAt72: null });

        // Waiving needs a reason, works once, and frees the customer.
        await http.post(`${orderPath(order.id)}/dues/waive`).set(adminAuth).send({ reason: '' }).expect(400);
        await http.post(`${orderPath(order.id)}/dues/waive`).set(bearer(PHONES.driver1)).send({ reason: 'Not allowed' }).expect(403);
        const waived = await http.post(`${orderPath(order.id)}/dues/waive`).set(adminAuth).send({ reason: 'Regular customer, settled by phone' }).expect(200);
        expect(waived.body).toMatchObject({ dueState: 'NONE', duesWaivedReason: 'Regular customer, settled by phone', duesWaivedAt: expect.any(String) });
        expect((await http.post(`${orderPath(order.id)}/dues/waive`).set(adminAuth).send({ reason: 'Twice' }).expect(409)).body.code).toBe('NOT_IN_DUES');
        expect((await http.get('/v1/me/dues').set(customerAuth).expect(200)).body).toEqual({ items: [], totalDuePaise: 0 });
        await http.post('/v1/orders/quote').set(customerAuth).send({ items: sarees() }).expect(200);
        const mine = (query: Record<string, unknown>) => http.get('/v1/admin/dues').set(adminAuth).query({ customer: '9333333333', ...query }).expect(200);
        expect((await mine({})).body.items).toEqual([]);
        const withWaived = await mine({ includeWaived: true });
        expect(withWaived.body).toMatchObject({ totalDuePaise: 0, items: [expect.objectContaining({ orderId: order.id, waived: true })] });
        const history = await prisma.orderEvent.findMany({ where: { orderId: order.id }, orderBy: { createdAt: 'desc' }, take: 1 });
        expect(history[0].note).toBe('Dues of ₹40 waived: Regular customer, settled by phone');
        await waitFor(async () => (await prisma.auditLog.count({ where: { action: 'order.dues_waived', entityId: order.id } })) === 1);
        // Mix: the waived money is counted today.
        const mix = await http.get('/v1/admin/payments/mix').set(adminAuth).expect(200);
        expect(mix.body.buckets.map((b: { bucket: string }) => b.bucket)).toEqual(['ONLINE_BEFORE_ARRIVAL', 'UPI_AT_DOOR', 'UPI_SHOP', 'CASH', 'WAIVED']);
        expect(mix.body.buckets.find((b: { bucket: string }) => b.bucket === 'WAIVED')).toMatchObject({ count: 1, amountPaise: 4000 });
      });

      it('takes a shop-QR UPI payment from the partner, pending until staff confirm it, with one receipt', async () => {
        const { order } = await deliveredWithDues();
        await prisma.order.update({ where: { id: order.id }, data: { deliveryDriverId: driver1Id } });
        const partner = bearer(PHONES.driver1);
        const upi = (amountPaise: number, extra: Record<string, unknown> = {}) =>
          http.post(`/v1/driver/orders/${order.id}/payments/upi-shop`).set(partner).send({ amountPaise, ...extra });

        await upi(0).expect(400);
        await upi(4001).expect(400);
        await http.post(`/v1/driver/orders/${order.id}/payments/upi-shop`).set(bearer(PHONES.driver2)).send({ amountPaise: 4000 }).expect(404);
        const recorded = await upi(4000, { reference: 'UTR123456789' }).expect(201);
        expect(recorded.body).toMatchObject({ provider: 'UPI_SHOP', status: 'CREATED', amountPaise: 4000, reference: 'UTR123456789' });
        expect((await upi(4000).expect(409)).body.code).toBe('UPI_ALREADY_PENDING');
        // Nothing is paid yet.
        expect(await prisma.order.findUniqueOrThrow({ where: { id: order.id } })).toMatchObject({ paidPaise: 0, paymentStatus: 'UNPAID' });
        const pending = await http.get('/v1/admin/dues').set(adminAuth).query({ customer: '9333333333' }).expect(200);
        expect(pending.body.items).toEqual([expect.objectContaining({ orderId: order.id, pendingUpi: true, pendingUpiPaymentId: recorded.body.id })]);
        // (Still within the first day, and a payment is on its way: nothing to remind.)
        expect(await app.get(DuesService).sendReminders()).toBe(0);

        await http.post(`/v1/admin/payments/${recorded.body.id}/confirm-upi`).set(partner).expect(403);
        const confirmed = await http.post(`/v1/admin/payments/${recorded.body.id}/confirm-upi`).set(adminAuth).expect(200);
        expect(confirmed.body).toMatchObject({ status: 'CAPTURED', provider: 'UPI_SHOP' });
        expect(await prisma.order.findUniqueOrThrow({ where: { id: order.id } })).toMatchObject({ paidPaise: 4000, paymentStatus: 'PAID' });
        expect((await http.get('/v1/me/dues').set(customerAuth).expect(200)).body.totalDuePaise).toBe(0);
        expect((await http.post(`/v1/admin/payments/${recorded.body.id}/confirm-upi`).set(adminAuth).expect(409)).body.code).toBe('ALREADY_DECIDED');
        expect((await http.post(`/v1/admin/payments/${recorded.body.id}/reject-upi`).set(adminAuth).send({ reason: 'Too late' }).expect(409)).body.code).toBe('ALREADY_DECIDED');
        await waitFor(async () => (await prisma.notification.count({ where: { type: 'payment_received', data: { path: ['orderId'], equals: order.id } } })) === 1);
        await new Promise((r) => setTimeout(r, 100));
        expect(await prisma.notification.count({ where: { type: 'payment_received', data: { path: ['orderId'], equals: order.id } } })).toBe(1);

        const mix = await http.get('/v1/admin/payments/mix').set(adminAuth).query({ from: tomorrow, to: tomorrow }).expect(200);
        expect(mix.body.buckets.find((b: { bucket: string }) => b.bucket === 'UPI_SHOP').count).toBe(0);
        const today = await http.get('/v1/admin/payments/mix').set(adminAuth).expect(200);
        expect(today.body.buckets.find((b: { bucket: string }) => b.bucket === 'UPI_SHOP')).toMatchObject({ count: 1, amountPaise: 4000 });
        expect(today.body.avgDaysToCollect).toEqual(expect.any(Number));
      });

      it('sends a rejected shop-QR payment back to dues, with the reason on the payment', async () => {
        const { order } = await deliveredWithDues();
        await prisma.order.update({ where: { id: order.id }, data: { deliveryDriverId: driver1Id } });
        const recorded = await http.post(`/v1/driver/orders/${order.id}/payments/upi-shop`).set(bearer(PHONES.driver1)).send({ amountPaise: 4000 }).expect(201);
        await http.post(`/v1/admin/payments/${recorded.body.id}/reject-upi`).set(adminAuth).send({}).expect(400);
        const rejected = await http.post(`/v1/admin/payments/${recorded.body.id}/reject-upi`).set(adminAuth).send({ reason: 'Nothing in the shop account' }).expect(200);
        expect(rejected.body).toMatchObject({ status: 'FAILED', rejectedReason: 'Nothing in the shop account' });
        expect(await prisma.order.findUniqueOrThrow({ where: { id: order.id } })).toMatchObject({ paidPaise: 0 });
        const dues = await http.get('/v1/admin/dues').set(adminAuth).query({ customer: '9333333333' }).expect(200);
        expect(dues.body.items).toEqual([expect.objectContaining({ orderId: order.id, pendingUpi: false, pendingUpiPaymentId: null })]);
        // The partner may try again with a payment that does arrive; here staff just take the cash to clear it.
        await http.post(`${orderPath(order.id)}/payments/cash`).set(adminAuth).send({ amountPaise: 4000 }).expect(204);
        expect((await http.get('/v1/admin/dues').set(adminAuth).query({ customer: '9333333333' }).expect(200)).body.items).toEqual([]);
      });

      it('flags a partner holding more cash than the soft cap, and records how a handover was given', async () => {
        const partner = bearer(PHONES.driver2);
        const settings = await http.get('/v1/admin/settings').set(bearer(PHONES.superAdmin)).expect(200);
        expect(settings.body.cashSoftCapPaise).toBe(500000);
        expect((await http.patch('/v1/admin/settings').set(bearer(PHONES.superAdmin)).send({ cashSoftCapPaise: -1 }).expect(400)).body).toBeDefined();
        await http.patch('/v1/admin/settings').set(bearer(PHONES.superAdmin)).send({ cashSoftCapPaise: 5000 }).expect(200);
        const base = ((await http.get('/v1/driver/cash').set(partner).expect(200)).body as { cashWithYouPaise: number }).cashWithYouPaise;
        const held = base + 6000;
        const anOrder = await placeAndDispatch(sarees());
        await prisma.payment.create({
          data: { orderId: anOrder.id, provider: 'CASH', status: 'CAPTURED', amountPaise: 6000, collectedById: driver2Id, capturedAt: new Date() },
        });
        try {
          const mine = await http.get('/v1/driver/cash').set(partner).expect(200);
          expect(mine.body).toMatchObject({ cashWithYouPaise: held, softCapPaise: 5000, overCap: true });
          const list = await http.get('/v1/admin/drivers').set(adminAuth).expect(200);
          expect(list.body.find((d: { id: string }) => d.id === driver2Id)).toMatchObject({ cashHeldPaise: held, overCap: true });
          await http.patch('/v1/admin/settings').set(bearer(PHONES.superAdmin)).send({ cashSoftCapPaise: 0 }).expect(200);
          expect((await http.get('/v1/driver/cash').set(partner).expect(200)).body).toMatchObject({ softCapPaise: 0, overCap: false });

          await http.post('/v1/driver/cash/handovers').set(partner).send({ amountPaise: held, method: 'BITCOIN' }).expect(400);
          const handed = await http.post('/v1/driver/cash/handovers').set(partner).send({ amountPaise: held, method: 'UPI' }).expect(201);
          expect(handed.body.method).toBe('UPI');
          const received = await http.post(`/v1/admin/cash-handovers/${handed.body.id}/receive`).set(adminAuth).send({ receivedAmountPaise: held }).expect(200);
          expect(received.body).toMatchObject({ status: 'RECEIVED', method: 'UPI' });
          expect((await http.get('/v1/admin/drivers').set(adminAuth).expect(200)).body.find((d: { id: string }) => d.id === driver2Id).cashHeldPaise).toBe(0);
        } finally {
          await http.patch('/v1/admin/settings').set(bearer(PHONES.superAdmin)).send({ cashSoftCapPaise: 500000 }).expect(200);
          await status(anOrder.id, { status: 'CANCELLED' }).expect(200);
        }
      });
    });

    it('lists orders that owe the customer money, and counts them on the dashboard', async () => {
      const paid = await placeAndDispatch(sarees());
      await http.post(`${orderPath(paid.id)}/payments/cash`).set(bearer(PHONES.admin)).send({ amountPaise: 4000 }).expect(204);
      await status(paid.id, { status: 'CANCELLED', note: 'Customer called' }).expect(200);
      const unpaid = await placeAndDispatch(sarees());
      await status(unpaid.id, { status: 'CANCELLED' }).expect(200);

      const due = await http.get('/v1/admin/orders').set(bearer(PHONES.admin)).query({ refundDue: 'true' }).expect(200);
      const ids = due.body.items.map((o: { id: string }) => o.id);
      expect(ids).toContain(paid.id);
      expect(ids).not.toContain(unpaid.id);
      const dash = await dashboard().set(bearer(PHONES.admin)).expect(200);
      expect(dash.body.refundsDue).toBe(due.body.total);
      await waitFor(async () => (await prisma.notification.count({ where: { type: 'refund_needed', data: { path: ['orderId'], equals: paid.id } } })) > 0);
    });

    it('tells the customer the new total when staff change the items, and staff when money must go back', async () => {
      const order = await placeAndDispatch([{ catalogItemId: sareeId, quantity: 2 }]); // 8000
      await http.post(`${orderPath(order.id)}/payments/cash`).set(bearer(PHONES.admin)).send({ amountPaise: 8000 }).expect(204);
      await http.put(`${orderPath(order.id)}/items`).set(bearer(PHONES.admin)).send({ items: sarees() }).expect(200); // 4000

      await waitFor(async () => (await prisma.notification.count({ where: { type: 'order_updated', data: { path: ['orderId'], equals: order.id } } })) === 1);
      const note = await prisma.notification.findFirstOrThrow({ where: { type: 'order_updated', data: { path: ['orderId'], equals: order.id } } });
      expect(note.body).toContain('new total is ₹40');
      expect(note.body).toContain('return the extra ₹40');
      await waitFor(async () => (await prisma.notification.count({ where: { type: 'refund_needed', data: { path: ['orderId'], equals: order.id } } })) > 0);
      const due = await http.get('/v1/admin/orders').set(bearer(PHONES.admin)).query({ refundDue: 'true' }).expect(200);
      expect(due.body.items.map((o: { id: string }) => o.id)).toContain(order.id);
    });

    it('shows super admins who changed what, newest first, and nobody else', async () => {
      const order = await placeAndDispatch(sarees());
      await status(order.id, { status: 'CANCELLED', note: 'Audit me' }).expect(200);
      await waitFor(async () => {
        const res = await http.get('/v1/admin/audit').set(bearer(PHONES.superAdmin)).query({ entity: 'order', entityId: order.id });
        return res.body.total >= 1;
      });
      const log = await http.get('/v1/admin/audit').set(bearer(PHONES.superAdmin)).query({ entity: 'order', entityId: order.id }).expect(200);
      expect(log.body.items[0]).toMatchObject({ action: 'order.status_changed', entity: 'order', entityId: order.id, actorName: 'Ops', data: { to: 'CANCELLED', note: 'Audit me' } });
      const denied = await http.get('/v1/admin/audit').set(bearer(PHONES.admin)).expect(403);
      expect(denied.body.code).toBe('FORBIDDEN_ROLE');
    });
  });

  describe('payments and refunds ledger', () => {
    const LEAK = 'whsec_must_never_reach_the_admin';
    const ledger = '/v1/admin/ledger';
    /** Seeded records are all in March 2020, so no other test's payments fall in this range. */
    const march = { from: '2020-03-01', to: '2020-03-31' };
    const at = (iso: string) => new Date(iso);
    const labelOf = new Map<string, string>();
    let customerIds: string[] = [];

    const list = (query: Record<string, string | number> = {}, phone = PHONES.admin) =>
      http.get(ledger).set(bearer(phone)).query(query);
    /** What a list or export shows, as the labels used below, newest first. */
    const labels = (res: { body: { items: { id: string }[] } }) => res.body.items.map((i) => labelOf.get(i.id));
    const inMarch = (query: Record<string, string | number> = {}) => list({ ...march, ...query });
    const orderRow = (customerId: string, orderNumber: string) => ({
      orderNumber,
      customerId,
      pickupDate: new Date(`${tomorrow}T00:00:00.000Z`),
      pickupSlot: 'MORNING' as const,
      deliveryDate: new Date(`${dayAfter}T00:00:00.000Z`),
      deliverySlot: 'EVENING' as const,
      pickupAddress: {},
      deliveryAddress: {},
      subtotalPaise: 20000,
      totalPaise: 20000,
      paymentMethod: 'ONLINE' as const,
    });

    beforeAll(async () => {
      const staff = await prisma.user.findFirstOrThrow({ where: { phone: `+91${PHONES.admin}` } });
      const lata = await prisma.user.create({ data: { phone: '+919700000001', name: 'Ledger Lata', role: 'CUSTOMER' } });
      // Never verified a number: only the contact number typed at checkout. Their name is built to be a formula and a CSV trap.
      const contactOnly = await prisma.user.create({
        data: { phone: null, contactPhone: '+919700000002', name: '@Contact "Only", Esq', role: 'CUSTOMER' },
      });
      customerIds = [lata.id, contactOnly.id];
      const a1 = await prisma.order.create({ data: orderRow(lata.id, 'LGR0001') });
      const a2 = await prisma.order.create({ data: orderRow(lata.id, 'LGR0002') });
      const b1 = await prisma.order.create({ data: orderRow(contactOnly.id, 'LGR0003') });

      const payment = async (label: string, data: Parameters<typeof prisma.payment.create>[0]['data']) =>
        labelOf.set((await prisma.payment.create({ data })).id, label);
      await payment('p1', { orderId: a1.id, provider: 'RAZORPAY', status: 'CAPTURED', amountPaise: 12000, razorpayOrderId: 'order_ledger_1', razorpayPaymentId: 'pay_ledger_1', raw: { event: 'payment.captured', secret: LEAK }, createdAt: at('2020-03-10T04:25:00Z'), capturedAt: at('2020-03-10T04:30:00Z') });
      await payment('p2', { orderId: a1.id, provider: 'CASH', status: 'CAPTURED', amountPaise: 5000, collectedById: staff.id, createdAt: at('2020-03-10T10:00:00Z'), capturedAt: at('2020-03-10T10:00:00Z') });
      await payment('p3', { orderId: a2.id, provider: 'RAZORPAY', status: 'FAILED', amountPaise: 3000, razorpayOrderId: 'order_ledger_3', razorpayPaymentId: 'pay_ledger_3', createdAt: at('2020-03-11T05:00:00Z') });
      await payment('p4', { orderId: a2.id, provider: 'RAZORPAY', status: 'CREATED', amountPaise: 7000, razorpayOrderId: 'order_ledger_4', createdAt: at('2020-03-12T05:00:00Z') });
      // 23:59:59.999 IST on the 14th, and the first instant of the 15th.
      await payment('p5', { orderId: b1.id, provider: 'CASH', status: 'CAPTURED', amountPaise: 9000, createdAt: at('2020-03-14T18:29:59.999Z'), capturedAt: at('2020-03-14T18:29:59.999Z') });
      await payment('p6', { orderId: b1.id, provider: 'CASH', status: 'CAPTURED', amountPaise: 800, createdAt: at('2020-03-14T18:30:00.000Z'), capturedAt: at('2020-03-14T18:30:00.000Z') });
      const p1 = await prisma.payment.findFirstOrThrow({ where: { razorpayPaymentId: 'pay_ledger_1' } });

      const refund = async (label: string, data: Parameters<typeof prisma.refund.create>[0]['data']) =>
        labelOf.set((await prisma.refund.create({ data })).id, label);
      await refund('r1', { orderId: a1.id, paymentId: p1.id, method: 'RAZORPAY', status: 'PROCESSED', amountPaise: 4000, razorpayRefundId: 'rfnd_ledger_1', note: 'Shirt damaged', createdAt: at('2020-03-12T05:00:00Z'), processedAt: at('2020-03-12T06:00:00Z') });
      await refund('r2', { orderId: a1.id, paymentId: p1.id, method: 'RAZORPAY', status: 'PENDING', amountPaise: 2500, razorpayRefundId: 'rfnd_ledger_2', note: 'Waiting on the bank', createdAt: at('2020-03-13T05:00:00Z') });
      await refund('r3', { orderId: b1.id, method: 'BANK_TRANSFER', status: 'FAILED', amountPaise: 1500, failureReason: 'Account closed', note: 'Refund to bank', createdAt: at('2020-03-14T05:00:00Z') });
      await refund('r4', { orderId: b1.id, method: 'CASH', status: 'PROCESSED', amountPaise: 1000, note: '=1+1 returned at the door', createdAt: at('2020-03-14T08:00:00Z'), processedAt: at('2020-03-14T09:00:00Z') });
    });

    afterAll(async () => {
      const ofLedgerOrders = { order: { orderNumber: { startsWith: 'LGR' } } };
      await prisma.refund.deleteMany({ where: ofLedgerOrders });
      await prisma.payment.deleteMany({ where: ofLedgerOrders });
      await prisma.order.deleteMany({ where: { orderNumber: { startsWith: 'LGR' } } });
      await prisma.user.deleteMany({ where: { id: { in: customerIds } } });
    });

    it('is for staff only', async () => {
      for (const path of [ledger, `${ledger}/export`]) {
        const res = await http.get(path).set(bearer(PHONES.customer)).expect(403);
        expect(res.body.code).toBe('FORBIDDEN_ROLE');
        await http.get(path).expect(401);
        await http.get(path).set(bearer(PHONES.admin)).expect(200);
        await http.get(path).set(bearer(PHONES.superAdmin)).expect(200);
      }
    });

    it('lists payments and refunds together, newest first, with their order and customer', async () => {
      const res = await inMarch().expect(200);
      expect(labels(res)).toEqual(['p6', 'p5', 'r4', 'r3', 'r2', 'r1', 'p4', 'p3', 'p2', 'p1']);
      expect(res.body).toMatchObject({ page: 1, pageSize: 20, total: 10 });
      const byLabel = (label: string) => res.body.items.find((i: { id: string }) => labelOf.get(i.id) === label);

      expect(byLabel('p1')).toMatchObject({
        kind: 'PAYMENT', status: 'CAPTURED', method: 'RAZORPAY', amountPaise: 12000, orderNumber: 'LGR0001',
        customerName: 'Ledger Lata', customerPhone: '+919700000001', reference: 'pay_ledger_1', note: null,
        failureReason: null, occurredAt: '2020-03-10T04:30:00.000Z',
      });
      expect(byLabel('p1').orderId).toBe((await prisma.order.findUniqueOrThrow({ where: { orderNumber: 'LGR0001' } })).id);
      expect(byLabel('p2')).toMatchObject({ method: 'CASH', reference: null, note: 'Collected by Ops' });
      // A checkout that was started and never finished has its order id and the time it was started.
      expect(byLabel('p4')).toMatchObject({ status: 'CREATED', reference: 'order_ledger_4', occurredAt: '2020-03-12T05:00:00.000Z' });
      // A refund shows when it went through, not when it was asked for.
      expect(byLabel('r1')).toMatchObject({
        kind: 'REFUND', status: 'PROCESSED', method: 'RAZORPAY', amountPaise: 4000, reference: 'rfnd_ledger_1',
        note: 'Shirt damaged', occurredAt: '2020-03-12T06:00:00.000Z',
      });
      expect(byLabel('r3')).toMatchObject({ status: 'FAILED', method: 'BANK_TRANSFER', failureReason: 'Account closed', reference: null });
      // No sign-in number: the contact number is shown.
      expect(byLabel('r4')).toMatchObject({ customerName: '@Contact "Only", Esq', customerPhone: '+919700000002' });
    });

    it('never shows what the gateway sent', async () => {
      const res = await inMarch({ pageSize: 100 }).expect(200);
      expect(JSON.stringify(res.body)).not.toContain(LEAK);
      for (const entry of res.body.items) {
        expect(Object.keys(entry).sort()).toEqual([
          'amountPaise', 'customerId', 'customerName', 'customerPhone', 'failureReason', 'id', 'kind', 'method', 'note',
          'occurredAt', 'orderId', 'orderNumber', 'reference', 'status',
        ]);
      }
    });

    it('totals the whole filtered set, not the page', async () => {
      const all = await inMarch().expect(200);
      expect(all.body.totals).toEqual({
        captured: { count: 4, amountPaise: 26800 },
        refunded: { count: 2, amountPaise: 5000 },
        refundPending: { count: 1, amountPaise: 2500 },
        failed: { count: 2, amountPaise: 4500 },
      });
      const second = await inMarch({ pageSize: 4, page: 2 }).expect(200);
      expect(labels(second)).toEqual(['r2', 'r1', 'p4', 'p3']);
      expect(second.body).toMatchObject({ page: 2, pageSize: 4, total: 10 });
      expect(second.body.totals).toEqual(all.body.totals);
      expect(labels(await inMarch({ pageSize: 4, page: 3 }))).toEqual(['p2', 'p1']);
      expect(labels(await inMarch({ pageSize: 4, page: 4 }))).toEqual([]);

      const refunds = await inMarch({ kind: 'REFUND' }).expect(200);
      expect(refunds.body.total).toBe(4);
      expect(refunds.body.totals).toEqual({
        captured: { count: 0, amountPaise: 0 },
        refunded: { count: 2, amountPaise: 5000 },
        refundPending: { count: 1, amountPaise: 2500 },
        failed: { count: 1, amountPaise: 1500 },
      });
    });

    it('asks for sensible pages and values', async () => {
      await inMarch({ pageSize: 101 }).expect(400);
      await inMarch({ page: 0 }).expect(400);
      await inMarch({ kind: 'TRANSFER' }).expect(400);
      await inMarch({ status: 'bogus' }).expect(400);
      await inMarch({ method: 'UPI' }).expect(400);
      await list({ from: '2020-3-1' }).expect(400);
    });

    it('filters by kind, status and method', async () => {
      expect(labels(await inMarch({ kind: 'PAYMENT' }))).toEqual(['p6', 'p5', 'p4', 'p3', 'p2', 'p1']);
      expect(labels(await inMarch({ kind: 'REFUND' }))).toEqual(['r4', 'r3', 'r2', 'r1']);
      expect(labels(await inMarch({ status: 'CAPTURED' }))).toEqual(['p6', 'p5', 'p2', 'p1']);
      expect(labels(await inMarch({ status: 'PROCESSED' }))).toEqual(['r4', 'r1']);
      expect(labels(await inMarch({ status: 'PENDING' }))).toEqual(['r2']);
      expect(labels(await inMarch({ status: 'FAILED' }))).toEqual(['r3', 'p3']);
      expect(labels(await inMarch({ status: 'CREATED' }))).toEqual(['p4']);
      expect(labels(await inMarch({ method: 'CASH' }))).toEqual(['p6', 'p5', 'r4', 'p2']);
      expect(labels(await inMarch({ method: 'RAZORPAY' }))).toEqual(['r2', 'r1', 'p4', 'p3', 'p1']);
      expect(labels(await inMarch({ method: 'BANK_TRANSFER' }))).toEqual(['r3']);
      expect(labels(await inMarch({ kind: 'REFUND', method: 'CASH', status: 'PROCESSED' }))).toEqual(['r4']);
      // A payment is never pending and a refund is never captured.
      const none = await inMarch({ kind: 'PAYMENT', status: 'PENDING' }).expect(200);
      expect(none.body).toMatchObject({ items: [], total: 0 });
      expect(none.body.totals.refundPending).toEqual({ count: 0, amountPaise: 0 });
    });

    it('finds what needs attention with status=problem: pending and failed, not an unfinished checkout', async () => {
      const res = await inMarch({ status: 'problem' }).expect(200);
      expect(labels(res)).toEqual(['r3', 'r2', 'p3']);
      expect(res.body.total).toBe(3);
      expect(res.body.totals).toEqual({
        captured: { count: 0, amountPaise: 0 },
        refunded: { count: 0, amountPaise: 0 },
        refundPending: { count: 1, amountPaise: 2500 },
        failed: { count: 2, amountPaise: 4500 },
      });
      expect(labels(await inMarch({ status: 'problem', kind: 'REFUND' }))).toEqual(['r3', 'r2']);
      expect(labels(await inMarch({ status: 'problem', method: 'RAZORPAY' }))).toEqual(['r2', 'p3']);
    });

    it('filters by IST date, whole days, both ends included', async () => {
      // 23:59:59.999 IST on the 14th is in; the first instant of the 15th is not.
      expect(labels(await list({ from: '2020-03-14', to: '2020-03-14' }))).toEqual(['p5', 'r4', 'r3']);
      expect(labels(await list({ from: '2020-03-15', to: '2020-03-15' }))).toEqual(['p6']);
      expect(labels(await list({ from: '2020-03-10', to: '2020-03-10' }))).toEqual(['p2', 'p1']);
      expect(labels(await list({ from: '2020-03-13', to: '2020-03-14' }))).toEqual(['p5', 'r4', 'r3', 'r2']);
      expect(labels(await list({ from: '2020-03-15', to: '2020-03-31' }))).toEqual(['p6']);
      expect(labels(await list({ to: '2020-03-10', from: '2020-01-01' }))).toEqual(['p2', 'p1']);
      expect((await list({ from: '2020-04-01', to: '2020-04-30' }).expect(200)).body.total).toBe(0);
      const backwards = await list({ from: '2020-03-15', to: '2020-03-14' }).expect(400);
      expect(backwards.body.code).toBe('INVALID_DATE_RANGE');
      const unreal = await list({ from: '2020-02-30' }).expect(400);
      expect(unreal.body.code).toBe('INVALID_DATE');
    });

    it('searches by order number, or by the customer\'s phone or contact phone', async () => {
      expect(labels(await inMarch({ search: 'LGR0002' }))).toEqual(['p4', 'p3']);
      expect(labels(await inMarch({ search: ' lgr0001 ' }))).toEqual(['r2', 'r1', 'p2', 'p1']);
      // Sign-in number, in any way a person writes it.
      for (const typed of ['9700000001', '+91 97000 00001', '09700000001']) {
        expect(labels(await inMarch({ search: typed }))).toEqual(['r2', 'r1', 'p4', 'p3', 'p2', 'p1']);
      }
      // The number typed at checkout, when there is no sign-in number.
      expect(labels(await inMarch({ search: '9700000002' }))).toEqual(['p6', 'p5', 'r4', 'r3']);
      // Part of a number, as typed so far.
      expect((await inMarch({ search: '970000' }).expect(200)).body.total).toBe(10);
      expect((await inMarch({ search: '0000002' }).expect(200)).body.total).toBe(4);
      // Letters, % and _ are only ever literal text.
      expect((await inMarch({ search: '%' }).expect(200)).body.total).toBe(0);
      expect((await inMarch({ search: 'LGR000_' }).expect(200)).body.total).toBe(0);
      expect((await inMarch({ search: "x'; DROP TABLE payments; --" }).expect(200)).body.total).toBe(0);
      // Search, filters and totals work together.
      const combined = await inMarch({ search: '9700000001', status: 'problem' }).expect(200);
      expect(labels(combined)).toEqual(['r2', 'p3']);
      expect(combined.body.totals.failed).toEqual({ count: 1, amountPaise: 3000 });
    });

    describe('CSV export', () => {
      const rows = (text: string) => text.replace('﻿', '').split('\r\n').slice(0, -1);
      const HEADER = 'Time (IST),Type,Status,Method,Amount (INR),Order,Customer,Phone,Reference,Note';
      const exportOf = (query: Record<string, string | number> = {}, phone = PHONES.admin) =>
        http.get(`${ledger}/export`).set(bearer(phone)).query(query);

      it('downloads the filtered list as a spreadsheet-safe file', async () => {
        const res = await exportOf(march).expect(200);
        expect(res.headers['content-type']).toBe('text/csv; charset=utf-8');
        expect(res.headers['content-disposition']).toMatch(/^attachment; filename="payments-ledger-\d{4}-\d{2}-\d{2}\.csv"$/);
        expect(res.headers['cache-control']).toBe('no-store');
        expect(res.headers['x-export-rows']).toBe('10');
        expect(res.headers['x-export-truncated']).toBe('false');
        expect(res.text.charCodeAt(0)).toBe(0xfeff);

        const lines = rows(res.text);
        expect(lines).toHaveLength(11);
        expect(lines[0]).toBe(HEADER);
        // Newest first; IST wall-clock time; rupees; a customer's name that is a formula is defused and quoted.
        expect(lines[1]).toBe('2020-03-15 00:00:00,PAYMENT,CAPTURED,CASH,8.00,LGR0003,"\'@Contact ""Only"", Esq",97000 00002,,');
        expect(lines[3]).toBe('2020-03-14 14:30:00,REFUND,PROCESSED,CASH,10.00,LGR0003,"\'@Contact ""Only"", Esq",97000 00002,,\'=1+1 returned at the door');
        expect(lines[4]).toBe('2020-03-14 10:30:00,REFUND,FAILED,BANK_TRANSFER,15.00,LGR0003,"\'@Contact ""Only"", Esq",97000 00002,,Refund to bank | Failed: Account closed');
        expect(lines[10]).toBe('2020-03-10 10:00:00,PAYMENT,CAPTURED,RAZORPAY,120.00,LGR0001,Ledger Lata,97000 00001,pay_ledger_1,');
        expect(res.text).not.toContain(LEAK);
        // No cell in the file starts with a character a spreadsheet would run.
        for (const line of lines.slice(1)) expect(line).not.toMatch(/(^|,)[=+\-@]/);
      });

      it('applies the list\'s filters', async () => {
        const problems = await exportOf({ ...march, status: 'problem' }).expect(200);
        expect(rows(problems.text).slice(1).map((l) => l.split(',')[2])).toEqual(['FAILED', 'PENDING', 'FAILED']);
        const mine = await exportOf({ ...march, search: '9700000001', kind: 'REFUND' }).expect(200);
        expect(rows(mine.text)).toHaveLength(3);
        const empty = await exportOf({ from: '2020-04-01', to: '2020-04-02' }).expect(200);
        expect(rows(empty.text)).toEqual([HEADER]);
        await exportOf({ from: '2020-03-15', to: '2020-03-14' }).expect(400);
        await exportOf({ status: 'bogus' }).expect(400);
      });

      it('holds at most 10,000 entries and says when it left some out', async () => {
        const customer = await prisma.user.findFirstOrThrow({ where: { phone: '+919700000001' } });
        const capOrder = await prisma.order.create({ data: orderRow(customer.id, 'LGRCAP1') });
        // One entry a minute from 2019-01-01 00:00 UTC (05:30 IST).
        const seed = (count: number, from: string) => prisma.$executeRaw`
          INSERT INTO payments (id, order_id, provider, status, amount_paise, captured_at, created_at, updated_at)
          SELECT gen_random_uuid(), ${capOrder.id}::uuid, 'CASH'::"PaymentProvider", 'CAPTURED'::"PaymentRecordStatus", 100, ts, ts, ts
          FROM generate_series(${from}::timestamp, ${from}::timestamp + (${count}::int - 1) * interval '1 minute', interval '1 minute') AS ts`;

        await seed(10_000, '2019-01-01 00:00:00');
        const exact = await exportOf({ search: 'LGRCAP1' }).expect(200);
        expect(exact.headers['x-export-rows']).toBe('10000');
        expect(exact.headers['x-export-truncated']).toBe('false');
        expect(rows(exact.text)).toHaveLength(10_001);

        await seed(1, '2019-02-01 00:00:00');
        const over = await exportOf({ search: 'LGRCAP1' }).expect(200);
        expect(over.headers['x-export-rows']).toBe('10000');
        expect(over.headers['x-export-truncated']).toBe('true');
        const lines = rows(over.text);
        expect(lines).toHaveLength(10_001);
        // The newest entries are kept; the single oldest one is what was left out.
        expect(lines[1]).toMatch(/^2019-02-01 05:30:00,/);
        expect(over.text).toContain('2019-01-01 05:31:00,');
        expect(over.text).not.toContain('2019-01-01 05:30:00,');

        // The list still counts all of them, so the admin can warn before downloading.
        const page = await list({ search: 'LGRCAP1', pageSize: 1 }).expect(200);
        expect(page.body.total).toBe(10_001);
        expect(page.body.totals.captured).toEqual({ count: 10_001, amountPaise: 1_000_100 });
      }, 60_000);
    });
  });

  describe('care notes and photos', () => {
    // Each test books into a window of its own, far from the ones other tests fill (a window takes a limited number of pickups).
    let windowDay = 4;
    beforeEach(() => {
      windowDay += 1;
    });
    const STORAGE = 'http://localhost:4999/uploads';
    const customer = bearer(PHONES.customer);
    let customerId: string;
    let otherId: string;
    let driverOrderId: string;
    let driverPhotos: string[];

    const draft = (extra: Record<string, unknown> = {}) => ({
      items: [{ catalogItemId: shirtId, quantity: 1 }],
      pickupDate: addDays(tomorrow, windowDay), pickupSlot: 'NOON', deliveryDate: addDays(tomorrow, windowDay + 2), deliverySlot: 'EVENING',
      pickupAddressId: addressId, paymentMethod: 'COD', ...extra,
    });
    const place = (extra: Record<string, unknown> = {}, key?: string) => {
      const req = http.post('/v1/orders').set(customer);
      return (key ? req.set('Idempotency-Key', key) : req).send(draft(extra));
    };
    // The upload route allows 6 requests a minute, so most photos are recorded directly and only a few go through it.
    let uploadedAt = Date.now();
    const photo = async (userId = customerId): Promise<string> => {
      const key = `care/${userId}/${randomUUID()}.webp`;
      await prisma.orderCarePhoto.create({ data: { userId, key, createdAt: new Date((uploadedAt += 10)) } });
      return `${STORAGE}/${key}`;
    };

    beforeAll(async () => {
      customerId = (await http.get('/v1/me').set(customer).expect(200)).body.id;
      // Signed in by the "hides other customers’ orders" test.
      otherId = (await http.get('/v1/me').set(bearer(PHONES.otherCustomer)).expect(200)).body.id;
    });

    it('takes a care note without photos, trimmed, and keeps it apart from the pickup note', async () => {
      const res = await place({ careNote: '  Stain on the collar of the white shirt  ', instructions: 'Gate code 4410' }).expect(201);
      expect(res.body).toMatchObject({ careNote: 'Stain on the collar of the white shirt', carePhotoUrls: [], instructions: 'Gate code 4410' });
      const stored = await prisma.order.findUniqueOrThrow({ where: { id: res.body.id } });
      expect(stored).toMatchObject({ careNote: 'Stain on the collar of the white shirt', instructions: 'Gate code 4410' });
      expect((await place({ careNote: '   ' }).expect(201)).body).toMatchObject({ careNote: null, carePhotoUrls: [] });
      expect((await place().expect(201)).body).toMatchObject({ careNote: null, carePhotoUrls: [] });
      const long = await place({ careNote: 'a'.repeat(501) }).expect(400);
      expect(long.body.message).toEqual(expect.arrayContaining([expect.stringContaining('careNote')]));
      expect((await place({ careNote: 'a'.repeat(500) }).expect(201)).body.careNote).toHaveLength(500);
    });

    it('accepts a cleaned photo from a customer, refuses files that are not images, and leaves report photos alone', async () => {
      const reportPhotos = await prisma.issuePhoto.count();
      const image = await sharp({ create: { width: 30, height: 20, channels: 3, background: '#654321' } }).png().toBuffer();
      const res = await http.post('/v1/me/uploads/care-photos').set(customer).attach('file', image, 'stain.png').expect(201);
      expect(res.body.url).toContain(`/care/${customerId}/`);
      expect(res.body.url).toMatch(/\.webp$/);
      expect(res.body).toMatchObject({ width: 30, height: 20 });
      const row = await prisma.orderCarePhoto.findFirstOrThrow({ where: { key: res.body.url.split('/uploads/')[1] } });
      expect(row).toMatchObject({ userId: customerId, orderId: null });
      expect(await prisma.issuePhoto.count()).toBe(reportPhotos);

      const fake = await http.post('/v1/me/uploads/care-photos').set(customer).attach('file', Buffer.from('not an image'), 'fake.jpg').expect(400);
      expect(fake.body.code).toBe('INVALID_IMAGE');
      await http.post('/v1/me/uploads/care-photos').attach('file', image, 'stain.png').expect(401);
      await http.post('/v1/me/uploads/care-photos').set(bearer(PHONES.admin)).attach('file', image, 'stain.png').expect(403);
    });

    it('stops at 20 care photos a day for each customer', async () => {
      // Another customer, whose photos nothing else here depends on.
      await prisma.orderCarePhoto.createMany({ data: Array.from({ length: 20 }, (_, i) => ({ userId: otherId, key: `care/${otherId}/cap-${i}.webp` })) });
      const image = await sharp({ create: { width: 10, height: 10, channels: 3, background: '#112233' } }).png().toBuffer();
      const capped = await http.post('/v1/me/uploads/care-photos').set(bearer(PHONES.otherCustomer)).attach('file', image, 'one-more.png').expect(429);
      expect(capped.body.code).toBe('PHOTO_LIMIT');
      expect(await prisma.orderCarePhoto.count({ where: { userId: otherId } })).toBe(20);
      // The first customer is not held back by it.
      await http.post('/v1/me/uploads/care-photos').set(customer).attach('file', image, 'mine.png').expect(201);
      await prisma.orderCarePhoto.deleteMany({ where: { userId: otherId } });
    });

    it('attaches up to 3 of the customer’s own photos to the order, oldest first', async () => {
      const [a, b, c] = [await photo(), await photo(), await photo()];
      const res = await place({ careNote: 'Silk saree: stain on the pallu', carePhotoUrls: [a, b, c] }).expect(201);
      expect(res.body.carePhotoUrls).toEqual([a, b, c]);
      const rows = await prisma.orderCarePhoto.findMany({ where: { orderId: res.body.id } });
      expect(rows).toHaveLength(3);
      expect(rows.every((r) => r.userId === customerId)).toBe(true);
      const mine = await http.get(`/v1/orders/${res.body.id}`).set(customer).expect(200);
      expect(mine.body).toMatchObject({ careNote: 'Silk saree: stain on the pallu', carePhotoUrls: [a, b, c] });
      const listed = await http.get('/v1/orders').set(customer).expect(200);
      expect(listed.body.items.find((o: { id: string }) => o.id === res.body.id).carePhotoUrls).toEqual([a, b, c]);
    });

    it('refuses another customer’s photo, a photo already used, a report photo, a made-up address and more than 3', async () => {
      const before = await prisma.order.count();
      const used = await prisma.orderCarePhoto.findFirstOrThrow({ where: { userId: customerId, orderId: { not: null } } });
      const theirs = await photo(otherId);
      const mine = await photo();
      const refusals = [
        theirs,
        mine.replace(customerId, otherId),
        `${STORAGE}/issues/${customerId}/${randomUUID()}.webp`,
        `${STORAGE}/${used.key}`,
        `${STORAGE}/care/${customerId}/${randomUUID()}.webp`,
        `https://example.com/${mine.split('/uploads/')[1]}`,
      ];
      for (const url of refusals) {
        const res = await place({ careNote: 'x', carePhotoUrls: [url] }).expect(400);
        expect(res.body.code).toBe('INVALID_PHOTO');
      }
      const invalid = expect.arrayContaining([expect.stringContaining('carePhotoUrls')]);
      expect((await place({ carePhotoUrls: [mine, mine] }).expect(400)).body.message).toEqual(invalid);
      const four = [mine, await photo(), await photo(), await photo()];
      expect((await place({ carePhotoUrls: four }).expect(400)).body.message).toEqual(invalid);
      // Nothing was placed, and the customer's photo is still free to use.
      expect(await prisma.order.count()).toBe(before);
      expect((await place({ carePhotoUrls: [mine] }).expect(201)).body.carePhotoUrls).toEqual([mine]);
      // One photo goes to one order: the same URL on a second order is refused.
      expect((await place({ carePhotoUrls: [mine] }).expect(400)).body.code).toBe('INVALID_PHOTO');
    });

    it('does not place two orders when the app retries, and does not replay a retry with a changed note or photos', async () => {
      const [a, b] = [await photo(), await photo()];
      const key = 'care-retry-20261117';
      const first = await place({ careNote: 'Colours may run', carePhotoUrls: [a] }, key).expect(201);
      const replay = await place({ careNote: 'Colours may run', carePhotoUrls: [a] }, key).expect(201);
      expect(replay.body.id).toBe(first.body.id);
      expect(replay.headers['idempotent-replayed']).toBe('true');
      expect(replay.body).toMatchObject({ careNote: 'Colours may run', carePhotoUrls: [a] });
      expect(await prisma.order.count({ where: { customerId, idempotencyKey: key } })).toBe(1);
      expect(await prisma.orderCarePhoto.count({ where: { orderId: first.body.id } })).toBe(1);
      // Spaces around the note are not a different request.
      expect((await place({ careNote: ' Colours may run ', carePhotoUrls: [a] }, key).expect(201)).body.id).toBe(first.body.id);
      const changes = [
        { careNote: 'Wash separately', carePhotoUrls: [a] },
        { careNote: 'Colours may run', carePhotoUrls: [a, b] },
        { careNote: 'Colours may run' },
        { carePhotoUrls: [a] },
        {},
      ];
      for (const changed of changes) {
        const res = await place(changed, key).expect(409);
        expect(res.body.code).toBe('IDEMPOTENCY_KEY_REUSED');
      }
      // Without a care note the request is the one that was sent before care notes existed.
      const plain = await place({}, 'care-retry-plain-1').expect(201);
      expect((await place({}, 'care-retry-plain-1').expect(201)).body.id).toBe(plain.body.id);
      expect((await place({ careNote: '' }, 'care-retry-plain-1').expect(201)).body.id).toBe(plain.body.id);
      expect((await place({ careNote: 'Starch' }, 'care-retry-plain-1').expect(409)).body.code).toBe('IDEMPOTENCY_KEY_REUSED');
    });

    it('shows the note and the photos to the customer, to staff and to the assigned partner only', async () => {
      driverPhotos = [await photo(), await photo()];
      const placed = await place({ careNote: 'Embroidered kurta: handle with care', carePhotoUrls: driverPhotos }).expect(201);
      driverOrderId = placed.body.id;
      const expected = { careNote: 'Embroidered kurta: handle with care', carePhotoUrls: driverPhotos };

      expect((await http.get(`/v1/admin/orders/${driverOrderId}`).set(bearer(PHONES.admin)).expect(200)).body).toMatchObject(expected);
      const adminList = await http.get('/v1/admin/orders').set(bearer(PHONES.admin)).query({ search: placed.body.orderNumber }).expect(200);
      expect(adminList.body.items[0]).toMatchObject(expected);

      // Nobody else sees it: another customer, and a partner who does not hold the order.
      await http.get(`/v1/orders/${driverOrderId}`).set(bearer(PHONES.otherCustomer)).expect(404);
      await http.get(`/v1/driver/orders/${driverOrderId}`).set(bearer(PHONES.driver1)).expect(404);

      await http.post(`/v1/admin/orders/${driverOrderId}/assign`).set(bearer(PHONES.admin)).send({ leg: 'PICKUP', driverId: driver1Id }).expect(200);
      expect((await http.get(`/v1/driver/orders/${driverOrderId}`).set(bearer(PHONES.driver1)).expect(200)).body).toMatchObject(expected);
      const tasks = await http.get('/v1/driver/tasks').set(bearer(PHONES.driver1)).expect(200);
      expect(tasks.body.find((o: { id: string }) => o.id === driverOrderId)).toMatchObject(expected);
      await http.get(`/v1/driver/orders/${driverOrderId}`).set(bearer(PHONES.driver2)).expect(404);
    });

    it('keeps the note and photos when the order is cancelled', async () => {
      const moved = await http.post(`/v1/admin/orders/${driverOrderId}/status`).set(bearer(PHONES.admin)).send({ status: 'CANCELLED', note: 'Test finished' }).expect(200);
      expect(moved.body).toMatchObject({ careNote: 'Embroidered kurta: handle with care', carePhotoUrls: driverPhotos });
      expect((await http.get(`/v1/orders/${driverOrderId}`).set(customer).expect(200)).body.carePhotoUrls).toEqual(driverPhotos);
    });

    it('takes a care note on a phone order, but no photos', async () => {
      const staff = bearer(PHONES.admin);
      const phone = { ...draft({ careNote: '  Delicate silk, please iron on low heat ' }), customerId };
      const res = await http.post('/v1/admin/orders').set(staff).send(phone).expect(201);
      expect(res.body).toMatchObject({ careNote: 'Delicate silk, please iron on low heat', carePhotoUrls: [], source: 'ADMIN' });
      await http.post('/v1/admin/orders').set(staff).send({ ...phone, carePhotoUrls: [await photo()] }).expect(400);
      // The same draft retried with a changed note is not replayed.
      const key = 'staff-care-retry-1';
      const first = await http.post('/v1/admin/orders').set(staff).set('Idempotency-Key', key).send(phone).expect(201);
      expect((await http.post('/v1/admin/orders').set(staff).set('Idempotency-Key', key).send(phone).expect(201)).body.id).toBe(first.body.id);
      const changed = await http.post('/v1/admin/orders').set(staff).set('Idempotency-Key', key).send({ ...phone, careNote: 'Something else' }).expect(409);
      expect(changed.body.code).toBe('IDEMPOTENCY_KEY_REUSED');
    });
  });

  describe('private photos: signed links', () => {
    const STORAGE = 'http://localhost:4999/uploads';
    const customer = bearer(PHONES.customer);
    let api: string;
    let customerId: string;
    let orderId: string;
    let careKey: string;

    const link = (url: string) => {
      const u = new URL(url);
      return { path: `${u.pathname}${u.search}`, key: u.pathname.replace('/v1/photos/', ''), exp: u.searchParams.get('exp')!, sig: u.searchParams.get('sig')! };
    };

    beforeAll(async () => {
      api = `http://127.0.0.1:${(app.getHttpServer().address() as { port: number }).port}`;
      configurePhotoLinks({ STORAGE_PUBLIC_BASE_URL: STORAGE }, { apiBaseUrl: api, secret: Buffer.from('e2e-photo-secret'), ttlSeconds: 600 });
      customerId = (await http.get('/v1/me').set(customer).expect(200)).body.id;
      careKey = `care/${customerId}/${randomUUID()}.webp`;
      await prisma.orderCarePhoto.create({ data: { userId: customerId, key: careKey } });
    });

    afterAll(() => configurePhotoLinks({ STORAGE_PUBLIC_BASE_URL: STORAGE }, null));

    it('gives the customer a signed link to their own care photo, accepts it back on the order, and opens it', async () => {
      const sent = photoUrl(careKey);
      expect(sent.startsWith(`${api}/v1/photos/${careKey}?exp=`)).toBe(true);
      const res = await http
        .post('/v1/orders')
        .set(customer)
        .send({
          items: [{ catalogItemId: shirtId, quantity: 1 }],
          pickupDate: addDays(tomorrow, 2), pickupSlot: 'NOON', deliveryDate: addDays(tomorrow, 4), deliverySlot: 'EVENING',
          pickupAddressId: addressId, paymentMethod: 'COD', careNote: 'Stain', carePhotoUrls: [sent],
        })
        .expect(201);
      orderId = res.body.id;
      const shown = link(res.body.carePhotoUrls[0]);
      expect(shown.key).toBe(careKey);
      const opened = await http.get(shown.path).expect(302);
      expect(opened.headers.location).toBe(`${STORAGE}/${careKey}`);
      expect(opened.headers['cache-control']).toBe('private, no-store');
      // Anyone holding a valid link can open it until it expires, so links only go to people allowed to see the order.
      const mine = await http.get(`/v1/orders/${orderId}`).set(customer).expect(200);
      expect(link(mine.body.carePhotoUrls[0]).key).toBe(careKey);
      expect((await http.get(`/v1/admin/orders/${orderId}`).set(bearer(PHONES.admin)).expect(200)).body.carePhotoUrls[0]).toContain('/v1/photos/');
    });

    it('gives no link to another customer or a partner who does not hold the order, and refuses forged or old links', async () => {
      await http.get(`/v1/orders/${orderId}`).set(bearer(PHONES.otherCustomer)).expect(404);
      await http.get(`/v1/driver/orders/${orderId}`).set(bearer(PHONES.driver2)).expect(404);

      const { exp, sig } = link(photoUrl(careKey));
      // The bare path, a signature for another photo, a changed expiry and a made-up signature.
      expect((await http.get(`/v1/photos/${careKey}`).expect(403)).body.code).toBe('INVALID_PHOTO_LINK');
      const otherKey = `care/${customerId}/${randomUUID()}.webp`;
      await http.get(`/v1/photos/${otherKey}?exp=${exp}&sig=${sig}`).expect(403);
      await http.get(`/v1/photos/${careKey}?exp=${Number(exp) + 86_400}&sig=${sig}`).expect(403);
      await http.get(`/v1/photos/${careKey}?exp=${exp}&sig=${'A'.repeat(43)}`).expect(403);
      const old = link(photoUrl(careKey, Date.now() - 3_600_000));
      expect((await http.get(old.path).expect(410)).body.code).toBe('PHOTO_LINK_EXPIRED');
      // Only customer photos are served here; nothing else in storage, and no path tricks.
      await http.get(`/v1/photos/banner/2026/10/${randomUUID()}.webp?exp=${exp}&sig=${sig}`).expect(404);
      await http.get(`/v1/photos/care/${customerId}/..%2F..%2Fbanner.webp?exp=${exp}&sig=${sig}`).expect(404);
    });

    it('signs pickup photos for the assigned partner, staff and the customer', async () => {
      await http.post(`/v1/admin/orders/${orderId}/assign`).set(bearer(PHONES.admin)).send({ leg: 'PICKUP', driverId: driver1Id }).expect(200);
      const image = await sharp({ create: { width: 20, height: 20, channels: 3, background: '#335577' } }).jpeg().toBuffer();
      const up = await http.post('/v1/driver/uploads/pickup-photos').set(bearer(PHONES.driver1)).attach('file', image, 'door.jpg').expect(201);
      expect(link(up.body.url).key).toBe(up.body.key);
      const saved = await http.put(`/v1/driver/orders/${orderId}/pickup-photos`).set(bearer(PHONES.driver1)).send({ photoKeys: [up.body.key] }).expect(200);
      expect(link(saved.body.intake.photoUrls[0]).key).toBe(up.body.key);
      await http.get(link(saved.body.intake.photoUrls[0]).path).expect(302);
      const seen = await http.get(`/v1/orders/${orderId}`).set(customer).expect(200);
      expect(link(seen.body.intake.photoUrls[0]).key).toBe(up.body.key);
      await http.get(`/v1/driver/orders/${orderId}`).set(bearer(PHONES.driver2)).expect(404);
      await http.post(`/v1/admin/orders/${orderId}/status`).set(bearer(PHONES.admin)).send({ status: 'CANCELLED', note: 'Test finished' }).expect(200);
    });

    it('keeps report photos as plain storage URLs and signs them for the customer and staff only', async () => {
      const key = `issues/${customerId}/${randomUUID()}.webp`;
      await prisma.issuePhoto.create({ data: { userId: customerId, key } });
      const created = await http
        .post(`/v1/orders/${orderId}/issues`)
        .set(customer)
        .send({ category: 'DAMAGED', description: 'Torn sleeve', photoUrls: [photoUrl(key)] })
        .expect(201);
      expect(link(created.body.photoUrls[0]).key).toBe(key);
      const stored = await prisma.orderIssue.findUniqueOrThrow({ where: { id: created.body.id } });
      expect(stored.photoUrls).toEqual([`${STORAGE}/${key}`]);
      expect(link((await http.get(`/v1/admin/issues/${created.body.id}`).set(bearer(PHONES.admin)).expect(200)).body.photoUrls[0]).key).toBe(key);
      await http.get(`/v1/me/issues/${created.body.id}`).set(bearer(PHONES.otherCustomer)).expect(404);
      // The same photo twice, once as a link and once as the plain URL, is still one photo.
      const twice = await http
        .post(`/v1/orders/${orderId}/issues`)
        .set(customer)
        .send({ category: 'DAMAGED', description: 'Again', photoUrls: [photoUrl(key), `${STORAGE}/${key}`] })
        .expect(400);
      expect(twice.body.code).toBe('INVALID_PHOTO');
    });
  });

  describe('promo caps, push campaigns and the re-order reminder', () => {
    const admin = bearer(PHONES.admin);
    const image = 'https://cdn.example.com/offer.webp';
    let seq = 0;
    async function customer(name: string, opts: { pincode?: string; device?: string } = {}) {
      seq += 1;
      const digits = `98020${String(seq).padStart(5, '0')}`;
      const user = await prisma.user.create({ data: { firebaseUid: `dev-91${digits}`, phone: `+91${digits}`, name, role: 'CUSTOMER' } });
      if (opts.pincode) {
        await prisma.address.create({
          data: { userId: user.id, houseNo: '1', street: 'Main Road', city: 'Hyderabad', state: 'Telangana', pincode: opts.pincode },
        });
      }
      if (opts.device) await prisma.device.create({ data: { userId: user.id, fcmToken: opts.device, platform: 'ANDROID', app: 'CUSTOMER' } });
      return { id: user.id, digits };
    }

    beforeAll(() => {
      firebase.messaging = fcm;
      fcm.reset();
    });

    afterAll(() => {
      firebase.messaging = null;
      fcm.reset();
    });

    it('stops a capped promo code once it has been used that many times, and hides it from the app', async () => {
      const created = await http
        .post('/v1/admin/promotions')
        .set(admin)
        .send({ code: 'FIRST1', title: 'Free pickup', discountType: 'FLAT', discountValue: 100, maxRedemptions: 1, validFrom: new Date(Date.now() - 60_000), validTo: new Date(Date.now() + 86_400_000) })
        .expect(201);
      expect(created.body).toMatchObject({ maxRedemptions: 1, redemptions: 0, remainingRedemptions: 1 });
      const items = [{ catalogItemId: shirtId, quantity: 5 }];
      const before = await http.post('/v1/orders/quote').set(bearer(PHONES.otherCustomer)).send({ items, promoCode: 'FIRST1' }).expect(200);
      expect(before.body.promoError).toBeNull();
      expect((await http.get('/v1/promotions').expect(200)).body.map((p: { code: string }) => p.code)).toContain('FIRST1');

      await prisma.order.update({ where: { id: order1Id }, data: { promotionId: created.body.id } });

      const after = await http.post('/v1/orders/quote').set(bearer(PHONES.otherCustomer)).send({ items, promoCode: 'FIRST1' }).expect(200);
      expect(after.body.promoError).toBe('PROMO_EXPIRED');
      expect((await http.get('/v1/promotions').expect(200)).body.map((p: { code: string }) => p.code)).not.toContain('FIRST1');
      const listed = (await http.get('/v1/admin/promotions').set(admin).expect(200)).body.find((p: { code: string }) => p.code === 'FIRST1');
      expect(listed).toMatchObject({ redemptions: 1, remainingRedemptions: 0 });
      await prisma.order.update({ where: { id: order1Id }, data: { promotionId: null } });
    });

    it('counts an audience and sends a campaign with its image and link to that area only', async () => {
      const near = await customer('Near', { pincode: '500074', device: 'tok-near' });
      await customer('Near, no app', { pincode: '500074' });
      const far = await customer('Far', { pincode: '500001', device: 'tok-far' });

      const count = await http.post('/v1/admin/campaigns/audience-count').set(admin).send({ audience: 'AREA', pincodes: ['500074'] }).expect(200);
      expect(count.body).toEqual({ customers: 2, reachable: 1 });

      const res = await http
        .post('/v1/admin/campaigns')
        .set(admin)
        .send({ title: 'Free pickup this week', body: 'Book by Sunday.', imageUrl: image, link: '/offers', audience: 'AREA', pincodes: ['500074'] })
        .expect(201);
      await waitFor(async () => (await prisma.campaign.findUniqueOrThrow({ where: { id: res.body.id } })).status === 'SENT');
      const sent = (await http.get('/v1/admin/campaigns').set(admin).expect(200)).body.find((c: { id: string }) => c.id === res.body.id);
      expect(sent).toMatchObject({ recipientCount: 2, deliveredCount: 1, failedCount: 0, noDeviceCount: 1, createdByName: expect.any(String) });

      const push = fcm.sent.find((p) => p.data?.campaignId === res.body.id);
      expect(push).toMatchObject({ tokens: ['tok-near'], title: 'Free pickup this week', imageUrl: image, data: { type: 'campaign', link: '/offers', imageUrl: image } });
      const inbox = await prisma.notification.findFirstOrThrow({ where: { userId: near.id, type: 'campaign' } });
      expect(inbox.data).toMatchObject({ campaignId: res.body.id, link: '/offers', imageUrl: image });
      expect(await prisma.notification.count({ where: { userId: far.id, type: 'campaign' } })).toBe(0);
    });

    it('targets customers who never ordered, and those who stopped ordering', async () => {
      const fresh = await customer('Never ordered', { device: 'tok-fresh' });
      const never = await http.post('/v1/admin/campaigns/audience-count').set(admin).send({ audience: 'NEVER_ORDERED' }).expect(200);
      expect(never.body.reachable).toBeGreaterThanOrEqual(1);
      const inactive = await http.post('/v1/admin/campaigns/audience-count').set(admin).send({ audience: 'INACTIVE', inactiveDays: 30 }).expect(200);
      // Everyone else in this suite ordered today, so nobody has been away 30 days.
      expect(inactive.body).toEqual({ customers: 0, reachable: 0 });
      expect(fresh.id).toBeTruthy();
    });

    it('holds a scheduled campaign until its time, and a cancelled one never sends', async () => {
      const later = new Date(Date.now() + 3_600_000);
      const res = await http
        .post('/v1/admin/campaigns')
        .set(admin)
        .send({ title: 'Weekend offer', body: 'Starts Saturday.', audience: 'ALL', scheduledAt: later })
        .expect(201);
      expect(res.body).toMatchObject({ status: 'SCHEDULED', recipientCount: 0 });
      expect(jobs.has('campaigns-send', (d) => d.campaignId === res.body.id)).toBe(true);

      const cancelled = await http.post(`/v1/admin/campaigns/${res.body.id}/cancel`).set(admin).expect(200);
      expect(cancelled.body.status).toBe('CANCELLED');
      await jobs.run('campaigns-send', (d) => d.campaignId === res.body.id);
      expect(fcm.sent.some((p) => p.data?.campaignId === res.body.id)).toBe(false);
      expect((await http.post(`/v1/admin/campaigns/${res.body.id}/cancel`).set(admin).expect(409)).body.code).toBe('CAMPAIGN_NOT_SCHEDULED');
    });

    it('sends a test to one phone, and refuses bad links, missing PIN codes and non-staff', async () => {
      const tester = await customer('Tester', { device: 'tok-tester' });
      const test = await http
        .post('/v1/admin/campaigns/test')
        .set(admin)
        .send({ phone: tester.digits, title: 'Test', body: 'Only you see this.', audience: 'ALL', link: 'https://irondost.in/get' })
        .expect(200);
      expect(test.body).toEqual({ delivered: true, devices: 1 });
      expect(fcm.sent.at(-1)).toMatchObject({ tokens: ['tok-tester'], title: 'Test' });

      await http.post('/v1/admin/campaigns').set(admin).send({ title: 'x', body: 'y', audience: 'ALL', link: 'javascript:alert(1)' }).expect(400);
      await http.post('/v1/admin/campaigns').set(admin).send({ title: 'x', body: 'y', audience: 'AREA' }).expect(400);
      await http.post('/v1/admin/campaigns/test').set(admin).send({ phone: '9999999990', title: 'x', body: 'y', audience: 'ALL' }).expect(404);
      await http.get('/v1/admin/campaigns').set(bearer(PHONES.customer)).expect(403);
    });

    it('reminds a customer a week after delivery, unless they have booked again', async () => {
      const quiet = await customer('Quiet', { device: 'tok-quiet' });
      const campaigns = app.get(CampaignsService);
      await campaigns.reorderNudge({ orderId: order1Id, customerId: quiet.id, deliveredAt: new Date(Date.now() - 86_400_000).toISOString() });
      expect(await prisma.notification.count({ where: { userId: quiet.id, type: 'reorder' } })).toBe(1);
      expect(fcm.sent.at(-1)).toMatchObject({ tokens: ['tok-quiet'], data: { type: 'reorder', link: '/catalogue' } });

      const busy = await prisma.user.findFirstOrThrow({ where: { phone: `+91${PHONES.customer}` } });
      await campaigns.reorderNudge({ orderId: order1Id, customerId: busy.id, deliveredAt: new Date('2000-01-01').toISOString() });
      expect(await prisma.notification.count({ where: { userId: busy.id, type: 'reorder' } })).toBe(0);
    });
  });

  describe('release 2.2: turnaround, referral, rating, intake, settings, insights', () => {
    const superAdmin = bearer(PHONES.superAdmin);
    const admin = bearer(PHONES.admin);
    let seq = 0;
    let ironId: string;
    let laundryId: string;
    let ironItem: string;
    let laundryItem: string;

    async function customer(name: string, opts: { phone?: string | null; contactPhone?: string; device?: string } = {}) {
      seq += 1;
      const digits = `98030${String(seq).padStart(5, '0')}`;
      const user = await prisma.user.create({
        data: {
          firebaseUid: `dev-91${digits}`,
          phone: opts.phone === undefined ? `+91${digits}` : opts.phone,
          contactPhone: opts.contactPhone ?? null,
          name,
          role: 'CUSTOMER',
        },
      });
      const address = await prisma.address.create({
        data: { userId: user.id, houseNo: '1', street: 'Main Road', area: 'Madhapur', city: 'Hyderabad', state: 'Telangana', pincode: '500081', isPrimary: true },
      });
      if (opts.device) await prisma.device.create({ data: { userId: user.id, fcmToken: opts.device, platform: 'ANDROID', app: 'CUSTOMER' } });
      return { id: user.id, auth: bearer(digits), phone: user.phone, addressId: address.id };
    }

    const basket = (catalogItemId: string, quantity: number) => [{ catalogItemId, quantity }];
    const booking = (addressId: string, items: { catalogItemId: string; quantity: number }[], extra: object = {}) => ({
      items,
      pickupDate: tomorrow,
      pickupSlot: 'MORNING',
      deliveryDate: addDays(tomorrow, 4),
      deliverySlot: 'EVENING',
      pickupAddressId: addressId,
      paymentMethod: 'COD',
      ...extra,
    });

    /** Moves an order straight to OUT_FOR_DELIVERY (the lifecycle is covered above), then staff mark it delivered. */
    async function deliver(orderId: string) {
      await prisma.order.update({ where: { id: orderId }, data: { status: 'OUT_FOR_DELIVERY', pickupDriverId: driver1Id, deliveryDriverId: driver2Id } });
      await http.post(`/v1/admin/orders/${orderId}/status`).set(admin).send({ status: 'DELIVERED', reason: 'Test: moved straight to delivery' }).expect(200);
      // Settled on the spot, so a delivered order does not stay in dues and block the customer's next booking.
      const { totalPaise } = await prisma.order.findUniqueOrThrow({ where: { id: orderId }, select: { totalPaise: true } });
      await http.post(`/v1/admin/orders/${orderId}/payments/cash`).set(admin).send({ amountPaise: totalPaise }).expect(204);
    }

    beforeAll(async () => {
      await prisma.businessSettings.update({
        where: { id: 1 },
        data: { minOrderPaise: 0, deliveryFeePaise: 0, minTurnaroundHours: 20, servicePincodes: [], serviceCenterLatitude: null, serviceCenterLongitude: null, serviceRadiusKm: null, pickupCapacityPerSlot: null },
      });
      await app.get(SettingsService).getFresh();
      firebase.messaging = fcm;
      const iron = await http.post('/v1/admin/catalog/categories').set(superAdmin).send({ name: 'Iron 2.2', slug: 'iron-22', turnaroundHours: 20 }).expect(201);
      const laundry = await http.post('/v1/admin/catalog/categories').set(superAdmin).send({ name: 'Laundry 2.2', slug: 'laundry-22', turnaroundHours: 72 }).expect(201);
      ironId = iron.body.id;
      laundryId = laundry.body.id;
      expect(laundry.body).toMatchObject({ turnaroundHours: 72, customTurnaroundHours: 72 });
      ironItem = (await http.post('/v1/admin/catalog/items').set(superAdmin).send({ categoryId: ironId, name: 'Shirt 2.2', pricePaise: 5000 }).expect(201)).body.id;
      laundryItem = (await http.post('/v1/admin/catalog/items').set(superAdmin).send({ categoryId: laundryId, name: 'Wash 2.2', pricePaise: 10000 }).expect(201)).body.id;
    });

    afterAll(() => {
      firebase.messaging = null;
    });

    describe('turnaround per service', () => {
      const firstOpen = (body: { date: string; slot: string; available: boolean }[]) => body.find((o) => o.available);

      it('opens delivery windows after the slowest service in the basket', async () => {
        const slots = (categoryIds?: string) =>
          http.get('/v1/schedule/delivery-slots').query({ pickupDate: tomorrow, pickupSlot: 'MORNING', days: 5, ...(categoryIds ? { categoryIds } : {}) }).expect(200);
        // Pickup 07:00: +20 h is 03:00 next day (next morning); +72 h is three days later, 07:00.
        expect(firstOpen((await slots(ironId)).body)).toMatchObject({ date: addDays(tomorrow, 1), slot: 'MORNING' });
        expect(firstOpen((await slots(`${ironId},${laundryId}`)).body)).toMatchObject({ date: addDays(tomorrow, 3), slot: 'MORNING' });
        expect(firstOpen((await slots(randomUUID())).body)).toMatchObject({ date: addDays(tomorrow, 1), slot: 'MORNING' });
        expect(firstOpen((await slots()).body)).toMatchObject({ date: addDays(tomorrow, 1), slot: 'MORNING' });
        const catalog = (await http.get('/v1/catalog').expect(200)).body as { id: string; turnaroundHours: number }[];
        expect(catalog.find((c) => c.id === laundryId)?.turnaroundHours).toBe(72);
      });

      it('books under the slowest service and reschedules under the order’s own turnaround', async () => {
        const c = await customer('Mixed basket');
        const items = [...basket(ironItem, 2), ...basket(laundryItem, 1)];
        const early = await http.post('/v1/orders').set(c.auth).send(booking(c.addressId, items, { deliveryDate: addDays(tomorrow, 2) })).expect(400);
        expect(early.body.code).toBe('DELIVERY_TOO_SOON');
        const placed = await http.post('/v1/orders').set(c.auth).send(booking(c.addressId, items)).expect(201);
        expect(placed.body.turnaroundHours).toBe(72);

        const moved = await http
          .get(`/v1/orders/${placed.body.id}/delivery-slots`)
          .set(c.auth)
          .query({ pickupDate: addDays(tomorrow, 1), pickupSlot: 'NOON', days: 6 })
          .expect(200);
        expect(firstOpen(moved.body)).toMatchObject({ date: addDays(tomorrow, 4), slot: 'NOON' });
        const refused = await http
          .post(`/v1/orders/${placed.body.id}/reschedule`)
          .set(c.auth)
          .send({ pickupDate: addDays(tomorrow, 1), pickupSlot: 'NOON', deliveryDate: addDays(tomorrow, 3), deliverySlot: 'EVENING' })
          .expect(400);
        expect(refused.body.code).toBe('DELIVERY_TOO_SOON');
        const other = await customer('Someone else');
        await http.get(`/v1/orders/${placed.body.id}/delivery-slots`).set(other.auth).query({ pickupDate: tomorrow, pickupSlot: 'NOON' }).expect(404);
      });
    });

    describe('Express (next day)', () => {
      const firstOpen = (body: { date: string; slot: string; available: boolean }[]) => body.find((o) => o.available);
      let washId: string;
      let dryId: string;
      let washItem: string;
      let dryItem: string;
      const slots = (categoryIds: string, express?: boolean) =>
        http.get('/v1/schedule/delivery-slots').query({ pickupDate: tomorrow, pickupSlot: 'MORNING', days: 5, categoryIds, ...(express === undefined ? {} : { express }) });

      beforeAll(async () => {
        const wash = await http.post('/v1/admin/catalog/categories').set(superAdmin).send({ name: 'Wash Express', slug: 'wash-express', turnaroundHours: 48, expressAllowed: true }).expect(201);
        const dry = await http.post('/v1/admin/catalog/categories').set(superAdmin).send({ name: 'Dry Express', slug: 'dry-express', turnaroundHours: 96 }).expect(201);
        expect(wash.body.expressAllowed).toBe(true);
        expect(dry.body.expressAllowed).toBe(false);
        washId = wash.body.id;
        dryId = dry.body.id;
        washItem = (await http.post('/v1/admin/catalog/items').set(superAdmin).send({ categoryId: washId, name: 'Shirt wash', pricePaise: 10_000 }).expect(201)).body.id;
        dryItem = (await http.post('/v1/admin/catalog/items').set(superAdmin).send({ categoryId: dryId, name: 'Suit dry clean', pricePaise: 30_000 }).expect(201)).body.id;
      });

      afterAll(async () => {
        await http.patch('/v1/admin/settings').set(superAdmin).send({ expressEnabled: false }).expect(200);
      });

      it('is off until staff switch it on, and refuses Express while off', async () => {
        const config = (await http.get('/v1/config').expect(200)).body;
        expect(config).toMatchObject({ expressEnabled: false, expressTurnaroundHours: 24, expressSurchargePercent: 50, expressMinFeePaise: 3000 });
        expect((await slots(washId, true).expect(400)).body.code).toBe('EXPRESS_NOT_AVAILABLE');
        const c = await customer('Express too early');
        const refused = await http.post('/v1/orders').set(c.auth).send(booking(c.addressId, basket(washItem, 1), { express: true })).expect(400);
        expect(refused.body.code).toBe('EXPRESS_NOT_AVAILABLE');
        const quote = await http.post('/v1/orders/quote').set(c.auth).send({ items: basket(washItem, 1) }).expect(200);
        expect(quote.body).toMatchObject({ expressAvailable: false, expressFeePaise: 0, totalPaise: 10_000 });
      });

      it('lets only a super admin change the Express settings, within bounds', async () => {
        await http.patch('/v1/admin/settings').set(admin).send({ expressEnabled: true }).expect(403);
        await http.patch('/v1/admin/settings').set(superAdmin).send({ expressTurnaroundHours: 0 }).expect(400);
        await http.patch('/v1/admin/settings').set(superAdmin).send({ expressSurchargePercent: 301 }).expect(400);
        await http.patch('/v1/admin/settings').set(superAdmin).send({ expressMinFeePaise: -1 }).expect(400);
        const saved = await http.patch('/v1/admin/settings').set(superAdmin)
          .send({ expressEnabled: true, expressTurnaroundHours: 24, expressSurchargePercent: 50, expressMinFeePaise: 3000 }).expect(200);
        expect(saved.body).toMatchObject({ expressEnabled: true, expressTurnaroundHours: 24, expressSurchargePercent: 50, expressMinFeePaise: 3000 });
        expect((await http.get('/v1/config').expect(200)).body.expressEnabled).toBe(true);
        const catalog = (await http.get('/v1/catalog').expect(200)).body as { id: string; expressAllowed: boolean }[];
        expect(catalog.find((c) => c.id === washId)?.expressAllowed).toBe(true);
        expect(catalog.find((c) => c.id === dryId)?.expressAllowed).toBe(false);
      });

      it('opens delivery windows the Express hours after pickup, only for an Express-allowed basket', async () => {
        // Pickup 07:00: standard wash (48 h) is two days later 07:00; Express (24 h) is the next morning.
        expect(firstOpen((await slots(washId).expect(200)).body)).toMatchObject({ date: addDays(tomorrow, 2), slot: 'MORNING' });
        expect(firstOpen((await slots(washId, false).expect(200)).body)).toMatchObject({ date: addDays(tomorrow, 2), slot: 'MORNING' });
        expect(firstOpen((await slots(washId, true).expect(200)).body)).toMatchObject({ date: addDays(tomorrow, 1), slot: 'MORNING' });
        expect((await slots(`${washId},${dryId}`, true).expect(400)).body.code).toBe('EXPRESS_NOT_AVAILABLE');
        expect((await http.get('/v1/schedule/delivery-slots').query({ pickupDate: tomorrow, pickupSlot: 'MORNING', express: true }).expect(400)).body.code).toBe('EXPRESS_NOT_AVAILABLE');
      });

      it('quotes the Express charge: half the items, at least ₹30, on top of the coupon-free subtotal', async () => {
        const c = await customer('Express quote');
        const quote = (body: object) => http.post('/v1/orders/quote').set(c.auth).send(body);
        expect((await quote({ items: basket(washItem, 2), express: true }).expect(200)).body).toMatchObject({
          subtotalPaise: 20_000, expressFeePaise: 10_000, totalPaise: 30_000, expressAvailable: true, canPlaceOrder: true,
        });
        await http.patch(`/v1/admin/catalog/items/${washItem}`).set(superAdmin).send({ pricePaise: 4000 }).expect(200);
        try {
          expect((await quote({ items: basket(washItem, 1), express: true }).expect(200)).body).toMatchObject({ expressFeePaise: 3000, totalPaise: 7000 });
        } finally {
          await http.patch(`/v1/admin/catalog/items/${washItem}`).set(superAdmin).send({ pricePaise: 10_000 }).expect(200);
        }
        expect((await quote({ items: basket(washItem, 2) }).expect(200)).body).toMatchObject({ expressFeePaise: 0, totalPaise: 20_000, expressAvailable: true });
        expect((await quote({ items: [...basket(washItem, 1), ...basket(dryItem, 1)] }).expect(200)).body.expressAvailable).toBe(false);
        expect((await quote({ items: [...basket(washItem, 1), ...basket(dryItem, 1)], express: true }).expect(400)).body.code).toBe('EXPRESS_NOT_AVAILABLE');
      });

      it('books an Express order for the next day with the charge on the bill; admin can list Express orders', async () => {
        const c = await customer('Express booking');
        const nextDay = { deliveryDate: addDays(tomorrow, 1), deliverySlot: 'EVENING' };
        const standard = await http.post('/v1/orders').set(c.auth).send(booking(c.addressId, basket(washItem, 2), nextDay)).expect(400);
        expect(standard.body.code).toBe('DELIVERY_TOO_SOON');
        const mixed = await http.post('/v1/orders').set(c.auth).send(booking(c.addressId, [...basket(washItem, 1), ...basket(dryItem, 1)], { ...nextDay, express: true })).expect(400);
        expect(mixed.body.code).toBe('EXPRESS_NOT_AVAILABLE');

        const placed = await http.post('/v1/orders').set(c.auth).send(booking(c.addressId, basket(washItem, 2), { ...nextDay, express: true })).expect(201);
        expect(placed.body).toMatchObject({ isExpress: true, expressFeePaise: 10_000, subtotalPaise: 20_000, totalPaise: 30_000, amountDuePaise: 30_000, turnaroundHours: 24 });
        const plain = await http.post('/v1/orders').set(c.auth).send(booking(c.addressId, basket(washItem, 2))).expect(201);
        expect(plain.body).toMatchObject({ isExpress: false, expressFeePaise: 0, totalPaise: 20_000, turnaroundHours: 48 });

        const listed = await http.get('/v1/admin/orders').set(admin).query({ express: true, customerId: c.id }).expect(200);
        expect(listed.body.items.map((o: { id: string }) => o.id)).toEqual([placed.body.id]);
        const all = await http.get('/v1/admin/orders').set(admin).query({ customerId: c.id }).expect(200);
        expect(all.body.total).toBe(2);

        // Moving it keeps the Express hours: the next day after the new pickup is fine.
        const moved = await http.get(`/v1/orders/${placed.body.id}/delivery-slots`).set(c.auth).query({ pickupDate: addDays(tomorrow, 1), pickupSlot: 'MORNING', days: 3 }).expect(200);
        expect(firstOpen(moved.body)).toMatchObject({ date: addDays(tomorrow, 2), slot: 'MORNING' });
        const rescheduled = await http.post(`/v1/orders/${placed.body.id}/reschedule`).set(c.auth)
          .send({ pickupDate: addDays(tomorrow, 1), pickupSlot: 'MORNING', deliveryDate: addDays(tomorrow, 2), deliverySlot: 'EVENING' }).expect(200);
        expect(rescheduled.body).toMatchObject({ isExpress: true, turnaroundHours: 24, totalPaise: 30_000 });
      });

      it('recomputes the Express charge when items change and keeps the order Express, even with dry cleaning added', async () => {
        const c = await customer('Express recount');
        const placed = (await http.post('/v1/orders').set(c.auth)
          .send(booking(c.addressId, basket(washItem, 2), { deliveryDate: addDays(tomorrow, 1), deliverySlot: 'EVENING', express: true })).expect(201)).body;
        const path = `/v1/admin/orders/${placed.id}`;

        // Fewer clothes: the charge follows the new subtotal at once.
        const fewer = await http.put(`${path}/items`).set(admin).send({ items: basket(washItem, 1) }).expect(200);
        expect(fewer.body).toMatchObject({ isExpress: true, subtotalPaise: 10_000, expressFeePaise: 5000, totalPaise: 15_000, turnaroundHours: 24 });

        // Dry cleaning handed over at pickup: still Express, charge on the new subtotal, the customer approves the rise.
        const items = [...basket(washItem, 1), ...basket(dryItem, 1)];
        const preview = await http.post(`${path}/items/quote`).set(admin).send({ items }).expect(200);
        expect(preview.body).toMatchObject({ subtotalPaise: 40_000, expressFeePaise: 20_000, oldExpressFeePaise: 5000, newTotalPaise: 60_000, requiresApproval: true });
        const requested = await http.put(`${path}/items`).set(admin).send({ items }).expect(200);
        const request = requested.body.adjustments[0];
        expect(request).toMatchObject({ status: 'PENDING_CUSTOMER', newTotalPaise: 60_000, expressFeePaise: 20_000 });
        expect(requested.body).toMatchObject({ expressFeePaise: 5000, totalPaise: 15_000 }); // unchanged until approved
        const approved = await http.post(`/v1/orders/${placed.id}/adjustments/${request.id}/approve`).set(c.auth).expect(200);
        expect(approved.body).toMatchObject({ isExpress: true, subtotalPaise: 40_000, expressFeePaise: 20_000, totalPaise: 60_000, turnaroundHours: 24 });
        const row = await prisma.order.findUniqueOrThrow({ where: { id: placed.id } });
        expect(row.totalPaise).toBe(row.subtotalPaise - row.discountPaise + row.deliveryFeePaise + row.expressFeePaise);
      });

      it('refunds the Express charge with everything else when a paid Express order is cancelled', async () => {
        const c = await customer('Express cancel');
        const placed = (await http.post('/v1/orders').set(c.auth)
          .send(booking(c.addressId, basket(washItem, 1), { deliveryDate: addDays(tomorrow, 1), deliverySlot: 'EVENING', express: true })).expect(201)).body;
        expect(placed).toMatchObject({ expressFeePaise: 5000, totalPaise: 15_000 });
        await prisma.order.update({ where: { id: placed.id }, data: { paidPaise: 15_000, paymentStatus: 'PAID' } });
        const cancelled = await http.post(`/v1/admin/orders/${placed.id}/status`).set(admin).send({ status: 'CANCELLED', note: 'Customer away' }).expect(200);
        expect(cancelled.body).toMatchObject({ status: 'CANCELLED', refundablePaise: 15_000 });
      });

      it('lets staff switch Express on for a category', async () => {
        const updated = await http.patch(`/v1/admin/catalog/categories/${dryId}`).set(superAdmin).send({ expressAllowed: true }).expect(200);
        expect(updated.body.expressAllowed).toBe(true);
        expect((await slots(`${washId},${dryId}`, true).expect(200)).body.length).toBeGreaterThan(0);
        await http.patch(`/v1/admin/catalog/categories/${dryId}`).set(superAdmin).send({ expressAllowed: false }).expect(200);
      });
    });

    describe('referral', () => {
      let referrer: Awaited<ReturnType<typeof customer>>;
      let friend: Awaited<ReturnType<typeof customer>>;
      let code: string;
      let firstOrderId: string;
      let rewardCode: string;

      it('gives each customer one invite code with a share link', async () => {
        referrer = await customer('Ravi Kumar', { device: 'tok-referrer' });
        const mine = await http.get('/v1/me/referral').set(referrer.auth).expect(200);
        code = mine.body.code;
        expect(code).toMatch(/^RAVI[A-Z2-9]{4}$/);
        expect(mine.body).toMatchObject({
          shareUrl: `https://irondost.in/r/${code}`,
          friendDiscountPaise: 5000,
          friendMinOrderPaise: 20000,
          rewardPaise: 5000,
          joined: 0,
          rewarded: 0,
          rewards: [],
        });
        expect(mine.body.shareText).toContain(code);
        expect((await http.get('/v1/me/referral').set(referrer.auth).expect(200)).body.code).toBe(code);
        await http.get('/v1/me/referral').set(admin).expect(403);
      });

      it('quotes ₹50 off a first order of ₹200 or more, and reports unusable codes without blocking', async () => {
        friend = await customer('Friend');
        const quote = (who: { auth: { Authorization: string } }, body: object) => http.post('/v1/orders/quote').set(who.auth).send(body).expect(200);

        const ok = await quote(friend, { items: basket(laundryItem, 3), referralCode: code.toLowerCase() });
        expect(ok.body).toMatchObject({ subtotalPaise: 30000, discountPaise: 5000, totalPaise: 25000, referralApplied: true, referralError: null, canPlaceOrder: true });

        const small = await quote(friend, { items: basket(laundryItem, 1), referralCode: code });
        expect(small.body).toMatchObject({ discountPaise: 0, referralApplied: false, referralError: null, promoShortfallPaise: 10000 });

        expect((await quote(friend, { items: basket(laundryItem, 3), referralCode: 'NOPE1234' })).body).toMatchObject({ referralError: 'REFERRAL_NOT_FOUND', canPlaceOrder: true, discountPaise: 0 });
        expect((await quote(referrer, { items: basket(laundryItem, 3), referralCode: code })).body.referralError).toBe('REFERRAL_SELF');
        const sameNumber = await customer('Same number', { phone: null, contactPhone: referrer.phone! });
        expect((await quote(sameNumber, { items: basket(laundryItem, 3), referralCode: code })).body.referralError).toBe('REFERRAL_SELF');
        const noPhone = await customer('No phone yet', { phone: null });
        expect((await quote(noPhone, { items: basket(laundryItem, 3), referralCode: code })).body.referralError).toBe('REFERRAL_PHONE_USED');

        // The system discount cannot be typed as a promo code.
        expect((await quote(friend, { items: basket(laundryItem, 3), promoCode: 'REFERRAL-FRIEND' })).body.promoError).toBe('PROMO_NOT_FOUND');
      });

      it('records the referral with the first order; cancelling it frees the friend to use a code again', async () => {
        const first = await http.post('/v1/orders').set(friend.auth).send(booking(friend.addressId, basket(laundryItem, 3), { referralCode: code })).expect(201);
        expect(first.body).toMatchObject({ discountPaise: 5000, referralCode: code, promoCode: 'REFERRAL-FRIEND' });
        expect(await prisma.referral.findUnique({ where: { referredId: friend.id } })).toMatchObject({ status: 'PENDING', firstOrderId: first.body.id, referrerId: referrer.id });

        await http.post(`/v1/orders/${first.body.id}/cancel`).set(friend.auth).send({}).expect(200);
        expect(await prisma.referral.count({ where: { referredId: friend.id } })).toBe(0);

        const again = await http.post('/v1/orders').set(friend.auth).send(booking(friend.addressId, basket(laundryItem, 3), { referralCode: code })).expect(201);
        firstOrderId = again.body.id;
        expect(again.body.discountPaise).toBe(5000);

        const later = await http.post('/v1/orders/quote').set(friend.auth).send({ items: basket(laundryItem, 3), referralCode: code }).expect(200);
        expect(later.body).toMatchObject({ referralError: 'REFERRAL_NOT_FIRST_ORDER', referralApplied: false });
        // Another account on the same number cannot be referred again.
        const twin = await customer('Twin', { phone: null, contactPhone: friend.phone! });
        expect((await http.post('/v1/orders/quote').set(twin.auth).send({ items: basket(laundryItem, 3), referralCode: code }).expect(200)).body.referralError).toBe('REFERRAL_PHONE_USED');
        expect((await prisma.referral.findUniqueOrThrow({ where: { referredId: friend.id } })).referredPhoneHash).toBe(createHash('sha256').update(friend.phone!).digest('hex'));
      });

      it('rewards the referrer once, with a code only they can see and use', async () => {
        await deliver(firstOrderId);
        await waitFor(async () => (await prisma.promotion.count({ where: { ownerId: referrer.id } })) === 1);
        await app.get(ReferralsService).rewardForDeliveredOrder(firstOrderId);
        expect(await prisma.promotion.count({ where: { ownerId: referrer.id } })).toBe(1);

        const mine = await http.get('/v1/me/referral').set(referrer.auth).expect(200);
        expect(mine.body).toMatchObject({ joined: 1, rewarded: 1 });
        rewardCode = mine.body.rewards[0].code;
        expect(mine.body.rewards[0]).toMatchObject({ discountPaise: 5000, usedAt: null });
        expect(rewardCode).toMatch(/^THANKS-[A-Z2-9]{4}$/);
        await waitFor(() => fcm.sent.some((p) => p.tokens.includes('tok-referrer') && p.body.includes(rewardCode)));
        expect(fcm.sent.find((p) => p.tokens.includes('tok-referrer'))).toMatchObject({ title: '₹50 off your next order', data: { type: 'referral_reward', link: '/offers' } });

        const codes = (res: { body: { code: string }[] }) => res.body.map((p) => p.code);
        const anonymous = codes(await http.get('/v1/promotions').expect(200));
        expect(anonymous).not.toContain('REFERRAL-FRIEND');
        expect(anonymous).not.toContain(rewardCode);
        expect(codes(await http.get('/v1/promotions').set(referrer.auth).expect(200))).toContain(rewardCode);
        expect(codes(await http.get('/v1/promotions').set(friend.auth).expect(200))).not.toContain(rewardCode);
        expect(codes(await http.get('/v1/promotions').set({ Authorization: 'Bearer garbage' }).expect(200))).not.toContain(rewardCode);

        expect((await http.post('/v1/orders/quote').set(friend.auth).send({ items: basket(laundryItem, 1), promoCode: rewardCode }).expect(200)).body.promoError).toBe('PROMO_NOT_FOUND');
        expect((await http.post('/v1/orders/quote').set(referrer.auth).send({ items: basket(laundryItem, 1), promoCode: rewardCode }).expect(200)).body).toMatchObject({ discountPaise: 5000, promoError: null });
      });

      it('shows staff the referrals and who referred a customer, and lets them void one', async () => {
        const list = await http.get('/v1/admin/referrals').set(admin).query({ status: 'REWARDED' }).expect(200);
        const row = list.body.items.find((r: { friend: { id: string } }) => r.friend.id === friend.id);
        expect(row).toMatchObject({ code, status: 'REWARDED', rewardCode, referrer: { id: referrer.id, name: 'Ravi Kumar' }, firstOrder: { id: firstOrderId, status: 'DELIVERED' } });

        const detail = await http.get(`/v1/admin/customers/${friend.id}`).set(admin).expect(200);
        expect(detail.body.referredBy).toMatchObject({ referrerId: referrer.id, code, status: 'REWARDED' });
        expect(detail.body.isTest).toBe(false);

        const voided = await http.post(`/v1/admin/referrals/${row.id}/void`).set(admin).expect(200);
        expect(voided.body.status).toBe('VOID');
        expect(await prisma.promotion.findUniqueOrThrow({ where: { code: rewardCode } })).toMatchObject({ isActive: false });
        await http.get('/v1/admin/referrals').set(bearer(PHONES.customer)).expect(403);
      });
    });

    describe('order rating', () => {
      it('lets the customer rate a delivered order and staff see it', async () => {
        const c = await customer('Rater', { device: 'tok-rater' });
        const placed = await http.post('/v1/orders').set(c.auth).send(booking(c.addressId, basket(ironItem, 4))).expect(201);
        const early = await http.put(`/v1/orders/${placed.body.id}/rating`).set(c.auth).send({ stars: 5 }).expect(409);
        expect(early.body.code).toBe('ORDER_NOT_DELIVERED');

        await deliver(placed.body.id);
        await waitFor(() => fcm.sent.some((p) => p.tokens.includes('tok-rater') && p.data?.status === 'DELIVERED'));
        expect(fcm.sent.find((p) => p.tokens.includes('tok-rater') && p.data?.status === 'DELIVERED')).toMatchObject({
          body: expect.stringContaining('How did we do?'),
          data: { link: `/orders/${placed.body.id}?rate=1` },
        });
        expect((await http.get(`/v1/orders/${placed.body.id}`).set(c.auth).expect(200)).body).toMatchObject({ rating: null, canRate: true });

        await http.put(`/v1/orders/${placed.body.id}/rating`).set(c.auth).send({ stars: 0 }).expect(400);
        const other = await customer('Not the owner');
        await http.put(`/v1/orders/${placed.body.id}/rating`).set(other.auth).send({ stars: 1 }).expect(404);

        const first = await http.put(`/v1/orders/${placed.body.id}/rating`).set(c.auth).send({ stars: 5, comment: 'Great' }).expect(200);
        expect(first.body).toMatchObject({ stars: 5, comment: 'Great' });
        await http.put(`/v1/orders/${placed.body.id}/rating`).set(c.auth).send({ stars: 2, comment: 'Collar not pressed' }).expect(200);
        expect(await prisma.orderRating.count({ where: { orderId: placed.body.id } })).toBe(1);
        expect((await http.get(`/v1/orders/${placed.body.id}`).set(c.auth).expect(200)).body.rating).toMatchObject({ stars: 2, comment: 'Collar not pressed' });

        const low = await http.get('/v1/admin/ratings').set(admin).query({ maxStars: 3, driverId: driver2Id }).expect(200);
        expect(low.body.items[0]).toMatchObject({ orderId: placed.body.id, stars: 2, deliveryDriver: { id: driver2Id }, pickupDriver: { id: driver1Id } });
        expect(low.body.averageStars).toBeGreaterThan(0);
        expect((await http.get(`/v1/admin/orders/${placed.body.id}`).set(admin).expect(200)).body.rating.stars).toBe(2);

        await prisma.order.update({ where: { id: placed.body.id }, data: { deliveredAt: new Date(Date.now() - 15 * 86_400_000) } });
        expect((await http.put(`/v1/orders/${placed.body.id}/rating`).set(c.auth).send({ stars: 4 }).expect(409)).body.code).toBe('RATING_CLOSED');
      });
    });

    describe('intake receipt', () => {
      it('records the pickup count with photos and tells the customer once', async () => {
        const c = await customer('Counted', { device: 'tok-counted' });
        const placed = await http.post('/v1/orders').set(c.auth).send(booking(c.addressId, basket(ironItem, 12))).expect(201);
        const path = `/v1/admin/orders/${placed.body.id}/intake`;
        await prisma.order.update({ where: { id: placed.body.id }, data: { status: 'READY_FOR_DELIVERY' } });
        expect((await http.put(path).set(admin).send({ count: 14, photoKeys: [] }).expect(409)).body.code).toBe('INTAKE_NOT_ALLOWED');
        await prisma.order.update({ where: { id: placed.body.id }, data: { status: 'PICKED_UP', pickupDriverId: driver1Id } });

        const image = await sharp({ create: { width: 40, height: 30, channels: 3, background: '#aa3344' } }).jpeg().toBuffer();
        const up = await http.post('/v1/admin/uploads/intake-photos').set(admin).attach('file', image, 'pile.jpg').expect(201);
        expect(up.body.key).toMatch(/^intake\/[0-9a-f-]{36}\.webp$/);
        await http.post('/v1/admin/uploads/intake-photos').set(bearer(PHONES.customer)).attach('file', image, 'pile.jpg').expect(403);
        await http.post('/v1/admin/uploads/intake-photos').set(admin).attach('file', Buffer.from('nope'), 'x.jpg').expect(400);

        const saved = await http.put(path).set(admin).send({ count: 14, note: ' 1 torn pocket ', photoKeys: [up.body.key] }).expect(200);
        expect(saved.body.intake).toMatchObject({ count: 14, note: '1 torn pocket', photoUrls: [up.body.url], photoKeys: [up.body.key], recordedBy: { name: 'Ops' } });
        const seen = await http.get(`/v1/orders/${placed.body.id}`).set(c.auth).expect(200);
        expect(seen.body.intake).toMatchObject({ count: 14, photoUrls: [up.body.url] });
        expect(seen.body.intake.recordedBy).toBeUndefined();
        expect(seen.body.intake.photoKeys).toBeUndefined();
        await waitFor(() => fcm.sent.some((p) => p.tokens.includes('tok-counted') && p.title === 'We counted 14 pieces at pickup'));

        // Re-saving with the photos already on this order (the admin reads their keys back from the URLs) keeps them.
        const kept = await http.put(path).set(admin).send({ count: 14, note: '1 torn pocket', photoKeys: [up.body.key] }).expect(200);
        expect(kept.body.intake.photoUrls).toEqual([up.body.url]);
        const corrected = await http.put(path).set(admin).send({ count: 15, photoKeys: [] }).expect(200);
        expect(corrected.body.intake).toMatchObject({ count: 15, note: null, photoUrls: [] });
        expect(await prisma.orderIntakePhoto.count({ where: { key: up.body.key } })).toBe(0);
        expect(await prisma.notification.count({ where: { userId: c.id, type: 'intake_recorded' } })).toBe(1);
        expect(corrected.body.events.at(-1).note).toBe('Pickup count corrected: 15 pieces');

        const other = await http.post('/v1/orders').set(c.auth).send(booking(c.addressId, basket(ironItem, 1))).expect(201);
        await prisma.order.update({ where: { id: other.body.id }, data: { status: 'PICKUP_ASSIGNED', pickupDriverId: driver1Id } });
        const second = await http.post('/v1/admin/uploads/intake-photos').set(admin).attach('file', image, 'b.jpg').expect(201);
        await http.put(path).set(admin).send({ count: 15, photoKeys: [second.body.key] }).expect(200);
        const stolen = await http.put(`/v1/admin/orders/${other.body.id}/intake`).set(admin).send({ count: 1, photoKeys: [second.body.key] }).expect(400);
        expect(stolen.body.code).toBe('INVALID_PHOTO');
        await http.put(path).set(admin).send({ count: 1, photoKeys: ['a', 'b', 'c', 'd', 'e', 'f'] }).expect(400);
      });
    });

    describe('review fixes', () => {
      it('keeps the system referral discount and reward codes out of staff edits and the default list', async () => {
        const all = await http.get('/v1/admin/promotions').set(admin).query({ includeRewards: true }).expect(200);
        const friendPromo = all.body.find((p: { code: string }) => p.code === 'REFERRAL-FRIEND');
        const reward = all.body.find((p: { kind: string }) => p.kind === 'REFERRAL_REWARD');
        expect(friendPromo).toMatchObject({ kind: 'REFERRAL_FRIEND' });
        expect(reward).toBeDefined();
        const plain = (await http.get('/v1/admin/promotions').set(admin).expect(200)).body.map((p: { kind: string }) => p.kind);
        expect(plain).not.toContain('REFERRAL_REWARD');
        expect(plain).toContain('REFERRAL_FRIEND');

        const edit = await http.patch(`/v1/admin/promotions/${friendPromo.id}`).set(admin).send({ code: 'FREE50', discountValue: 10000 }).expect(409);
        expect(edit.body.code).toBe('SYSTEM_PROMOTION');
        expect((await http.delete(`/v1/admin/promotions/${reward.id}`).set(admin).expect(409)).body.code).toBe('SYSTEM_PROMOTION');
        await http.patch(`/v1/admin/promotions/${friendPromo.id}`).set(admin).send({ isActive: false }).expect(200);
        await http.patch(`/v1/admin/promotions/${friendPromo.id}`).set(admin).send({ isActive: true }).expect(200);
        // Staff cannot make a code that collides with it.
        await http.post('/v1/admin/promotions').set(admin).send({ code: 'REFERRAL-FRIEND', title: 'Clash', discountType: 'FLAT', discountValue: 100, validFrom: new Date(), validTo: new Date(Date.now() + 86_400_000) }).expect(400);
      });

      it('gives the friend discount to only one of two first orders placed at the same moment', async () => {
        const ref = await customer('Racer referrer');
        const refCode = (await http.get('/v1/me/referral').set(ref.auth).expect(200)).body.code;
        const racer = await customer('Racer');
        const body = booking(racer.addressId, basket(laundryItem, 3), { referralCode: refCode });
        const results = await Promise.all([http.post('/v1/orders').set(racer.auth).send(body), http.post('/v1/orders').set(racer.auth).send(body)]);
        expect(results.map((r) => r.status).sort()).toEqual([201, 409]);
        const refused = results.find((r) => r.status === 409)!;
        expect(refused.body).toMatchObject({ code: 'REFERRAL_CHANGED', details: { referralError: 'REFERRAL_NOT_FIRST_ORDER' } });
        expect(await prisma.referral.count({ where: { referredId: racer.id } })).toBe(1);
        expect(await prisma.order.count({ where: { customerId: racer.id } })).toBe(1);
      });

      it('sends a retried campaign once and refuses a send time in the past', async () => {
        const clientRequestId = randomUUID();
        const request = { title: 'Once only', body: 'Retried request.', audience: 'NEVER_ORDERED', clientRequestId };
        const first = await http.post('/v1/admin/campaigns').set(admin).send(request).expect(201);
        const retry = await http.post('/v1/admin/campaigns').set(admin).send(request).expect(201);
        expect(retry.body.id).toBe(first.body.id);
        expect(await prisma.campaign.count({ where: { title: 'Once only' } })).toBe(1);

        const past = await http
          .post('/v1/admin/campaigns')
          .set(admin)
          .send({ title: 'Too late', body: 'Yesterday.', audience: 'ALL', scheduledAt: new Date(Date.now() - 3_600_000) })
          .expect(400);
        expect(past.body.code).toBe('SCHEDULE_IN_PAST');
        expect(await prisma.campaign.count({ where: { title: 'Too late' } })).toBe(0);
      });

      it('rewards a referral whose delivery event was missed in the daily sweep', async () => {
        const ref = await customer('Sweep referrer');
        const refCode = (await http.get('/v1/me/referral').set(ref.auth).expect(200)).body.code;
        const friendOfRef = await customer('Sweep friend');
        const order = (await http.post('/v1/orders').set(friendOfRef.auth).send(booking(friendOfRef.addressId, basket(laundryItem, 3), { referralCode: refCode })).expect(201)).body;
        // Delivered without the event (as if the process stopped before the listener ran).
        await prisma.order.update({ where: { id: order.id }, data: { status: 'DELIVERED', deliveredAt: new Date() } });
        expect(await prisma.promotion.count({ where: { ownerId: ref.id } })).toBe(0);
        await app.get(ReferralsListener).sweep();
        expect(await prisma.promotion.count({ where: { ownerId: ref.id } })).toBe(1);
        await app.get(ReferralsListener).sweep();
        expect(await prisma.promotion.count({ where: { ownerId: ref.id } })).toBe(1);
      });
    });

    describe('notification settings', () => {
      it('turns offers off for campaigns but not for order updates', async () => {
        const c = await customer('Quiet please', { device: 'tok-quiet-please' });
        expect((await http.get('/v1/me/notification-settings').set(c.auth).expect(200)).body).toEqual({ offers: true, orderUpdates: true });
        const before = (await http.post('/v1/admin/campaigns/audience-count').set(admin).send({ audience: 'ALL' }).expect(200)).body;
        expect((await http.put('/v1/me/notification-settings').set(c.auth).send({ offers: false }).expect(200)).body).toEqual({ offers: false, orderUpdates: true });
        expect((await http.get('/v1/me').set(c.auth).expect(200)).body.offersPush).toBe(false);
        const after = (await http.post('/v1/admin/campaigns/audience-count').set(admin).send({ audience: 'ALL' }).expect(200)).body;
        expect(after).toEqual({ customers: before.customers - 1, reachable: before.reachable - 1 });
        await http.put('/v1/me/notification-settings').set(c.auth).send({ offers: 'no' }).expect(400);
        await http.get('/v1/me/notification-settings').set(admin).expect(403);
      });
    });

    describe('insights', () => {
      it('measures customers, on-time legs, localities, the funnel and ratings, leaving out test accounts', async () => {
        const a = await customer('Regular');
        const t = await customer('Staff test');
        const o1 = (await http.post('/v1/orders').set(a.auth).send(booking(a.addressId, basket(ironItem, 4))).expect(201)).body;
        const o2 = (await http.post('/v1/orders').set(a.auth).send(booking(a.addressId, basket(ironItem, 6))).expect(201)).body;
        const ot = (await http.post('/v1/orders').set(t.auth).send(booking(t.addressId, basket(ironItem, 2))).expect(201)).body;
        const marked = await http.patch(`/v1/admin/customers/${t.id}`).set(admin).send({ isTest: true }).expect(200);
        expect(marked.body.isTest).toBe(true);

        // Move everything into January 2025, where nothing else in this suite lives.
        await prisma.user.update({ where: { id: a.id }, data: { createdAt: new Date('2025-01-10T06:00:00Z') } });
        await prisma.user.update({ where: { id: t.id }, data: { createdAt: new Date('2025-01-10T06:00:00Z') } });
        await prisma.order.update({
          where: { id: o1.id },
          data: {
            createdAt: new Date('2025-01-11T02:00:00Z'),
            status: 'DELIVERED',
            pickupDate: toDbDate('2025-01-11'),
            pickupSlot: 'MORNING',
            pickedUpAt: slotEnd('2025-01-11', TimeSlot.MORNING), // exactly at the end of the window: on time
            deliveryDate: toDbDate('2025-01-13'),
            deliverySlot: 'EVENING',
            deliveredAt: new Date(slotEnd('2025-01-13', TimeSlot.EVENING).getTime() + 60_000), // a minute late
            pickupDriverId: driver1Id,
            deliveryDriverId: driver2Id,
          },
        });
        await prisma.order.update({ where: { id: o2.id }, data: { createdAt: new Date('2025-01-15T02:00:00Z') } });
        await prisma.order.update({
          where: { id: ot.id },
          data: { createdAt: new Date('2025-01-12T02:00:00Z'), status: 'DELIVERED', pickedUpAt: new Date('2025-01-12T20:00:00Z'), deliveredAt: new Date('2025-01-14T20:00:00Z') },
        });
        await prisma.orderRating.create({
          data: { orderId: o1.id, customerId: a.id, stars: 2, comment: 'Late', pickupDriverId: driver1Id, deliveryDriverId: driver2Id, createdAt: new Date('2025-01-14T06:00:00Z') },
        });
        await prisma.orderRating.create({ data: { orderId: ot.id, customerId: t.id, stars: 1, createdAt: new Date('2025-01-14T06:00:00Z') } });

        const res = await http.get('/v1/admin/insights').set(admin).query({ from: '2025-01-10', to: '2025-01-20' }).expect(200);
        expect(res.body.customers).toEqual({
          newCustomers: 1,
          activeCustomers: 1,
          repeatCustomers: 1,
          repeatRate: 1,
          medianDaysBetweenOrders: 4,
          lapsed: expect.objectContaining({ days90: expect.any(Number) }),
        });
        expect(res.body.onTime.pickup).toEqual({ total: 1, onTime: 1, rate: 1 });
        expect(res.body.onTime.delivery).toEqual({ total: 1, onTime: 0, rate: 0 });
        expect(res.body.onTime.partners).toEqual(
          expect.arrayContaining([
            expect.objectContaining({ driverId: driver1Id, pickup: { total: 1, onTime: 1, rate: 1 } }),
            expect.objectContaining({ driverId: driver2Id, delivery: { total: 1, onTime: 0, rate: 0 } }),
          ]),
        );
        expect(res.body.localities).toEqual([{ pincode: '500081', area: 'Madhapur', orders: 2, revenuePaise: o1.totalPaise + o2.totalPaise, averageBasketPaise: (o1.totalPaise + o2.totalPaise) / 2 }]);
        expect(res.body.funnel).toEqual({ signedUp: 1, savedAddress: 1, placedOrder: 1, delivered: 1, secondOrder: 1 });
        expect(res.body.ratings).toMatchObject({ count: 1, averageStars: 2, distribution: [0, 1, 0, 0, 0] });
        expect(res.body.ratings.low).toEqual([expect.objectContaining({ orderId: o1.id, stars: 2, comment: 'Late', customerName: 'Regular' })]);
        expect(res.body.ratings.partners).toEqual(expect.arrayContaining([expect.objectContaining({ driverId: driver1Id, count: 1, averageStars: 2 })]));

        const lapsed = await http.get('/v1/admin/insights/lapsed').set(admin).query({ days: 90, pageSize: 100 }).expect(200);
        const ids = lapsed.body.items.map((i: { id: string }) => i.id);
        expect(ids).toContain(a.id);
        expect(ids).not.toContain(t.id);
        expect(lapsed.body.items.find((i: { id: string }) => i.id === a.id)).toMatchObject({ orderCount: 2, lastOrderNumber: o2.orderNumber, lastOrderPincode: '500081', phone: a.phone });

        expect((await http.get('/v1/admin/insights').set(admin).query({ from: '2025-01-20', to: '2025-01-10' }).expect(400)).body.code).toBe('INVALID_RANGE');
        expect((await http.get('/v1/admin/insights').set(admin).query({ from: '2025-01-01', to: '2025-07-01' }).expect(400)).body.code).toBe('RANGE_TOO_LONG');
        await http.get('/v1/admin/insights/lapsed').set(admin).query({ days: 45 }).expect(400);
        await http.get('/v1/admin/insights').set(bearer(PHONES.customer)).query({ from: '2025-01-10', to: '2025-01-20' }).expect(403);
      });
    });
  });

  describe('delivery partner web app: dispatch modes, workshop drop-off, delivery code, day summary', () => {
    const superAdmin = bearer(PHONES.superAdmin);
    const admin = bearer(PHONES.admin);
    const P3 = '9777700003';
    const P4 = '9777700004';
    let p3Id: string;
    let p4Id: string;
    let itemId: string;
    let shopper: { id: string; auth: Record<string, string>; addressId: string; phone: string };

    const settings = (body: Record<string, unknown>, as = superAdmin) => http.patch('/v1/admin/settings').set(as).send(body);
    const place = async (quantity = 1) =>
      (
        await http
          .post('/v1/orders')
          .set(shopper.auth)
          .send({
            items: [{ catalogItemId: itemId, quantity }],
            pickupDate: tomorrow,
            pickupSlot: 'MORNING',
            deliveryDate: addDays(tomorrow, 4),
            deliverySlot: 'EVENING',
            pickupAddressId: shopper.addressId,
            paymentMethod: 'COD',
          })
          .expect(201)
      ).body as { id: string; orderNumber: string; deliveryCode: string | null; totalPaise: number };
    const staffView = async (id: string) => (await http.get(`/v1/admin/orders/${id}`).set(admin).expect(200)).body;
    const statusOf = async (id: string) => (await prisma.order.findUniqueOrThrow({ where: { id } })).status;
    const staffStatus = (id: string, body: Record<string, unknown>) => http.post(`/v1/admin/orders/${id}/status`).set(admin).send(body);
    const assign = (id: string, leg: 'PICKUP' | 'DELIVERY', driverId: string) =>
      http.post(`/v1/admin/orders/${id}/assign`).set(admin).send({ leg, driverId }).expect(200);
    const driver = (phone: string) => ({
      order: (id: string) => http.get(`/v1/driver/orders/${id}`).set(bearer(phone)),
      /** Picked up, with the photo the partner app requires first. */
      pickedUp: async (id: string) => {
        await photographed(id);
        return http.post(`/v1/driver/orders/${id}/picked-up`).set(bearer(phone)).expect(200);
      },
      atWorkshop: (id: string) => http.post(`/v1/driver/orders/${id}/at-workshop`).set(bearer(phone)),
      outForDelivery: (id: string) => http.post(`/v1/driver/orders/${id}/out-for-delivery`).set(bearer(phone)),
      delivered: (id: string, body: Record<string, unknown>) => http.post(`/v1/driver/orders/${id}/delivered`).set(bearer(phone)).send(body),
      tasks: (scope: 'active' | 'history') => http.get('/v1/driver/tasks').query({ scope }).set(bearer(phone)),
    });
    const notified = (userId: string, type: string, orderId: string) =>
      prisma.notification.findFirst({ where: { userId, type, data: { path: ['orderId'], equals: orderId } }, orderBy: { createdAt: 'desc' } });
    /** The customer's status message for this order and status, once the listener has written it. */
    const customerTold = async (orderId: string, status: string) => {
      const where = { userId: shopper.id, type: 'order_status', AND: [{ data: { path: ['orderId'], equals: orderId } }, { data: { path: ['status'], equals: status } }] };
      await waitFor(async () => (await prisma.notification.count({ where })) > 0);
      return prisma.notification.findFirstOrThrow({ where });
    };

    // Order A: one-partner mode, P4 picks up, staff finish it after 5 wrong codes. Order B: P4 picks up and delivers with the
    // right code and cash. Order C: staff assign P3, who drops it at the workshop.
    let orderA: { id: string; orderNumber: string };
    let orderB: { id: string; orderNumber: string; totalPaise: number };
    let orderC: { id: string; orderNumber: string };

    beforeAll(async () => {
      await prisma.businessSettings.update({
        where: { id: 1 },
        data: { minOrderPaise: 0, deliveryFeePaise: 0, minTurnaroundHours: 20, servicePincodes: [], serviceCenterLatitude: null, serviceCenterLongitude: null, serviceRadiusKm: null, pickupCapacityPerSlot: null },
      });
      await app.get(SettingsService).getFresh();
      const cat = await http.post('/v1/admin/catalog/categories').set(superAdmin).send({ name: 'Partner app', slug: 'partner-app' }).expect(201);
      itemId = (await http.post('/v1/admin/catalog/items').set(superAdmin).send({ categoryId: cat.body.id, name: 'Kurta', pricePaise: 6000 }).expect(201)).body.id;
      p3Id = (await http.post('/v1/admin/drivers').set(admin).send({ phone: P3, name: 'Kiran' }).expect(201)).body.id;
      p4Id = (await http.post('/v1/admin/drivers').set(admin).send({ phone: P4, name: 'Lakshmi' }).expect(201)).body.id;
      // Signed in as the partner app would (POST /v1/auth/session links the number; its rate limit is used up by now).
      for (const [id, phone] of [[p3Id, P3], [p4Id, P4]]) await prisma.user.update({ where: { id }, data: { firebaseUid: `dev-91${phone}` } });
      const user = await prisma.user.create({ data: { firebaseUid: 'dev-919777700010', phone: '+919777700010', name: 'Meena', role: 'CUSTOMER' } });
      const address = await prisma.address.create({
        data: { userId: user.id, houseNo: '7-1-22', street: 'Lake Road', area: 'Ameerpet', landmark: 'Opp. temple', city: 'Hyderabad', state: 'Telangana', pincode: '500016', latitude: 17.437, longitude: 78.448, isPrimary: true },
      });
      shopper = { id: user.id, auth: bearer('9777700010'), addressId: address.id, phone: user.phone! };
    });

    afterAll(async () => {
      await settings({ dispatchMode: 'OFFERS', singlePartnerId: null }).expect(200);
    });

    it('lets CORS calls come from the partner site, and not from elsewhere', async () => {
      const ok = await http.get('/v1/health').set('Origin', 'https://partner.irondost.in');
      expect(ok.headers['access-control-allow-origin']).toBe('https://partner.irondost.in');
      const firebaseHosting = await http.get('/v1/health').set('Origin', 'https://irondost-partner.web.app');
      expect(firebaseHosting.headers['access-control-allow-origin']).toBe('https://irondost-partner.web.app');
      const local = await http.options('/v1/driver/tasks').set('Origin', 'http://localhost:3003').set('Access-Control-Request-Method', 'GET');
      expect(local.headers['access-control-allow-origin']).toBe('http://localhost:3003');
      const other = await http.get('/v1/health').set('Origin', 'https://elsewhere.example');
      expect(other.headers['access-control-allow-origin']).toBeUndefined();
    });

    describe('dispatch modes', () => {
      it('starts on offers, and refuses one-partner mode without an active partner', async () => {
        expect((await http.get('/v1/admin/settings').set(admin).expect(200)).body).toMatchObject({ dispatchMode: 'OFFERS', singlePartnerId: null });
        await settings({ dispatchMode: 'MANUAL' }, admin).expect(403);
        expect((await settings({ dispatchMode: 'SINGLE_PARTNER' }).expect(400)).body.code).toBe('SINGLE_PARTNER_REQUIRED');
        expect((await settings({ dispatchMode: 'SINGLE_PARTNER', singlePartnerId: shopper.id }).expect(400)).body.code).toBe('NOT_A_PARTNER');
        expect((await settings({ dispatchMode: 'SINGLE_PARTNER', singlePartnerId: randomUUID() }).expect(400)).body.code).toBe('NOT_A_PARTNER');
        expect((await settings({ singlePartnerId: shopper.id }).expect(400)).body.code).toBe('NOT_A_PARTNER');
        await settings({ dispatchMode: 'NEARBY' }).expect(400);
        expect((await http.get('/v1/admin/settings').set(admin).expect(200)).body).toMatchObject({ dispatchMode: 'OFFERS', singlePartnerId: null });
      });

      it('OFFERS: offers the pickup to online partners, as before', async () => {
        await http.put('/v1/driver/online').set(bearer(P3)).send({ isOnline: true }).expect(204);
        await http.put('/v1/driver/location').set(bearer(P3)).send({ latitude: 17.437, longitude: 78.448 }).expect(204);
        const order = await place();
        await waitFor(() => jobs.has('dispatch-round', (d) => d.orderId === order.id));
        await jobs.run('dispatch-round', (d) => d.orderId === order.id);
        const offers = await http.get('/v1/driver/offers').set(bearer(P3)).expect(200);
        expect(offers.body.find((o: { orderId: string }) => o.orderId === order.id)).toMatchObject({ leg: 'PICKUP', area: 'Ameerpet, Hyderabad' });
        await staffStatus(order.id, { status: 'CANCELLED', note: 'Test over' }).expect(200);
        await http.put('/v1/driver/online').set(bearer(P3)).send({ isOnline: false }).expect(204);
      });

      it('MANUAL: sends no offers, flags the order for staff, and staff assign it', async () => {
        await http.put('/v1/driver/online').set(bearer(P3)).send({ isOnline: true }).expect(204);
        expect((await settings({ dispatchMode: 'MANUAL' }).expect(200)).body).toMatchObject({ dispatchMode: 'MANUAL' });
        const order = await place();
        await waitFor(() => jobs.has('dispatch-round', (d) => d.orderId === order.id));
        await jobs.run('dispatch-round', (d) => d.orderId === order.id);
        expect(await prisma.dispatchOffer.count({ where: { orderId: order.id } })).toBe(0);
        expect((await staffView(order.id)).dispatchFailedAt).not.toBeNull();
        await waitFor(async () => (await prisma.notification.count({ where: { type: 'dispatch_failed', data: { path: ['orderId'], equals: order.id } } })) > 0);
        expect((await http.get('/v1/driver/offers').set(bearer(P3)).expect(200)).body.some((o: { orderId: string }) => o.orderId === order.id)).toBe(false);

        const assigned = await assign(order.id, 'PICKUP', p3Id);
        expect(assigned.body).toMatchObject({ status: 'PICKUP_ASSIGNED', pickupDriver: { id: p3Id }, dispatchFailedAt: null });
        await waitFor(async () => (await notified(p3Id, 'task_assigned', order.id)) !== null);
        await http.put('/v1/driver/online').set(bearer(P3)).send({ isOnline: false }).expect(204);
        orderC = order;
      });

      it('SINGLE_PARTNER: gives a new pickup straight to the partner, as a staff assignment would', async () => {
        expect((await settings({ dispatchMode: 'SINGLE_PARTNER', singlePartnerId: p4Id }).expect(200)).body).toMatchObject({ dispatchMode: 'SINGLE_PARTNER', singlePartnerId: p4Id });
        jobs.clear();
        const order = await place();
        await waitFor(async () => (await statusOf(order.id)) === 'PICKUP_ASSIGNED');
        const staff = await staffView(order.id);
        expect(staff).toMatchObject({ pickupDriver: { id: p4Id }, dispatchFailedAt: null });
        expect(staff.events.at(-1)).toMatchObject({ fromStatus: 'PENDING', toStatus: 'PICKUP_ASSIGNED', actorRole: null });
        expect(staff.events.at(-1).note).toContain('one-partner dispatch');
        expect(jobs.has('dispatch-round', (d) => d.orderId === order.id)).toBe(false);
        expect(await prisma.dispatchOffer.count({ where: { orderId: order.id } })).toBe(0);
        // The same pushes as a staff assignment: the partner is told, and so is the customer.
        await waitFor(async () => (await notified(p4Id, 'task_assigned', order.id)) !== null);
        expect(await customerTold(order.id, 'PICKUP_ASSIGNED')).toMatchObject({ title: 'Pickup partner assigned' });
        orderA = order;
      });

      it('SINGLE_PARTNER: gives the pickup back to the partner when the customer moves it', async () => {
        const moved = await http
          .post(`/v1/orders/${orderA.id}/reschedule`)
          .set(shopper.auth)
          .send({ pickupDate: tomorrow, pickupSlot: 'EVENING', deliveryDate: addDays(tomorrow, 4), deliverySlot: 'EVENING' })
          .expect(200);
        expect(moved.body).toMatchObject({ status: 'PENDING', pickupSlot: 'EVENING' });
        await waitFor(async () => (await statusOf(orderA.id)) === 'PICKUP_ASSIGNED');
        expect((await staffView(orderA.id)).pickupDriver).toMatchObject({ id: p4Id });
      });

      it('SINGLE_PARTNER: gives the delivery to the partner once it is ready, and leaves a leg staff unassign to staff', async () => {
        await driver(P4).pickedUp(orderA.id);
        await driver(P4).atWorkshop(orderA.id).expect(200);
        await staffStatus(orderA.id, { status: 'READY_FOR_DELIVERY' }).expect(200);
        await waitFor(async () => (await statusOf(orderA.id)) === 'DELIVERY_ASSIGNED');
        expect((await staffView(orderA.id)).deliveryDriver).toMatchObject({ id: p4Id });
        await waitFor(async () => (await notified(p4Id, 'task_assigned', orderA.id)) !== null);

        // Staff take it off the partner: it waits for staff, flagged, and is not given straight back.
        jobs.clear();
        await http.post(`/v1/admin/orders/${orderA.id}/unassign`).set(admin).send({ leg: 'DELIVERY' }).expect(200);
        await waitFor(() => jobs.has('dispatch-round', (d) => d.orderId === orderA.id));
        await jobs.run('dispatch-round', (d) => d.orderId === orderA.id);
        expect(await statusOf(orderA.id)).toBe('READY_FOR_DELIVERY');
        expect((await staffView(orderA.id)).dispatchFailedAt).not.toBeNull();
        expect(await prisma.dispatchOffer.count({ where: { orderId: orderA.id } })).toBe(0);
        await assign(orderA.id, 'DELIVERY', p4Id);
      });

      it('falls back to staff assignment, with the no-partner alert, when the chosen partner is turned off', async () => {
        await http.patch(`/v1/admin/drivers/${p4Id}`).set(admin).send({ isActive: false }).expect(200);
        jobs.clear();
        const order = await place();
        await waitFor(() => jobs.has('dispatch-round', (d) => d.orderId === order.id));
        await jobs.run('dispatch-round', (d) => d.orderId === order.id);
        expect(await statusOf(order.id)).toBe('PENDING');
        expect((await staffView(order.id)).dispatchFailedAt).not.toBeNull();
        await waitFor(async () => (await prisma.notification.count({ where: { type: 'dispatch_failed', data: { path: ['orderId'], equals: order.id } } })) > 0);
        // An inactive partner cannot be chosen again either.
        expect((await settings({ singlePartnerId: p4Id }).expect(400)).body.code).toBe('NOT_A_PARTNER');
        await http.patch(`/v1/admin/drivers/${p4Id}`).set(admin).send({ isActive: true }).expect(200);
        await staffStatus(order.id, { status: 'CANCELLED', note: 'Test over' }).expect(200);
      });
    });

    describe('dropped at the workshop', () => {
      it('is only for the pickup partner, once the clothes are picked up', async () => {
        const c = orderC.id;
        expect((await driver(P3).atWorkshop(c).expect(409)).body.code).toBe('NOT_ALLOWED');
        await driver(P3).pickedUp(c);
        expect((await driver(P4).atWorkshop(c).expect(409)).body.code).toBe('NOT_ALLOWED');
        await driver(P3).atWorkshop(randomUUID()).expect(404);

        // Still on the partner's list, with what they need to find the customer, until they drop it off.
        const active = await driver(P3).tasks('active').expect(200);
        expect(active.body.find((o: { id: string }) => o.id === c)).toMatchObject({
          status: 'PICKED_UP',
          allowedNextStatuses: ['PROCESSING'],
          customer: { name: 'Meena', phone: shopper.phone },
          pickupAddress: { houseNo: '7-1-22', landmark: 'Opp. temple', latitude: 17.437, longitude: 78.448 },
          deliveryCode: null,
          deliveryCodeLocked: false,
        });
      });

      it('moves the order to the workshop with the same history and customer message as staff', async () => {
        const c = orderC.id;
        const res = await driver(P3).atWorkshop(c).expect(200);
        expect(res.body).toMatchObject({ id: c, status: 'PROCESSING', allowedNextStatuses: [] });
        const staff = await staffView(c);
        expect(staff.events.at(-1)).toMatchObject({ fromStatus: 'PICKED_UP', toStatus: 'PROCESSING', actorRole: 'DRIVER' });
        expect(await customerTold(c, 'PROCESSING')).toMatchObject({ title: 'Being cleaned' });
        expect((await driver(P3).atWorkshop(c).expect(409)).body.code).toBe('NOT_ALLOWED');
        expect((await staffStatus(c, { status: 'PROCESSING' }).expect(409)).body.code).toBe('INVALID_TRANSITION');
      });

      it("leaves a finished job in the partner's history without the customer's name, phone or door", async () => {
        const c = orderC.id;
        expect((await driver(P3).tasks('active').expect(200)).body.some((o: { id: string }) => o.id === c)).toBe(false);
        const history = (await driver(P3).tasks('history').expect(200)).body.find((o: { id: string }) => o.id === c);
        expect(history).toMatchObject({ customer: { name: null, phone: null }, pickupAddress: { houseNo: '', contactPhone: '', latitude: null, area: 'Ameerpet', pincode: '500016' } });
        expect((await driver(P3).order(c).expect(200)).body.customer).toMatchObject({ name: null, phone: null });
        await staffStatus(c, { status: 'CANCELLED', note: 'Test over' }).expect(200);
      });
    });

    describe('delivery code', () => {
      it('is set when the order is placed, kept in the database as 4 digits, and shown only to staff before it is ready', async () => {
        const staff = await staffView(orderA.id);
        expect(staff.deliveryCode).toMatch(/^\d{4}$/);
        expect(staff.deliveryCodeLocked).toBe(false);
        expect((await http.get(`/v1/orders/${orderA.id}`).set(shopper.auth).expect(200)).body.deliveryCode).toBe(staff.deliveryCode);
        const placed = await place();
        expect(placed.deliveryCode).toBeNull(); // the customer's own view while PENDING
        orderB = placed;
        expect((await staffView(orderB.id)).deliveryCode).toMatch(/^\d{4}$/);
        await expect(prisma.order.update({ where: { id: orderB.id }, data: { deliveryCode: '12a4' } })).rejects.toThrow();
        await expect(prisma.order.update({ where: { id: orderB.id }, data: { deliveryCodeAttempts: -1 } })).rejects.toThrow();
      });

      it("goes to the customer, never the partner, on the way back, and in the 'Out for delivery' push", async () => {
        const code = (await staffView(orderA.id)).deliveryCode as string;
        await driver(P4).outForDelivery(orderA.id).expect(200);
        expect((await http.get(`/v1/orders/${orderA.id}`).set(shopper.auth).expect(200)).body.deliveryCode).toBe(code);
        const partnerView = (await driver(P4).order(orderA.id).expect(200)).body;
        expect(partnerView).toMatchObject({ deliveryCode: null, deliveryCodeLocked: false, customer: { phone: shopper.phone } });
        const push = await customerTold(orderA.id, 'OUT_FOR_DELIVERY');
        expect(push).toMatchObject({ title: 'Out for delivery' });
        expect(push.body).toBe(`Order ${orderA.orderNumber} is on its way. Your delivery code is ${code}. Share it with the partner at the door.`);
      });

      it('refuses a wrong code with the tries left, and locks after five', async () => {
        const code = (await staffView(orderA.id)).deliveryCode as string;
        const wrong = code === '0000' ? '1111' : '0000';
        await driver(P4).delivered(orderA.id, { code: '12', collectedCash: true }).expect(400);
        await driver(P4).delivered(orderA.id, { collectedCash: true }).expect(400);
        for (const left of [4, 3, 2, 1, 0]) {
          const res = await driver(P4).delivered(orderA.id, { code: wrong, collectedCash: true }).expect(422);
          expect(res.body).toMatchObject({ code: 'DELIVERY_CODE_WRONG', details: { attemptsLeft: left } });
        }
        // Locked: even the right code is refused now.
        expect((await driver(P4).delivered(orderA.id, { code, collectedCash: true }).expect(423)).body.code).toBe('DELIVERY_CODE_LOCKED');
        expect((await driver(P4).delivered(orderA.id, { code: wrong, collectedCash: true }).expect(423)).body.code).toBe('DELIVERY_CODE_LOCKED');
        expect((await driver(P4).order(orderA.id).expect(200)).body).toMatchObject({ status: 'OUT_FOR_DELIVERY', deliveryCodeLocked: true, deliveryCode: null });
        expect(await staffView(orderA.id)).toMatchObject({ deliveryCodeLocked: true, deliveryCode: code });
        expect(await prisma.payment.count({ where: { orderId: orderA.id } })).toBe(0);
        // Another partner's wrong code does not count against this order.
        await driver(P3).delivered(orderA.id, { code: wrong }).expect(404);
        expect((await prisma.order.findUniqueOrThrow({ where: { id: orderA.id } })).deliveryCodeAttempts).toBe(5);
      });

      it('lets staff finish a locked delivery without the code, with a reason that is kept', async () => {
        const noReason = await staffStatus(orderA.id, { status: 'DELIVERED', collectedCash: true }).expect(400);
        expect(noReason.body.code).toBe('REASON_REQUIRED');
        expect((await staffStatus(orderA.id, { status: 'DELIVERED', reason: '   ' }).expect(400)).body.code).toBe('REASON_REQUIRED');
        await staffStatus(orderA.id, { status: 'DELIVERED', reason: 'ok' }).expect(400);
        const code = (await staffView(orderA.id)).deliveryCode as string;
        const wrong = await staffStatus(orderA.id, { status: 'DELIVERED', code: code === '9999' ? '8888' : '9999' }).expect(422);
        expect(wrong.body.code).toBe('DELIVERY_CODE_WRONG');
        expect((await staffStatus(orderA.id, { status: 'READY_FOR_DELIVERY', reason: 'Failed attempt' }).expect(400)).body.code).toBe('CODE_ONLY_WITH_DELIVERY');
        expect(await statusOf(orderA.id)).toBe('OUT_FOR_DELIVERY');

        const reason = 'Customer phone was off; neighbour took the bag';
        const done = await staffStatus(orderA.id, { status: 'DELIVERED', reason, collectedCash: true }).expect(200);
        expect(done.body).toMatchObject({ status: 'DELIVERED', deliveredWithoutCodeReason: reason, paymentStatus: 'PAID' });
        expect((await staffView(orderA.id)).events.at(-1)).toMatchObject({ toStatus: 'DELIVERED', actorRole: 'ADMIN', note: `Delivered without code: ${reason}` });
        // The audit entry is written by its own listener, and earlier status changes of this order are logged too: wait
        // for the DELIVERED entry itself, not just any entry.
        const delivered = { action: 'order.status_changed', entityId: orderA.id, data: { path: ['to'], equals: 'DELIVERED' } };
        await waitFor(async () => (await prisma.auditLog.count({ where: delivered })) > 0);
        const log = await prisma.auditLog.findFirstOrThrow({ where: delivered, orderBy: { createdAt: 'desc' } });
        expect(log.data).toMatchObject({ to: 'DELIVERED', deliveredWithoutCode: true, reason });
        // Delivered: the customer no longer sees the code.
        expect((await http.get(`/v1/orders/${orderA.id}`).set(shopper.auth).expect(200)).body.deliveryCode).toBeNull();
      });

      it('marks delivered with the right code, and records the cash against the partner', async () => {
        await waitFor(async () => (await statusOf(orderB.id)) === 'PICKUP_ASSIGNED');
        await driver(P4).pickedUp(orderB.id);
        await driver(P4).atWorkshop(orderB.id).expect(200);
        expect((await http.get(`/v1/orders/${orderB.id}`).set(shopper.auth).expect(200)).body.deliveryCode).toBeNull();
        await staffStatus(orderB.id, { status: 'READY_FOR_DELIVERY' }).expect(200);
        await waitFor(async () => (await statusOf(orderB.id)) === 'DELIVERY_ASSIGNED');
        const code = (await staffView(orderB.id)).deliveryCode as string;
        expect((await http.get(`/v1/orders/${orderB.id}`).set(shopper.auth).expect(200)).body.deliveryCode).toBe(code);
        // Not out for delivery yet: refused by the status rules, and no try is counted.
        expect((await driver(P4).delivered(orderB.id, { code: code === '0000' ? '1111' : '0000', collectedCash: true }).expect(409)).body.code).toBe('INVALID_TRANSITION');
        await driver(P4).outForDelivery(orderB.id).expect(200);
        const wrong = await driver(P4).delivered(orderB.id, { code: code === '0000' ? '1111' : '0000', collectedCash: true }).expect(422);
        expect(wrong.body.details).toEqual({ attemptsLeft: 4 });
        const due = await driver(P4).delivered(orderB.id, { code }).expect(400);
        expect(due.body).toMatchObject({ code: 'PAYMENT_DUE', details: { amountDuePaise: 6000 } });

        const done = await driver(P4).delivered(orderB.id, { code, collectedCash: true, photoKeys: [await handoverPhoto(p4Id)] }).expect(200);
        expect(done.body).toMatchObject({ status: 'DELIVERED', amountDuePaise: 0, deliveryCode: null, deliveryCodeLocked: false });
        expect(done.body).not.toHaveProperty('deliveredWithoutCodeReason');
        expect((await staffView(orderB.id)).deliveredWithoutCodeReason).toBeNull();
        const cash = await prisma.payment.findFirstOrThrow({ where: { orderId: orderB.id } });
        expect(cash).toMatchObject({ provider: 'CASH', amountPaise: 6000, collectedById: p4Id });
      });
    });

    describe("a partner's day", () => {
      it('counts pickups and deliveries this partner marked today, and the cash they collected', async () => {
        const res = await http.get('/v1/driver/summary').set(bearer(P4)).expect(200);
        expect(res.body).toEqual({
          date: istDate(new Date()),
          pickupsDone: 2,
          deliveriesDone: 1,
          cashCollectedPaise: 6000,
          jobs: [
            { orderId: orderA.id, orderNumber: orderA.orderNumber, leg: 'PICKUP', doneAt: expect.any(String), cashCollectedPaise: 0 },
            { orderId: orderB.id, orderNumber: orderB.orderNumber, leg: 'PICKUP', doneAt: expect.any(String), cashCollectedPaise: 0 },
            { orderId: orderB.id, orderNumber: orderB.orderNumber, leg: 'DELIVERY', doneAt: expect.any(String), cashCollectedPaise: 6000 },
          ],
        });
        expect(new Date(res.body.jobs[2].doneAt).getTime()).toBeGreaterThanOrEqual(new Date(res.body.jobs[0].doneAt).getTime());
        // The same for staff, by partner and date.
        const twin = await http.get(`/v1/admin/drivers/${p4Id}/summary`).query({ date: istDate(new Date()) }).set(admin).expect(200);
        expect(twin.body).toEqual(res.body);
        expect((await http.get(`/v1/admin/drivers/${p3Id}/summary`).set(admin).expect(200)).body).toMatchObject({ pickupsDone: 1, deliveriesDone: 0, cashCollectedPaise: 0 });
      });

      it('reads another IST day, and refuses bad dates, non-partners and other roles', async () => {
        const yesterday = addDays(istDate(new Date()), -1);
        expect((await http.get('/v1/driver/summary').query({ date: yesterday }).set(bearer(P4)).expect(200)).body).toEqual({
          date: yesterday,
          pickupsDone: 0,
          deliveriesDone: 0,
          cashCollectedPaise: 0,
          jobs: [],
        });
        await http.get('/v1/driver/summary').query({ date: '30-11-2026' }).set(bearer(P4)).expect(400);
        expect((await http.get('/v1/driver/summary').query({ date: '2026-02-30' }).set(bearer(P4)).expect(400)).body.code).toBe('INVALID_DATE');
        await http.get(`/v1/admin/drivers/${shopper.id}/summary`).set(admin).expect(404);
        await http.get('/v1/driver/summary').set(shopper.auth).expect(403);
        await http.get(`/v1/admin/drivers/${p4Id}/summary`).set(bearer(P4)).expect(403);
      });
    });

    it("filters staff's order list by partner, on either leg", async () => {
      // Order D: P3 picks up, P4 delivers.
      const d = await place();
      await waitFor(async () => (await statusOf(d.id)) === 'PICKUP_ASSIGNED');
      await assign(d.id, 'PICKUP', p3Id);
      const list = async (driverId: string) =>
        ((await http.get('/v1/admin/orders').query({ driverId, pageSize: 100 }).set(admin).expect(200)).body.items as { id: string }[]).map((o) => o.id);
      expect(await list(p3Id)).toEqual(expect.arrayContaining([d.id, orderC.id]));
      expect(await list(p3Id)).not.toContain(orderB.id);
      await driver(P3).pickedUp(d.id);
      await driver(P3).atWorkshop(d.id).expect(200);
      await staffStatus(d.id, { status: 'READY_FOR_DELIVERY' }).expect(200);
      await waitFor(async () => (await statusOf(d.id)) === 'DELIVERY_ASSIGNED');
      const forP4 = await list(p4Id);
      expect(forP4).toEqual(expect.arrayContaining([orderA.id, orderB.id, d.id]));
      expect(forP4).not.toContain(orderC.id);
      await http.get('/v1/admin/orders').query({ driverId: 'nobody' }).set(admin).expect(400);
    });

    it("lists the partner's jobs to do (both legs, until drop-off) and the ones finished or cancelled", async () => {
      await settings({ dispatchMode: 'MANUAL' }).expect(200);
      const toWorkshop = async (id: string, phone: string, partnerId: string) => {
        await assign(id, 'PICKUP', partnerId);
        await driver(phone).pickedUp(id);
        await driver(phone).atWorkshop(id).expect(200);
        await staffStatus(id, { status: 'READY_FOR_DELIVERY' }).expect(200);
      };
      const pickupAssigned = await place();
      await assign(pickupAssigned.id, 'PICKUP', p3Id);
      const pickedUp = await place();
      await assign(pickedUp.id, 'PICKUP', p3Id);
      await driver(P3).pickedUp(pickedUp.id);
      const deliveryAssigned = await place();
      await toWorkshop(deliveryAssigned.id, P4, p4Id);
      await assign(deliveryAssigned.id, 'DELIVERY', p3Id);
      const outForDelivery = await place();
      await toWorkshop(outForDelivery.id, P4, p4Id);
      await assign(outForDelivery.id, 'DELIVERY', p3Id);
      await driver(P3).outForDelivery(outForDelivery.id).expect(200);
      const cancelledDelivery = await place();
      await toWorkshop(cancelledDelivery.id, P4, p4Id);
      await assign(cancelledDelivery.id, 'DELIVERY', p3Id);
      await staffStatus(cancelledDelivery.id, { status: 'CANCELLED', note: 'Customer away' }).expect(200);

      const ids = (body: { id: string; status: string }[]) => body.map((o) => o.id).sort();
      const active = (await driver(P3).tasks('active').expect(200)).body;
      expect(ids(active)).toEqual([pickupAssigned.id, pickedUp.id, deliveryAssigned.id, outForDelivery.id].sort());
      expect(Object.fromEntries(active.map((o: { id: string; status: string }) => [o.id, o.status]))).toEqual({
        [pickupAssigned.id]: 'PICKUP_ASSIGNED',
        [pickedUp.id]: 'PICKED_UP',
        [deliveryAssigned.id]: 'DELIVERY_ASSIGNED',
        [outForDelivery.id]: 'OUT_FOR_DELIVERY',
      });
      const history = ids((await driver(P3).tasks('history').expect(200)).body);
      // Order C (picked up, dropped off, later cancelled) and the delivery that was cancelled.
      expect(history).toEqual(expect.arrayContaining([orderC.id, cancelledDelivery.id]));
      for (const id of [pickupAssigned.id, pickedUp.id, deliveryAssigned.id, outForDelivery.id]) expect(history).not.toContain(id);
      // P4 picked these three up and dropped them off: finished pickups, in P4's history and not in their active list.
      const p4Active = ids((await driver(P4).tasks('active').expect(200)).body);
      const p4History = ids((await driver(P4).tasks('history').expect(200)).body);
      for (const id of [deliveryAssigned.id, outForDelivery.id, cancelledDelivery.id]) {
        expect(p4Active).not.toContain(id);
        expect(p4History).toContain(id);
      }
    });

    describe('pickup photos and item changes at the door', () => {
      let image: Buffer;
      const upload = (as: Record<string, string>, file = image) =>
        http.post('/v1/driver/uploads/pickup-photos').set(as).attach('file', file, 'clothes.jpg');
      const savePhotos = (id: string, body: Record<string, unknown>, phone = P3) =>
        http.put(`/v1/driver/orders/${id}/pickup-photos`).set(bearer(phone)).send(body);
      const changeItems = (id: string, quantity: number, revision: number) =>
        http.put(`/v1/driver/orders/${id}/items`).set(bearer(P3)).send({ items: [{ catalogItemId: itemId, quantity }], expectedRevision: revision });
      const pickUp = (id: string, phone = P3) => http.post(`/v1/driver/orders/${id}/picked-up`).set(bearer(phone));
      const assignedToP3 = async (quantity = 1) => {
        await settings({ dispatchMode: 'MANUAL' }).expect(200);
        const order = await place(quantity);
        await assign(order.id, 'PICKUP', p3Id);
        return order;
      };

      beforeAll(async () => {
        image = await sharp({ create: { width: 40, height: 30, channels: 3, background: '#3366aa' } }).jpeg().toBuffer();
      });

      it('lets a partner upload photos, as staff do, and nobody else on the partner route', async () => {
        const up = await upload(bearer(P3)).expect(201);
        expect(up.body.key).toMatch(/^intake\/[0-9a-f-]{36}\.webp$/);
        expect(up.body.url).toContain(up.body.key);
        expect(await prisma.orderIntakePhoto.findUniqueOrThrow({ where: { key: up.body.key } })).toMatchObject({ uploadedById: p3Id, orderId: null });
        await upload(shopper.auth).expect(403);
        await upload(admin).expect(403);
        expect((await upload(bearer(P3), Buffer.from('nope')).expect(400)).body.code).toBe('INVALID_IMAGE');
      });

      it('needs a photo before Picked up, records it as the intake, and closes photos once picked up', async () => {
        const order = await assignedToP3(2);
        expect((await pickUp(order.id).expect(409)).body.code).toBe('PICKUP_PHOTOS_REQUIRED');
        expect((await pickUp(order.id).expect(409)).body.message).toBe('Add at least one photo of the clothes before marking picked up. No photo step? Close and reopen the partner app to update it.');

        const first = (await upload(bearer(P3)).expect(201)).body;
        const second = (await upload(bearer(P3)).expect(201)).body;
        await savePhotos(order.id, { photoKeys: [] }).expect(400);
        await savePhotos(order.id, { photoKeys: ['a', 'b', 'c', 'd', 'e', 'f'] }).expect(400);
        // Another partner cannot see or photograph this order.
        await savePhotos(order.id, { photoKeys: [first.key] }, P4).expect(404);
        const saved = await savePhotos(order.id, { photoKeys: [first.key, second.key], note: ' 1 torn pocket ' }).expect(200);
        expect(saved.body.intake).toMatchObject({ count: 2, note: '1 torn pocket', photoUrls: [first.url, second.url], photoKeys: [first.key, second.key] });
        expect(saved.body.intake.recordedBy).toBeUndefined();
        // Removing a photo saves the rest; the customer and staff see the same photos.
        const kept = await savePhotos(order.id, { photoKeys: [second.key] }).expect(200);
        expect(kept.body.intake).toMatchObject({ photoUrls: [second.url], note: null });
        expect((await http.get(`/v1/orders/${order.id}`).set(shopper.auth).expect(200)).body.intake).toMatchObject({ count: 2, photoUrls: [second.url] });
        expect((await staffView(order.id)).intake).toMatchObject({ count: 2, photoKeys: [second.key], recordedBy: { name: 'Kiran' } });

        expect((await pickUp(order.id, P4).expect(403)).body.code).toBe('NOT_YOUR_ORDER');
        const picked = await pickUp(order.id).expect(200);
        expect(picked.body.status).toBe('PICKED_UP');
        const late = await savePhotos(order.id, { photoKeys: [first.key] }).expect(409);
        expect(late.body).toMatchObject({ code: 'PHOTOS_LOCKED', message: 'Photos can only be added at pickup' });
      });

      it('keeps Picked up waiting while the customer decides a higher total', async () => {
        const order = await assignedToP3(1);
        const photo = (await upload(bearer(P3)).expect(201)).body;
        await savePhotos(order.id, { photoKeys: [photo.key] }).expect(200);
        const revision = (await driver(P3).order(order.id).expect(200)).body.revision as number;
        const raised = await changeItems(order.id, 3, revision).expect(200);
        const request = raised.body.adjustments.find((a: { status: string }) => a.status === 'PENDING_CUSTOMER');
        expect(request).toMatchObject({ oldTotalPaise: 6000, newTotalPaise: 18000 });
        expect(request.expiresAt).toBeDefined();
        expect(raised.body.totalPaise).toBe(6000);
        // The partner's order view carries the waiting request.
        const seen = (await driver(P3).order(order.id).expect(200)).body;
        expect(seen.adjustments[0]).toMatchObject({ id: request.id, status: 'PENDING_CUSTOMER', newTotalPaise: 18000 });
        expect((await pickUp(order.id).expect(409)).body.code).toBe('APPROVAL_PENDING');

        await http.post(`/v1/orders/${order.id}/adjustments/${request.id}/approve`).set(shopper.auth).expect(200);
        const picked = await pickUp(order.id).expect(200);
        expect(picked.body).toMatchObject({ status: 'PICKED_UP', totalPaise: 18000 });
      });

      it('applies a lower total at once', async () => {
        const order = await assignedToP3(3);
        const revision = (await driver(P3).order(order.id).expect(200)).body.revision as number;
        const quote = await http.post(`/v1/driver/orders/${order.id}/items/quote`).set(bearer(P3))
          .send({ items: [{ catalogItemId: itemId, quantity: 2 }], expectedRevision: revision }).expect(200);
        expect(quote.body).toMatchObject({ oldTotalPaise: 18000, newTotalPaise: 12000, requiresApproval: false });
        await http.post(`/v1/driver/orders/${order.id}/items/quote`).set(bearer(P4))
          .send({ items: [{ catalogItemId: itemId, quantity: 2 }] }).expect(404);
        const lowered = await changeItems(order.id, 2, revision).expect(200);
        expect(lowered.body.totalPaise).toBe(12000);
        expect(lowered.body.items[0].quantity).toBe(2);
        expect(lowered.body.adjustments.filter((a: { status: string }) => a.status === 'PENDING_CUSTOMER')).toHaveLength(0);
        const photo = (await upload(bearer(P3)).expect(201)).body;
        const saved = await savePhotos(order.id, { photoKeys: [photo.key] }).expect(200);
        expect(saved.body.intake.count).toBe(2);
        await pickUp(order.id).expect(200);
      });
    });
    describe('handover photo, cash handover and day route', () => {
      let image: Buffer;
      const uploadDelivery = (as: Record<string, string>, file?: Buffer) =>
        http.post('/v1/driver/uploads/delivery-photos').set(as).attach('file', file ?? image, 'door.jpg');
      const cashOf = async (phone: string) => (await http.get('/v1/driver/cash').set(bearer(phone)).expect(200)).body;
      const handOver = (phone: string, amountPaise: number) => http.post('/v1/driver/cash/handovers').set(bearer(phone)).send({ amountPaise });
      const receive = (id: string, body: Record<string, unknown>, as = admin) => http.post(`/v1/admin/cash-handovers/${id}/receive`).set(as).send(body);
      const handovers = (query: Record<string, string> = {}) => http.get('/v1/admin/cash-handovers').query(query).set(admin).expect(200);
      /** An order P4 picked up and staff made ready, now out for delivery with the given partner. */
      const outForDeliveryWith = async (phone: string, partnerId: string) => {
        await settings({ dispatchMode: 'MANUAL' }).expect(200);
        const order = await place();
        await assign(order.id, 'PICKUP', p4Id);
        await driver(P4).pickedUp(order.id);
        await driver(P4).atWorkshop(order.id).expect(200);
        await staffStatus(order.id, { status: 'READY_FOR_DELIVERY' }).expect(200);
        await assign(order.id, 'DELIVERY', partnerId);
        await driver(phone).outForDelivery(order.id).expect(200);
        return { ...order, code: (await staffView(order.id)).deliveryCode as string };
      };
      let p3Handover: { id: string; amountPaise: number };
      let p4Handover: { id: string; amountPaise: number };

      beforeAll(async () => {
        image = await sharp({ create: { width: 40, height: 30, channels: 3, background: '#33aa66' } }).jpeg().toBuffer();
      });

      it('takes handover photos from partners only', async () => {
        const up = await uploadDelivery(bearer(P3)).expect(201);
        expect(up.body.key).toMatch(/^delivery\/[0-9a-f-]{36}\.webp$/);
        expect(await prisma.orderDeliveryPhoto.findUniqueOrThrow({ where: { key: up.body.key } })).toMatchObject({ uploadedById: p3Id, orderId: null });
        await uploadDelivery(shopper.auth).expect(403);
        await uploadDelivery(admin).expect(403);
        expect((await uploadDelivery(bearer(P3), Buffer.from('nope')).expect(400)).body.code).toBe('INVALID_IMAGE');
      });

      it("needs the partner's own fresh photo to mark delivered, and shows it to the customer, staff and that partner", async () => {
        const order = await outForDeliveryWith(P3, p3Id);
        const deliver = (photoKeys?: string[]) => driver(P3).delivered(order.id, { code: order.code, collectedCash: true, ...(photoKeys ? { photoKeys } : {}) });
        const mine = (await uploadDelivery(bearer(P3)).expect(201)).body.key as string;
        const theirs = (await uploadDelivery(bearer(P4)).expect(201)).body.key as string;
        const stale = await handoverPhoto(p3Id);
        await prisma.orderDeliveryPhoto.update({ where: { key: stale }, data: { createdAt: new Date(Date.now() - 13 * 60 * 60 * 1000) } });

        expect((await deliver().expect(400)).body.code).toBe('DELIVERY_PHOTO_REQUIRED');
        expect((await deliver([]).expect(400)).body.code).toBe('DELIVERY_PHOTO_REQUIRED');
        expect((await deliver([theirs]).expect(400)).body.code).toBe('INVALID_PHOTO');
        expect((await deliver([stale]).expect(400)).body.code).toBe('INVALID_PHOTO');
        expect((await deliver([mine, `delivery/${randomUUID()}.webp`]).expect(400)).body.code).toBe('INVALID_PHOTO');
        await deliver([mine, mine, mine, mine].map((k, i) => `${k}${i}`)).expect(400);
        expect(await statusOf(order.id)).toBe('OUT_FOR_DELIVERY');
        expect(await prisma.payment.count({ where: { orderId: order.id } })).toBe(0);

        const done = await deliver([mine]).expect(200);
        expect(done.body).toMatchObject({ status: 'DELIVERED', delivery: { photos: [{ url: expect.stringContaining(mine), takenAt: expect.any(String) }] } });
        expect(done.body.delivery.photos[0].takenBy).toBeUndefined();
        const seen = (await http.get(`/v1/orders/${order.id}`).set(shopper.auth).expect(200)).body;
        expect(seen.delivery.photos).toEqual([{ url: expect.stringContaining(mine), takenAt: expect.any(String) }]);
        expect((await staffView(order.id)).delivery.photos[0]).toMatchObject({ takenBy: { id: p3Id, name: 'Kiran' } });
        // The pickup partner (P4) does not see the customer's door at delivery.
        expect((await driver(P4).order(order.id).expect(200)).body.delivery).toBeNull();
        // Customer and staff lists stay light: no photos on list rows.
        expect((await http.get('/v1/orders').set(shopper.auth).expect(200)).body.items[0]).not.toHaveProperty('delivery');

        // A photo on one delivery cannot prove another.
        const second = await outForDeliveryWith(P3, p3Id);
        const reused = await driver(P3).delivered(second.id, { code: second.code, collectedCash: true, photoKeys: [mine] }).expect(400);
        expect(reused.body.code).toBe('INVALID_PHOTO');
        await driver(P3).delivered(second.id, { code: second.code, collectedCash: true, photoKeys: [(await uploadDelivery(bearer(P3)).expect(201)).body.key] }).expect(200);
      });

      it('hands over all the cash a partner holds, once, and only theirs', async () => {
        const before = await cashOf(P3);
        expect(before).toMatchObject({ cashWithYouPaise: 12000, pending: [], lastDecided: null });
        expect(before.collections).toHaveLength(2);
        expect(before.collections.every((c: { amountPaise: number }) => c.amountPaise === 6000)).toBe(true);
        const p3Payments = before.collections.map((c: { paymentId: string }) => c.paymentId);
        const p4Before = await cashOf(P4);
        expect(p4Before.cashWithYouPaise).toBeGreaterThan(0);
        for (const id of p3Payments) expect(p4Before.collections.map((c: { paymentId: string }) => c.paymentId)).not.toContain(id);

        expect((await handOver(P3, 11000).expect(409)).body).toMatchObject({ code: 'CASH_CHANGED', details: { cashWithYouPaise: 12000 } });
        const created = (await handOver(P3, 12000).expect(201)).body;
        expect(created).toMatchObject({
          status: 'PENDING', amountPaise: 12000, businessDate: istDate(new Date()), receivedAmountPaise: null, receivedAt: null, driver: { id: p3Id, name: 'Kiran' },
        });
        expect(created.collections.map((c: { paymentId: string }) => c.paymentId).sort()).toEqual([...p3Payments].sort());
        expect(created.receivedBy).toBeUndefined();
        p3Handover = created;
        expect((await handOver(P3, 12000).expect(409)).body.code).toBe('NOTHING_TO_HAND_OVER');
        expect(await cashOf(P3)).toMatchObject({ cashWithYouPaise: 0, collections: [], pending: [{ id: created.id, amountPaise: 12000 }] });
        expect(await prisma.payment.count({ where: { cashHandoverId: created.id } })).toBe(2);

        // Two taps at once (two phones): one handover gets the cash, the other is refused.
        const both = await Promise.all([handOver(P4, p4Before.cashWithYouPaise), handOver(P4, p4Before.cashWithYouPaise)]);
        expect(both.map((r) => r.status).sort()).toEqual([201, 409]);
        p4Handover = both.find((r) => r.status === 201)!.body;
        expect(await prisma.cashHandover.count({ where: { driverId: p4Id } })).toBe(1);
        expect(await prisma.payment.count({ where: { collectedById: p4Id, provider: 'CASH', cashHandoverId: null } })).toBe(0);

        await http.get('/v1/driver/cash').set(admin).expect(403);
        await http.get('/v1/driver/cash').set(shopper.auth).expect(403);
        await waitFor(async () => (await prisma.auditLog.count({ where: { action: 'cash_handover.created', actorId: { in: [p3Id, p4Id] } } })) === 2);
      });

      it('lets staff mark it received, or disputed with both figures, and tells the partner', async () => {
        const all = (await handovers()).body;
        expect(all.items[0].status).toBe('PENDING');
        expect(all.pendingPaise).toBeGreaterThanOrEqual(12000 + p4Handover.amountPaise);
        const p3Only = (await handovers({ driverId: p3Id })).body;
        expect(p3Only).toMatchObject({ total: 1, items: [{ id: p3Handover.id, collections: [{ orderNumber: expect.any(String) }, { orderNumber: expect.any(String) }] }] });
        await http.get('/v1/admin/cash-handovers').set(bearer(P3)).expect(403);
        await receive(p3Handover.id, { receivedAmountPaise: 12000 }, bearer(P3)).expect(403);
        await receive(p3Handover.id, { receivedAmountPaise: -1 }).expect(400);
        await receive(randomUUID(), { receivedAmountPaise: 1 }).expect(404);

        const received = (await receive(p3Handover.id, { receivedAmountPaise: 12000, note: ' Counted at the counter ' }).expect(200)).body;
        expect(received).toMatchObject({ status: 'RECEIVED', receivedAmountPaise: 12000, note: 'Counted at the counter', receivedBy: { name: expect.any(String) }, receivedAt: expect.any(String) });
        expect((await receive(p3Handover.id, { receivedAmountPaise: 12000 }).expect(409)).body.code).toBe('ALREADY_DECIDED');
        await waitFor(async () => Boolean(await prisma.notification.findFirst({ where: { userId: p3Id, type: 'cash_handover', title: 'Cash received' } })));
        expect(await cashOf(P3)).toMatchObject({ pending: [], lastDecided: { id: p3Handover.id, status: 'RECEIVED' } });

        const short = p4Handover.amountPaise - 500;
        const disputed = (await receive(p4Handover.id, { receivedAmountPaise: short, note: '₹5 short' }).expect(200)).body;
        expect(disputed).toMatchObject({ status: 'DISPUTED', amountPaise: p4Handover.amountPaise, receivedAmountPaise: short });
        await waitFor(async () => Boolean(await prisma.notification.findFirst({ where: { userId: p4Id, type: 'cash_handover', title: 'Cash handover: please check' } })));
        expect((await cashOf(P4)).lastDecided).toMatchObject({ status: 'DISPUTED', amountPaise: p4Handover.amountPaise, receivedAmountPaise: short });

        const today = istDate(new Date());
        const decided = (await handovers({ status: 'DECIDED', from: today, to: today })).body.items.map((h: { id: string }) => h.id);
        expect(decided).toEqual(expect.arrayContaining([p3Handover.id, p4Handover.id]));
        expect((await handovers({ status: 'PENDING' })).body.items.map((h: { id: string }) => h.id)).not.toContain(p3Handover.id);
        expect((await handovers({ status: 'DISPUTED', driverId: p4Id })).body.total).toBe(1);
        expect((await handovers({ from: addDays(today, 1) })).body.total).toBe(0);
        expect((await http.get('/v1/admin/cash-handovers').query({ from: '2026-02-30' }).set(admin).expect(400)).body.code).toBe('INVALID_DATE');
        await waitFor(async () => (await prisma.auditLog.count({ where: { entityId: { in: [p3Handover.id, p4Handover.id] }, action: { in: ['cash_handover.received', 'cash_handover.disputed'] } } })) === 2);
      });

      it('orders the day route by window and nearest stop, with stops without a pin and finished stops last', async () => {
        await settings({ dispatchMode: 'MANUAL' }).expect(200);
        const day = addDays(tomorrow, 12);
        const km = (n: number) => 17.4 + n * 0.009;
        const pickup = async (data: Record<string, unknown>) => {
          const o = await place();
          await assign(o.id, 'PICKUP', p3Id);
          await prisma.order.update({ where: { id: o.id }, data: { pickupDate: toDbDate(day), pickupLongitude: 78.45, ...data } });
          return o.id;
        };
        const farMorning = await pickup({ pickupSlot: 'MORNING', pickupLatitude: km(5) });
        const nearMorning = await pickup({ pickupSlot: 'MORNING', pickupLatitude: km(1) });
        const noPin = await pickup({ pickupSlot: 'MORNING', pickupLatitude: null, pickupLongitude: null });
        const done = await pickup({ pickupSlot: 'EVENING', pickupLatitude: km(1), status: 'PICKED_UP' });
        const noonDelivery = (await place()).id;
        await prisma.order.update({
          where: { id: noonDelivery },
          data: { status: 'DELIVERY_ASSIGNED', deliveryDriverId: p3Id, deliveryDate: toDbDate(day), deliverySlot: 'NOON', deliveryLatitude: km(2), deliveryLongitude: 78.45 },
        });
        await http.put('/v1/driver/location').set(bearer(P3)).send({ latitude: 17.4, longitude: 78.45 }).expect(204);

        const route = (await http.get('/v1/driver/route').query({ date: day }).set(bearer(P3)).expect(200)).body;
        expect(route).toMatchObject({ date: day, origin: 'PARTNER' });
        expect(route.stops.map((s: { orderId: string }) => s.orderId)).toEqual([nearMorning, farMorning, noonDelivery, noPin, done]);
        expect(route.stops.map((s: { sequence: number | null }) => s.sequence)).toEqual([1, 2, 3, 4, null]);
        expect(route.stops[2]).toMatchObject({ kind: 'DELIVERY', slot: 'NOON', status: 'DELIVERY_ASSIGNED', done: false, latitude: km(2) });
        expect(route.stops[0]).toMatchObject({ kind: 'PICKUP', slot: 'MORNING', slotLabel: expect.any(String), area: 'Ameerpet, Hyderabad', done: false });
        expect(route.stops[3]).toMatchObject({ latitude: null, longitude: null });
        expect(route.stops[3].address).toContain('Lake Road');
        // A finished stop keeps the area only.
        expect(route.stops[4]).toMatchObject({ done: true, address: 'Ameerpet, Hyderabad', latitude: null, longitude: null });

        // An old location is not used; with no hub set either, each window starts from the earliest booked.
        await prisma.driverProfile.update({ where: { userId: p3Id }, data: { locationUpdatedAt: new Date(Date.now() - 13 * 60 * 60 * 1000) } });
        const stale = (await http.get('/v1/driver/route').query({ date: day }).set(bearer(P3)).expect(200)).body;
        expect(stale.origin).toBeNull();
        expect(stale.stops.map((s: { orderId: string }) => s.orderId)).toEqual([farMorning, nearMorning, noonDelivery, noPin, done]);

        const theirs = (await http.get('/v1/driver/route').query({ date: day }).set(bearer(P4)).expect(200)).body;
        expect(theirs.stops).toEqual([]);
        expect((await http.get('/v1/driver/route').set(bearer(P3)).expect(200)).body.date).toBe(istDate(new Date()));
        expect((await http.get('/v1/driver/route').query({ date: '2026-02-30' }).set(bearer(P3)).expect(400)).body.code).toBe('INVALID_DATE');
        await http.get('/v1/driver/route').query({ date: '30-11-2026' }).set(bearer(P3)).expect(400);
        await http.get('/v1/driver/route').set(shopper.auth).expect(403);
      });
    });

  });

  describe('edge cases: offers, refunds, price requests and the last pickup place', () => {
    // Runs last, with its own customers and partners. Every other partner is taken offline so offers go to these two only.
    const admin = bearer(PHONES.admin);
    const P5 = '9888800005';
    const P6 = '9888800006';
    let p5Id: string;
    let p6Id: string;
    let buyer: { id: string; auth: Record<string, string>; addressId: string };
    let rival: { id: string; auth: Record<string, string>; addressId: string };

    async function shopperFor(digits: string, name: string) {
      const user = await prisma.user.create({ data: { firebaseUid: `dev-91${digits}`, phone: `+91${digits}`, name, role: 'CUSTOMER' } });
      const address = await prisma.address.create({
        data: { userId: user.id, houseNo: '4-2', street: 'Hill Road', area: 'Banjara Hills', city: 'Hyderabad', state: 'Telangana', pincode: '500034', latitude: 17.4126, longitude: 78.4482, isPrimary: true },
      });
      return { id: user.id, auth: bearer(digits), addressId: address.id };
    }
    const placeBy = async (who: typeof buyer, extra: Record<string, unknown> = {}) =>
      (
        await http
          .post('/v1/orders')
          .set(who.auth)
          .send({
            items: [{ catalogItemId: shirtId, quantity: 2 }],
            pickupDate: tomorrow,
            pickupSlot: 'MORNING',
            deliveryDate: addDays(tomorrow, 4),
            deliverySlot: 'EVENING',
            pickupAddressId: who.addressId,
            paymentMethod: 'COD',
            ...extra,
          })
          .expect(201)
      ).body as { id: string; orderNumber: string; totalPaise: number; revision: number };
    const setSettings = async (data: Record<string, unknown>) => {
      await prisma.businessSettings.update({ where: { id: 1 }, data });
      await app.get(SettingsService).getFresh();
    };

    beforeAll(async () => {
      await setSettings({ dispatchMode: 'OFFERS', singlePartnerId: null, pickupCapacityPerSlot: null, servicePincodes: [], serviceCenterLatitude: null, serviceCenterLongitude: null, serviceRadiusKm: null });
      await prisma.driverProfile.updateMany({ data: { isOnline: false } });
      p5Id = (await http.post('/v1/admin/drivers').set(admin).send({ phone: P5, name: 'Anil' }).expect(201)).body.id;
      p6Id = (await http.post('/v1/admin/drivers').set(admin).send({ phone: P6, name: 'Bhavani' }).expect(201)).body.id;
      // Signed in as the partner app would (the session endpoint's rate limit is used up by now).
      for (const [id, phone] of [[p5Id, P5], [p6Id, P6]]) {
        await prisma.user.update({ where: { id }, data: { firebaseUid: `dev-91${phone}` } });
        await http.put('/v1/driver/online').set(bearer(phone)).send({ isOnline: true }).expect(204);
      }
      await http.put('/v1/driver/location').set(bearer(P5)).send({ latitude: 17.413, longitude: 78.449 }).expect(204);
      await http.put('/v1/driver/location').set(bearer(P6)).send({ latitude: 17.42, longitude: 78.45 }).expect(204);
      buyer = await shopperFor('9888800001', 'Edge Buyer');
      rival = await shopperFor('9888800002', 'Edge Rival');
    });

    describe('offers', () => {
      /** Places an order for the buyer, runs its first round and returns each partner's offer. */
      async function offered() {
        const order = await placeBy(buyer);
        await waitFor(() => jobs.has('dispatch-round', (d) => d.orderId === order.id));
        await jobs.run('dispatch-round', (d) => d.orderId === order.id);
        const [o5, o6] = await Promise.all([offerFor(P5, order.id), offerFor(P6, order.id)]);
        return { order, o5, o6 };
      }
      const accept = (phone: string, offerId: string) => http.post(`/v1/driver/offers/${offerId}/accept`).set(bearer(phone));
      const decline = (phone: string, offerId: string) => http.post(`/v1/driver/offers/${offerId}/reject`).set(bearer(phone));
      const offerRow = (id: string) => prisma.dispatchOffer.findUniqueOrThrow({ where: { id } });

      it('refuses to accept or decline an offer whose time ran out, and leaves the order waiting', async () => {
        const { order, o5 } = await offered();
        await prisma.dispatchOffer.update({ where: { id: o5 }, data: { expiresAt: new Date(Date.now() - 1000) } });
        expect((await accept(P5, o5).expect(409)).body.code).toBe('OFFER_EXPIRED');
        expect((await decline(P5, o5).expect(409)).body.code).toBe('OFFER_EXPIRED');
        // An expired offer is no longer listed for the partner.
        const listed = (await http.get('/v1/driver/offers').set(bearer(P5)).expect(200)).body as { offerId: string }[];
        expect(listed.map((o) => o.offerId)).not.toContain(o5);
        expect((await offerRow(o5)).status).toBe('PENDING');
        expect(await prisma.order.findUniqueOrThrow({ where: { id: order.id } })).toMatchObject({ status: 'PENDING', pickupDriverId: null });
      });

      it('closes the other offers once one partner accepts', async () => {
        const { order, o5, o6 } = await offered();
        expect((await accept(P5, o5).expect(200)).body).toMatchObject({ status: 'PICKUP_ASSIGNED', pickupDriver: { id: p5Id } });
        expect((await accept(P6, o6).expect(409)).body.code).toBe('OFFER_CLOSED');
        expect((await decline(P6, o6).expect(409)).body.code).toBe('OFFER_CLOSED');
        expect((await offerRow(o6)).status).toBe('CANCELLED');
        expect((await prisma.order.findUniqueOrThrow({ where: { id: order.id } })).pickupDriverId).toBe(p5Id);
        // Accepting your own offer twice is refused too, and changes nothing.
        expect((await accept(P5, o5).expect(409)).body.code).toBe('OFFER_CLOSED');
      });

      it('gives the order to exactly one of two partners who accept at the same moment', async () => {
        for (let i = 0; i < 3; i++) {
          const { order, o5, o6 } = await offered();
          const results = await Promise.all([accept(P5, o5), accept(P6, o6)]);
          expect(results.map((r) => r.status).sort()).toEqual([200, 409]);
          const winner = results.find((r) => r.status === 200)!;
          const loser = results.find((r) => r.status === 409)!;
          expect(['OFFER_TAKEN', 'OFFER_CLOSED']).toContain(loser.body.code);
          const row = await prisma.order.findUniqueOrThrow({ where: { id: order.id } });
          expect(row).toMatchObject({ status: 'PICKUP_ASSIGNED', pickupDriverId: winner.body.pickupDriver.id });
          const statuses = (await prisma.dispatchOffer.findMany({ where: { orderId: order.id } })).map((o) => o.status).sort();
          expect(statuses).toEqual(['ACCEPTED', 'CANCELLED']);
          expect(await prisma.orderEvent.count({ where: { orderId: order.id, toStatus: 'PICKUP_ASSIGNED' } })).toBe(1);
          // Free both partners for the next go.
          await http.post(`/v1/admin/orders/${order.id}/status`).set(admin).send({ status: 'CANCELLED', note: 'Test race done' }).expect(200);
        }
      });

      it('lets a partner decline once, keeps the order for the others, and skips them next round', async () => {
        const { order, o5, o6 } = await offered();
        await decline(P5, o5).expect(204);
        expect((await offerRow(o5)).status).toBe('REJECTED');
        expect((await decline(P5, o5).expect(409)).body.code).toBe('OFFER_CLOSED');
        expect((await accept(P5, o5).expect(409)).body.code).toBe('OFFER_CLOSED');
        // Somebody else's offer is not theirs to answer.
        await decline(P5, o6).expect(404);
        await accept(P5, o6).expect(404);
        // P6 still holds an open offer, so no new round started.
        expect(await prisma.dispatchOffer.count({ where: { orderId: order.id } })).toBe(2);
        expect((await offerRow(o6)).status).toBe('PENDING');
        expect((await prisma.order.findUniqueOrThrow({ where: { id: order.id } })).status).toBe('PENDING');

        // P6 lets it time out: the next round skips P5, who said no, and nobody is left.
        await prisma.dispatchOffer.update({ where: { id: o6 }, data: { expiresAt: new Date(Date.now() - 1000) } });
        await jobs.run('dispatch-expire', (d) => d.orderId === order.id);
        expect((await offerRow(o6)).status).toBe('EXPIRED');
        const offers = await prisma.dispatchOffer.findMany({ where: { orderId: order.id } });
        expect(offers).toHaveLength(2);
        expect((await prisma.order.findUniqueOrThrow({ where: { id: order.id } })).dispatchFailedAt).not.toBeNull();
        await http.post(`/v1/admin/orders/${order.id}/status`).set(admin).send({ status: 'CANCELLED', note: 'Test done' }).expect(200);
      });

      it('refuses an accept from a partner already at the most pickups and deliveries at once', async () => {
        await setSettings({ driverMaxActiveLegs: 1 });
        try {
          // P5 holds no job when the offer is made (earlier tests left one), then staff give them one by hand.
          for (const held of await prisma.order.findMany({ where: { pickupDriverId: p5Id, status: 'PICKUP_ASSIGNED' } })) {
            await http.post(`/v1/admin/orders/${held.id}/status`).set(admin).send({ status: 'CANCELLED', note: 'Free P5' }).expect(200);
          }
          const { order, o5 } = await offered();
          const other = await placeBy(rival);
          await http.post(`/v1/admin/orders/${other.id}/assign`).set(admin).send({ leg: 'PICKUP', driverId: p5Id }).expect(200);

          const refused = await accept(P5, o5).expect(409);
          expect(refused.body.code).toBe('TOO_MANY_ACTIVE');
          expect((await offerRow(o5)).status).toBe('PENDING');
          expect(await prisma.order.findUniqueOrThrow({ where: { id: order.id } })).toMatchObject({ status: 'PENDING', pickupDriverId: null });
          // Declining is still allowed.
          await decline(P5, o5).expect(204);
          await http.post(`/v1/admin/orders/${order.id}/status`).set(admin).send({ status: 'CANCELLED', note: 'Test done' }).expect(200);
          await http.post(`/v1/admin/orders/${other.id}/status`).set(admin).send({ status: 'CANCELLED', note: 'Test done' }).expect(200);
        } finally {
          await setSettings({ driverMaxActiveLegs: 3 });
        }
      });

      it('refuses a staff assignment to anyone but an active partner', async () => {
        const order = await placeBy(buyer);
        const assign = (driverId: string) => http.post(`/v1/admin/orders/${order.id}/assign`).set(admin).send({ leg: 'PICKUP', driverId });
        const admins = await prisma.user.findFirstOrThrow({ where: { role: 'ADMIN' } });
        for (const id of [randomUUID(), buyer.id, admins.id]) {
          const res = await assign(id).expect(400);
          expect(res.body.code).toBe('INVALID_DRIVER');
        }
        await prisma.user.update({ where: { id: p6Id }, data: { isActive: false } });
        try {
          expect((await assign(p6Id).expect(400)).body.code).toBe('INVALID_DRIVER');
        } finally {
          await prisma.user.update({ where: { id: p6Id }, data: { isActive: true } });
        }
        expect(await prisma.order.findUniqueOrThrow({ where: { id: order.id } })).toMatchObject({ status: 'PENDING', pickupDriverId: null });
        // A driver id that is not a UUID is refused before the service runs.
        await assign('not-a-uuid').expect(400);
        await http.post(`/v1/admin/orders/${order.id}/status`).set(admin).send({ status: 'CANCELLED', note: 'Test done' }).expect(200);
      });
    });

    describe('refunds', () => {
      const refundsOf = (orderId: string) => `/v1/admin/orders/${orderId}/refunds`;
      async function payOnline(orderId: string, razorpayPaymentId: string) {
        const checkout = await http.post(`/v1/orders/${orderId}/payments/razorpay`).set(buyer.auth).expect(201);
        const razorpayOrderId = checkout.body.razorpayOrderId as string;
        const razorpaySignature = createHmac('sha256', razorpay.keySecret).update(`${razorpayOrderId}|${razorpayPaymentId}`).digest('hex');
        await http.post('/v1/payments/razorpay/verify').set(buyer.auth).send({ razorpayOrderId, razorpayPaymentId, razorpaySignature }).expect(200);
      }
      function refundWebhook(event: 'refund.processed' | 'refund.failed', id: string) {
        const body = JSON.stringify({
          event,
          payload: { refund: { entity: { id, entity: 'refund', payment_id: 'pay_unknown', amount: 500, status: event.slice(7) } } },
        });
        const signature = createHmac('sha256', razorpay.webhookSecret).update(body).digest('hex');
        return http.post('/v1/webhooks/razorpay').set('content-type', 'application/json').set('x-razorpay-signature', signature).send(body);
      }

      let mixedId: string;

      it('refuses to send more through Razorpay than was paid online, even when cash makes up the rest', async () => {
        const order = await placeBy(buyer, { paymentMethod: 'ONLINE', items: [{ catalogItemId: shirtId, quantity: 4 }] });
        mixedId = order.id;
        // Part paid in cash at the door, the rest online.
        await http.post(`/v1/admin/orders/${order.id}/payments/cash`).set(admin).send({ amountPaise: 2000 }).expect(204);
        await payOnline(order.id, 'pay_edge_mixed');
        const paid = await prisma.order.findUniqueOrThrow({ where: { id: order.id } });
        expect(paid.paidPaise).toBe(order.totalPaise);
        const online = order.totalPaise - 2000;

        const sentBefore = razorpay.refunds.length;
        const res = await http.post(refundsOf(order.id)).set(admin).send({ amountPaise: online + 1, method: 'RAZORPAY', note: 'All of it' }).expect(409);
        expect(res.body).toMatchObject({ code: 'REFUND_EXCEEDS_ONLINE_PAID', details: { refundablePaise: online } });
        expect(razorpay.refunds.length).toBe(sentBefore);
        expect(await prisma.refund.count({ where: { orderId: order.id } })).toBe(0);

        // Once the online part is refunded, nothing more can go back through Razorpay, but cash still can.
        await http.post(refundsOf(order.id)).set(admin).send({ amountPaise: online, method: 'RAZORPAY', note: 'Online part' }).expect(201);
        const none = await http.post(refundsOf(order.id)).set(admin).send({ amountPaise: 1, method: 'RAZORPAY', note: 'One more' }).expect(409);
        expect(none.body).toMatchObject({ code: 'REFUND_EXCEEDS_ONLINE_PAID', details: { refundablePaise: 0 } });
        expect(none.body.message).toContain('already been refunded');
        const cash = await http.post(refundsOf(order.id)).set(admin).send({ amountPaise: 2000, method: 'CASH', note: 'Cash part' }).expect(201);
        expect(cash.body).toMatchObject({ refundedPaise: order.totalPaise, paymentStatus: 'REFUNDED' });
      });

      it("saves nothing when Razorpay answers 'failed', and keeps what went through when a later part fails", async () => {
        const order = await placeBy(buyer, { paymentMethod: 'ONLINE' });
        await payOnline(order.id, 'pay_edge_declined');
        const sentBefore = razorpay.refunds.length;
        razorpay.queueRefunds('failed');
        const declined = await http.post(refundsOf(order.id)).set(admin).send({ amountPaise: 1000, method: 'RAZORPAY', note: 'Try' }).expect(502);
        expect(declined.body).toMatchObject({ code: 'REFUND_GATEWAY_ERROR', message: 'Razorpay declined the refund' });
        expect(await prisma.refund.count({ where: { orderId: order.id } })).toBe(0);
        expect(await prisma.order.findUniqueOrThrow({ where: { id: order.id } })).toMatchObject({ refundedPaise: 0, paymentStatus: 'PAID' });
        // The fake records the call even when it says 'failed'; the money is not counted.
        expect(razorpay.refunds.length).toBe(sentBefore + 1);
        expect(await prisma.auditLog.count({ where: { action: 'order.refunded', entityId: order.id } })).toBe(0);
      });

      it('ignores a refund webhook for a refund it does not know, and changes nothing', async () => {
        const before = await prisma.refund.findMany({ where: { orderId: mixedId }, orderBy: { createdAt: 'asc' } });
        const order = await prisma.order.findUniqueOrThrow({ where: { id: mixedId } });
        await refundWebhook('refund.processed', 'rfnd_never_sent').expect(200);
        await refundWebhook('refund.failed', 'rfnd_never_sent').expect(200);
        expect(await prisma.refund.findMany({ where: { orderId: mixedId }, orderBy: { createdAt: 'asc' } })).toEqual(before);
        expect(await prisma.order.findUniqueOrThrow({ where: { id: mixedId } })).toMatchObject({ refundedPaise: order.refundedPaise, paymentStatus: order.paymentStatus });
        expect(await prisma.refund.count({ where: { razorpayRefundId: 'rfnd_never_sent' } })).toBe(0);
      });
    });

    describe('price requests', () => {
      const raise = (orderId: string, revision: number, quantity = 3) =>
        http.put(`/v1/admin/orders/${orderId}/items`).set(admin).send({ items: [{ catalogItemId: shirtId, quantity }], expectedRevision: revision, note: 'One more shirt' }).expect(200);
      const decide = (orderId: string, requestId: string, decision: 'approve' | 'decline', who = buyer) =>
        http.post(`/v1/orders/${orderId}/adjustments/${requestId}/${decision}`).set(who.auth);
      async function pending() {
        const order = await placeBy(buyer);
        const proposed = await raise(order.id, order.revision);
        const request = proposed.body.adjustments.find((a: { status: string }) => a.status === 'PENDING_CUSTOMER');
        expect(request).toBeDefined();
        return { order, requestId: request.id as string, newTotalPaise: request.newTotalPaise as number };
      }

      it('is a 404 for a request that does not exist or belongs to another order', async () => {
        const a = await pending();
        const b = await placeBy(buyer);
        expect((await decide(a.order.id, randomUUID(), 'approve').expect(404)).body.code).toBe('NOT_FOUND');
        await decide(b.id, a.requestId, 'approve').expect(404);
        await decide(b.id, a.requestId, 'decline').expect(404);
        await decide(a.order.id, a.requestId, 'approve', rival).expect(404);
        expect((await prisma.orderAdjustment.findUniqueOrThrow({ where: { id: a.requestId } })).status).toBe('PENDING_CUSTOMER');
      });

      it('tells the customer a request expired, and keeps the original total', async () => {
        const { order, requestId } = await pending();
        await prisma.orderAdjustment.update({ where: { id: requestId }, data: { expiresAt: new Date(Date.now() - 1000) } });
        for (const decision of ['approve', 'decline'] as const) {
          const res = await decide(order.id, requestId, decision).expect(409);
          expect(res.body.code).toBe('ADJUSTMENT_EXPIRED');
        }
        expect((await prisma.orderAdjustment.findUniqueOrThrow({ where: { id: requestId } })).status).toBe('EXPIRED');
        expect((await prisma.order.findUniqueOrThrow({ where: { id: order.id } })).totalPaise).toBe(order.totalPaise);
      });

      it('refuses a decision once the bill or the order moved under the request', async () => {
        // ORDER_CHANGED guards against changes the API itself blocks while a request is open, so they are written directly.
        const changes: Record<string, (o: { id: string; totalPaise: number }) => object> = {
          revision: () => ({ revision: { increment: 1 } }),
          total: (o) => ({ totalPaise: o.totalPaise + 100 }),
          status: () => ({ status: 'READY_FOR_DELIVERY' }),
        };
        for (const [what, change] of Object.entries(changes)) {
          const { order, requestId } = await pending();
          await prisma.order.update({ where: { id: order.id }, data: change(order) });
          for (const decision of ['approve', 'decline'] as const) {
            const res = await decide(order.id, requestId, decision).expect(409);
            expect(res.body.code, what).toBe('ORDER_CHANGED');
          }
          expect((await prisma.orderAdjustment.findUniqueOrThrow({ where: { id: requestId } })).status).toBe('PENDING_CUSTOMER');
        }
      });

      it('calls a request closed by cancelling the order decided, not expired', async () => {
        const { order, requestId } = await pending();
        await http.post(`/v1/admin/orders/${order.id}/status`).set(admin).send({ status: 'CANCELLED', note: 'Customer away' }).expect(200);
        const res = await decide(order.id, requestId, 'approve').expect(409);
        expect(res.body.code).toBe('ADJUSTMENT_DECIDED');
        expect((await prisma.order.findUniqueOrThrow({ where: { id: order.id } })).totalPaise).toBe(order.totalPaise);
      });

      it('lets only one of an approve and a decline sent at the same moment win', async () => {
        for (let i = 0; i < 3; i++) {
          const { order, requestId, newTotalPaise } = await pending();
          const results = await Promise.all([decide(order.id, requestId, 'approve'), decide(order.id, requestId, 'decline')]);
          expect(results.map((r) => r.status).sort()).toEqual([200, 409]);
          const loser = results.find((r) => r.status === 409)!;
          expect(loser.body.code).toBe('ADJUSTMENT_DECIDED');
          const approved = results[0].status === 200;
          const row = await prisma.orderAdjustment.findUniqueOrThrow({ where: { id: requestId } });
          expect(row.status).toBe(approved ? 'APPROVED' : 'DECLINED');
          const after = await prisma.order.findUniqueOrThrow({ where: { id: order.id } });
          expect(after.totalPaise).toBe(approved ? newTotalPaise : order.totalPaise);
        }
      });

      it('applies the new total once when the customer approves twice at the same moment', async () => {
        const { order, requestId, newTotalPaise } = await pending();
        const results = await Promise.all([decide(order.id, requestId, 'approve'), decide(order.id, requestId, 'approve')]);
        expect(results.map((r) => r.status)).toEqual([200, 200]);
        const after = await prisma.order.findUniqueOrThrow({ where: { id: order.id }, include: { items: true } });
        expect(after.totalPaise).toBe(newTotalPaise);
        expect(after.items.map((i) => i.quantity)).toEqual([3]);
        // Placed (0), request (+1), approval (+1).
        expect(after.revision).toBe(order.revision + 2);
        expect(await prisma.orderEvent.count({ where: { orderId: order.id, note: { startsWith: 'Customer approved the new total' } } })).toBe(1);
      });
    });

    describe('the last pickup place', () => {
      it('goes to exactly one of many bookings from different customers and staff made at the same moment', async () => {
        const w = { pickupDate: addDays(tomorrow, 11), pickupSlot: 'NOON' };
        const waiting = () =>
          prisma.order.count({ where: { pickupDate: new Date(`${w.pickupDate}T00:00:00.000Z`), pickupSlot: 'NOON', status: { in: ['PENDING', 'PICKUP_ASSIGNED'] } } });
        const already = await waiting();
        await setSettings({ pickupCapacityPerSlot: already + 1 });
        try {
          const body = (who: typeof buyer) => ({
            items: [{ catalogItemId: shirtId, quantity: 2 }],
            ...w,
            deliveryDate: addDays(tomorrow, 14),
            deliverySlot: 'EVENING',
            pickupAddressId: who.addressId,
            paymentMethod: 'COD',
          });
          const attempts = await Promise.all([
            ...Array.from({ length: 4 }, () => http.post('/v1/orders').set(buyer.auth).send(body(buyer))),
            ...Array.from({ length: 4 }, () => http.post('/v1/orders').set(rival.auth).send(body(rival))),
            ...Array.from({ length: 2 }, () => http.post('/v1/admin/orders').set(admin).send({ customerId: rival.id, ...body(rival) })),
          ]);
          expect(attempts.map((r) => r.status).sort()).toEqual([201, ...Array(9).fill(409)]);
          for (const r of attempts.filter((x) => x.status === 409)) expect(r.body.code).toBe('SLOT_FULL');
          expect(await waiting()).toBe(already + 1);
        } finally {
          await setSettings({ pickupCapacityPerSlot: null });
        }
      });
    });
  });

  describe('admin dashboard cache', () => {
    it('serves the dashboard from memory, and reads it again once an order changes', async () => {
      const customerId = (await prisma.user.findFirstOrThrow({ where: { phone: `+91${PHONES.customer}` } })).id;
      const read = async () => (await http.get('/v1/admin/dashboard').set(bearer(PHONES.admin)).expect(200)).body;
      const before = (await dashboard().set(bearer(PHONES.admin)).expect(200)).body;
      // A row written behind the API's back is not seen while the cached dashboard is fresh.
      await prisma.pushDelivery.create({ data: { userId: customerId, app: 'CUSTOMER', type: 't', title: 't', status: 'FAILED', deviceCount: 1, failedCount: 1 } });
      expect((await read()).undeliveredAlerts).toBe(before.undeliveredAlerts);
      // A booking through the API drops the cache.
      const placed = await http
        .post('/v1/orders')
        .set(bearer(PHONES.customer))
        .send({
          items: [{ catalogItemId: shirtId, quantity: 1 }],
          pickupDate: addDays(tomorrow, 9),
          pickupSlot: 'EVENING',
          deliveryDate: addDays(tomorrow, 12),
          deliverySlot: 'EVENING',
          pickupAddressId: addressId,
          paymentMethod: 'COD',
        })
        .expect(201);
      const after = await read();
      expect(after.ordersToday).toBe(before.ordersToday + 1);
      expect(after.undeliveredAlerts).toBe(before.undeliveredAlerts + 1);
      await http.post(`/v1/orders/${placed.body.id}/cancel`).set(bearer(PHONES.customer)).send({ reason: 'Test booking' }).expect(200);
      expect((await read()).byStatus.CANCELLED).toBe((after.byStatus.CANCELLED ?? 0) + 1);
    });

    it('counts money collected by when it was captured, not when the payment row last changed', async () => {
      const order = await prisma.order.findFirstOrThrow({ where: { customer: { phone: `+91${PHONES.customer}` } } });
      const before = (await dashboard().set(bearer(PHONES.admin)).expect(200)).body;
      const DAY = 24 * 60 * 60 * 1000;
      // Captured 40 days ago but touched today (as a later refund or note would): outside every window.
      await prisma.payment.create({ data: { orderId: order.id, provider: 'CASH', status: 'CAPTURED', amountPaise: 777, capturedAt: new Date(Date.now() - 40 * DAY) } });
      // Captured 3 days ago: in the last 7 and 30 days, not today.
      await prisma.payment.create({ data: { orderId: order.id, provider: 'CASH', status: 'CAPTURED', amountPaise: 300, capturedAt: new Date(Date.now() - 3 * DAY) } });
      const after = (await dashboard().set(bearer(PHONES.admin)).expect(200)).body;
      expect(after.collectedTodayPaise).toBe(before.collectedTodayPaise);
      expect(after.collectedLast7DaysPaise).toBe(before.collectedLast7DaysPaise + 300);
      expect(after.collectedLast30DaysPaise).toBe(before.collectedLast30DaysPaise + 300);
    });
  });

  describe('boot recovery', () => {
    it('runs once the job scheduler is ready, so the jobs it re-queues are kept', async () => {
      // Nest bootstrapped the app (and the in-memory scheduler) before the suite started.
      expect(jobs.bootstrapped).toBe(true);
      const customerId = (await prisma.user.findFirstOrThrow({ where: { phone: `+91${PHONES.customer}` } })).id;
      const campaign = await prisma.campaign.create({
        data: { title: 'Boot recovery', body: 'Queued again after a restart', audience: 'ALL', status: 'SCHEDULED', scheduledAt: new Date(Date.now() + 3_600_000), createdById: customerId },
      });
      jobs.clear();
      // A task added after the scheduler is ready runs straight away, as each service's recovery would after a restart.
      app.get(JobScheduler).whenReady('test recovery', () => app.get(CampaignsService).requeueScheduled());
      await waitFor(async () => jobs.has('campaigns-send', (d) => d.campaignId === campaign.id));
      await prisma.campaign.delete({ where: { id: campaign.id } });
      jobs.clear();
    });
  });

  describe('admin pickup and delivery without partners', () => {
    const adminAuth = bearer(PHONES.admin);
    const superAdminAuth = bearer(PHONES.superAdmin);
    const ADMIN2_PHONE = '9799900001';
    const CUST_PHONE = '9799900002';
    const PARTNER_PHONE = '9799900003';
    const CUST_TOKEN = 'fcm-g31-customer-token';

    let adminId: string;
    let superAdminId: string;
    let admin2Id: string;
    let partnerId: string;
    let cust: { id: string; auth: Record<string, string>; addressId: string };
    let photoJpeg: Buffer;
    let prevMessaging: FakeMessaging | null = null;
    let usedAdminProofKey: string;

    const admin2Auth = bearer(ADMIN2_PHONE);
    const partnerAuth = bearer(PARTNER_PHONE);

    const placeOrder = async (extra: Record<string, unknown> = {}) =>
      (
        await http
          .post('/v1/orders')
          .set(cust.auth)
          .send({
            items: [{ catalogItemId: shirtId, quantity: 2 }],
            pickupDate: addDays(tomorrow, 2),
            pickupSlot: 'MORNING',
            deliveryDate: addDays(tomorrow, 5),
            deliverySlot: 'EVENING',
            pickupAddressId: cust.addressId,
            paymentMethod: 'COD',
            ...extra,
          })
          .expect(201)
      ).body as { id: string; orderNumber: string; totalPaise: number; revision: number };

    const adminView = async (id: string, as: Record<string, string> = adminAuth) => (await http.get(`/v1/admin/orders/${id}`).set(as).expect(200)).body;
    const customerView = async (id: string) => (await http.get(`/v1/orders/${id}`).set(cust.auth).expect(200)).body;
    const changeStatus = (id: string, body: Record<string, unknown>, as: Record<string, string> = adminAuth) =>
      http.post(`/v1/admin/orders/${id}/status`).set(as).send(body);
    const uploadAdminDeliveryPhoto = (as: Record<string, string> = adminAuth, file?: Buffer) =>
      http.post('/v1/admin/uploads/delivery-photos').set(as).attach('file', file ?? photoJpeg, 'proof.jpg');
    const uploadAdminIntakePhoto = (as: Record<string, string> = adminAuth) =>
      http.post('/v1/admin/uploads/intake-photos').set(as).attach('file', photoJpeg, 'pickup.jpg');

    const statusNotification = async (orderId: string, status: string) => {
      const where = {
        userId: cust.id,
        type: 'order_status',
        AND: [{ data: { path: ['orderId'], equals: orderId } }, { data: { path: ['status'], equals: status } }],
      };
      await waitFor(async () => (await prisma.notification.count({ where })) > 0);
      return prisma.notification.findFirstOrThrow({ where });
    };

    const walkToOutForDelivery = async () => {
      const order = await placeOrder();
      await changeStatus(order.id, { status: 'PICKED_UP' }).expect(200);
      await changeStatus(order.id, { status: 'PROCESSING' }).expect(200);
      await changeStatus(order.id, { status: 'READY_FOR_DELIVERY' }).expect(200);
      await changeStatus(order.id, { status: 'OUT_FOR_DELIVERY' }).expect(200);
      const code = (await adminView(order.id)).deliveryCode as string;
      return { ...order, code };
    };

    beforeAll(async () => {
      prevMessaging = firebase.messaging;
      firebase.messaging = fcm;
      photoJpeg = await sharp({ create: { width: 40, height: 30, channels: 3, background: '#228855' } }).jpeg().toBuffer();

      await prisma.businessSettings.update({
        where: { id: 1 },
        data: {
          dispatchMode: 'OFFERS',
          singlePartnerId: null,
          pickupCapacityPerSlot: null,
          servicePincodes: [],
          serviceCenterLatitude: null,
          serviceCenterLongitude: null,
          serviceRadiusKm: null,
        },
      });
      await app.get(SettingsService).getFresh();
      await prisma.driverProfile.updateMany({ data: { isOnline: false } });

      adminId = (await prisma.user.findFirstOrThrow({ where: { phone: `+91${PHONES.admin}` } })).id;
      superAdminId = (await prisma.user.findFirstOrThrow({ where: { phone: `+91${PHONES.superAdmin}` } })).id;
      const admin2 = await prisma.user.create({
        data: { firebaseUid: `dev-91${ADMIN2_PHONE}`, phone: `+91${ADMIN2_PHONE}`, name: 'Second Admin', role: 'ADMIN' },
      });
      admin2Id = admin2.id;

      partnerId = (await http.post('/v1/admin/drivers').set(adminAuth).send({ phone: PARTNER_PHONE, name: 'G31 Partner' }).expect(201)).body.id;
      await prisma.user.update({ where: { id: partnerId }, data: { firebaseUid: `dev-91${PARTNER_PHONE}` } });
      await http.put('/v1/driver/online').set(partnerAuth).send({ isOnline: true }).expect(204);
      await http.put('/v1/driver/location').set(partnerAuth).send({ latitude: 17.4126, longitude: 78.4482 }).expect(204);

      const user = await prisma.user.create({
        data: { firebaseUid: `dev-91${CUST_PHONE}`, phone: `+91${CUST_PHONE}`, name: 'Nandini', role: 'CUSTOMER' },
      });
      const address = await prisma.address.create({
        data: {
          userId: user.id,
          houseNo: '12-B',
          street: 'Jubilee Road',
          area: 'Jubilee Hills',
          city: 'Hyderabad',
          state: 'Telangana',
          pincode: '500033',
          latitude: 17.4126,
          longitude: 78.4482,
          isPrimary: true,
        },
      });
      await prisma.device.create({
        data: { userId: user.id, fcmToken: CUST_TOKEN, platform: 'ANDROID', app: 'CUSTOMER' },
      });
      cust = { id: user.id, auth: bearer(CUST_PHONE), addressId: address.id };
    });

    afterAll(async () => {
      await prisma.driverProfile.updateMany({ where: { userId: partnerId }, data: { isOnline: false } });
      firebase.messaging = prevMessaging;
    });

    it('lets ADMIN and SUPER_ADMIN upload delivery proof photos under their own prefix, and blocks customers and partners', async () => {
      const up1 = await uploadAdminDeliveryPhoto(adminAuth).expect(201);
      expect(up1.body.key).toMatch(new RegExp(`^delivery/${adminId}/[0-9a-f-]{36}\\.webp$`));
      expect(up1.body.url).toContain(up1.body.key);
      expect(await prisma.orderDeliveryPhoto.findUniqueOrThrow({ where: { key: up1.body.key } })).toMatchObject({
        uploadedById: adminId,
        orderId: null,
      });

      const upSuper = await uploadAdminDeliveryPhoto(superAdminAuth).expect(201);
      expect(upSuper.body.key).toMatch(new RegExp(`^delivery/${superAdminId}/[0-9a-f-]{36}\\.webp$`));

      const up2 = await uploadAdminDeliveryPhoto(admin2Auth).expect(201);
      expect(up2.body.key).toMatch(new RegExp(`^delivery/${admin2Id}/[0-9a-f-]{36}\\.webp$`));

      await uploadAdminDeliveryPhoto(cust.auth).expect(403);
      await uploadAdminDeliveryPhoto(partnerAuth).expect(403);
      expect((await http.post('/v1/admin/uploads/delivery-photos').set(adminAuth).expect(400)).body.code).toBe('FILE_REQUIRED');
      expect((await uploadAdminDeliveryPhoto(adminAuth, Buffer.from('not-an-image')).expect(400)).body.code).toBe('INVALID_IMAGE');
    });

    it('walks the full admin flow with no partner: pickup photo, direct PICKED_UP & OUT_FOR_DELIVERY, partner-free notifications, proof photo and door UPI', async () => {
      fcm.reset();
      const order = await placeOrder();

      // ADMIN sees direct PICKED_UP in allowedNextStatuses while PENDING.
      const pendingView = await adminView(order.id);
      expect(pendingView).toMatchObject({ status: 'PENDING', pickupDriver: null, deliveryDriver: null });
      expect(pendingView.allowedNextStatuses).toEqual(expect.arrayContaining(['PICKUP_ASSIGNED', 'PICKED_UP', 'CANCELLED']));

      // Run a dispatch round so a live partner offer exists, and flag dispatchFailedAt to verify direct pickup clears both.
      await waitFor(() => jobs.has('dispatch-round', (d) => d.orderId === order.id));
      await jobs.run('dispatch-round', (d) => d.orderId === order.id);
      expect(await prisma.dispatchOffer.count({ where: { orderId: order.id, status: 'PENDING' } })).toBe(1);
      await prisma.order.update({ where: { id: order.id }, data: { dispatchFailedAt: new Date() } });

      // Neither DRIVER nor CUSTOMER can invoke the admin status transition endpoint.
      await changeStatus(order.id, { status: 'PICKED_UP' }, partnerAuth).expect(403);
      await changeStatus(order.id, { status: 'PICKED_UP' }, cust.auth).expect(403);

      // Admin uploads a pickup photo, marks PENDING -> PICKED_UP directly, and attaches the intake photo.
      const intakeUp = (await uploadAdminIntakePhoto(adminAuth).expect(201)).body as { key: string; url: string };
      const pickedUp = (await changeStatus(order.id, { status: 'PICKED_UP', note: 'Picked up by IronDost team' }).expect(200)).body;
      expect(pickedUp).toMatchObject({
        status: 'PICKED_UP',
        pickupDriver: null,
        deliveryDriver: null,
        dispatchFailedAt: null,
      });
      expect(pickedUp.pickedUpAt).toEqual(expect.any(String));
      expect(await prisma.dispatchOffer.count({ where: { orderId: order.id, status: 'PENDING' } })).toBe(0);
      expect(await prisma.dispatchOffer.count({ where: { orderId: order.id, status: 'CANCELLED' } })).toBe(1);

      const pickedNotif = await statusNotification(order.id, 'PICKED_UP');
      expect(pickedNotif.title).toBe('Clothes picked up');
      expect(pickedNotif.body).toContain('IronDost picked up your clothes');
      expect(`${pickedNotif.title} ${pickedNotif.body}`).not.toMatch(/partner/i);
      await waitFor(() => fcm.sent.some((p) => p.tokens.includes(CUST_TOKEN) && p.data?.status === 'PICKED_UP'));
      const pickedPush = fcm.sent.find((p) => p.tokens.includes(CUST_TOKEN) && p.data?.status === 'PICKED_UP')!;
      expect(pickedPush.body).toContain('IronDost picked up your clothes');
      expect(`${pickedPush.title} ${pickedPush.body}`).not.toMatch(/partner/i);

      const withIntake = (
        await http
          .put(`/v1/admin/orders/${order.id}/intake`)
          .set(adminAuth)
          .send({ count: 2, note: 'Counted at door', photoKeys: [intakeUp.key] })
          .expect(200)
      ).body;
      expect(withIntake.intake).toMatchObject({ count: 2, note: 'Counted at door', photoKeys: [intakeUp.key], photoUrls: [intakeUp.url] });
      expect((await customerView(order.id)).intake).toMatchObject({ count: 2, photoUrls: [intakeUp.url] });

      // PICKED_UP -> PROCESSING -> READY_FOR_DELIVERY.
      await changeStatus(order.id, { status: 'PROCESSING' }).expect(200);
      const ready = (await changeStatus(order.id, { status: 'READY_FOR_DELIVERY' }).expect(200)).body;
      expect(ready.allowedNextStatuses).toEqual(expect.arrayContaining(['DELIVERY_ASSIGNED', 'OUT_FOR_DELIVERY', 'CANCELLED']));

      // Dispatch round on delivery leg creates a pending offer; direct OUT_FOR_DELIVERY by admin cancels it too.
      await waitFor(() => jobs.has('dispatch-round', (d) => d.orderId === order.id && d.leg === 'DELIVERY'));
      await jobs.run('dispatch-round', (d) => d.orderId === order.id && d.leg === 'DELIVERY');
      expect(await prisma.dispatchOffer.count({ where: { orderId: order.id, leg: 'DELIVERY', status: 'PENDING' } })).toBe(1);
      await prisma.order.update({ where: { id: order.id }, data: { dispatchFailedAt: new Date() } });

      const out = (await changeStatus(order.id, { status: 'OUT_FOR_DELIVERY' }).expect(200)).body;
      expect(out).toMatchObject({ status: 'OUT_FOR_DELIVERY', pickupDriver: null, deliveryDriver: null, dispatchFailedAt: null });
      expect(await prisma.dispatchOffer.count({ where: { orderId: order.id, leg: 'DELIVERY', status: 'PENDING' } })).toBe(0);

      const code = out.deliveryCode as string;
      expect(code).toMatch(/^\d{4}$/);
      expect((await customerView(order.id)).deliveryCode).toBe(code);

      const outNotif = await statusNotification(order.id, 'OUT_FOR_DELIVERY');
      expect(outNotif.title).toBe('Out for delivery');
      expect(outNotif.body).toContain('IronDost is on the way with your clothes');
      expect(outNotif.body).toContain(code);
      expect(`${outNotif.title} ${outNotif.body}`).not.toMatch(/partner/i);
      await waitFor(() => fcm.sent.some((p) => p.tokens.includes(CUST_TOKEN) && p.data?.status === 'OUT_FOR_DELIVERY'));
      const outPush = fcm.sent.find((p) => p.tokens.includes(CUST_TOKEN) && p.data?.status === 'OUT_FOR_DELIVERY')!;
      expect(outPush.body).toContain('IronDost is on the way with your clothes');
      expect(outPush.body).toContain(code);
      expect(`${outPush.title} ${outPush.body}`).not.toMatch(/partner/i);

      // OUT_FOR_DELIVERY -> DELIVERED with delivery code, admin proof photo, and door UPI.
      const proof = (await uploadAdminDeliveryPhoto(adminAuth).expect(201)).body as { key: string };
      usedAdminProofKey = proof.key;
      const delivered = (
        await changeStatus(order.id, {
          status: 'DELIVERED',
          code,
          photoKeys: [proof.key],
          collectedUpi: { reference: 'UTR2026120901' },
        }).expect(200)
      ).body;

      expect(delivered).toMatchObject({
        status: 'DELIVERED',
        pickupDriver: null,
        deliveryDriver: null,
        paidPaise: order.totalPaise,
        amountDuePaise: 0,
        paymentStatus: 'PAID',
        dueState: 'NONE',
        deliveredWithoutCodeReason: null,
        delivery: {
          photos: [{ url: expect.stringContaining(proof.key), takenAt: expect.any(String), takenBy: { id: adminId } }],
        },
        payments: [{ provider: 'UPI_SHOP', amountPaise: order.totalPaise, reference: 'UTR2026120901' }],
      });
      expect(
        (await adminView(order.id)).events.filter((e: { fromStatus: string | null; toStatus: string }) => e.fromStatus !== e.toStatus).map((e: { toStatus: string }) => e.toStatus),
      ).toEqual(['PENDING', 'PICKED_UP', 'PROCESSING', 'READY_FOR_DELIVERY', 'OUT_FOR_DELIVERY', 'DELIVERED']);

      const custDelivered = await customerView(order.id);
      expect(custDelivered).toMatchObject({
        status: 'DELIVERED',
        deliveryCode: null,
        paidPaise: order.totalPaise,
        paymentStatus: 'PAID',
        payments: [{ provider: 'UPI_SHOP', amountPaise: order.totalPaise, reference: 'UTR2026120901' }],
      });
      expect(custDelivered.delivery.photos).toEqual([{ url: expect.stringContaining(proof.key), takenAt: expect.any(String) }]);

      // Signed private photo links also accept admin delivery/<adminId>/<photoId>.webp keys and redirect cleanly.
      configurePhotoLinks(
        { STORAGE_PUBLIC_BASE_URL: 'http://localhost:4999/uploads' },
        { apiBaseUrl: 'http://127.0.0.1:4000', secret: Buffer.from('g31-photo-signing-secret'), ttlSeconds: 600 },
      );
      try {
        const signedUrl = (await customerView(order.id)).delivery.photos[0].url as string;
        const parsed = new URL(signedUrl);
        expect(parsed.pathname).toBe(`/v1/photos/${proof.key}`);
        const redirect = await http.get(`${parsed.pathname}${parsed.search}`).expect(302);
        expect(redirect.headers.location).toBe(`http://localhost:4999/uploads/${proof.key}`);
      } finally {
        configurePhotoLinks({ STORAGE_PUBLIC_BASE_URL: 'http://localhost:4999/uploads' }, null);
      }

      // Customer received the payment receipt notification, and the audit log captured the UPI payment and proof photo.
      await waitFor(
        async () =>
          (await prisma.notification.count({
            where: { userId: cust.id, type: 'payment_received', data: { path: ['orderId'], equals: order.id } },
          })) === 1,
      );
      const auditWhere = { action: 'order.status_changed', entityId: order.id, data: { path: ['to'], equals: 'DELIVERED' } };
      await waitFor(async () => (await prisma.auditLog.count({ where: auditWhere })) > 0);
      const auditEntry = await prisma.auditLog.findFirstOrThrow({ where: auditWhere, orderBy: { createdAt: 'desc' } });
      expect(auditEntry.data).toMatchObject({
        to: 'DELIVERED',
        upiCollectedPaise: order.totalPaise,
        upiReference: 'UTR2026120901',
        deliveryPhotos: 1,
        deliveredWithCode: true,
      });
    });

    it('walks the no-partner admin flow with cash (no proof photos) and delivered without code (reason)', async () => {
      const order = await walkToOutForDelivery();
      const partnerSummaryBefore = (await http.get('/v1/driver/summary').set(partnerAuth).expect(200)).body;

      const reason = 'Customer took the bag at the gate; phone inside';
      const delivered = (
        await changeStatus(order.id, {
          status: 'DELIVERED',
          reason,
          collectedCash: true,
        }).expect(200)
      ).body;

      expect(delivered).toMatchObject({
        status: 'DELIVERED',
        pickupDriver: null,
        deliveryDriver: null,
        deliveredWithoutCodeReason: reason,
        delivery: null,
        paidPaise: order.totalPaise,
        amountDuePaise: 0,
        paymentStatus: 'PAID',
        payments: [{ provider: 'CASH', amountPaise: order.totalPaise, reference: null }],
      });
      const payment = await prisma.payment.findFirstOrThrow({ where: { orderId: order.id } });
      expect(payment).toMatchObject({ provider: 'CASH', status: 'CAPTURED', amountPaise: order.totalPaise, collectedById: adminId });

      // Partner summary and partner cash handovers do not count admin-handled orders or admin-collected cash.
      expect((await http.get('/v1/driver/summary').set(partnerAuth).expect(200)).body).toEqual(partnerSummaryBefore);
      expect((await http.get('/v1/driver/cash').set(partnerAuth).expect(200)).body.cashWithYouPaise).toBe(0);
    });

    it('enforces photo key rules: PHOTOS_ONLY_WITH_DELIVERY, second admin key, partner key, used key, old key, unknown key and >3 keys', async () => {
      const pendingOrder = await placeOrder();
      const freshAdmin1 = (await uploadAdminDeliveryPhoto(adminAuth).expect(201)).body.key as string;
      expect((await changeStatus(pendingOrder.id, { status: 'PICKED_UP', photoKeys: [freshAdmin1] }).expect(400)).body.code).toBe(
        'PHOTOS_ONLY_WITH_DELIVERY',
      );
      expect((await changeStatus(pendingOrder.id, { status: 'PICKED_UP', photoKeys: [] }).expect(400)).body.code).toBe(
        'PHOTOS_ONLY_WITH_DELIVERY',
      );
      await changeStatus(pendingOrder.id, { status: 'CANCELLED', note: 'Cleanup' }).expect(200);

      const order = await walkToOutForDelivery();
      const freshAdmin2 = (await uploadAdminDeliveryPhoto(admin2Auth).expect(201)).body.key as string;
      const partnerKey = (
        await http.post('/v1/driver/uploads/delivery-photos').set(partnerAuth).attach('file', photoJpeg, 'door.jpg').expect(201)
      ).body.key as string;
      const oldAdmin1 = (await uploadAdminDeliveryPhoto(adminAuth).expect(201)).body.key as string;
      await prisma.orderDeliveryPhoto.update({
        where: { key: oldAdmin1 },
        data: { createdAt: new Date(Date.now() - 13 * 60 * 60 * 1000) },
      });
      const extra1 = (await uploadAdminDeliveryPhoto(adminAuth).expect(201)).body.key as string;
      const extra2 = (await uploadAdminDeliveryPhoto(adminAuth).expect(201)).body.key as string;
      const extra3 = (await uploadAdminDeliveryPhoto(adminAuth).expect(201)).body.key as string;

      // Second admin's upload cannot be claimed by first admin.
      expect(
        (await changeStatus(order.id, { status: 'DELIVERED', code: order.code, photoKeys: [freshAdmin2], collectedCash: true }).expect(400)).body.code,
      ).toBe('INVALID_PHOTO');
      // Partner's upload cannot be claimed by admin.
      expect(
        (await changeStatus(order.id, { status: 'DELIVERED', code: order.code, photoKeys: [partnerKey], collectedCash: true }).expect(400)).body.code,
      ).toBe('INVALID_PHOTO');
      // Already-used upload from an earlier delivered order.
      expect(
        (await changeStatus(order.id, { status: 'DELIVERED', code: order.code, photoKeys: [usedAdminProofKey], collectedCash: true }).expect(400)).body
          .code,
      ).toBe('INVALID_PHOTO');
      // Upload older than 12 hours.
      expect(
        (await changeStatus(order.id, { status: 'DELIVERED', code: order.code, photoKeys: [oldAdmin1], collectedCash: true }).expect(400)).body.code,
      ).toBe('INVALID_PHOTO');
      // Unknown key.
      expect(
        (
          await changeStatus(order.id, {
            status: 'DELIVERED',
            code: order.code,
            photoKeys: [`delivery/${adminId}/${randomUUID()}.webp`],
            collectedCash: true,
          }).expect(400)
        ).body.code,
      ).toBe('INVALID_PHOTO');
      // More than 3 keys rejected by DTO validation.
      await changeStatus(order.id, {
        status: 'DELIVERED',
        code: order.code,
        photoKeys: [freshAdmin1, extra1, extra2, extra3],
        collectedCash: true,
      }).expect(400);

      // None of the rejected attempts moved the order or recorded a payment.
      expect((await prisma.order.findUniqueOrThrow({ where: { id: order.id } })).status).toBe('OUT_FOR_DELIVERY');
      expect(await prisma.payment.count({ where: { orderId: order.id } })).toBe(0);

      // Second admin CAN deliver using their own fresh upload.
      const doneByAdmin2 = (
        await changeStatus(order.id, { status: 'DELIVERED', code: order.code, photoKeys: [freshAdmin2], collectedUpi: {} }, admin2Auth).expect(200)
      ).body;
      expect(doneByAdmin2.delivery.photos).toEqual([
        { url: expect.stringContaining(freshAdmin2), takenAt: expect.any(String), takenBy: { id: admin2Id, name: 'Second Admin' } },
      ]);
    });

    it('enforces UPI rules: ONE_PAYMENT_ONLY, UPI_ONLY_WITH_DELIVERY, NOTHING_DUE, and single capture under concurrent & sequential retries', async () => {
      const order = await walkToOutForDelivery();

      expect((await changeStatus(order.id, { status: 'READY_FOR_DELIVERY', collectedUpi: {} }).expect(400)).body.code).toBe(
        'UPI_ONLY_WITH_DELIVERY',
      );
      expect(
        (
          await changeStatus(order.id, {
            status: 'DELIVERED',
            code: order.code,
            collectedCash: true,
            collectedUpi: { reference: 'UTR_BOTH_1' },
          }).expect(400)
        ).body.code,
      ).toBe('ONE_PAYMENT_ONLY');
      await changeStatus(order.id, {
        status: 'DELIVERED',
        code: order.code,
        collectedUpi: { reference: 'bad spaces!' },
      }).expect(400);

      // Concurrent retry on door UPI delivery: captured once, second call gets 409.
      const deliverOnce = () =>
        changeStatus(order.id, {
          status: 'DELIVERED',
          code: order.code,
          collectedUpi: { reference: 'UTR_DOOR_ONCE' },
        });
      const [r1, r2] = await Promise.all([deliverOnce(), deliverOnce()]);
      expect([r1.status, r2.status].sort()).toEqual([200, 409]);
      expect((await deliverOnce().expect(409)).body.code).toBe('INVALID_TRANSITION');

      const payments = await prisma.payment.findMany({ where: { orderId: order.id } });
      expect(payments).toHaveLength(1);
      expect(payments[0]).toMatchObject({
        provider: 'UPI_SHOP',
        status: 'CAPTURED',
        amountPaise: order.totalPaise,
        collectedById: adminId,
      });
      expect((await prisma.order.findUniqueOrThrow({ where: { id: order.id } })).paidPaise).toBe(order.totalPaise);

      // Pre-paid order: collectedUpi on DELIVERED returns 409 NOTHING_DUE and leaves status unchanged; standalone /payments/upi also returns 409 NOTHING_DUE.
      const prepaid = await walkToOutForDelivery();
      const standalonePre = await http
        .post(`/v1/admin/orders/${prepaid.id}/payments/upi`)
        .set(adminAuth)
        .send({ reference: 'UTR_BEFORE_DOOR' })
        .expect(201);
      expect(standalonePre.body).toMatchObject({
        provider: 'UPI_SHOP',
        status: 'CAPTURED',
        amountPaise: prepaid.totalPaise,
        reference: 'UTR_BEFORE_DOOR',
      });
      expect(
        (await changeStatus(prepaid.id, { status: 'DELIVERED', code: prepaid.code, collectedUpi: {} }).expect(409)).body.code,
      ).toBe('NOTHING_DUE');
      expect((await prisma.order.findUniqueOrThrow({ where: { id: prepaid.id } })).status).toBe('OUT_FOR_DELIVERY');
      await changeStatus(prepaid.id, { status: 'DELIVERED', code: prepaid.code }).expect(200);
      expect(await prisma.payment.count({ where: { orderId: prepaid.id } })).toBe(1);

      // Standalone POST /v1/admin/orders/:id/payments/upi on an order delivered with remaining dues: role checks, partial balance, concurrent & sequential retries.
      const withDues = await walkToOutForDelivery();
      await http.post(`/v1/admin/orders/${withDues.id}/payments/cash`).set(adminAuth).send({ amountPaise: 1000 }).expect(204);
      await http
        .post(`/v1/admin/orders/${withDues.id}/deliver-with-dues`)
        .set(adminAuth)
        .send({ code: withDues.code, reason: 'Customer sending UPI from home' })
        .expect(200);
      expect((await adminView(withDues.id)).dueState).toBe('DUE_AFTER_DELIVERY');

      await http.post(`/v1/admin/orders/${withDues.id}/payments/upi`).set(cust.auth).send({}).expect(403);
      await http.post(`/v1/admin/orders/${withDues.id}/payments/upi`).set(partnerAuth).send({}).expect(403);
      await http.post(`/v1/admin/orders/${withDues.id}/payments/upi`).set(adminAuth).send({ reference: 'no' }).expect(400);

      const postStandaloneUpi = () =>
        http.post(`/v1/admin/orders/${withDues.id}/payments/upi`).set(superAdminAuth).send({ reference: 'UTR_AFTER_DUES' });
      const [u1, u2] = await Promise.all([postStandaloneUpi(), postStandaloneUpi()]);
      expect([u1.status, u2.status].sort()).toEqual([201, 409]);
      const upiWinner = u1.status === 201 ? u1 : u2;
      const upiLoser = u1.status === 409 ? u1 : u2;
      expect(upiWinner.body).toMatchObject({
        provider: 'UPI_SHOP',
        status: 'CAPTURED',
        amountPaise: withDues.totalPaise - 1000,
        reference: 'UTR_AFTER_DUES',
      });
      expect(upiLoser.body.code).toBe('NOTHING_DUE');
      expect((await postStandaloneUpi().expect(409)).body.code).toBe('NOTHING_DUE');

      const settled = await adminView(withDues.id);
      expect(settled).toMatchObject({
        paidPaise: withDues.totalPaise,
        amountDuePaise: 0,
        paymentStatus: 'PAID',
        dueState: 'NONE',
      });
      expect(await prisma.payment.count({ where: { orderId: withDues.id, provider: 'UPI_SHOP' } })).toBe(1);
      await waitFor(
        async () =>
          (await prisma.auditLog.count({
            where: { action: 'payment.upi_recorded', entityId: withDues.id },
          })) === 1,
      );
    });
  });
});
