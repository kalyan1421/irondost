import { UnauthorizedException } from '@nestjs/common';
import { vi } from 'vitest';
import type { Socket } from 'socket.io';
import type { TokenVerifier } from '../auth/token-verifier.js';
import { Role } from '../generated/prisma/enums.js';
import type { PrismaService } from '../prisma/prisma.service.js';
import { RealtimeGateway } from './realtime.gateway.js';

const GOOD_TOKEN = 'good-token';

interface UserRow {
  id: string;
  role: Role;
  isActive: boolean;
  deletedAt: Date | null;
}

function setup(user: UserRow | null) {
  const verify = vi.fn(async (token: string) => {
    if (token !== GOOD_TOKEN) throw new UnauthorizedException('Invalid token');
    return { uid: 'firebase-uid-1', phone: '+919000000000' };
  });
  const findUnique = vi.fn().mockResolvedValue(user);
  const gateway = new RealtimeGateway({ verify } as unknown as TokenVerifier, { user: { findUnique } } as unknown as PrismaService);
  return { gateway, verify, findUnique };
}

function fakeSocket(auth: Record<string, unknown>) {
  const joined: string[] = [];
  const socket = {
    handshake: { auth },
    join: vi.fn(async (room: string) => void joined.push(room)),
    emit: vi.fn(),
    disconnect: vi.fn(),
  };
  return { socket, joined, asSocket: socket as unknown as Socket };
}

const user = (over: Partial<UserRow> = {}): UserRow => ({ id: 'u1', role: Role.CUSTOMER, isActive: true, deletedAt: null, ...over });

function expectRejected(s: ReturnType<typeof fakeSocket>) {
  expect(s.joined).toEqual([]);
  expect(s.socket.emit).toHaveBeenCalledWith('error', { code: 'UNAUTHORIZED' });
  expect(s.socket.disconnect).toHaveBeenCalledWith(true);
}

describe('RealtimeGateway.handleConnection', () => {
  it('rejects a socket with no token, an empty token or a token that is not a string, without asking Firebase', async () => {
    const { gateway, verify } = setup(user());
    for (const auth of [{}, { token: '' }, { token: 42 }, { token: null }]) {
      const s = fakeSocket(auth);
      await gateway.handleConnection(s.asSocket);
      expectRejected(s);
    }
    expect(verify).not.toHaveBeenCalled();
  });

  it('rejects a token the verifier refuses, without looking up a user', async () => {
    const { gateway, verify, findUnique } = setup(user());
    const s = fakeSocket({ token: 'forged' });
    await gateway.handleConnection(s.asSocket);
    expectRejected(s);
    expect(verify).toHaveBeenCalledWith('forged');
    expect(findUnique).not.toHaveBeenCalled();
  });

  it('rejects a valid token for an unknown, disabled, deleted or retired driver user', async () => {
    for (const row of [
      null,
      user({ isActive: false }),
      user({ deletedAt: new Date('2026-11-01T00:00:00Z') }),
      user({ role: Role.DRIVER }),
    ]) {
      const { gateway, findUnique } = setup(row);
      const s = fakeSocket({ token: GOOD_TOKEN });
      await gateway.handleConnection(s.asSocket);
      expectRejected(s);
      expect(findUnique).toHaveBeenCalledWith({ where: { firebaseUid: 'firebase-uid-1' } });
    }
  });

  it('puts a customer in their own room only', async () => {
    const { gateway } = setup(user({ id: 'u7', role: Role.CUSTOMER }));
    const s = fakeSocket({ token: GOOD_TOKEN });
    await gateway.handleConnection(s.asSocket);
    expect(s.joined).toEqual(['user:u7']);
    expect(s.socket.emit).not.toHaveBeenCalled();
    expect(s.socket.disconnect).not.toHaveBeenCalled();
  });

  it('puts admins and super admins in their own room and the admin room', async () => {
    for (const role of [Role.ADMIN, Role.SUPER_ADMIN]) {
      const { gateway } = setup(user({ id: 'a1', role }));
      const s = fakeSocket({ token: GOOD_TOKEN });
      await gateway.handleConnection(s.asSocket);
      expect(s.joined).toEqual(['user:a1', 'admins']);
      expect(s.socket.disconnect).not.toHaveBeenCalled();
    }
  });

  it('rejects the socket when the user lookup fails', async () => {
    const { gateway, findUnique } = setup(user());
    findUnique.mockRejectedValueOnce(new Error('database down'));
    const s = fakeSocket({ token: GOOD_TOKEN });
    await gateway.handleConnection(s.asSocket);
    expectRejected(s);
  });
});

describe('RealtimeGateway order broadcasts', () => {
  it('sends order updates only to admins and the customer, never to historical driver rooms', () => {
    const { gateway } = setup(user());
    const emit = vi.fn();
    const to = vi.fn(() => ({ emit }));
    gateway.server = { to } as unknown as typeof gateway.server;

    gateway.onCreated({
      orderId: 'o1',
      orderNumber: 'ID0001',
      customerId: 'c1',
      pickupDriverId: 'd1',
      deliveryDriverId: 'd2',
      status: 'PENDING',
    });

    expect(to).toHaveBeenCalledTimes(1);
    expect(to).toHaveBeenCalledWith(['admins', 'user:c1']);
    expect(emit).toHaveBeenCalledWith('order.updated', {
      orderId: 'o1',
      orderNumber: 'ID0001',
      status: 'PENDING',
      reason: 'created',
    });
  });
});
