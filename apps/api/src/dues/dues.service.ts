import { Injectable, Logger, OnModuleInit, Optional } from '@nestjs/common';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { Clock } from '../common/clock.js';
import { AppError } from '../common/errors.js';
import { customerPhone } from '../common/phone.js';
import { addDays, daysBetween, isIsoDate, istDate, istInstant } from '../common/time.js';
import { Events, type DuesReminderEvent } from '../events.js';
import { JobScheduler } from '../jobs/job-scheduler.js';
import { Prisma } from '../generated/prisma/client.js';
import { OrderStatus, PaymentProvider, PaymentRecordStatus } from '../generated/prisma/enums.js';
import { PrismaService } from '../prisma/prisma.service.js';
import type {
  AdminDueDto,
  AdminDuesPageDto,
  AdminDuesQuery,
  CustomerDuesDto,
  DuesSummaryDto,
  PaymentMixDto,
  PaymentMixQuery,
} from './dues.dto.js';
import {
  daysOverdue,
  daysToCollect,
  duePaise,
  MIX_BUCKETS,
  mixBucket,
  overdueCutoff,
  reminderStage,
  type MixBucket,
} from './dues-rules.js';

export const DUES_REMINDER_QUEUE = 'dues-reminders';
/** Orders reminded in one run. The next hourly run takes the rest. */
const REMINDER_BATCH = 500;
/** The longest period the payment mix covers. */
const MIX_MAX_DAYS = 366;
const MIX_DEFAULT_DAYS = 30;

/** The money a customer still owes on delivered orders, for the app, the checkout block, admin and the reminder job. */
@Injectable()
export class DuesService implements OnModuleInit {
  private readonly logger = new Logger(DuesService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly events: EventEmitter2,
    private readonly clock: Clock,
    @Optional() private readonly jobs?: JobScheduler,
  ) {}

  onModuleInit(): void {
    // Every hour, on the hour (UTC). A reminder that is a few minutes late costs nothing.
    this.jobs?.register(DUES_REMINDER_QUEUE, async () => void (await this.sendReminders()), { cron: '0 * * * *', pollSeconds: 300 });
  }

  // ───────────── Customer ─────────────

  /** The customer's oldest order in dues, or null. Used to block a new booking. */
  async oldestInDues(customerId: string): Promise<{ orderId: string; orderNumber: string; duePaise: number } | null> {
    const rows = await this.prisma.$queryRaw<{ id: string; order_number: string; due: number }[]>`
      SELECT id, order_number, total_paise - paid_paise AS due FROM orders
      WHERE customer_id = ${customerId}::uuid AND status = 'DELIVERED' AND paid_paise < total_paise AND dues_waived_at IS NULL
      ORDER BY delivered_at ASC NULLS FIRST, created_at ASC
      LIMIT 1`;
    const row = rows[0];
    return row ? { orderId: row.id, orderNumber: row.order_number, duePaise: Number(row.due) } : null;
  }

  async forCustomer(customerId: string): Promise<CustomerDuesDto> {
    const rows = await this.prisma.$queryRaw<{ id: string; order_number: string; due: number; delivered_at: Date }[]>`
      SELECT id, order_number, total_paise - paid_paise AS due, COALESCE(delivered_at, updated_at) AS delivered_at FROM orders
      WHERE customer_id = ${customerId}::uuid AND status = 'DELIVERED' AND paid_paise < total_paise AND dues_waived_at IS NULL
      ORDER BY delivered_at ASC NULLS FIRST, created_at ASC`;
    const items = rows.map((r) => ({
      orderId: r.id,
      orderNumber: r.order_number,
      duePaise: Number(r.due),
      deliveredAt: r.delivered_at,
      waived: false,
    }));
    return { items, totalDuePaise: items.reduce((sum, i) => sum + i.duePaise, 0) };
  }

  // ───────────── Admin ─────────────

