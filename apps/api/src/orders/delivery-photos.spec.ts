import { DELIVERY_PHOTO_KEY, unusableDeliveryPhotos } from './delivery-photos.js';

const A = 'delivery/11111111-1111-1111-1111-111111111111.webp';
const B = 'delivery/22222222-2222-2222-2222-222222222222.webp';
const C = 'delivery/33333333-3333-3333-3333-333333333333.webp';
const NOW = new Date('2026-12-06T10:00:00Z');
const FRESH_FROM = new Date('2026-12-05T22:00:00Z');

describe('delivery photos', () => {
  const uploads = [
    { key: A, uploadedById: 'p1', orderId: null, createdAt: NOW },
    { key: B, uploadedById: 'p2', orderId: null, createdAt: NOW },
    { key: C, uploadedById: 'p1', orderId: 'o1', createdAt: NOW },
  ];

  it("accepts the partner's own fresh uploads that are not on an order", () => {
    expect(unusableDeliveryPhotos([A], uploads, 'p1', FRESH_FROM)).toEqual([]);
  });

  it("refuses another partner's photo, one already on an order, an old one and an unknown key", () => {
    expect(unusableDeliveryPhotos([A, B, C], uploads, 'p1', FRESH_FROM)).toEqual([B, C]);
    const old = [{ key: A, uploadedById: 'p1', orderId: null, createdAt: new Date('2026-12-05T21:59:59Z') }];
    expect(unusableDeliveryPhotos([A], old, 'p1', FRESH_FROM)).toEqual([A]);
    expect(unusableDeliveryPhotos(['delivery/x.webp'], uploads, 'p1', FRESH_FROM)).toEqual(['delivery/x.webp']);
  });

  it('knows a handover photo key', () => {
    expect(DELIVERY_PHOTO_KEY.test(A)).toBe(true);
    expect(DELIVERY_PHOTO_KEY.test(`intake/${A.slice(9)}`)).toBe(false);
    expect(DELIVERY_PHOTO_KEY.test(`${A}/../x`)).toBe(false);
  });
});
