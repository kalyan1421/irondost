import { DELIVERY_PHOTO_KEY, deliveryPhotoPrefix, unusableDeliveryPhotos } from './delivery-photos.js';

const A = 'delivery/11111111-1111-1111-1111-111111111111.webp';
const B = 'delivery/22222222-2222-2222-2222-222222222222.webp';
const C = 'delivery/33333333-3333-3333-3333-333333333333.webp';
const ADMIN_ID = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
const ADMIN_KEY = `${deliveryPhotoPrefix(ADMIN_ID)}44444444-4444-4444-4444-444444444444.webp`;
const NOW = new Date('2026-12-06T10:00:00Z');
const FRESH_FROM = new Date('2026-12-05T22:00:00Z');

describe('delivery photos', () => {
  const uploads = [
    { key: A, uploadedById: 'p1', orderId: null, createdAt: NOW },
    { key: B, uploadedById: 'p2', orderId: null, createdAt: NOW },
    { key: C, uploadedById: 'p1', orderId: 'o1', createdAt: NOW },
    { key: ADMIN_KEY, uploadedById: ADMIN_ID, orderId: null, createdAt: NOW },
  ];

  it("accepts the uploader's own fresh uploads that are not on an order", () => {
    expect(unusableDeliveryPhotos([A], uploads, 'p1', FRESH_FROM)).toEqual([]);
    expect(unusableDeliveryPhotos([ADMIN_KEY], uploads, ADMIN_ID, FRESH_FROM)).toEqual([]);
  });

  it("refuses another user's photo, one already on an order, an old one and an unknown key", () => {
    expect(unusableDeliveryPhotos([A, B, C, ADMIN_KEY], uploads, 'p1', FRESH_FROM)).toEqual([B, C, ADMIN_KEY]);
    expect(unusableDeliveryPhotos([ADMIN_KEY, A], uploads, ADMIN_ID, FRESH_FROM)).toEqual([A]);
    const old = [{ key: A, uploadedById: 'p1', orderId: null, createdAt: new Date('2026-12-05T21:59:59Z') }];
    expect(unusableDeliveryPhotos([A], old, 'p1', FRESH_FROM)).toEqual([A]);
    expect(unusableDeliveryPhotos(['delivery/x.webp'], uploads, 'p1', FRESH_FROM)).toEqual(['delivery/x.webp']);
  });

  it('knows both partner and admin handover photo keys', () => {
    expect(deliveryPhotoPrefix(ADMIN_ID)).toBe(`delivery/${ADMIN_ID}/`);
    expect(DELIVERY_PHOTO_KEY.test(A)).toBe(true);
    expect(DELIVERY_PHOTO_KEY.test(ADMIN_KEY)).toBe(true);
    expect(DELIVERY_PHOTO_KEY.test(`delivery/${ADMIN_ID}/x.webp`)).toBe(false);
    expect(DELIVERY_PHOTO_KEY.test(`intake/${A.slice(9)}`)).toBe(false);
    expect(DELIVERY_PHOTO_KEY.test(`${A}/../x`)).toBe(false);
  });
});
