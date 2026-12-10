import { Inject, Injectable, UnauthorizedException } from '@nestjs/common';
import { APP_ENV } from '../config/config.module.js';
import type { Env } from '../config/env.js';
import { normalizeIndianPhone } from '../common/phone.js';
import { FirebaseService } from './firebase.service.js';

/**
 * Identity proven by a verified token: the Firebase UID and, when the account has a verified Indian number, its phone.
 * `provider` is set for Google or Apple sign-in, whose token may carry an email and a name and may have no phone yet.
 */
export interface VerifiedIdentity {
  uid: string;
  /** Null for an admin who signed in with email + password, and for a Google or Apple customer who has not added a number. */
  phone: string | null;
  provider?: 'google' | 'apple';
  email?: string | null;
  name?: string | null;
}

const DEV_PREFIX = 'dev:';
/** `dev-google:<email>` or `dev-google:<email>:<phone>` (the second form stands in for a Google account with a linked, verified phone). */
const DEV_GOOGLE_PREFIX = 'dev-google:';
/** `dev-apple:<email>` or `dev-apple:<email>:<phone>`, parsed identically to `dev-google:` with provider `'apple'`. */
const DEV_APPLE_PREFIX = 'dev-apple:';
// Domain labels exclude '.', so each character has one way to match (no slow backtracking on odd input).
const EMAIL_SHAPE = /^[^\s@:]+@[^\s@:.]+(?:\.[^\s@:.]+)+$/;

/** UID prefix of admins signed in with email + password. Firebase's own UIDs never contain an underscore. */
export const PASSWORD_UID_PREFIX = 'pw_';

/**
 * Verifies `Authorization: Bearer <token>` values.
 * - Normal tokens are Firebase ID tokens from phone-OTP sign-in.
 * - Social sign-in tokens (`google.com`, `apple.com`) are accepted without a phone: such a customer can browse and build a basket,
 *   and adds a contact number (or links a verified number to the same Firebase account) before ordering. Apple tokens may also
 *   omit the email when the customer hides it or on later tokens.
 * - Admins who signed in with email + password hold an ID token minted from a custom token that only this API
 *   can create (after checking the password), so a `custom` provider with a `pw_` UID is trusted without a phone.
 * - With AUTH_DEV_BYPASS=true (never allowed in production), `dev:<phone>`, `dev-google:<email>[:<phone>]` and
 *   `dev-apple:<email>[:<phone>]` are accepted so the API can be exercised locally without Firebase.
 */
@Injectable()
export class TokenVerifier {
  constructor(
    @Inject(APP_ENV) private readonly env: Env,
    private readonly firebase: FirebaseService,
  ) {}

  async verify(token: string): Promise<VerifiedIdentity> {
    if (this.env.AUTH_DEV_BYPASS && token.startsWith(DEV_PREFIX)) {
      const phone = normalizeIndianPhone(token.slice(DEV_PREFIX.length));
      if (!phone) throw new UnauthorizedException('Invalid dev token');
      return { uid: `dev-${phone.slice(1)}`, phone };
    }
    if (this.env.AUTH_DEV_BYPASS && token.startsWith(DEV_GOOGLE_PREFIX)) {
      return this.devSocial('google', token.slice(DEV_GOOGLE_PREFIX.length));
    }
    if (this.env.AUTH_DEV_BYPASS && token.startsWith(DEV_APPLE_PREFIX)) {
      return this.devSocial('apple', token.slice(DEV_APPLE_PREFIX.length));
    }

    if (!this.firebase.auth) throw new UnauthorizedException('Authentication is not configured');

    let decoded;
    try {
      // No revocation check per request (it costs a network call); disabling an
      // account is enforced through users.is_active instead.
      decoded = await this.firebase.auth.verifyIdToken(token);
    } catch {
      throw new UnauthorizedException('Invalid or expired token');
    }
    if (decoded.firebase.sign_in_provider === 'custom' && decoded.uid.startsWith(PASSWORD_UID_PREFIX)) {
      return { uid: decoded.uid, phone: null };
    }
    const phone = decoded.phone_number ? normalizeIndianPhone(decoded.phone_number) : null;
    const name = typeof decoded.name === 'string' && decoded.name.trim() ? decoded.name.trim() : null;
    if (decoded.firebase.sign_in_provider === 'google.com') {
      if (!decoded.email) throw new UnauthorizedException('Google account has no email');
      return { uid: decoded.uid, phone, provider: 'google', email: decoded.email.toLowerCase(), name };
    }
    if (decoded.firebase.sign_in_provider === 'apple.com') {
      const email = typeof decoded.email === 'string' && decoded.email.trim() ? decoded.email.trim().toLowerCase() : null;
      return { uid: decoded.uid, phone, provider: 'apple', email, name };
    }
    if (!phone) throw new UnauthorizedException('Token has no Indian phone number');
    return { uid: decoded.uid, phone };
  }

  private devSocial(provider: 'google' | 'apple', rest: string): VerifiedIdentity {
    const split = rest.indexOf(':');
    const email = (split < 0 ? rest : rest.slice(0, split)).trim().toLowerCase();
    const rawPhone = split < 0 ? null : rest.slice(split + 1);
    if (!EMAIL_SHAPE.test(email)) throw new UnauthorizedException('Invalid dev token');
    const phone = rawPhone === null ? null : normalizeIndianPhone(rawPhone);
    if (rawPhone !== null && !phone) throw new UnauthorizedException('Invalid dev token');
    return { uid: `dev-${provider}-${email}`, phone, provider, email, name: email.split('@')[0] ?? null };
  }
}
