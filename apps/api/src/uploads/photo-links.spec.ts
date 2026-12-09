import { checkPhotoLink, configurePhotoLinks, isValidPrivatePhotoKey, photoKeyFromUrl, photoUrl } from './photo-links.js';

const BASE = 'https://project.supabase.co/storage/v1/object/public/uploads';
const API = 'https://api.example.com';
const CARE = 'care/11111111-1111-1111-1111-111111111111/22222222-2222-2222-2222-222222222222.webp';
const INTAKE = 'intake/33333333-3333-3333-3333-333333333333.webp';
const ADMIN_DELIVERY = 'delivery/11111111-1111-1111-1111-111111111111/44444444-4444-4444-4444-444444444444.webp';
const NOW = Date.UTC(2026, 11, 2, 10, 1, 0);
const signed = () => configurePhotoLinks({ STORAGE_PUBLIC_BASE_URL: BASE }, { apiBaseUrl: `${API}/`, secret: Buffer.from('s3cret'), ttlSeconds: 600 });

describe('photo links', () => {
  afterAll(() => configurePhotoLinks({ STORAGE_PUBLIC_BASE_URL: 'http://localhost:4000/uploads' }, null));

  it('gives public URLs when there is no private bucket', () => {
    configurePhotoLinks({ STORAGE_PUBLIC_BASE_URL: `${BASE}/` }, null);
    expect(photoUrl(CARE, NOW)).toBe(`${BASE}/${CARE}`);
    expect(photoKeyFromUrl(`${BASE}/${CARE}`)).toBe(CARE);
  });

  it('signs private photos for 10 to 15 minutes, and leaves catalogue images public', () => {
    signed();
    const url = new URL(photoUrl(CARE, NOW));
    expect(`${url.origin}${url.pathname}`).toBe(`${API}/v1/photos/${CARE}`);
    const exp = Number(url.searchParams.get('exp'));
    expect(exp * 1000 - NOW).toBeGreaterThanOrEqual(600_000);
    expect(exp * 1000 - NOW).toBeLessThanOrEqual(900_000);
    // The same link for a few minutes, so image caches keep working.
    expect(photoUrl(CARE, NOW + 60_000)).toBe(url.toString());
    expect(photoUrl('catalog/2026/10/x.webp', NOW)).toBe(`${BASE}/catalog/2026/10/x.webp`);
    // Handover photos show the customer's door: private like pickup photos.
    expect(photoUrl('delivery/44444444-4444-4444-4444-444444444444.webp', NOW)).toContain(`${API}/v1/photos/delivery/`);
    expect(photoUrl(ADMIN_DELIVERY, NOW)).toContain(`${API}/v1/photos/${ADMIN_DELIVERY}`);
    expect(photoKeyFromUrl(photoUrl(ADMIN_DELIVERY, NOW))).toBe(ADMIN_DELIVERY);
  });

  it('accepts its own signature only, for that photo, until it expires', () => {
    signed();
    const url = new URL(photoUrl(INTAKE, NOW));
    const exp = url.searchParams.get('exp')!;
    const sig = url.searchParams.get('sig')!;
    expect(checkPhotoLink(INTAKE, exp, sig, NOW)).toBe('ok');
    expect(checkPhotoLink(CARE, exp, sig, NOW)).toBe('invalid');
    expect(checkPhotoLink(INTAKE, String(Number(exp) + 3600), sig, NOW)).toBe('invalid');
    expect(checkPhotoLink(INTAKE, exp, `${sig[0] === 'A' ? 'B' : 'A'}${sig.slice(1)}`, NOW)).toBe('invalid');
    expect(checkPhotoLink(INTAKE, exp, undefined, NOW)).toBe('invalid');
    expect(checkPhotoLink(INTAKE, exp, sig, Number(exp) * 1000 + 1000)).toBe('expired');
    configurePhotoLinks({ STORAGE_PUBLIC_BASE_URL: BASE }, { apiBaseUrl: API, secret: Buffer.from('other'), ttlSeconds: 600 });
    expect(checkPhotoLink(INTAKE, exp, sig, NOW)).toBe('invalid');
  });

  it('reads the key back from a public URL or a signed link, and nothing else', () => {
    signed();
    expect(photoKeyFromUrl(photoUrl(CARE, NOW))).toBe(CARE);
    expect(photoKeyFromUrl(`${BASE}/${CARE}`)).toBe(CARE);
    expect(photoKeyFromUrl(`${BASE}/${CARE}?x=1`)).toBeNull();
    expect(photoKeyFromUrl(`https://evil.example.com/v1/photos/${CARE}`)).toBeNull();
  });

  it('knows a private photo key when it sees one', () => {
    expect(isValidPrivatePhotoKey(CARE)).toBe(true);
    expect(isValidPrivatePhotoKey(INTAKE)).toBe(true);
    expect(isValidPrivatePhotoKey('delivery/44444444-4444-4444-4444-444444444444.webp')).toBe(true);
    expect(isValidPrivatePhotoKey(ADMIN_DELIVERY)).toBe(true);
    expect(isValidPrivatePhotoKey('delivery/44444444-4444-4444-4444-444444444444/x.webp')).toBe(false);
    expect(isValidPrivatePhotoKey(`issues/11111111-1111-1111-1111-111111111111/../${INTAKE}`)).toBe(false);
    expect(isValidPrivatePhotoKey('banner/2026/10/22222222-2222-2222-2222-222222222222.webp')).toBe(false);
    expect(isValidPrivatePhotoKey(`${INTAKE}.png`)).toBe(false);
  });
});
