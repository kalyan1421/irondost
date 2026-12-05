import { vi } from 'vitest';
import { CashHandoverMethod } from '../generated/prisma/enums.js';
import type { PrismaService } from '../prisma/prisma.service.js';
import { CashService } from './cash.service.js';
import { overCap } from './cash-rules.js';

describe('overCap', () => {
  it('is true only above the cap', () => {
    expect(overCap(500001, 500000)).toBe(true);
    expect(overCap(500000, 500000)).toBe(false);
    expect(overCap(1000, 500000)).toBe(false);
  });

  it('is never true when the cap is 0 (off)', () => {
    expect(overCap(99_999_999, 0)).toBe(false);
  });
});

function service(cashPaise: number[], cap: number) {
  const prisma = {
    payment: {
      findMany: vi.fn().mockResolvedValue(
        cashPaise.map((amountPaise, i) => ({ id: `p${i}`, orderId: `o${i}`, amountPaise, capturedAt: new Date(), createdAt: new Date(), order: { orderNumber: `ID00${i}` } })),
      ),
    },
    cashHandover: { findMany: vi.fn().mockResolvedValue([]), findFirst: vi.fn().mockResolvedValue(null) },
  };
  const settings = { get: vi.fn().mockResolvedValue({ cashHandoverFrom: null, cashSoftCapPaise: cap }) };
  return new CashService(prisma as unknown as PrismaService, settings as never, { log: vi.fn() } as never, { emit: vi.fn() } as never, { now: () => new Date() } as never);
}

describe('GET /driver/cash cap flag', () => {
  it('reports the cap and flags a partner who holds more than it', async () => {
    const cash = await service([300000, 250000], 500000).forDriver('d1');
    expect(cash).toMatchObject({ cashWithYouPaise: 550000, softCapPaise: 500000, overCap: true });
  });

  it('does not flag one under the cap', async () => {
    expect(await service([100000], 500000).forDriver('d1')).toMatchObject({ overCap: false, softCapPaise: 500000 });
  });

  it('never flags when the cap is off', async () => {
    expect(await service([9_000_000], 0).forDriver('d1')).toMatchObject({ overCap: false, softCapPaise: 0 });
  });
});

describe('handover method', () => {
  it('defaults to CASH and carries the UPI choice', async () => {
    const created: unknown[] = [];
    const tx = {
      payment: { findMany: vi.fn().mockResolvedValue([{ id: 'p1', amountPaise: 5000 }]), updateMany: vi.fn().mockResolvedValue({ count: 1 }) },
      cashHandover: {
        create: vi.fn().mockImplementation(async ({ data }: { data: unknown }) => {
          created.push(data);
          return { id: 'h1' };
        }),
        findUniqueOrThrow: vi.fn().mockResolvedValue({
          id: 'h1', driverId: 'd1', driver: { id: 'd1', name: 'R', phone: '+919000000001', contactPhone: null }, businessDate: new Date('2026-12-05'),
          amountPaise: 5000, status: 'PENDING', method: 'UPI', receivedAmountPaise: null, receivedAt: null, receivedBy: null, note: null, createdAt: new Date(), payments: [],
        }),
      },
    };
    const prisma = { $transaction: vi.fn(async (fn: (t: typeof tx) => unknown) => fn(tx)) };
    const settings = { get: vi.fn().mockResolvedValue({ cashHandoverFrom: null, cashSoftCapPaise: 500000 }) };
    const svc = new CashService(prisma as unknown as PrismaService, settings as never, { log: vi.fn() } as never, { emit: vi.fn() } as never, { now: () => new Date('2026-12-05T10:00:00Z') } as never);
    const driver = { id: 'd1' } as never;
    await svc.handOver(driver, 5000);
    const dto = await svc.handOver(driver, 5000, CashHandoverMethod.UPI);
    expect(created.map((c) => (c as { method: string }).method)).toEqual(['CASH', 'UPI']);
    expect(dto.method).toBe('UPI');
  });
});
