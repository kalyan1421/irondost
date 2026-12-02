/**
 * Response headers for every admin page (wired in next.config.ts).
 *
 * The CSP allows only what the admin actually loads: its own scripts, the API
 * (HTTPS and the realtime WebSocket), Firebase Auth (Identity Toolkit, Secure
 * Token, the auth domain's iframe) and reCAPTCHA for phone sign-in. Next.js
 * inlines its bootstrap scripts, so 'unsafe-inline' stays until pages move to
 * nonces (which would make every page dynamic).
 */
export interface CspEnv {
  apiUrl?: string;
  firebaseAuthDomain?: string;
  dev?: boolean;
}

function origin(url: string | undefined): string | null {
  if (!url) return null;
  try {
    return new URL(url).origin;
  } catch {
    return null;
  }
}

function socketOrigin(httpOrigin: string): string {
  return httpOrigin.replace(/^http/, "ws");
}

export function contentSecurityPolicy({ apiUrl, firebaseAuthDomain, dev = false }: CspEnv): string {
  const api = origin(apiUrl ?? "http://localhost:4000");
  const authDomain = firebaseAuthDomain ? origin(`https://${firebaseAuthDomain.replace(/^https?:\/\//, "")}`) : null;

  const directives: Record<string, string[]> = {
    "default-src": ["'self'"],
    "script-src": [
      "'self'",
      "'unsafe-inline'",
      ...(dev ? ["'unsafe-eval'"] : []),
      "https://apis.google.com",
      "https://www.google.com/recaptcha/",
      "https://www.gstatic.com/recaptcha/",
    ],
    "style-src": ["'self'", "'unsafe-inline'"],
    // Item, banner and pickup photos are served from the API's storage bucket; previews use blob: URLs.
    "img-src": ["'self'", "data:", "blob:", "https:"],
    "font-src": ["'self'", "data:"],
    "connect-src": [
      "'self'",
      ...(api ? [api, socketOrigin(api)] : []),
      "https://identitytoolkit.googleapis.com",
      "https://securetoken.googleapis.com",
      "https://www.googleapis.com",
      "https://www.google.com/recaptcha/",
      ...(dev ? ["ws:"] : []),
    ],
    "frame-src": [
      ...(authDomain ? [authDomain] : []),
      "https://www.google.com/recaptcha/",
      "https://recaptcha.google.com/recaptcha/",
    ],
    "worker-src": ["'self'", "blob:"],
    "media-src": ["'self'", "blob:"],
    "object-src": ["'none'"],
    "base-uri": ["'self'"],
    "form-action": ["'self'"],
    "frame-ancestors": ["'none'"],
  };
  const policy = Object.entries(directives).map(([name, values]) => `${name} ${values.join(" ")}`);
  if (!dev) policy.push("upgrade-insecure-requests");
  return policy.join("; ");
}

export function securityHeaders(env: CspEnv): { key: string; value: string }[] {
  return [
    { key: "Content-Security-Policy", value: contentSecurityPolicy(env) },
    { key: "X-Frame-Options", value: "DENY" },
    { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
    // Pickup intake takes photos with the camera.
    { key: "Permissions-Policy", value: "camera=(self), microphone=(), geolocation=(), payment=(), usb=()" },
    { key: "X-Content-Type-Options", value: "nosniff" },
  ];
}