  async adminList(q: AdminDuesQuery): Promise<AdminDuesPageDto> {
    const now = this.clock.now();
    const where = this.adminWhere(q, now);
    const [rows, totals] = await Promise.all([
      this.prisma.$queryRaw<{ id: string }[]>`
        SELECT o.id FROM orders o JOIN users u ON u.id = o.customer_id
        WHERE ${where}
        ORDER BY o.delivered_at ASC NULLS FIRST, o.created_at ASC, o.id ASC
        LIMIT ${q.pageSize} OFFSET ${(q.page - 1) * q.pageSize}`,
      this.prisma.$queryRaw<{ total: bigint; due: bigint | null }[]>`
        SELECT COUNT(*) AS total, SUM(CASE WHEN o.dues_waived_at IS NULL THEN o.total_paise - o.paid_paise ELSE 0 END) AS due
        FROM orders o JOIN users u ON u.id = o.customer_id
        WHERE ${where}`,
    ]);
    const ids = rows.map((r) => r.id);
    const orders = await this.prisma.order.findMany({
      where: { id: { in: ids } },
      select: {
        id: true,
        orderNumber: true,
        totalPaise: true,
        paidPaise: true,
        deliveredAt: true,
        updatedAt: true,
        duesWaivedAt: true,
        duesReminded24At: true,
        duesReminded72At: true,
        customer: { select: { id: true, name: true, phone: true, contactPhone: true } },
        payments: {
          where: { provider: PaymentProvider.UPI_SHOP, status: PaymentRecordStatus.CREATED },
          select: { id: true },
          orderBy: { createdAt: 'asc' },
          take: 1,
        },
      },
    });
    const byId = new Map(orders.map((o) => [o.id, o]));
    const items: AdminDueDto[] = [];
    for (const id of ids) {
      const o = byId.get(id);
      if (!o) continue;
      const deliveredAt = o.deliveredAt ?? o.updatedAt;
      items.push({
        orderId: o.id,
        orderNumber: o.orderNumber,
        customer: { id: o.customer.id, name: o.customer.name, phone: customerPhone(o.customer) },
        duePaise: duePaise(o),
        deliveredAt,
        daysOverdue: daysOverdue(deliveredAt, now),
        remindedAt24: o.duesReminded24At,
        remindedAt72: o.duesReminded72At,
        waived: o.duesWaivedAt !== null,
        pendingUpi: o.payments.length > 0,
        pendingUpiPaymentId: o.payments[0]?.id ?? null,
      });
    }
    return {
      items,
      page: q.page,
      pageSize: q.pageSize,
      total: Number(totals[0]?.total ?? 0),
      totalDuePaise: Number(totals[0]?.due ?? 0),
    };
  }

  /** Delivered, still unpaid; waived ones only when asked for. Search text is escaped so % and _ are literal. */
  private adminWhere(q: Pick<AdminDuesQuery, 'minDaysOverdue' | 'customer' | 'includeWaived'>, now: Date): Prisma.Sql {
    const parts: Prisma.Sql[] = [Prisma.sql`o.status = 'DELIVERED'`, Prisma.sql`o.paid_paise < o.total_paise`];
    if (!q.includeWaived) parts.push(Prisma.sql`o.dues_waived_at IS NULL`);
    if (q.minDaysOverdue !== undefined && q.minDaysOverdue > 0) {
      parts.push(Prisma.sql`o.delivered_at <= ${overdueCutoff(q.minDaysOverdue, now)}`);
    }
    const term = q.customer?.trim();
    if (term) {
      const like = `%${term.replace(/[\\%_]/g, (c) => `\\${c}`)}%`;
      parts.push(Prisma.sql`(u.name ILIKE ${like} OR u.phone LIKE ${like} OR u.contact_phone LIKE ${like})`);
    }
    return Prisma.join(parts, ' AND ');
  }

  async summary(): Promise<DuesSummaryDto> {
    const rows = await this.prisma.$queryRaw<{ count: bigint; due: bigint | null; oldest: Date | null }[]>`
      SELECT COUNT(*) AS count, SUM(total_paise - paid_paise) AS due, MIN(COALESCE(delivered_at, updated_at)) AS oldest FROM orders
      WHERE status = 'DELIVERED' AND paid_paise < total_paise AND dues_waived_at IS NULL`;
    const row = rows[0];
    return {
      totalDuePaise: Number(row?.due ?? 0),
      count: Number(row?.count ?? 0),
      oldestDays: row?.oldest ? daysOverdue(row.oldest, this.clock.now()) : 0,
    };
  }

  // ───────────── Reminders ─────────────

