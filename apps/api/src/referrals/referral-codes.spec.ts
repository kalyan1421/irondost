import { newReferralCode, phoneHash, randomCodeChars, referralError, referralShareText, type ReferralFacts } from './referral-codes.js';

const friend = { id: 'f', phone: '+919000000001', contactPhone: null };
const referrer = { id: 'r', phone: '+919000000002', contactPhone: null };
const facts = (over: Partial<ReferralFacts> = {}): ReferralFacts => ({
  friend,
  referrer,
  friendHasOrder: false,
  friendAlreadyReferred: false,
  phoneAlreadyReferred: false,
  ...over,
});

describe('referralError', () => {
  it('accepts a first order from a new phone', () => {
    expect(referralError(facts())).toBeNull();
  });

  it('reports an unknown code (or referrals switched off)', () => {
    expect(referralError(facts({ referrer: null }))).toBe('REFERRAL_NOT_FOUND');
  });

  it('refuses the code owner and anyone sharing their number', () => {
    expect(referralError(facts({ referrer: { ...friend } }))).toBe('REFERRAL_SELF');
    expect(referralError(facts({ referrer: { id: 'r', phone: null, contactPhone: '+919000000001' } }))).toBe('REFERRAL_SELF');
    expect(referralError(facts({ friend: { id: 'f', phone: null, contactPhone: '+919000000002' } }))).toBe('REFERRAL_SELF');
  });

  it('refuses a customer who already ordered or was already referred', () => {
    expect(referralError(facts({ friendHasOrder: true }))).toBe('REFERRAL_NOT_FIRST_ORDER');
    expect(referralError(facts({ friendAlreadyReferred: true }))).toBe('REFERRAL_NOT_FIRST_ORDER');
  });

  it('gives one reward per phone, even across deleted accounts', () => {
    expect(referralError(facts({ phoneAlreadyReferred: true }))).toBe('REFERRAL_PHONE_USED');
  });

  it('cannot check a friend without any number', () => {
    expect(referralError(facts({ friend: { id: 'f', phone: null, contactPhone: null } }))).toBe('REFERRAL_PHONE_USED');
  });
});

describe('codes', () => {
  it('builds an invite code from the name and 4 unambiguous characters', () => {
    const code = newReferralCode('Ravi Kumar', () => 0);
    expect(code).toBe('RAVIAAAA');
    expect(newReferralCode('Ña', () => 0.99)).toMatch(/^NA[A-Z2-9]{4}$/);
    expect(newReferralCode(null)).toMatch(/^IRON[A-Z2-9]{4}$/);
    expect(newReferralCode('అ')).toMatch(/^IRON/);
  });

  it('never uses look-alike characters', () => {
    expect(randomCodeChars(400)).not.toMatch(/[01ILO]/);
  });

  it('hashes the phone, not stores it', () => {
    expect(phoneHash('+919000000001')).toMatch(/^[0-9a-f]{64}$/);
    expect(phoneHash('+919000000001')).not.toBe(phoneHash('+919000000002'));
  });

  it('writes a share message with the amount, minimum and link', () => {
    expect(referralShareText('RAVI7K2Q', 5000, 20000)).toBe(
      'Get ₹50 off your first IronDost order of ₹200 or more. We pick up, wash, iron and deliver. Use my code RAVI7K2Q: https://irondost.in/r/RAVI7K2Q',
    );
  });
});
