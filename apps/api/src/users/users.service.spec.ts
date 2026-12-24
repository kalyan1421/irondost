import { vi } from 'vitest';
import type { FirebaseService } from '../auth/firebase.service.js';
import { AppError } from '../common/errors.js';
import { Prisma, type User } from '../generated/prisma/client.js';
import { ClientApp, DevicePlatform, Role } from '../generated/prisma/enums.js';
import type { PrismaService } from '../prisma/prisma.service.js';
import type { FileStorage } from '../uploads/file-storage.js';
import { UsersService } from './users.service.js';

const user = (overrides: Partial<User> = {}): User => ({
  id: '22222222-2222-2222-2222-222222222222',
  firebaseUid: 'g-uid',
  referralCode: null,
  offersPush: true,
  isTest: false,
  phone: null,
  contactPhone: null,
  name: 'Priya',
  email: 'priya@example.com',
  passwordHash: null,
  role: Role.CUSTOMER,
  isActive: true,
  lastLoginAt: null,
  createdAt: new Date(),
  updatedAt: new Date(),
  deletedAt: null,
  ...overrides,
});

function setup() {
  const update = vi.fn().mockImplementation(({ data }: { data: Partial<User> }) => Promise.resolve(user(data)));
  const service = new UsersService({ user: { update } } as unknown as PrismaService, {} as FirebaseService, {} as FileStorage);
  return { service, update };
}

const codeOf = async (p: Promise<unknown>) => ((await p.catch((e: unknown) => e)) as AppError).code;

describe('UsersService.update — mobile number', () => {
  it('saves the number a Google customer types at checkout, without an SMS code', async () => {
    const { service, update } = setup();
    const me = await service.update(user(), { phone: '98765 43210' });
    expect(update).toHaveBeenCalledWith(
      expect.objectContaining({ data: expect.objectContaining({ contactPhone: '+919876543210' }) }),
    );
    expect(me.phone).toBe('+919876543210');
  });

  it('never writes the unique sign-in number', async () => {
    const { service, update } = setup();
    await service.update(user(), { phone: '9876543210' });
    const { data } = update.mock.calls[0][0] as { data: Record<string, unknown> };
    expect(data).not.toHaveProperty('phone');
  });

  it('keeps the Google email when the app sends "email": null along with the number', async () => {
    const { service, update } = setup();
    await service.update(user(), { email: null, phone: '9876543210' });
    const { data } = update.mock.calls[0][0] as { data: Record<string, unknown> };
    expect(data.email).toBeUndefined();
  });

  it('still removes the email when the customer clears it in their profile', async () => {
    const { service, update } = setup();
    await service.update(user(), { name: 'Priya', email: null, phone: null });
    const { data } = update.mock.calls[0][0] as { data: Record<string, unknown> };
    expect(data.email).toBeNull();
  });

  it('leaves the number alone when the request is only about the name', async () => {
    const { service, update } = setup();
    await service.update(user({ contactPhone: '+919876543210' }), { name: 'Priya S' });
    const { data } = update.mock.calls[0][0] as { data: Record<string, unknown> };
    expect(data).not.toHaveProperty('contactPhone');
  });

  it('refuses something that is not an Indian mobile number', async () => {
    const { service, update } = setup();
    expect(await codeOf(service.update(user(), { phone: '12345' }))).toBe('INVALID_PHONE');
    expect(update).not.toHaveBeenCalled();
  });

  it('does not swap a number verified by SMS code for an unverified one', async () => {
    const { service, update } = setup();
    expect(await codeOf(service.update(user({ phone: '+919111111111' }), { phone: '9222222222' }))).toBe(
      'PHONE_VERIFIED',
    );
    expect(update).not.toHaveBeenCalled();
  });

  it('accepts the verified number again as a no-op', async () => {
    const { service, update } = setup();
    await service.update(user({ phone: '+919111111111' }), { phone: '9111111111' });
    const { data } = update.mock.calls[0][0] as { data: Record<string, unknown> };
    expect(data).not.toHaveProperty('contactPhone');
  });

  it('leaves staff numbers to administrators', async () => {
    const { service, update } = setup();
    expect(
      await codeOf(service.update(user({ role: Role.DRIVER, phone: '+919111111111' }), { phone: '9222222222' })),
    ).toBe('PHONE_MANAGED');
    expect(update).not.toHaveBeenCalled();
  });
});

describe('UsersService.deleteAccount', () => {
  it("clears the raw Razorpay payload of the customer's payments", async () => {
    const calls: { model: string; op: string; args: unknown }[] = [];
    const model = (name: string) =>
      new Proxy(
        {},
        {
          get: (_t, op: string) => (args: unknown) => {
            calls.push({ model: name, op, args });
            return Promise.resolve(op === 'count' ? 0 : op === 'findMany' ? [] : {});
          },
        },
      );
    const prisma = new Proxy(
      { $transaction: (ops: unknown[]) => Promise.all(ops), $executeRaw: () => Promise.resolve(0) },
      { get: (t, k: string) => (k in t ? t[k as keyof typeof t] : model(k)) },
    );
    const service = new UsersService(
      prisma as unknown as PrismaService,
      {} as FirebaseService,
      { remove: vi.fn() } as unknown as FileStorage,
    );

    await service.deleteAccount(user({ firebaseUid: null }));

    const scrub = calls.find((c) => c.model === 'payment' && c.op === 'updateMany');
    expect(scrub?.args).toEqual({
      where: { order: { customerId: user().id } },
      data: { raw: Prisma.DbNull },
    });
  });
});

describe('UsersService.registerDevice', () => {
  it('refuses partner-app and driver push device registrations with WRONG_APP', async () => {
    const upsert = vi.fn().mockResolvedValue({});
    const service = new UsersService({ device: { upsert } } as unknown as PrismaService, {} as FirebaseService, {} as FileStorage);

    expect(
      await codeOf(
        service.registerDevice(user(), { fcmToken: 'tok-1234567890', platform: DevicePlatform.ANDROID, app: ClientApp.PARTNER }),
      ),
    ).toBe('WRONG_APP');
    expect(
      await codeOf(
        service.registerDevice(user({ role: Role.DRIVER }), {
          fcmToken: 'tok-1234567890',
          platform: DevicePlatform.ANDROID,
          app: ClientApp.ADMIN,
        }),
      ),
    ).toBe('WRONG_APP');
    expect(upsert).not.toHaveBeenCalled();

    await service.registerDevice(user({ role: Role.ADMIN }), {
      fcmToken: 'tok-1234567890',
      platform: DevicePlatform.ANDROID,
      app: ClientApp.ADMIN,
    });
    expect(upsert).toHaveBeenCalledTimes(1);
  });
});
