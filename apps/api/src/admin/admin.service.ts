import { Injectable, OnModuleInit, Optional } from '@nestjs/common';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { Clock } from '../common/clock.js';
import { AppError } from '../common/errors.js';
import { pageArgs } from '../common/pagination.js';
import { customerPhone, normalizeIndianPhone } from '../common/phone.js';
import { addDays, istDate, istInstant, toDbDate } from '../common/time.js';
import { Events } from '../events.js';
import type { Prisma, User } from '../generated/prisma/client.js';
import {
  OrderStatus,
  PaymentRecordStatus,
  Role,
} from '../generated/prisma/enums.js';
import { undeliveredWhere } from '../notifications/push-delivery.js';
import { refundDueOrderIds } from '../orders/refund-due.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { toUserDto } from '../users/user.dto.js';
import type {
  AuditPageDto,
  AuditQuery,
  CreateCustomerDto,
  CreateStaffDto,
  CustomerPageDto,
  CustomersQuery,
  DashboardDto,
  UpdateCustomerDto,
  UpdateStaffDto,
} from './admin.dto.js';

const STAFF_ROLES = [Role.ADMIN, Role.SUPER_ADMIN];

/** How long a computed dashboard is served from memory. */
export const DASHBOARD_CACHE_MS = 30_000;

/** Changes that move the dashboard's numbers; each one drops the cached dashboard. */
const DASHBOARD_EVENTS = [
  Events.OrderCreated,
  Events.OrderStatusChanged,
  Events.OrderUpdated,
  Events.OrderRescheduled,
  Events.DispatchFailed,
  Events.PaymentCaptured,
  Events.RefundCreated,
  Events.RefundProcessed,
  Events.RefundFailed,
  Events.IssueChanged,
  Events.AdjustmentChanged,
];

