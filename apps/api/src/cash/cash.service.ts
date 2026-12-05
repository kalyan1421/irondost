import { Injectable } from '@nestjs/common';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { AuditService } from '../audit/audit.service.js';
import { Clock } from '../common/clock.js';
import { AppError } from '../common/errors.js';
import { pageArgs } from '../common/pagination.js';
import { fromDbDate, isIsoDate, istDate, toDbDate } from '../common/time.js';
import { Events, type CashHandoverDecidedEvent } from '../events.js';
import type { Prisma, User } from '../generated/prisma/client.js';
import { CashHandoverMethod, CashHandoverStatus, PaymentProvider, PaymentRecordStatus } from '../generated/prisma/enums.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { SettingsService } from '../settings/settings.service.js';
import { handoverOutcome, overCap, sumPaise } from './cash-rules.js';
import {
  type CashHandoverDto,
  type CashHandoverPageDto,
  type CashHandoverQuery,
  type DriverCashDto,
  toCollectionDto,
  toHandoverDto,
} from './cash.dto.js';

const PERSON = { select: { id: true, name: true, phone: true, contactPhone: true } } as const;
const COLLECTION_SELECT = {
  id: true,
  orderId: true,
  amountPaise: true,
  capturedAt: true,
  createdAt: true,
  order: { select: { orderNumber: true } },
} as const satisfies Prisma.PaymentSelect;
const HANDOVER_INCLUDE = {
  driver: PERSON,
  receivedBy: { select: { id: true, name: true } },
  payments: { select: COLLECTION_SELECT, orderBy: [{ capturedAt: 'asc' }, { id: 'asc' }] },
} as const satisfies Prisma.CashHandoverInclude;

/** How long a received or disputed handover stays on the partner's screen. */
const DECIDED_SHOWN_DAYS = 7;

/**
 * End-of-day cash: partners hand in the cash they recorded at deliveries; staff count it and mark it received (or
 * disputed when the count differs). Each cash payment goes into one handover only.
 */
