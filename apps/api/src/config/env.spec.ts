import { parseEnv } from './env.js';

describe('DATABASE_POOL_MAX', () => {
  const base = { DATABASE_URL: 'postgresql://x' };

  it('defaults to 8 and reads a number from the environment', () => {
    expect(parseEnv(base).DATABASE_POOL_MAX).toBe(8);
    expect(parseEnv({ ...base, DATABASE_POOL_MAX: '5' }).DATABASE_POOL_MAX).toBe(5);
  });

  it('rejects a pool that cannot hold a connection', () => {
    expect(() => parseEnv({ ...base, DATABASE_POOL_MAX: '0' })).toThrow(/DATABASE_POOL_MAX/);
  });
});

describe('JOBS_POOL_MAX and DATABASE_TX_MAX_WAIT_MS', () => {
  const base = { DATABASE_URL: 'postgresql://x' };

  it('keeps both pools under the free session pooler limit of 15 by default', () => {
    const env = parseEnv(base);
    expect(env.JOBS_POOL_MAX).toBe(2);
    expect(env.DATABASE_POOL_MAX + env.JOBS_POOL_MAX).toBeLessThan(15);
  });

  it('waits 10 s for a transaction connection by default and reads a number', () => {
    expect(parseEnv(base).DATABASE_TX_MAX_WAIT_MS).toBe(10_000);
    expect(parseEnv({ ...base, DATABASE_TX_MAX_WAIT_MS: '4000' }).DATABASE_TX_MAX_WAIT_MS).toBe(4000);
    expect(() => parseEnv({ ...base, DATABASE_TX_MAX_WAIT_MS: '100' })).toThrow(/DATABASE_TX_MAX_WAIT_MS/);
  });
});

describe('TRUST_PROXY_HOPS', () => {
  const base = { DATABASE_URL: 'postgresql://x' };

  it('trusts no proxy unless told to, and reads the number of hops', () => {
    expect(parseEnv(base).TRUST_PROXY_HOPS).toBe(0);
    expect(parseEnv({ ...base, TRUST_PROXY_HOPS: '1' }).TRUST_PROXY_HOPS).toBe(1);
  });

  it('rejects a negative or silly number of hops', () => {
    expect(() => parseEnv({ ...base, TRUST_PROXY_HOPS: '-1' })).toThrow(/TRUST_PROXY_HOPS/);
    expect(() => parseEnv({ ...base, TRUST_PROXY_HOPS: '50' })).toThrow(/TRUST_PROXY_HOPS/);
  });
});

describe('CORS_ORIGINS', () => {
  const base = { DATABASE_URL: 'postgresql://x' };

  it('always allows the partner web app, and its local dev server outside production', () => {
    expect(parseEnv(base).CORS_ORIGINS).toEqual(['https://partner.irondost.in', 'https://irondost-partner.web.app', 'http://localhost:3003']);
    expect(parseEnv({ ...base, CORS_ORIGINS: 'http://localhost:3000, http://localhost:3001' }).CORS_ORIGINS).toEqual([
      'http://localhost:3000',
      'http://localhost:3001',
      'https://partner.irondost.in',
      'https://irondost-partner.web.app',
      'http://localhost:3003',
    ]);
  });

  it('lists each origin once, and leaves localhost out in production', () => {
    const prod = {
      ...base,
      NODE_ENV: 'production',
      STORAGE_DRIVER: 'supabase',
      SUPABASE_URL: 'https://x.supabase.co',
      SUPABASE_SERVICE_ROLE_KEY: 'k',
      SUPABASE_STORAGE_BUCKET: 'b',
      FIREBASE_SERVICE_ACCOUNT_BASE64: 'e30=',
      CORS_ORIGINS: 'https://admin.irondost.in,https://partner.irondost.in',
    };
    expect(parseEnv(prod).CORS_ORIGINS).toEqual(['https://admin.irondost.in', 'https://partner.irondost.in', 'https://irondost-partner.web.app']);
  });
});

describe('order email env', () => {
  const base = { DATABASE_URL: 'postgresql://x' };

  it('is empty unless set, and trims a trailing slash off the admin address', () => {
    const env = parseEnv(base);
    expect([env.RESEND_API_KEY, env.ORDER_EMAIL_FROM, env.ADMIN_APP_URL]).toEqual(['', '', '']);
    expect(parseEnv({ ...base, ADMIN_APP_URL: 'https://admin.example.com/' }).ADMIN_APP_URL).toBe('https://admin.example.com');
  });

  it('rejects an admin address that is not a web URL', () => {
    expect(() => parseEnv({ ...base, ADMIN_APP_URL: 'admin.example.com' })).toThrow(/ADMIN_APP_URL/);
  });
});

describe('AUTH_DEV_BYPASS', () => {
  const base = { DATABASE_URL: 'postgresql://x', AUTH_DEV_BYPASS: 'true' };

  it('works on a development machine and in tests', () => {
    expect(parseEnv({ ...base, NODE_ENV: 'development' }).AUTH_DEV_BYPASS).toBe(true);
    expect(parseEnv({ ...base, NODE_ENV: 'test' }).AUTH_DEV_BYPASS).toBe(true);
  });

  it('is refused unless NODE_ENV says development or test, and on Render', () => {
    expect(() => parseEnv(base)).toThrow(/AUTH_DEV_BYPASS: only allowed when NODE_ENV is set to development or test/);
    expect(() => parseEnv({ ...base, NODE_ENV: 'production', FIREBASE_SERVICE_ACCOUNT_BASE64: 'x', STORAGE_DRIVER: 'supabase', SUPABASE_URL: 'https://x.supabase.co', SUPABASE_SERVICE_ROLE_KEY: 'k', SUPABASE_STORAGE_BUCKET: 'b' })).toThrow(/AUTH_DEV_BYPASS/);
    expect(() => parseEnv({ ...base, NODE_ENV: 'development', RENDER: 'true' })).toThrow(/AUTH_DEV_BYPASS: never allowed on a hosted service/);
  });

  it('is fine switched off anywhere', () => {
    expect(parseEnv({ DATABASE_URL: 'postgresql://x', AUTH_DEV_BYPASS: 'false' }).AUTH_DEV_BYPASS).toBe(false);
  });
});
