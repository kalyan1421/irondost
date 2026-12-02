import { createServer, type IncomingMessage, type Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { parseEnv } from '../config/env.js';
import { createFileStorage } from './file-storage.js';

describe('Supabase Storage driver', () => {
  let server: Server;
  let baseUrl: string;
  let status = 200;
  let reply: string | undefined;
  let request: { req: IncomingMessage; body: Buffer } | undefined;
  const requests: { method: string; url: string; body: string }[] = [];

  beforeAll(async () => {
    server = createServer((req, res) => {
      const chunks: Buffer[] = [];
      req.on('data', (c: Buffer) => chunks.push(c));
      req.on('end', () => {
        request = { req, body: Buffer.concat(chunks) };
        requests.push({ method: req.method!, url: req.url!, body: Buffer.concat(chunks).toString() });
        res
          .writeHead(status, { 'Content-Type': 'application/json' })
          .end(reply ?? (status === 200 ? '{"Key":"ok"}' : '{"error":"Unauthorized"}'));
      });
    });
    await new Promise<void>((done) => server.listen(0, '127.0.0.1', done));
    baseUrl = `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
  });

  afterAll(() => server.close());

  const storage = (privateBucket = '') =>
    createFileStorage(
      parseEnv({
        DATABASE_URL: 'postgresql://x',
        STORAGE_DRIVER: 'supabase',
        SUPABASE_URL: `${baseUrl}/`,
        SUPABASE_SERVICE_ROLE_KEY: 'secret-key',
        SUPABASE_STORAGE_BUCKET: 'irondost-uploads',
        SUPABASE_PRIVATE_BUCKET: privateBucket,
      }),
    );
  const CARE = 'care/11111111-1111-1111-1111-111111111111/22222222-2222-2222-2222-222222222222.webp';

  beforeEach(() => {
    status = 200;
    reply = undefined;
    requests.length = 0;
  });

  it('posts the file to the bucket with the secret key and a year of caching', async () => {
    status = 200;
    await storage().put('banner/2026/10/a.webp', Buffer.from('img'), 'image/webp');

    expect(request?.req.method).toBe('POST');
    expect(request?.req.url).toBe('/storage/v1/object/irondost-uploads/banner/2026/10/a.webp');
    expect(request?.req.headers).toMatchObject({
      apikey: 'secret-key',
      authorization: 'Bearer secret-key',
      'content-type': 'image/webp',
      'cache-control': 'max-age=31536000',
    });
    expect(request?.body.toString()).toBe('img');
  });

  it('serves files from the bucket’s public URL, derived from the project URL', () => {
    expect(storage().publicUrl('banner/2026/10/a.webp')).toBe(
      `${baseUrl}/storage/v1/object/public/irondost-uploads/banner/2026/10/a.webp`,
    );
  });

  it('keeps customer photos in the public bucket when no private bucket is set, as before', async () => {
    await storage().put(CARE, Buffer.from('img'), 'image/webp');
    expect(request?.req.url).toBe(`/storage/v1/object/irondost-uploads/${CARE}`);
    expect(await storage().directUrl(CARE, 60)).toBe(`${baseUrl}/storage/v1/object/public/irondost-uploads/${CARE}`);
    expect(requests).toHaveLength(1);
  });

  it('puts customer photos in the private bucket, with short private caching, and banners still in the public one', async () => {
    await storage('irondost-private').put(CARE, Buffer.from('img'), 'image/webp');
    expect(request?.req.url).toBe(`/storage/v1/object/irondost-private/${CARE}`);
    expect(request?.req.headers['cache-control']).toBe('private, max-age=600');
    await storage('irondost-private').put('banner/2026/10/a.webp', Buffer.from('img'), 'image/webp');
    expect(request?.req.url).toBe('/storage/v1/object/irondost-uploads/banner/2026/10/a.webp');
  });

  it('signs private photos with Supabase, and falls back to the public URL for a photo not moved yet', async () => {
    reply = JSON.stringify({ signedURL: `/object/sign/irondost-private/${CARE}?token=abc` });
    expect(await storage('irondost-private').directUrl(CARE, 60)).toBe(
      `${baseUrl}/storage/v1/object/sign/irondost-private/${CARE}?token=abc`,
    );
    expect(requests[0]).toMatchObject({ method: 'POST', url: `/storage/v1/object/sign/irondost-private/${CARE}`, body: '{"expiresIn":60}' });

    status = 400;
    reply = '{"statusCode":"404","error":"not_found","message":"Object not found"}';
    expect(await storage('irondost-private').directUrl(CARE, 60)).toBe(`${baseUrl}/storage/v1/object/public/irondost-uploads/${CARE}`);

    status = 500;
    reply = '{"error":"boom"}';
    await expect(storage('irondost-private').directUrl(CARE, 60)).rejects.toThrow(/500/);
  });

  it('deletes photos from both buckets', async () => {
    await storage('irondost-private').remove([CARE]);
    expect(requests).toEqual([
      { method: 'DELETE', url: '/storage/v1/object/irondost-uploads', body: JSON.stringify({ prefixes: [CARE] }) },
      { method: 'DELETE', url: '/storage/v1/object/irondost-private', body: JSON.stringify({ prefixes: [CARE] }) },
    ]);
  });

  it('fails the upload when Supabase rejects it', async () => {
    status = 401;
    await expect(storage().put('banner/a.webp', Buffer.from('img'), 'image/webp')).rejects.toThrow(/401.*Unauthorized/);
  });
});

describe('storage settings', () => {
  const base = { DATABASE_URL: 'postgresql://x' };

  it('requires the Supabase settings when the supabase driver is chosen', () => {
    expect(() => parseEnv({ ...base, STORAGE_DRIVER: 'supabase' })).toThrow(
      /SUPABASE_URL.*\n.*SUPABASE_SERVICE_ROLE_KEY.*\n.*SUPABASE_STORAGE_BUCKET/,
    );
  });

  it('refuses local storage in production', () => {
    expect(() =>
      parseEnv({ ...base, NODE_ENV: 'production', FIREBASE_SERVICE_ACCOUNT_BASE64: 'x' }),
    ).toThrow(/STORAGE_DRIVER: must be supabase in production/);
  });
});
