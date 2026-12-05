import { vi } from 'vitest';
import type { User } from '../generated/prisma/client.js';
import { OrderStatus, Role } from '../generated/prisma/enums.js';
import type { PrismaService } from '../prisma/prisma.service.js';
import { DriversService } from './drivers.service.js';

const driver = { id: 'driver-1', role: Role.DRIVER } as User;
const NOW = new Date('2026-12-05T10:00:00.000Z');

function setup(opts: { due: number; pendingUpi: number }) {
  const order = {
    id: 'o1',
    orderNumber: 'ID001042',
    status: OrderStatus.OUT_FOR_DELIVERY,
    deliveryDriverId: 'driver-1',
    deliveryCode: null,
    deliveryCodeAttempts: 0,
    totalPaise: 10000,
    paidPaise: 10000 - opts.due,
  };
  const prisma = {
    order: { findFirst: vi.fn().mockResolvedValue(order) },
    payment: { aggregate: vi.fn().mockResolvedValue({ _sum: { amountPaise: opts.pendingUpi || null } }) },
  };
  const transition = vi.fn().mockResolvedValue({ ...order, status: OrderStatus.DELIVERED, customerId: 'c1', pickupDriverId: null });
  const service = new DriversService(
    prisma as unknown as PrismaService,
    { transition } as never,
    {} as never,
    { emit: vi.fn() } as never,
    { now: () => NOW } as never,
    {} as never,
  );
  return { service, transition, prisma };
}

describe('DriversService.markDelivered with a shop-QR UPI payment', () => {
  it('still refuses money due when nothing was collected', async () => {
    const { service, transition } = setup({ due: 10000, pendingUpi: 0 });
    await expect(service.markDelivered(driver, 'o1', '1234', false, undefined, ['k'])).rejects.toMatchObject({ code: 'PAYMENT_DUE' });
    expect(transition).not.toHaveBeenCalled();
  });

  it('lets the partner finish when a pending UPI payment covers all that is due', async () => {
    const { service, transition } = setup({ due: 10000, pendingUpi: 10000 });
    await service.markDelivered(driver, 'o1', '1234', false, undefined, ['k']);
    expect(transition).toHaveBeenCalledWith('o1', OrderStatus.DELIVERED, expect.anything(), expect.objectContaining({ expectDriverId: 'driver-1' }));
  });

  it('does not accept a pending UPI payment for only part of it', async () => {
    const { service } = setup({ due: 10000, pendingUpi: 6000 });
    await expect(service.markDelivered(driver, 'o1', '1234', false, undefined, ['k'])).rejects.toMatchObject({ code: 'PAYMENT_DUE' });
  });

  it('refuses cash on top of a UPI payment that already covers it (no double collection)', async () => {
    const { service, transition } = setup({ due: 10000, pendingUpi: 10000 });
    await expect(service.markDelivered(driver, 'o1', '1234', true, undefined, ['k'])).rejects.toMatchObject({ code: 'UPI_PENDING' });
    expect(transition).not.toHaveBeenCalled();
  });

  it('asks for no payment on an order that is already paid, and never looks for UPI', async () => {
    const { service, prisma } = setup({ due: 0, pendingUpi: 0 });
    await service.markDelivered(driver, 'o1', '1234', false, undefined, ['k']);
    expect(prisma.payment.aggregate).not.toHaveBeenCalled();
  });
});