@Injectable()
export class CashService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly settings: SettingsService,
    private readonly audit: AuditService,
    private readonly events: EventEmitter2,
    private readonly clock: Clock,
  ) {}

  /** The partner's cash payments that are not in a handover yet (from when handovers started). */
  private async notHandedOver(driverId: string): Promise<Prisma.PaymentWhereInput> {
    const { cashHandoverFrom } = await this.settings.get();
    return {
      collectedById: driverId,
      provider: PaymentProvider.CASH,
      status: PaymentRecordStatus.CAPTURED,
      cashHandoverId: null,
      ...(cashHandoverFrom ? { capturedAt: { gte: cashHandoverFrom } } : {}),
    };
  }

  async forDriver(driverId: string): Promise<DriverCashDto> {
    const since = new Date(this.clock.now().getTime() - DECIDED_SHOWN_DAYS * 24 * 60 * 60 * 1000);
    const [collections, pending, lastDecided] = await Promise.all([
      this.prisma.payment.findMany({
        where: await this.notHandedOver(driverId),
        select: COLLECTION_SELECT,
        orderBy: [{ capturedAt: 'asc' }, { id: 'asc' }],
      }),
      this.prisma.cashHandover.findMany({
        where: { driverId, status: CashHandoverStatus.PENDING },
        include: HANDOVER_INCLUDE,
        orderBy: { createdAt: 'asc' },
      }),
      this.prisma.cashHandover.findFirst({
        where: { driverId, status: { not: CashHandoverStatus.PENDING }, receivedAt: { gte: since } },
        include: HANDOVER_INCLUDE,
        orderBy: { receivedAt: 'desc' },
      }),
    ]);
    const cashWithYouPaise = sumPaise(collections);
    const { cashSoftCapPaise } = await this.settings.get();
    return {
      cashWithYouPaise,
      softCapPaise: cashSoftCapPaise,
      overCap: overCap(cashWithYouPaise, cashSoftCapPaise),
      collections: collections.map(toCollectionDto),
      pending: pending.map((h) => toHandoverDto(h, 'DRIVER')),
      lastDecided: lastDecided ? toHandoverDto(lastDecided, 'DRIVER') : null,
    };
  }

  /**
   * Hands over all the cash the partner holds as one PENDING handover. `expectedPaise` is the amount they confirmed: if
   * more cash was recorded (or another handover took it) since they looked, nothing is saved (409 CASH_CHANGED).
   */
  async handOver(driver: User, expectedPaise: number, method: CashHandoverMethod = CashHandoverMethod.CASH): Promise<CashHandoverDto> {
    const where = await this.notHandedOver(driver.id);
    const businessDate = toDbDate(istDate(this.clock.now()));
    const handover = await this.prisma.$transaction(async (tx) => {
      const payments = await tx.payment.findMany({ where, select: { id: true, amountPaise: true } });
      const amountPaise = sumPaise(payments);
      if (amountPaise <= 0) throw AppError.conflict('NOTHING_TO_HAND_OVER', 'You have no cash to hand over.');
      if (amountPaise !== expectedPaise) {
        throw AppError.conflict('CASH_CHANGED', 'The cash with you changed. Check the new amount and hand over again.', {
          cashWithYouPaise: amountPaise,
        });
      }
      const created = await tx.cashHandover.create({ data: { driverId: driver.id, businessDate, amountPaise, method } });
      // Only payments still free: a handover made a moment earlier (another phone) takes them first, and this one stops.
      const linked = await tx.payment.updateMany({
        where: { id: { in: payments.map((p) => p.id) }, cashHandoverId: null },
        data: { cashHandoverId: created.id },
      });
      if (linked.count !== payments.length) {
        throw AppError.conflict('CASH_CHANGED', 'The cash with you changed. Check the new amount and hand over again.');
      }
      return tx.cashHandover.findUniqueOrThrow({ where: { id: created.id }, include: HANDOVER_INCLUDE });
    });
    this.audit.log(driver.id, 'cash_handover.created', 'cash_handover', handover.id, {
      amountPaise: handover.amountPaise,
      method: handover.method,
      payments: handover.payments.length,
    });
    return toHandoverDto(handover, 'DRIVER');
  }

  async list(q: CashHandoverQuery): Promise<CashHandoverPageDto> {
    for (const d of [q.from, q.to]) {
      if (d !== undefined && !isIsoDate(d)) throw AppError.badRequest('INVALID_DATE', 'Dates must be real calendar dates (YYYY-MM-DD)');
    }
    const status: Prisma.CashHandoverWhereInput['status'] =
      q.status === 'DECIDED' ? { in: [CashHandoverStatus.RECEIVED, CashHandoverStatus.DISPUTED] } : q.status;
    const where: Prisma.CashHandoverWhereInput = {
      ...(status ? { status } : {}),
      ...(q.driverId ? { driverId: q.driverId } : {}),
      ...(q.from || q.to
        ? { businessDate: { ...(q.from ? { gte: toDbDate(q.from) } : {}), ...(q.to ? { lte: toDbDate(q.to) } : {}) } }
        : {}),
    };
    const [rows, total, pending] = await Promise.all([
      this.prisma.cashHandover.findMany({
        where,
        include: HANDOVER_INCLUDE,
        // The enum's order puts PENDING first; then newest first.
        orderBy: [{ status: 'asc' }, { createdAt: 'desc' }, { id: 'asc' }],
        ...pageArgs(q),
      }),
      this.prisma.cashHandover.count({ where }),
      this.prisma.cashHandover.aggregate({ where: { status: CashHandoverStatus.PENDING }, _sum: { amountPaise: true } }),
    ]);
    return {
      items: rows.map((h) => toHandoverDto(h, 'ADMIN')),
      page: q.page,
      pageSize: q.pageSize,
      total,
      pendingPaise: pending._sum.amountPaise ?? 0,
    };
  }

  /** Staff counted it: the same amount marks it RECEIVED, another DISPUTED. Only once (409 ALREADY_DECIDED). */
  async receive(id: string, actor: User, receivedAmountPaise: number, note?: string): Promise<CashHandoverDto> {
    const existing = await this.prisma.cashHandover.findUnique({ where: { id }, select: { amountPaise: true } });
    if (!existing) throw AppError.notFound('Cash handover');
    const status = handoverOutcome(existing.amountPaise, receivedAmountPaise);
    const updated = await this.prisma.cashHandover.updateMany({
      where: { id, status: CashHandoverStatus.PENDING },
      data: {
        status,
        receivedAmountPaise,
        receivedById: actor.id,
        receivedAt: this.clock.now(),
        note: note?.trim() || null,
      },
    });
    if (updated.count === 0) throw AppError.conflict('ALREADY_DECIDED', 'This handover was already marked by staff.');
    const handover = await this.prisma.cashHandover.findUniqueOrThrow({ where: { id }, include: HANDOVER_INCLUDE });
    this.audit.log(actor.id, status === CashHandoverStatus.RECEIVED ? 'cash_handover.received' : 'cash_handover.disputed', 'cash_handover', id, {
      driverId: handover.driverId,
      amountPaise: handover.amountPaise,
      method: handover.method,
      receivedAmountPaise,
      note: handover.note,
    });
    this.events.emit(Events.CashHandoverDecided, {
      handoverId: id,
      driverId: handover.driverId,
      status,
      amountPaise: handover.amountPaise,
      receivedAmountPaise,
      businessDate: fromDbDate(handover.businessDate),
    } satisfies CashHandoverDecidedEvent);
    return toHandoverDto(handover, 'ADMIN');
  }
}
