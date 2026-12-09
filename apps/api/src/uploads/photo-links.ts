import { createHmac, timingSafeEqual } from 'node:crypto';
import type { Env } from '../config/env.js';

/**
 * Photos that show a customer's clothes, home or a problem with an order: care-note photos, problem-report photos and the
 * photos taken at pickup (by staff or the pickup partner) and the handover photo the delivery partner takes. Catalogue,
 * promotion and banner images are public and are not listed here.
 */
export const PRIVATE_PHOTO_PREFIXES = ['care/', 'issues/', 'intake/', 'delivery/'] as const;

const UUID = '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}';
/**
 * care/<user>/<photo>.webp, issues/<user>/<photo>.webp, delivery/<user>/<photo>.webp, intake/<photo>.webp or
 * delivery/<photo>.webp: nothing else is ever stored privately.
 */
const PRIVATE_KEY = new RegExp(`^(?:(?:care|issues|delivery)/${UUID}/${UUID}|(?:intake|delivery)/${UUID})\\.webp$`);

export function isPrivatePhotoKey(key: string): boolean {
  return PRIVATE_PHOTO_PREFIXES.some((p) => key.startsWith(p));
}

/** A well-formed private photo key (no folders, dots or other tricks). */
export function isValidPrivatePhotoKey(key: string): boolean {
  return PRIVATE_KEY.test(key);
}

/** How long a photo link handed to an app keeps working, at least. */
export const PHOTO_LINK_TTL_SECONDS = 10 * 60;
/**
 * Expiry times are rounded up to this step, so the same photo gets the same link for a few minutes and the apps' image
 * caches still work. A link therefore lives between PHOTO_LINK_TTL_SECONDS and that plus this step.
 */
const EXPIRY_STEP_SECONDS = 5 * 60;

export interface PhotoLinkSigning {
  /** The API's public address, without /v1. Photo links point at GET /v1/photos/<key> there. */
  apiBaseUrl: string;
  secret: Buffer;
  ttlSeconds: number;
}

let publicBase = '';
let signing: PhotoLinkSigning | null = null;

/**
 * Set once at start-up from the validated environment. Responses are built by plain functions with no access to the
 * storage service, so this module holds how to turn a stored key into a URL.
 */
export function configurePhotoLinks(env: Pick<Env, 'STORAGE_PUBLIC_BASE_URL'>, signed: PhotoLinkSigning | null): void {
  publicBase = env.STORAGE_PUBLIC_BASE_URL.replace(/\/$/, '');
  signing = signed ? { ...signed, apiBaseUrl: signed.apiBaseUrl.replace(/\/$/, '') } : null;
}

/** Signing settings for the environment: only when private photos have a bucket of their own. */
export function photoLinkSigningFor(env: Env): PhotoLinkSigning | null {
  if (env.STORAGE_DRIVER !== 'supabase' || !env.SUPABASE_PRIVATE_BUCKET) return null;
  return {
    apiBaseUrl: env.API_PUBLIC_URL || env.RENDER_EXTERNAL_URL || `http://localhost:${env.PORT}`,
    // Derived from the service key, which only the API holds: no extra secret to manage, and rotating that key ends every link.
    secret: createHmac('sha256', env.SUPABASE_SERVICE_ROLE_KEY).update('irondost-photo-links-v1').digest(),
    ttlSeconds: PHOTO_LINK_TTL_SECONDS,
  };
}

/** True when private photos are served only through signed links. */
export function photoLinksSigned(): boolean {
  return signing !== null;
}

/** The public URL of a stored file. */
export function publicFileUrl(key: string): string {
  return `${publicBase}/${key}`;
}

function signature(secret: Buffer, key: string, exp: number): string {
  return createHmac('sha256', secret).update(`${key}\n${exp}`).digest('base64url');
}

/**
 * The URL an app is given for a stored photo. A private photo, when a private bucket is set, gets a short-lived signed link
 * to GET /v1/photos/<key> (which sends the viewer on to the file). Only call this for a viewer allowed to see the photo:
 * whoever holds the link can open it until it expires. Everything else, and every photo without a private bucket, gets
 * its public URL.
 */
export function photoUrl(key: string, now: number = Date.now()): string {
  if (!signing || !isPrivatePhotoKey(key)) return publicFileUrl(key);
  const exp = Math.ceil((Math.floor(now / 1000) + signing.ttlSeconds) / EXPIRY_STEP_SECONDS) * EXPIRY_STEP_SECONDS;
  return `${signing.apiBaseUrl}/v1/photos/${key}?exp=${exp}&sig=${signature(signing.secret, key, exp)}`;
}

export type PhotoLinkCheck = 'ok' | 'expired' | 'invalid';

/** Checks a signed photo link's expiry and signature. */
export function checkPhotoLink(key: string, exp: unknown, sig: unknown, now: number = Date.now()): PhotoLinkCheck {
  if (!signing || typeof exp !== 'string' || typeof sig !== 'string' || !/^\d{1,12}$/.test(exp)) return 'invalid';
  const expected = Buffer.from(signature(signing.secret, key, Number(exp)));
  const given = Buffer.from(sig);
  if (given.length !== expected.length || !timingSafeEqual(given, expected)) return 'invalid';
  return Number(exp) * 1000 < now ? 'expired' : 'ok';
}

/**
 * The storage key behind a photo URL this API handed out: the public URL (no query string), or a signed photo link
 * (its signature is not checked here; callers check the key belongs to the user). Null for anything else.
 */
export function photoKeyFromUrl(url: string): string | null {
  if (publicBase && url.startsWith(`${publicBase}/`)) {
    const key = url.slice(publicBase.length + 1);
    return /[?#]/.test(key) ? null : key;
  }
  if (signing) {
    const prefix = `${signing.apiBaseUrl}/v1/photos/`;
    if (url.startsWith(prefix)) {
      const key = url.slice(prefix.length).split(/[?#]/)[0];
      return key || null;
    }
  }
  return null;
}
