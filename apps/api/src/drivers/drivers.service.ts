import { Injectable } from '@nestjs/common';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { Clock } from '../common/clock.js';
import { AppError } from '../common/errors.js';
import { normalizeIndianPhone } from '../common/phone.js';
import { addDays, isIsoDate, istDate, istInstant, toDbDate } from '../common/time.js';
import { Events, type OrderUpdatedEvent, type PaymentCapturedEvent } from '../events.js';
import type { User } from '../generated/prisma/client.js';
import { OrderStatus, PaymentProvider, PaymentRecordStatus, Role } from '../generated/prisma/enums.js';
import { attemptsLeft, deliveryCodeLocked } from '../orders/delivery-code.js';
import { DELIVERY_PHOTO_MAX_AGE_MS, unusableDeliveryPhotos } from '../orders/delivery-photos.js';
import type { OrderWithRelations } from '../orders/order.dto.js';
import { actorFor, ORDER_INCLUDE, ORDER_LIST_INCLUDE, orderRef, OrdersService } from '../orders/orders.service.js';
import { overCap } from '../cash/cash-rules.js';
import { upiCoversDue } from '../dues/dues-rules.js';
import { PaymentsService } from '../payments/payments.service.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { slotLabel } from '../scheduling/schedule-rules.js';
import { SettingsService } from '../settings/settings.service.js';
import type { OrderAddressDto } from '../orders/order.dto.js';
import type {
  CreateDriverDto,
  DriverListItemDto,
  DriverRouteDto,
  DriverSummaryDto,
  DriverSummaryJobDto,
  RouteOrigin,
  RouteStopDto,
  UpdateDriverDto,
} from './driver.dto.js';
import { orderRoute, type Point } from './route-order.js';

function codeLocked(): AppError {
  return AppError.locked('DELIVERY_CODE_LOCKED', 'Too many wrong codes. Call the shop: staff will finish this delivery.');
}

/** A last known location older than this is not used to start the day route (the hub is used instead). */
const ROUTE_LOCATION_MAX_AGE_MS = 12 * 60 * 60 * 1000;

const ACTIVE_DELIVERY = [OrderStatus.DELIVERY_ASSIGNED, OrderStatus.OUT_FOR_DELIVERY];
/** A pickup stays on the partner's list until they drop the clothes at the workshop. */
const ACTIVE_PICKUP = [OrderStatus.PICKUP_ASSIGNED, OrderStatus.PICKED_UP];