@Injectable()
export class AdminService implements OnModuleInit {
  private dashboardCache: { at: number; value: Promise<DashboardDto> } | null = null;

  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: Clock,
    @Optional() private readonly events?: EventEmitter2,
  ) {}

  onModuleInit(): void {
    for (const event of DASHBOARD_EVENTS) this.events?.on(event, () => this.clearDashboardCache());
  }

  /** An active, not deleted delivery partner (for SINGLE_PARTNER dispatch). */
  async isActivePartner(id: string): Promise<boolean> {
    const user = await this.prisma.user.findUnique({ where: { id }, select: { role: true, isActive: true, deletedAt: true } });
    return user !== null && user.role === Role.DRIVER && user.isActive && user.deletedAt === null;
  }

  private phoneOrThrow(input: string): string {
    const phone = normalizeIndianPhone(input);
    if (!phone)
      throw AppError.badRequest(
        'INVALID_PHONE',
        'Enter a valid 10-digit Indian mobile number',
      );
    return phone;
  }

  // ───────────── Customers ─────────────

  async customers(q: CustomersQuery): Promise<CustomerPageDto> {
    const search = q.search?.trim();
    const exactPhone = search ? normalizeIndianPhone(search) : null;
    const where: Prisma.UserWhereInput = {
      role: Role.CUSTOMER,
      deletedAt: null,
      ...(exactPhone
        ? { OR: [{ phone: exactPhone }, { contactPhone: exactPhone }] }
        : search
          ? {
              OR: [
                { name: { contains: search, mode: 'insensitive' } },
                { phone: { contains: search.replace(/\s/g, '') } },
                { contactPhone: { contains: search.replace(/\s/g, '') } },
              ],
            }
          : {}),
    };
    const [rows, total] = await Promise.all([
      this.prisma.user.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        include: {
          _count: { select: { orders: true } },
          orders: {
            select: { createdAt: true },
            orderBy: { createdAt: 'desc' },
            take: 1,
          },
        },
        ...pageArgs(q),
      }),
      this.prisma.user.count({ where }),
    ]);
    return {
      items: rows.map((u) => ({
        ...toUserDto(u, { admin: true }),
        orderCount: u._count.orders,
        lastOrderAt: u.orders[0]?.createdAt ?? null,
      })),
      page: q.page,
      pageSize: q.pageSize,
      total,
    };
  }

  async customer(id: string): Promise<User> {
    const user = await this.prisma.user.findFirst({
      where: { id, role: Role.CUSTOMER, deletedAt: null },
    });
    if (!user) throw AppError.notFound('Customer');
    return user;
  }

  /** For phone orders. The customer can later sign in with OTP on this number and see their orders. */
  async createCustomer(dto: CreateCustomerDto): Promise<User> {
    const phone = this.phoneOrThrow(dto.phone);
    if (await this.prisma.user.findUnique({ where: { phone } })) {
      throw AppError.conflict(
        'PHONE_IN_USE',
        'A customer with this number already exists',
      );
    }
    return this.prisma.user.create({
      data: {
        phone,
        name: dto.name.trim(),
        email: dto.email?.trim().toLowerCase() ?? null,
        role: Role.CUSTOMER,
      },
    });
  }

  /**
   * Edits a customer. Changing their number changes how they sign in (and who can), so only a super admin may do it;
   * `phoneChanged` tells the caller to record it in the audit log.
   */
  async updateCustomer(
    actor: Pick<User, 'role'>,
    id: string,
    dto: UpdateCustomerDto,
  ): Promise<{ user: User; phoneChanged: { from: string | null; to: string } | null }> {
    const current = await this.customer(id);
    const phone = dto.phone ? this.phoneOrThrow(dto.phone) : undefined;
    const newPhone = phone && phone !== customerPhone(current) ? phone : null;
    if (newPhone && actor.role !== Role.SUPER_ADMIN) {
      throw AppError.forbidden('SUPER_ADMIN_ONLY', "Only a super admin can change a customer's sign-in number");
    }
    const user = await this.prisma.user.update({
      where: { id },
      data: {
        // Changing the number unlinks the old Firebase login. A Google customer with no number yet keeps theirs:
        // their login is the Google account, not a phone.
        ...(newPhone ? { phone: newPhone, ...(current.phone ? { firebaseUid: null } : {}) } : {}),
        name: dto.name?.trim(),
        email: dto.email === null ? null : dto.email?.trim().toLowerCase(),
        isActive: dto.isActive,
        isTest: dto.isTest,
      },
    });
    return { user, phoneChanged: newPhone ? { from: customerPhone(current), to: newPhone } : null };
  }

  // ───────────── Staff ─────────────

  staff(): Promise<User[]> {
    return this.prisma.user.findMany({
      where: { role: { in: STAFF_ROLES }, deletedAt: null },
      orderBy: { name: 'asc' },
    });
  }

  async createStaff(dto: CreateStaffDto): Promise<User> {
    const phone = this.phoneOrThrow(dto.phone);
    if (await this.prisma.user.findUnique({ where: { phone } })) {
      throw AppError.conflict(
        'PHONE_IN_USE',
        'This number already belongs to another account',
      );
    }
    return this.prisma.user.create({
      data: { phone, name: dto.name.trim(), role: dto.role },
    });
  }

  async updateStaff(
    actor: User,
    id: string,
    dto: UpdateStaffDto,
  ): Promise<User> {
    const target = await this.prisma.user.findFirst({
      where: { id, role: { in: STAFF_ROLES }, deletedAt: null },
    });
    if (!target) throw AppError.notFound('Staff member');
    if (
      id === actor.id &&
      (dto.isActive === false || (dto.role && dto.role !== actor.role))
    ) {
      throw AppError.badRequest(
        'SELF_LOCKOUT',
        'You cannot deactivate or demote yourself',
      );
    }
    const demotesSuper =
      target.role === Role.SUPER_ADMIN &&
      (dto.isActive === false || dto.role === Role.ADMIN);
    if (demotesSuper) {
      const supers = await this.prisma.user.count({
        where: { role: Role.SUPER_ADMIN, isActive: true, deletedAt: null },
      });
      if (supers <= 1)
        throw AppError.badRequest(
          'LAST_SUPER_ADMIN',
          'There must be at least one active super admin',
        );
    }
    return this.prisma.user.update({
      where: { id },
      data: { name: dto.name?.trim(), role: dto.role, isActive: dto.isActive },
    });
  }

  // ───────────── Audit log ─────────────

  async audit(q: AuditQuery): Promise<AuditPageDto> {
    const where: Prisma.AuditLogWhereInput = {
      ...(q.actorId ? { actorId: q.actorId } : {}),
      ...(q.action ? { action: { contains: q.action.trim(), mode: 'insensitive' } } : {}),
      ...(q.from || q.to ? { createdAt: { ...(q.from ? { gte: istInstant(q.from, 0) } : {}), ...(q.to ? { lt: istInstant(addDays(q.to, 1), 0) } : {}) } } : {}),
      ...(q.entity ? { entity: q.entity } : {}),
      ...(q.entityId ? { entityId: q.entityId } : {}),
    };
    const [rows, total] = await Promise.all([
      this.prisma.auditLog.findMany({
        where,
        include: { actor: { select: { name: true, phone: true } } },
        orderBy: { createdAt: 'desc' },
        ...pageArgs(q),
      }),
      this.prisma.auditLog.count({ where }),
    ]);
    return {
      items: rows.map((r) => ({
        id: r.id,
        action: r.action,
        entity: r.entity,
        entityId: r.entityId,
        actorId: r.actorId,
        actorName: r.actor ? (r.actor.name ?? r.actor.phone) : null,
        data: r.data,
        createdAt: r.createdAt,
      })),
      page: q.page,
      pageSize: q.pageSize,
      total,
    };
  }

  // ───────────── Dashboard ─────────────

  /**
   * The dashboard, served from memory for a short while: the admin app polls it, and on 0.1 CPU each read is ~15 queries.
   * The promise is cached, so reads that arrive while it is computed share that one computation.
   */
  dashboard(): Promise<DashboardDto> {
    const now = Date.now();
    if (!this.dashboardCache || now - this.dashboardCache.at >= DASHBOARD_CACHE_MS) {
      const entry = { at: now, value: this.computeDashboard() };
      this.dashboardCache = entry;
      // A failed read is not kept: the next request tries again.
      entry.value.catch(() => {
        if (this.dashboardCache === entry) this.dashboardCache = null;
      });
    }
    return this.dashboardCache.value;
  }

  /** Forget the cached dashboard, after an order, payment, refund, issue or price request changed (or a test wrote rows). */
  clearDashboardCache(): void {
    this.dashboardCache = null;
  }

  private async computeDashboard(): Promise<DashboardDto> {
    const now = this.clock.now();
    const today = istDate(now);
    const startOfToday = istInstant(today, 0);
    const since = (days: number) => istInstant(addDays(today, -days + 1), 0);
    const collected = (from: Date) =>
      this.prisma.payment
        .aggregate({
          where: {
            status: PaymentRecordStatus.CAPTURED,
            // When the money came in, not when the row was last touched (a later refund or note moves updatedAt).
            capturedAt: { gte: from },
          },
          _sum: { amountPaise: true },
        })
        .then((r) => r._sum.amountPaise ?? 0);

    // Small batches, one after another: firing all 15 at once queued them on the pool and starved other requests.
    const [byStatus, pickupsToday, deliveriesToday] = await Promise.all([
      this.prisma.order.groupBy({ by: ['status'], _count: { _all: true } }),
      this.prisma.order.count({
        where: {
          pickupDate: toDbDate(today),
          status: { not: OrderStatus.CANCELLED },
        },
      }),
      this.prisma.order.count({
        where: {
          deliveryDate: toDbDate(today),
          status: { not: OrderStatus.CANCELLED },
        },
      }),
    ]);
    const [ordersToday, needsAttention, refundsDue] = await Promise.all([
      this.prisma.order.count({ where: { createdAt: { gte: startOfToday } } }),
      this.prisma.order.count({
        where: {
          dispatchFailedAt: { not: null },
          status: { in: [OrderStatus.PENDING, OrderStatus.READY_FOR_DELIVERY] },
        },
      }),
      refundDueOrderIds(this.prisma).then((ids) => ids.length),
    ]);
    const [c1, c7, c30] = await Promise.all([collected(startOfToday), collected(since(7)), collected(since(30))]);
    const [driversOnline, daily] = await Promise.all([
      this.prisma.driverProfile.count({
        where: { isOnline: true, user: { isActive: true, deletedAt: null } },
      }),
      this.prisma.$queryRaw<
        { date: string; orders: bigint; value: bigint | null }[]
      >`
          SELECT to_char((created_at AT TIME ZONE 'Asia/Kolkata')::date, 'YYYY-MM-DD') AS date,
                 count(*) AS orders,
                 sum(total_paise) AS value
          FROM orders
          WHERE created_at >= ${since(14)} AND status <> 'CANCELLED'
          GROUP BY 1 ORDER BY 1`,
    ]);
    const [openIssues, overdueIssues] = await Promise.all([
      this.prisma.orderIssue.count({ where: { status: 'OPEN' } }),
      this.prisma.orderIssue.count({ where: { status: 'OPEN', acknowledgedAt: null, firstResponseDueAt: { lte: now } } }),
    ]);
    const [pendingAdjustments, undeliveredAlerts] = await Promise.all([
      this.prisma.orderAdjustment.count({ where: { status: 'PENDING_CUSTOMER', expiresAt: { gt: now } } }),
      this.prisma.pushDelivery.count({ where: undeliveredWhere(now) }),
    ]);
    const dailyMap = new Map(daily.map((d) => [d.date, d]));
    return {
      openIssues, overdueIssues, pendingAdjustments, undeliveredAlerts,
      byStatus: Object.fromEntries(
        byStatus.map((s) => [s.status, s._count._all]),
      ),
      pickupsToday,
      deliveriesToday,
      ordersToday,
      needsAttention,
      refundsDue,
      driversOnline,
      collectedTodayPaise: c1,
      collectedLast7DaysPaise: c7,
      collectedLast30DaysPaise: c30,
      dailyOrders: Array.from({ length: 14 }, (_, i) => {
        const date = addDays(today, i - 13);
        const row = dailyMap.get(date);
        return {
          date,
          orders: Number(row?.orders ?? 0),
          valuePaise: Number(row?.value ?? 0),
        };
      }),
    };
  }
}
