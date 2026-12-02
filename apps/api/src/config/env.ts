import { z } from 'zod';

const flag = z
  .enum(['true', 'false'])
  .default('false')
  .transform((v) => v === 'true');

const csv = z
  .string()
  .default('')
  .transform((s) =>
    s
      .split(',')
      .map((x) => x.trim())
      .filter(Boolean),
  );

export const envSchema = z
  .object({
    NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
    PORT: z.coerce.number().int().positive().default(4000),
    CORS_ORIGINS: csv,
    /**
     * Reverse proxies in front of the API whose X-Forwarded-For we trust (Render's load balancer: 1). With 0 the rate
     * limiter sees the proxy's address for every caller, so everyone shares one limit. Leave 0 when nothing proxies.
     */
    TRUST_PROXY_HOPS: z.coerce.number().int().min(0).max(5).default(0),
    LOG_LEVEL: z.enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent']).default('info'),

    DATABASE_URL: z.string().min(1, 'DATABASE_URL is required'),
    /**
     * Connections Prisma (requests) may open. Prisma plus JOBS_POOL_MAX must stay under the pooler's limit: Supabase's free
     * session pooler allows 15 per project. The 2 Dec 2026 load test ran out of connections at 10 + 10.
     */
    DATABASE_POOL_MAX: z.coerce.number().int().min(1).max(50).default(8),
    /** Connections pg-boss (background jobs) may open. Jobs poll once a minute, so a small pool is plenty. */
    JOBS_POOL_MAX: z.coerce.number().int().min(1).max(10).default(2),
    /**
     * How long a transaction waits for a free connection before failing. Prisma's default of 2 s turned bursts into
     * "Unable to start a transaction in the given time" errors in the load test; queueing a little longer is better.
     */
    DATABASE_TX_MAX_WAIT_MS: z.coerce.number().int().min(500).max(30_000).default(10_000),

    APP_NAME: z.string().min(1).default('Laundry'),
    ORDER_NUMBER_PREFIX: z
      .string()
      .regex(/^[A-Z]{1,4}$/, 'ORDER_NUMBER_PREFIX must be 1–4 uppercase letters')
      .default('LD'),

    FIREBASE_SERVICE_ACCOUNT_BASE64: z.string().default(''),
    AUTH_DEV_BYPASS: flag,

    RAZORPAY_KEY_ID: z.string().default(''),
    RAZORPAY_KEY_SECRET: z.string().default(''),
    RAZORPAY_WEBHOOK_SECRET: z.string().default(''),

    /** Where uploaded images go: `local` (a folder served by the API, for development) or `supabase` (Supabase Storage). */
    STORAGE_DRIVER: z.enum(['local', 'supabase']).default('local'),
    STORAGE_LOCAL_DIR: z.string().default('uploads'),
    /** Public URL prefix for local files, e.g. http://localhost:4000/uploads. With `supabase` it is derived from the project and bucket. */
    STORAGE_PUBLIC_BASE_URL: z.string().default('http://localhost:4000/uploads'),
    /** Supabase project URL, e.g. https://<project-ref>.supabase.co */
    SUPABASE_URL: z.string().default(''),
    /** Server-side secret key (service role). It can write to any bucket, so keep it out of the apps and the repo. */
    SUPABASE_SERVICE_ROLE_KEY: z.string().default(''),
    /** A public bucket that holds the uploaded images. */
    SUPABASE_STORAGE_BUCKET: z.string().default(''),
    /**
     * A private bucket for photos of customers' clothes and problems (care-note, problem-report and pickup photos). When
     * set, those photos are stored there and the apps get short-lived signed links (GET /v1/photos/...) instead of public
     * URLs. Unset: they go to the public bucket, as before. See docs/privacy-photos.md.
     */
    SUPABASE_PRIVATE_BUCKET: z.string().default(''),
    /**
     * This API's public address (no /v1), used in signed photo links. Defaults to RENDER_EXTERNAL_URL, which Render sets.
     */
    API_PUBLIC_URL: z.string().default(''),

    /**
     * Minutes between keep-alive beats: one write to the database plus one request to this service's own public
     * address and to each of KEEP_ALIVE_URLS. 0 turns it off. A free Render service sleeps after 15 minutes without
     * traffic, so use 10 there.
     */
    KEEP_ALIVE_INTERVAL_MINUTES: z.coerce.number().int().min(0).default(0),
    /** Other addresses to request on every beat (for example the admin console), comma-separated. */
    KEEP_ALIVE_URLS: csv,
    /** Set by Render itself: this service's public address. */
    RENDER_EXTERNAL_URL: z.string().default(''),

    /**
     * Resend (https://resend.com) API key for the new-order email to the team. Empty: no order emails are sent. The
     * sender's domain must be verified in Resend first.
     */
    RESEND_API_KEY: z.string().trim().default(''),
    /** Sender of the new-order email, e.g. `IronDost Orders <orders@your-domain>`, on a domain verified in Resend. Empty: no order emails. */
    ORDER_EMAIL_FROM: z.string().trim().default(''),
    /** The admin console's address, e.g. https://admin.example.com. When set, the order email links to the order there. */
    ADMIN_APP_URL: z
      .union([z.literal(''), z.url({ protocol: /^https?$/ })])
      .default('')
      .transform((u) => u.replace(/\/+$/, '')),

    /** Turn off the pg-boss worker (e.g. for one-off scripts). */
    JOBS_ENABLED: z
      .enum(['true', 'false'])
      .default('true')
      .transform((v) => v === 'true'),
    /**
     * How often each pg-boss queue checks the database for due jobs. Every check is a round trip to Postgres, and on
     * Render that counts as outbound bandwidth: at 1 second, two queues used about 5 GB a month. The jobs are expiry
     * timers, so running up to a minute late is fine.
     */
    JOBS_POLL_SECONDS: z.coerce.number().int().min(1).default(60),
  })
  .superRefine((env, ctx) => {
    if (env.NODE_ENV === 'production') {
      if (env.AUTH_DEV_BYPASS) {
        ctx.addIssue({ code: 'custom', path: ['AUTH_DEV_BYPASS'], message: 'must be false in production' });
      }
      if (env.STORAGE_DRIVER === 'local') {
        ctx.addIssue({
          code: 'custom',
          path: ['STORAGE_DRIVER'],
          message: 'must be supabase in production (container disks are not persistent)',
        });
      }
      if (!env.FIREBASE_SERVICE_ACCOUNT_BASE64) {
        ctx.addIssue({
          code: 'custom',
          path: ['FIREBASE_SERVICE_ACCOUNT_BASE64'],
          message: 'is required in production',
        });
      }
    }
    if (env.STORAGE_DRIVER === 'supabase') {
      for (const key of ['SUPABASE_URL', 'SUPABASE_SERVICE_ROLE_KEY', 'SUPABASE_STORAGE_BUCKET'] as const) {
        if (!env[key]) ctx.addIssue({ code: 'custom', path: [key], message: 'is required when STORAGE_DRIVER=supabase' });
      }
    }
  })
  .transform((env) => ({
    ...env,
    CORS_ORIGINS: withPartnerOrigins(env.CORS_ORIGINS, env.NODE_ENV),
    ...(env.STORAGE_DRIVER === 'supabase'
      ? { STORAGE_PUBLIC_BASE_URL: `${env.SUPABASE_URL.replace(/\/$/, '')}/storage/v1/object/public/${env.SUPABASE_STORAGE_BUCKET}` }
      : {}),
  }));