  /**
   * Reminds customers of delivered orders that are still unpaid, once at 24 h and once at 72 h after delivery. Each stage
   * is claimed in the database before it is sent, so a repeat run (or a second instance) never sends it twice. Returns
   * how many reminders were sent.
   */
  async sendReminders(): Promise<number> {
    const now = this.clock.now();
    const earliest = new Date(now.getTime() - 24 * 60 * 60 * 1000);
    const candidates = await this.prisma.$queryRaw<{ id: string }[]>`
      SELECT id FROM orders
      WHERE status = 'DELIVERED' AND paid_paise < total_paise AND dues_waived_at IS NULL
        AND delivered_at <= ${earliest} AND (dues_reminded_24_at IS NULL OR dues_reminded_72_at IS NULL)
      ORDER BY delivered_at ASC
      LIMIT ${REMINDER_BATCH}`;
    if (candidates.length === 0) return 0;
    const orders = await this.prisma.order.findMany({
      where: { id: { in: candidates.map((c) => c.id) } },
      select: {
        id: true,
        orderNumber: true,
        customerId: true,
        pickupDriverId: true,
        deliveryDriverId: true,
        status: true,
        totalPaise: true,
        paidPaise: true,
        deliveredAt: true,
        duesWaivedAt: true,
        duesReminded24At: true,
        duesReminded72At: true,
        payments: { where: { provider: PaymentProvider.UPI_SHOP, status: PaymentRecordStatus.CREATED }, select: { id: true }, take: 1 },
      },
    });
    let sent = 0;
    for (const o of orders) {
      const stage = reminderStage(o, now, o.payments.length > 0);
      if (!stage) continue;
      // A 72 h reminder also closes the 24 h one, so a late run does not send two at once.
      const data =
        stage === 72
          ? { duesReminded72At: now, duesReminded24At: o.duesReminded24At ?? now }
          : { duesReminded24At: now };
      const claimed = await this.prisma.order.updateMany({
        where: {
          id: o.id,
          status: OrderStatus.DELIVERED,
          duesWaivedAt: null,
          ...(stage === 72 ? { duesReminded72At: null } : { duesReminded24At: null }),
        },
        data,
      });
      if (claimed.count === 0) continue;
      sent++;
      this.events.emit(Events.DuesReminder, {
        orderId: o.id,
        orderNumber: o.orderNumber,
        customerId: o.customerId,
        pickupDriverId: o.pickupDriverId,
        deliveryDriverId: o.deliveryDriverId,
        amountPaise: duePaise(o),
        stage,
      } satisfies DuesReminderEvent);
    }
    if (sent > 0) this.logger.log(`Dues reminders sent: ${sent}`);
    return sent;
  }

  // ───────────── Payment mix ─────────────

  /**
   * How money came in over a period of IST days (by when it was confirmed), by bucket, and how long it took to collect on
   * orders that were paid after delivery. Waived dues are counted when they were waived, at what was still due then.
   */
  async paymentMix(q: PaymentMixQuery): Promise<PaymentMixDto> {
    const to = q.to ?? istDate(this.clock.now());
    const from = q.from ?? addDays(to, -(MIX_DEFAULT_DAYS - 1));
    for (const d of [from, to]) {
      if (!isIsoDate(d)) throw AppError.badRequest('INVALID_DATE', 'Dates must be real calendar dates (YYYY-MM-DD)');
    }
    if (from > to) throw AppError.badRequest('INVALID_RANGE', 'from must not be after to');
    if (daysBetween(from, to) >= MIX_MAX_DAYS) throw AppError.badRequest('RANGE_TOO_LONG', `Pick at most ${MIX_MAX_DAYS} days`);
    const range = { gte: istInstant(from, 0), lt: istInstant(addDays(to, 1), 0) };

    const [payments, waived] = await Promise.all([
      this.prisma.payment.findMany({
        where: { status: PaymentRecordStatus.CAPTURED, capturedAt: range },
        select: {
          provider: true,
          amountPaise: true,
          capturedAt: true,
          orderId: true,
          order: { select: { pickedUpAt: true, deliveredAt: true, totalPaise: true, paidPaise: true } },
        },
      }),
      this.prisma.order.findMany({ where: { duesWaivedAt: range }, select: { totalPaise: true, paidPaise: true } }),
    ]);

    const totals = new Map<MixBucket, { count: number; amountPaise: number }>(MIX_BUCKETS.map((b) => [b, { count: 0, amountPaise: 0 }]));
    const add = (bucket: MixBucket, amountPaise: number) => {
      const t = totals.get(bucket)!;
      t.count += 1;
      t.amountPaise += amountPaise;
    };
    // The money that completed a delivered order after its delivery: the latest such payment per order.
    const lastAfterDelivery = new Map<string, { deliveredAt: Date; at: Date }>();
    for (const p of payments) {
      add(mixBucket(p, p.order), p.amountPaise);
      const { deliveredAt } = p.order;
      if (deliveredAt && p.capturedAt && p.capturedAt > deliveredAt && p.order.paidPaise >= p.order.totalPaise) {
        const seen = lastAfterDelivery.get(p.orderId);
        if (!seen || p.capturedAt > seen.at) lastAfterDelivery.set(p.orderId, { deliveredAt, at: p.capturedAt });
      }
    }
    for (const w of waived) add('WAIVED', duePaise(w));

    const days = [...lastAfterDelivery.values()].map((v) => daysToCollect(v.deliveredAt, v.at));
    return {
      from,
      to,
      buckets: MIX_BUCKETS.map((bucket) => ({ bucket, ...totals.get(bucket)! })),
      avgDaysToCollect: days.length === 0 ? null : Math.round((days.reduce((a, b) => a + b, 0) / days.length) * 10) / 10,
    };
  }
}
