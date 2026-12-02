import { mkdir, unlink, writeFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import type { Env } from '../config/env.js';
import { isPrivatePhotoKey } from './photo-links.js';

/** The public URL of a stored file, from the storage's public base URL (STORAGE_PUBLIC_BASE_URL) and the file's key. */
export function storageUrl(publicBaseUrl: string, key: string): string {
  return `${publicBaseUrl.replace(/\/$/, '')}/${key}`;
}

/** Where uploaded files live. Keys look like `banner/2026/10/<uuid>.webp`. */
export abstract class FileStorage {
  abstract put(key: string, body: Buffer, contentType: string): Promise<void>;
  /** Deletes files. Missing files are not an error. */
  abstract remove(keys: string[]): Promise<void>;

  constructor(protected readonly publicBaseUrl: string) {}

  publicUrl(key: string): string {
    return storageUrl(this.publicBaseUrl, key);
  }

  /**
   * A short-lived address of the file itself, for GET /v1/photos to send a viewer on to. Storage without a private area
   * gives the public URL.
   */
  async directUrl(key: string, _seconds: number): Promise<string> {
    return this.publicUrl(key);
  }
}

/** Development: files on disk, served by the API at /uploads. There is no private area: signed links lead to /uploads. */
export class LocalFileStorage extends FileStorage {
  private readonly root: string;

  constructor(env: Env) {
    super(env.STORAGE_PUBLIC_BASE_URL);
    this.root = resolve(env.STORAGE_LOCAL_DIR);
  }

  private path(key: string): string {
    const path = resolve(this.root, key);
    if (!path.startsWith(`${this.root}/`)) throw new Error('Invalid storage key');
    return path;
  }

  async put(key: string, body: Buffer): Promise<void> {
    const path = this.path(key);
    await mkdir(dirname(path), { recursive: true });
    await writeFile(path, body);
  }

  async remove(keys: string[]): Promise<void> {
    for (const key of keys) {
      await unlink(this.path(key)).catch((err: NodeJS.ErrnoException) => {
        if (err.code !== 'ENOENT') throw err;
      });
    }
  }
}

/**
 * Production: Supabase Storage. Catalogue, promotion and banner images go to the public bucket, served from the project's
 * CDN; files never change, so they are cached for a year. With SUPABASE_PRIVATE_BUCKET set, photos of customers' clothes
 * and problems (see PRIVATE_PHOTO_PREFIXES) go to that private bucket instead and are only reachable through signed URLs.
 */
export class SupabaseFileStorage extends FileStorage {
  private readonly storageApi: string;
  private readonly publicBucket: string;
  private readonly privateBucket: string;
  private readonly secretKey: string;

  constructor(env: Env) {
    super(env.STORAGE_PUBLIC_BASE_URL);
    this.storageApi = `${env.SUPABASE_URL.replace(/\/$/, '')}/storage/v1`;
    this.publicBucket = env.SUPABASE_STORAGE_BUCKET;
    this.privateBucket = env.SUPABASE_PRIVATE_BUCKET;
    this.secretKey = env.SUPABASE_SERVICE_ROLE_KEY;
  }

  private headers(extra: Record<string, string> = {}): Record<string, string> {
    // Both headers, as the Supabase clients send them: newer secret keys are not JWTs and only work as `apikey`.
    return { apikey: this.secretKey, Authorization: `Bearer ${this.secretKey}`, ...extra };
  }

  private isPrivate(key: string): boolean {
    return this.privateBucket !== '' && isPrivatePhotoKey(key);
  }

  async put(key: string, body: Buffer, contentType: string): Promise<void> {
    const bucket = this.isPrivate(key) ? this.privateBucket : this.publicBucket;
    const res = await fetch(`${this.storageApi}/object/${bucket}/${encodePath(key)}`, {
      method: 'POST',
      headers: this.headers({
        'Content-Type': contentType,
        // A private photo may only sit in the viewer's own cache, and not for long.
        'Cache-Control': this.isPrivate(key) ? 'private, max-age=600' : 'max-age=31536000',
      }),
      body: new Uint8Array(body),
    });
    if (!res.ok) {
      throw new Error(`Supabase Storage rejected the upload (${res.status}): ${(await res.text()).slice(0, 200)}`);
    }
  }

  async remove(keys: string[]): Promise<void> {
    if (!keys.length) return;
    // A private photo may still be in the public bucket (uploaded before the private bucket was set), so try both.
    const buckets = new Map<string, string[]>([[this.publicBucket, keys]]);
    const privateKeys = keys.filter((k) => this.isPrivate(k));
    if (privateKeys.length) buckets.set(this.privateBucket, privateKeys);
    for (const [bucket, prefixes] of buckets) {
      const res = await fetch(`${this.storageApi}/object/${bucket}`, {
        method: 'DELETE',
        headers: this.headers({ 'Content-Type': 'application/json' }),
        body: JSON.stringify({ prefixes }),
      });
      if (!res.ok) {
        throw new Error(`Supabase Storage refused the delete (${res.status}): ${(await res.text()).slice(0, 200)}`);
      }
    }
  }

  /**
   * A signed URL from Supabase for a private photo. A photo that is not in the private bucket (stored before it was set up,
   * and not moved yet) falls back to its public URL, so old photos keep working while they are moved.
   */
  async directUrl(key: string, seconds: number): Promise<string> {
    if (!this.isPrivate(key)) return this.publicUrl(key);
    const res = await fetch(`${this.storageApi}/object/sign/${this.privateBucket}/${encodePath(key)}`, {
      method: 'POST',
      headers: this.headers({ 'Content-Type': 'application/json' }),
      body: JSON.stringify({ expiresIn: seconds }),
    });
    const body = (await res.json().catch(() => null)) as { signedURL?: string; statusCode?: string; error?: string } | null;
    if (res.ok && body?.signedURL) return `${this.storageApi}${body.signedURL}`;
    // Supabase answers a missing object with 400 and {"statusCode":"404","error":"not_found"}.
    const missing = res.status === 404 || (res.status === 400 && (body?.statusCode === '404' || /not.?found/i.test(body?.error ?? '')));
    if (missing) return this.publicUrl(key);
    throw new Error(`Supabase Storage could not sign the photo (${res.status})`);
  }
}

function encodePath(key: string): string {
  return key.split('/').map(encodeURIComponent).join('/');
}

export function createFileStorage(env: Env): FileStorage {
  return env.STORAGE_DRIVER === 'supabase' ? new SupabaseFileStorage(env) : new LocalFileStorage(env);
}