/**
 * The delivery partner web app: its own domain and the Firebase Hosting default URL it is also served on. Always
 * allowed, so it works without editing CORS_ORIGINS on every host.
 */
export const PARTNER_APP_ORIGINS = ['https://partner.irondost.in', 'https://irondost-partner.web.app'] as const;
/** `pnpm --filter @laundry/partner dev` (not allowed in production). */
export const PARTNER_APP_DEV_ORIGIN = 'http://localhost:3003';

/** CORS_ORIGINS plus the partner web app's origins, each once. */
export function withPartnerOrigins(origins: string[], nodeEnv: 'development' | 'test' | 'production'): string[] {
  const partner = nodeEnv === 'production' ? [...PARTNER_APP_ORIGINS] : [...PARTNER_APP_ORIGINS, PARTNER_APP_DEV_ORIGIN];
  return [...new Set([...origins, ...partner])];
}

export type Env = z.infer<typeof envSchema>;

export function parseEnv(source: NodeJS.ProcessEnv): Env {
  const result = envSchema.safeParse(source);
  if (!result.success) {
    const issues = result.error.issues.map((i) => `  - ${i.path.join('.')}: ${i.message}`).join('\n');
    throw new Error(`Invalid environment configuration:\n${issues}`);
  }
  const bypass = devBypassProblem(source, result.data);
  if (bypass) throw new Error(`Invalid environment configuration:\n  - AUTH_DEV_BYPASS: ${bypass}`);
  return result.data;
}

/**
 * AUTH_DEV_BYPASS lets anyone sign in as any phone number. It is only allowed where NODE_ENV is explicitly development or
 * test: not when NODE_ENV is missing (it would default to development), and never on Render (which sets RENDER=true).
 */
function devBypassProblem(source: NodeJS.ProcessEnv, env: Env): string | null {
  if (!env.AUTH_DEV_BYPASS) return null;
  if (source.NODE_ENV !== 'development' && source.NODE_ENV !== 'test') {
    return 'only allowed when NODE_ENV is set to development or test';
  }
  if (source.RENDER === 'true') return 'never allowed on a hosted service';
  return null;
}