@Injectable()
export class DriversService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly orders: OrdersService,
    private readonly payments: PaymentsService,
    private readonly events: EventEmitter2,
    private readonly clock: Clock,
    private readonly settings: SettingsService,
  ) {}

  // ───────────── Driver self-service ─────────────

  async setOnline(driver: User, isOnline: boolean): Promise<void> {
    await this.prisma.driverProfile.upsert({
      where: { userId: driver.id },
      create: { userId: driver.id, isOnline },
      update: { isOnline },
    });
  }

  async updateLocation(driver: User, latitude: number, longitude: number): Promise<void> {
    const at = this.clock.now();
    await this.prisma.driverProfile.upsert({
      where: { userId: driver.id },
      create: { userId: driver.id, latitude, longitude, locationUpdatedAt: at },
      update: { latitude, longitude, locationUpdatedAt: at },
    });
  }

  /**
   * Active: legs to do now: pickups assigned or picked up but not yet dropped at the workshop, and deliveries assigned or
   * out for delivery. History: legs this driver finished (pickup done or delivered), and their orders that were cancelled.
   */
  tasks(driverId: string, scope: 'active' | 'history'): Promise<OrderWithRelations[]> {
    const where =
      scope === 'active'
        ? {
            OR: [
              { pickupDriverId: driverId, status: { in: ACTIVE_PICKUP } },
              { deliveryDriverId: driverId, status: { in: ACTIVE_DELIVERY } },
            ],
          }
        : {
            OR: [
              { pickupDriverId: driverId, status: { notIn: ACTIVE_PICKUP } },
              { deliveryDriverId: driverId, status: { in: [OrderStatus.DELIVERED, OrderStatus.CANCELLED] } },
            ],
          };
    return this.prisma.order.findMany({
      where,
      include: ORDER_LIST_INCLUDE,
      orderBy: scope === 'active' ? [{ pickupDate: 'asc' }, { pickupSlot: 'asc' }] : { updatedAt: 'desc' },
      take: scope === 'active' ? 100 : 50,
    });
  }

  /** Full order details, only while this driver holds one of its legs. */
  async orderFor(driverId: string, orderId: string): Promise<OrderWithRelations> {
    const order = await this.prisma.order.findFirst({
      where: { id: orderId, OR: [{ pickupDriverId: driverId }, { deliveryDriverId: driverId }] },
      include: ORDER_INCLUDE,
    });
    if (!order) throw AppError.notFound('Order');
    return order;
  }

  /**
   * The partner has the clothes. Needs at least one photo of them taken at the door (staff marking it in admin do not);
   * the check runs inside the status change, after the transition, partner and price-request checks.
   */
  markPickedUp(driver: User, orderId: string, note?: string): Promise<OrderWithRelations> {
    return this.orders.transition(orderId, OrderStatus.PICKED_UP, actorFor(driver, 'DRIVER'), {
      expectDriverId: driver.id,
      note,
      inTx: async (tx) => {
        if ((await tx.orderIntakePhoto.count({ where: { orderId } })) === 0) {
          throw AppError.conflict('PICKUP_PHOTOS_REQUIRED', 'Add at least one photo of the clothes before marking picked up. No photo step? Close and reopen the partner app to update it.');
        }
      },
    });
  }

  startDelivery(driver: User, orderId: string): Promise<OrderWithRelations> {
    return this.orders.transition(orderId, OrderStatus.OUT_FOR_DELIVERY, actorFor(driver, 'DRIVER'), {
      expectDriverId: driver.id,
    });
  }

  /**
   * The pickup partner hands the bag in at the workshop: PICKED_UP → PROCESSING, the same step (events and customer
   * push) as staff marking it received in admin. Only the order's pickup partner, and only while it is PICKED_UP.
   */
  async markAtWorkshop(driver: User, orderId: string): Promise<OrderWithRelations> {
    const order = await this.prisma.order.findUnique({ where: { id: orderId }, select: { status: true, pickupDriverId: true } });
    if (!order) throw AppError.notFound('Order');
    if (order.pickupDriverId !== driver.id || order.status !== OrderStatus.PICKED_UP) {
      throw AppError.conflict('NOT_ALLOWED', 'Only the partner who picked up this order can drop it at the workshop, once it is picked up');
    }
    try {
      return await this.orders.transition(orderId, OrderStatus.PROCESSING, actorFor(driver, 'DRIVER'), {
        expectDriverId: driver.id,
        note: 'Dropped at the workshop by the partner',
      });
    } catch (err) {
      // Staff marked it received a moment earlier.
      if (err instanceof AppError && (err.code === 'ORDER_CHANGED' || err.code === 'INVALID_TRANSITION')) {
        throw AppError.conflict('NOT_ALLOWED', 'This order is no longer waiting to be dropped at the workshop');
      }
      throw err;
    }
  }

  /**
   * Checks the customer's delivery code before a delivery. A wrong code counts against the order (5 lock it); counting
   * happens outside the delivery transaction so a refused delivery still records the try.
   */
  private async checkDeliveryCode(order: OrderWithRelations, code: string): Promise<void> {
    if (deliveryCodeLocked(order)) throw codeLocked();
    // Orders finished before codes existed have none; every order on its way back has one (set at booking, or backfilled).
    if (order.deliveryCode === null || order.deliveryCode === code) return;
    const { deliveryCodeAttempts: attempts } = await this.prisma.order.update({
      where: { id: order.id },
      data: { deliveryCodeAttempts: { increment: 1 } },
      select: { deliveryCodeAttempts: true },
    });
    const left = attemptsLeft(attempts);
    this.events.emit(Events.OrderUpdated, { ...orderRef(order), reason: 'details_changed' } satisfies OrderUpdatedEvent);
    throw AppError.unprocessable(
      'DELIVERY_CODE_WRONG',
      left > 0
        ? `That code is not right. Ask the customer to check the order in the IronDost app. ${left} ${left === 1 ? 'try' : 'tries'} left.`
        : 'That code is not right, and no tries are left. Call the shop: staff will finish this delivery.',
      { attemptsLeft: left },
    );
  }

  /**
   * Marks delivered with the customer's 4-digit code and at least one photo of the handover. If money is still due, the
   * driver must confirm cash was collected. Checks run code, then money due, then (inside the delivery transaction, after
   * the status checks) the photos, which are attached to the order there.
   */
  async markDelivered(
    driver: User,
    orderId: string,
    code: string,
    collectedCash: boolean,
    note?: string,
    photoKeys: readonly string[] = [],
  ): Promise<OrderWithRelations> {
    const order = await this.orderFor(driver.id, orderId);
    // The code is checked only when this partner could deliver now; otherwise the status rules refuse it below.
    if (order.status === OrderStatus.OUT_FOR_DELIVERY && order.deliveryDriverId === driver.id) {
      await this.checkDeliveryCode(order, code);
    }
    const due = order.totalPaise - order.paidPaise;
    // A shop-QR UPI payment recorded for everything due (waiting for the shop to confirm) counts as collected.
    const pendingUpi = due > 0
      ? (await this.prisma.payment.aggregate({
          where: { orderId, provider: PaymentProvider.UPI_SHOP, status: PaymentRecordStatus.CREATED },
          _sum: { amountPaise: true },
        }))._sum.amountPaise ?? 0
      : 0;
    const upiCollected = upiCoversDue(due, pendingUpi);
    if (upiCollected && collectedCash) {
      throw AppError.conflict('UPI_PENDING', 'A shop-QR payment is already recorded for this order, so no cash is collected.', { pendingUpiPaise: pendingUpi });
    }
    if (due > 0 && !collectedCash && !upiCollected) {
      throw AppError.badRequest('PAYMENT_DUE', `₹${(due / 100).toFixed(2)} is still due. Collect cash or ask the customer to pay online.`, {
        amountDuePaise: due,
      });
    }
    const keys = [...new Set(photoKeys)];
    let cashPaise = 0;
    let cashPaymentId: string | null = null;
    const delivered = await this.orders.transition(orderId, OrderStatus.DELIVERED, actorFor(driver, 'DRIVER'), {
      expectDriverId: driver.id,
      note,
      inTx: async (tx, before) => {
        // Re-checked against the row the delivery moved, in case it changed since the check above (never counted here).
        if (deliveryCodeLocked(before)) throw codeLocked();
        if (before.deliveryCode !== null && before.deliveryCode !== code) {
          throw AppError.unprocessable('DELIVERY_CODE_WRONG', 'That code is not right.', { attemptsLeft: attemptsLeft(before.deliveryCodeAttempts) });
        }
        if (keys.length === 0) throw AppError.badRequest('DELIVERY_PHOTO_REQUIRED', 'Take a photo of the handover. No photo step? Close and reopen the partner app to update it.');
        // The partner's own fresh uploads, not on any order. Claimed with orderId still null, so two deliveries cannot share one.
        const uploads = await tx.orderDeliveryPhoto.findMany({
          where: { key: { in: keys } },
          select: { key: true, uploadedById: true, orderId: true, createdAt: true },
        });
        const freshFrom = new Date(this.clock.now().getTime() - DELIVERY_PHOTO_MAX_AGE_MS);
        if (unusableDeliveryPhotos(keys, uploads, driver.id, freshFrom).length > 0) {
          throw AppError.badRequest('INVALID_PHOTO', 'Take the handover photo again: use a photo you took for this delivery.');
        }
        const claimed = await tx.orderDeliveryPhoto.updateMany({
          where: { key: { in: keys }, uploadedById: driver.id, orderId: null },
          data: { orderId },
        });
        if (claimed.count !== keys.length) {
          throw AppError.badRequest('INVALID_PHOTO', 'Take the handover photo again: use a photo you took for this delivery.');
        }
        if (collectedCash) ({ amountPaise: cashPaise, paymentId: cashPaymentId } = await this.payments.recordCashInTx(tx, orderId, driver.id));
      },
    });
    if (cashPaise > 0) {
      this.events.emit(Events.PaymentCaptured, {
        ...orderRef(delivered),
        amountPaise: cashPaise,
        provider: 'CASH',
        ...(cashPaymentId ? { paymentId: cashPaymentId } : {}),
      } satisfies PaymentCapturedEvent);
    }
    return delivered;
  }

  /**
   * A partner's day in IST: pickups they marked picked up, deliveries they marked delivered, and the cash they recorded
   * at those deliveries (to hand over at the shop). Jobs oldest first.
   */
  async summary(driverId: string, date?: string): Promise<DriverSummaryDto> {
    const day = date ?? istDate(this.clock.now());
    if (!isIsoDate(day)) throw AppError.badRequest('INVALID_DATE', 'date must be a real calendar date (YYYY-MM-DD)');
    const range = { gte: istInstant(day, 0), lt: istInstant(addDays(day, 1), 0) };
    const [events, cash] = await Promise.all([
      this.prisma.orderEvent.findMany({
        where: { actorId: driverId, toStatus: { in: [OrderStatus.PICKED_UP, OrderStatus.DELIVERED] }, createdAt: range },
        select: { orderId: true, fromStatus: true, toStatus: true, createdAt: true, order: { select: { orderNumber: true } } },
        orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
      }),
      this.prisma.payment.findMany({
        where: {
          collectedById: driverId,
          provider: PaymentProvider.CASH,
          status: PaymentRecordStatus.CAPTURED,
          capturedAt: range,
        },
        select: { orderId: true, amountPaise: true },
      }),
    ]);
    const cashByOrder = new Map<string, number>();
    for (const p of cash) cashByOrder.set(p.orderId, (cashByOrder.get(p.orderId) ?? 0) + p.amountPaise);
    const jobs: DriverSummaryJobDto[] = events
      // Only the status change itself: same-status lines are notes.
      .filter((e) => e.fromStatus !== e.toStatus)
      .map((e) => {
        const leg = e.toStatus === OrderStatus.PICKED_UP ? 'PICKUP' : 'DELIVERY';
        return {
          orderId: e.orderId,
          orderNumber: e.order.orderNumber,
          leg,
          doneAt: e.createdAt.toISOString(),
          cashCollectedPaise: leg === 'DELIVERY' ? (cashByOrder.get(e.orderId) ?? 0) : 0,
        };
      });
    return {
      date: day,
      pickupsDone: jobs.filter((j) => j.leg === 'PICKUP').length,
      deliveriesDone: jobs.filter((j) => j.leg === 'DELIVERY').length,
      cashCollectedPaise: cash.reduce((sum, p) => sum + p.amountPaise, 0),
      jobs,
    };
  }

  /**
   * The partner's pickups and deliveries booked for a day (IST, default today), in the order to visit them: by slot
   * window, then nearest next from their last known location (or the hub). Stops already done come last, area only.
   */
  async route(driverId: string, date?: string): Promise<DriverRouteDto> {
    const now = this.clock.now();
    const day = date ?? istDate(now);
    if (!isIsoDate(day)) throw AppError.badRequest('INVALID_DATE', 'date must be a real calendar date (YYYY-MM-DD)');
    const dbDay = toDbDate(day);
    const select = {
      id: true,
      orderNumber: true,
      status: true,
      pickupSlot: true,
      deliverySlot: true,
      pickupAddress: true,
      deliveryAddress: true,
      pickupLatitude: true,
      pickupLongitude: true,
      deliveryLatitude: true,
      deliveryLongitude: true,
    } as const;
    const [pickups, deliveries, profile, settings] = await Promise.all([
      this.prisma.order.findMany({
        where: { pickupDriverId: driverId, pickupDate: dbDay, status: { not: OrderStatus.CANCELLED } },
        select,
        orderBy: { orderNumber: 'asc' },
      }),
      this.prisma.order.findMany({
        where: { deliveryDriverId: driverId, deliveryDate: dbDay, status: { in: [...ACTIVE_DELIVERY, OrderStatus.DELIVERED] } },
        select,
        orderBy: { orderNumber: 'asc' },
      }),
      this.prisma.driverProfile.findUnique({ where: { userId: driverId }, select: { latitude: true, longitude: true, locationUpdatedAt: true } }),
      this.settings.get(),
    ]);

    const stop = (o: (typeof pickups)[number], kind: 'PICKUP' | 'DELIVERY'): RouteStopDto => {
      const pickup = kind === 'PICKUP';
      const address = (pickup ? o.pickupAddress : o.deliveryAddress) as unknown as OrderAddressDto;
      const done = pickup ? o.status !== OrderStatus.PICKUP_ASSIGNED : o.status === OrderStatus.DELIVERED;
      const area = [address.area, address.city].filter(Boolean).join(', ');
      const slot = pickup ? o.pickupSlot : o.deliverySlot;
      return {
        sequence: null,
        orderId: o.id,
        orderNumber: o.orderNumber,
        kind,
        slot,
        slotLabel: slotLabel(slot),
        area,
        // The customer's door only while the stop is still to do, as on the order itself.
        address: done ? area : address.formatted || area,
        latitude: done ? null : (pickup ? o.pickupLatitude : o.deliveryLatitude),
        longitude: done ? null : (pickup ? o.pickupLongitude : o.deliveryLongitude),
        status: o.status,
        done,
      };
    };
    const all = [...pickups.map((o) => stop(o, 'PICKUP')), ...deliveries.map((o) => stop(o, 'DELIVERY'))];

    const fresh =
      profile?.latitude != null &&
      profile.longitude != null &&
      profile.locationUpdatedAt !== null &&
      now.getTime() - profile.locationUpdatedAt.getTime() <= ROUTE_LOCATION_MAX_AGE_MS;
    let origin: RouteOrigin | null = null;
    let from: Point | null = null;
    if (fresh) {
      origin = 'PARTNER';
      from = { latitude: profile.latitude!, longitude: profile.longitude! };
    } else if (settings.serviceCenterLatitude !== null && settings.serviceCenterLongitude !== null) {
      origin = 'HUB';
      from = { latitude: settings.serviceCenterLatitude, longitude: settings.serviceCenterLongitude };
    }

    const todo = orderRoute(all.filter((s) => !s.done), from).map((s, i) => ({ ...s, sequence: i + 1 }));
    const done = orderRoute(all.filter((s) => s.done), null);
    return { date: day, origin, stops: [...todo, ...done] };
  }

  /** For staff: 404 unless the id is a delivery partner (active or not). */
  async requireDriver(id: string): Promise<void> {
    const driver = await this.prisma.user.findFirst({ where: { id, role: Role.DRIVER, deletedAt: null }, select: { id: true } });
    if (!driver) throw AppError.notFound('Delivery partner');
  }

  // ───────────── Admin management ─────────────

  async list(): Promise<DriverListItemDto[]> {
    const drivers = await this.prisma.user.findMany({
      where: { role: Role.DRIVER, deletedAt: null },
      include: { driver: true },
      orderBy: { name: 'asc' },
    });
    const legs = await this.prisma.order.findMany({
      where: {
        OR: [
          { status: OrderStatus.PICKUP_ASSIGNED, pickupDriverId: { not: null } },
          { status: { in: ACTIVE_DELIVERY }, deliveryDriverId: { not: null } },
        ],
      },
      select: { status: true, pickupDriverId: true, deliveryDriverId: true },
    });
    // Cash each partner holds: collected in cash and not in a handover yet (since handovers started).
    const config = await this.settings.get();
    const held = await this.prisma.payment.groupBy({
      by: ['collectedById'],
      where: {
        collectedById: { in: drivers.map((d) => d.id) },
        provider: PaymentProvider.CASH,
        status: PaymentRecordStatus.CAPTURED,
        cashHandoverId: null,
        ...(config.cashHandoverFrom ? { capturedAt: { gte: config.cashHandoverFrom } } : {}),
      },
      _sum: { amountPaise: true },
    });
    const cashHeld = new Map(held.map((h) => [h.collectedById, h._sum.amountPaise ?? 0]));
    const count = new Map<string, number>();
    for (const l of legs) {
      const id = l.status === OrderStatus.PICKUP_ASSIGNED ? l.pickupDriverId : l.deliveryDriverId;
      if (id) count.set(id, (count.get(id) ?? 0) + 1);
    }
    return drivers.map((d) => ({
      id: d.id,
      phone: d.phone ?? '', // drivers are always created with a number
      name: d.name,
      isActive: d.isActive,
      isOnline: d.driver?.isOnline ?? false,
      vehicleNumber: d.driver?.vehicleNumber ?? null,
      licenseNumber: d.driver?.licenseNumber ?? null,
      latitude: d.driver?.latitude ?? null,
      longitude: d.driver?.longitude ?? null,
      locationUpdatedAt: d.driver?.locationUpdatedAt ?? null,
      lastLoginAt: d.lastLoginAt,
      activeLegs: count.get(d.id) ?? 0,
      cashHeldPaise: cashHeld.get(d.id) ?? 0,
      overCap: overCap(cashHeld.get(d.id) ?? 0, config.cashSoftCapPaise),
    }));
  }

  /** Adds a delivery partner. They sign in to the partner app with phone OTP on this number. */
  async create(dto: CreateDriverDto): Promise<User> {
    const phone = normalizeIndianPhone(dto.phone);
    if (!phone) throw AppError.badRequest('INVALID_PHONE', 'Enter a valid 10-digit Indian mobile number');
    const existing = await this.prisma.user.findUnique({ where: { phone } });
    if (existing) throw AppError.conflict('PHONE_IN_USE', 'This number already belongs to another account');
    return this.prisma.user.create({
      data: {
        phone,
        name: dto.name.trim(),
        role: Role.DRIVER,
        driver: { create: { vehicleNumber: dto.vehicleNumber, licenseNumber: dto.licenseNumber } },
      },
    });
  }

  async update(id: string, dto: UpdateDriverDto): Promise<User> {
    const driver = await this.prisma.user.findFirst({ where: { id, role: Role.DRIVER, deletedAt: null } });
    if (!driver) throw AppError.notFound('Delivery partner');
    let phone: string | undefined;
    if (dto.phone) {
      phone = normalizeIndianPhone(dto.phone) ?? undefined;
      if (!phone) throw AppError.badRequest('INVALID_PHONE', 'Enter a valid 10-digit Indian mobile number');
    }
    return this.prisma.user.update({
      where: { id },
      data: {
        ...(phone && phone !== driver.phone ? { phone, firebaseUid: null } : {}),
        name: dto.name?.trim(),
        isActive: dto.isActive,
        driver: {
          upsert: {
            create: { vehicleNumber: dto.vehicleNumber, licenseNumber: dto.licenseNumber },
            update: {
              vehicleNumber: dto.vehicleNumber,
              licenseNumber: dto.licenseNumber,
              ...(dto.isActive === false ? { isOnline: false } : {}),
            },
          },
        },
      },
    });
  }
}
