import { createHash } from 'node:crypto';
import { Inject, Injectable, Logger, OnModuleInit, Optional } from '@nestjs/common';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { formatAddress } from '../addresses/address.dto.js';
import { AddressesService } from '../addresses/addresses.service.js';
import { DuesService } from '../dues/dues.service.js';
import { duePaise, isInDues } from '../dues/dues-rules.js';
import { JobScheduler } from '../jobs/job-scheduler.js';
import { Clock } from '../common/clock.js';
import { AppError } from '../common/errors.js';
import { pageArgs, type Page } from '../common/pagination.js';
import { rupees } from '../common/money.js';
import { customerPhone } from '../common/phone.js';
import { addDays, istDate, istInstant, slotEnd, SLOT_ORDER, toDbDate } from '../common/time.js';
import { APP_ENV } from '../config/config.module.js';
import type { Env } from '../config/env.js';
import {
  Events,
  type OrderCreatedEvent,
  type OrderRef,
  type OrderRescheduledEvent,
  type OrderStatusChangedEvent,
  type OrderUpdatedEvent,
  type OrderWindows,
  type IntakeRecordedEvent,
} from '../events.js';
import { Prisma, type Address, type BusinessSettings, type Order, type User } from '../generated/prisma/client.js';
import { OfferStatus, OrderSource, OrderStatus, PaymentMethod, PromotionKind, ReferralStatus, Role, type TimeSlot } from '../generated/prisma/enums.js';
import { ReferralsService, type ReferralCheck, type ReferralMatch } from '../referrals/referrals.service.js';
import type { ReferralError } from '../referrals/referral-codes.js';
import { PrismaService, type Tx } from '../prisma/prisma.service.js';
import { reservePickupWindow } from '../scheduling/pickup-capacity.js';
import { checkDelivery, checkPickup, deliveryOptions, SCHEDULE_ERROR_MESSAGES, type SlotOption } from '../scheduling/schedule-rules.js';
import { categoriesForItems, orderTurnaround, turnaroundForItems, type BasketCategory } from '../scheduling/turnaround.js';
import { checkServiceArea } from '../settings/service-area.js';
import { staffAreaOverrideReason } from './staff-area.js';
import { SettingsService } from '../settings/settings.service.js';
import type { DeliverWithDuesDto } from '../dues/dues.dto.js';
import type { AdminOrdersQuery, OrderLineInput, OrderScope, OrderWithRelations, PlaceOrderDto, QuoteDto, RecordIntakeDto, RescheduleOrderDto } from './order.dto.js';
import { INTAKE_STATUSES } from './intake.js';
import { attemptsLeft, newDeliveryCode } from './delivery-code.js';
import { DELIVERY_PHOTO_MAX_AGE_MS, unusableDeliveryPhotos } from './delivery-photos.js';
import { careNoteOf, carePhotoKey, CARE_PHOTOS_PER_ORDER } from './care-note.js';
import { canTransition, FINAL_STATUSES, ITEMS_EDITABLE, type ActorKind } from './order-state.js';
import { keptTravelPaise, refundDueOrderIds } from './refund-due.js';
import { computeQuote, orderTravelRule, paymentStatusFor, type PricingLine, type PricingPromotion, type Quote } from './pricing.js';
import { adjustmentExpressFeePaise, EXPRESS_NOT_AVAILABLE_MESSAGE, expressAvailable, expressRuleOf } from './express.js';
import {
  deliveryChanged,
  pickupChanged,
  RESCHEDULE_ERROR_MESSAGES,
  rescheduleError,
  rescheduleNote,
  rescheduleRequestHash,
  windowsOf,
  type RescheduleError,
} from './reschedule.js';

export const ORDER_INCLUDE = {
  items: true,
  customer: true,
  pickupDriver: true,
  deliveryDriver: true,
  adjustments: { orderBy: { createdAt: 'desc' } },
  payments: { where: { status: 'CAPTURED' }, orderBy: { createdAt: 'asc' } },
  refunds: { orderBy: { createdAt: 'asc' }, include: { createdBy: { select: { id: true, name: true } } } },
  carePhotos: { orderBy: [{ createdAt: 'asc' }, { id: 'asc' }] },
  rating: true,
  intakePhotos: { orderBy: [{ createdAt: 'asc' }, { id: 'asc' }] },
  intakeBy: { select: { id: true, name: true } },
  deliveryPhotos: {
    select: { key: true, createdAt: true, uploadedBy: { select: { id: true, name: true } } },
    orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
  },
} as const satisfies Prisma.OrderInclude;

/** A person on a list row: what PersonRefDto shows (name and phone), not the whole user row. */
const PERSON_SELECT = { select: { id: true, name: true, phone: true, contactPhone: true } } as const;

/**
 * For lists (customer, admin and partner): the fields a list row shows, read cheaply. Only the newest price request (a
 * pending one is always the newest, as a new request waits for the decision), people as name and phone, and photos as their
 * keys. No refunds, payments or who recorded the intake: those optional fields are left out of admin and partner list rows,
 * which never read them (partners are never shown money records). Open the order for everything.
 */
export const ORDER_LIST_INCLUDE = {
  items: true,
  customer: PERSON_SELECT,
  pickupDriver: PERSON_SELECT,
  deliveryDriver: PERSON_SELECT,
  adjustments: { orderBy: { createdAt: 'desc' }, take: 1 },
  carePhotos: { select: { key: true }, orderBy: [{ createdAt: 'asc' }, { id: 'asc' }] },
  rating: true,
  intakePhotos: { select: { key: true }, orderBy: [{ createdAt: 'asc' }, { id: 'asc' }] },
} as const satisfies Prisma.OrderInclude;

/**
 * The customer's own list: their order cards say how an order was paid and whether a refund went through, so captured
 * payments and refunds (without the staff who made them) come too.
 */
export const CUSTOMER_ORDER_LIST_INCLUDE = {
  ...ORDER_LIST_INCLUDE,
  payments: ORDER_INCLUDE.payments,
  refunds: { orderBy: { createdAt: 'asc' } },
} as const satisfies Prisma.OrderInclude;

/** The most orders one list page returns, whatever page size is asked for. */
export const ORDER_PAGE_MAX = 50;

export interface TransitionActor {
  id: string | null;
  role: Role | null;
  kind: ActorKind;
}

export const SYSTEM_ACTOR: TransitionActor = { id: null, role: null, kind: 'SYSTEM' };

/** Added to the history line of a cancellation that keeps the travel charge. */
export const TRAVEL_KEPT_NOTE = 'Travel charge kept: our team had already travelled';

export function actorFor(user: User, kind: ActorKind): TransitionActor {
  return { id: user.id, role: user.role, kind };
}

export interface TransitionOptions {
  note?: string;
  cancelReason?: string;
  /** Required when moving to PICKUP_ASSIGNED / DELIVERY_ASSIGNED. */
  driverId?: string;
  /** For driver actions: the order's current leg must belong to this driver. */
  expectDriverId?: string;
  /** Extra writes that must commit atomically with the status change. */
  inTx?: (tx: Tx, before: Order) => Promise<void>;
  /** With CANCELLED, by staff: the partner had already travelled, so the travel charge is kept rather than refunded. */
  keepTravelCharge?: boolean;
  /** With DELIVERED, by staff: why the order was delivered without the customer's delivery code. */
  deliveredWithoutCodeReason?: string;
}

/** What only staff can add to a phone order: a typed reason to go past the service area, or into a full pickup window. */
export interface PlaceOverrides {
  outsideAreaReason?: string;
  capacityOverrideReason?: string;
  /** Staff book for a customer who still owes money on a delivered order (the dues block is not applied). */
  ignoreDues?: boolean;
}

/** The customer's oldest unpaid delivered order. */
export interface DuesInfo {
  orderId: string;
  orderNumber: string;
  duePaise: number;
}

export interface RescheduleResult {
  order: OrderWithRelations;
  /** A retry of a request that already went through: nothing changed and nothing was counted. */
  replayed: boolean;
  previous: OrderWindows;
  next: OrderWindows;
}

const CARE_PHOTO_REFUSED = 'Use only photos uploaded from your own account that are not on an order yet.';

type PromoError = 'PROMO_NOT_FOUND' | 'PROMO_EXPIRED' | 'PROMO_LIMIT_REACHED' | 'PROMO_MIN_ORDER';

const ASSIGNED_TO_DRIVER: Partial<Record<OrderStatus, 'pickupDriverId' | 'deliveryDriverId'>> = {
  [OrderStatus.PICKUP_ASSIGNED]: 'pickupDriverId',
  // The pickup partner still holds the bag until they drop it at the workshop.
  [OrderStatus.PICKED_UP]: 'pickupDriverId',
  [OrderStatus.DELIVERY_ASSIGNED]: 'deliveryDriverId',
  [OrderStatus.OUT_FOR_DELIVERY]: 'deliveryDriverId',
};

/** How long an online order may wait for its payment before it is dropped (UPI apps can take a few minutes). */
export const UNPAID_HOLD_MS = 45 * 60_000;
const UNPAID_SWEEP_QUEUE = 'orders-unpaid-sweep';

export function orderRef(o: Order): OrderRef {
  return {
    orderId: o.id,
    orderNumber: o.orderNumber,
    customerId: o.customerId,
    pickupDriverId: o.pickupDriverId,
    deliveryDriverId: o.deliveryDriverId,
  };
}

@Injectable()
export class OrdersService implements OnModuleInit {
  private readonly logger = new Logger(OrdersService.name);
  constructor(
    private readonly prisma: PrismaService,
    private readonly settings: SettingsService,
    private readonly addresses: AddressesService,
    private readonly events: EventEmitter2,
    private readonly clock: Clock,
    @Inject(APP_ENV) private readonly env: Env,
    @Optional() private readonly jobs?: JobScheduler,
    @Optional() private readonly referrals?: ReferralsService,
    @Optional() private readonly dues?: DuesService,
  ) {}

  onModuleInit(): void {
    if (!this.jobs) return;
    this.jobs.register<{ adjustmentId: string }>('adjustments-expire', (data) => this.expireAdjustment(data.adjustmentId));
    this.jobs.whenReady('adjustments-expire recovery', () => this.requeueAdjustmentExpiry());
    this.jobs.register(UNPAID_SWEEP_QUEUE, () => this.dropStaleUnpaid().then(() => undefined), { cron: '*/10 * * * *', pollSeconds: 300 });
  }

  /** Boot recovery: every price request still waiting for the customer gets its expiry job (same id, so never twice). */
  async requeueAdjustmentExpiry(): Promise<void> {
    if (!this.jobs) return;
    const pending = await this.prisma.orderAdjustment.findMany({ where: { status: 'PENDING_CUSTOMER' }, select: { id: true, expiresAt: true } });
    for (const request of pending) await this.jobs.schedule('adjustments-expire', { adjustmentId: request.id }, { startAfter: request.expiresAt, jobId: request.id });
  }

  // ───────────── Pricing ─────────────

  async quote(customerId: string, items: OrderLineInput[], promoCode?: string, referralCode?: string, express = false): Promise<QuoteDto> {
    const customer = await this.activeCustomer(customerId);
    const referral = await this.checkReferral(customer, referralCode);
    const { quote, promoError, referralApplied, expressAvailable } = await this.buildQuote(customerId, items, promoCode, undefined, referral.match?.promotion, { express });
    return {
      lines: quote.lines,
      subtotalPaise: quote.subtotalPaise,
      discountPaise: quote.discountPaise,
      deliveryFeePaise: quote.deliveryFeePaise,
      expressFeePaise: quote.expressFeePaise,
      expressAvailable,
      freeTravelShortfallPaise: quote.freeTravelShortfallPaise,
      totalPaise: quote.totalPaise,
      promoCode: quote.appliedPromotion?.code ?? null,
      promoError,
      promoShortfallPaise: quote.promoShortfallPaise,
      minOrderShortfallPaise: quote.minOrderShortfallPaise,
      canPlaceOrder: quote.minOrderShortfallPaise === null && (!promoCode || promoError === null),
      referralApplied,
      referralError: referral.error,
    };
  }

  /** A friend's referral code, checked for this customer. No code (or referrals not wired, in unit tests) = nothing to apply. */
  private async checkReferral(customer: User, referralCode?: string): Promise<ReferralCheck> {
    if (!referralCode || !this.referrals) return { match: null, error: null };
    return this.referrals.check(customer, referralCode);
  }

  private async pricingLines(items: OrderLineInput[]): Promise<PricingLine[]> {
    // Merge repeated items so each catalogue item appears once.
    const qty = new Map<string, number>();
    for (const i of items) qty.set(i.catalogItemId, (qty.get(i.catalogItemId) ?? 0) + i.quantity);

    const rows = await this.prisma.catalogItem.findMany({
      where: { id: { in: [...qty.keys()] }, isActive: true, category: { isActive: true } },
    });
    const missing = [...qty.keys()].filter((id) => !rows.some((r) => r.id === id));
    if (missing.length) {
      throw AppError.badRequest('ITEM_UNAVAILABLE', 'Some items are no longer available', {
        catalogItemIds: missing,
      });
    }
    return rows.map((r) => ({
      catalogItemId: r.id,
      name: r.name,
      unit: r.unit,
      unitPricePaise: r.offerPricePaise ?? r.pricePaise,
      quantity: qty.get(r.id)!,
    }));
  }

  private async buildQuote(
    customerId: string,
    items: OrderLineInput[],
    promoCode?: string,
    /** The settings the caller already read, so a booking's quote and its frozen travel rule come from the same read. */
    known?: BusinessSettings,
    /** The friend's first-order discount from a usable referral code. A typed promo code replaces it (one discount per order). */
    referralPromotion?: PricingPromotion | null,
    /** Price the basket as Express (refused with EXPRESS_NOT_AVAILABLE when it cannot be), and the basket's categories if already read. */
    opts: { express?: boolean; categories?: BasketCategory[] } = {},
  ): Promise<{ quote: Quote; promoError: PromoError | null; referralApplied: boolean; expressAvailable: boolean }> {
    const [lines, settings] = await Promise.all([this.pricingLines(items), known ?? this.settings.get()]);
    // Whether this basket could be Express is only worth a lookup while Express is switched on.
    const categories = opts.categories ?? (settings.expressEnabled ? await categoriesForItems(this.prisma, items.map((i) => i.catalogItemId)) : []);
    const canExpress = expressAvailable(settings, categories);
    if (opts.express && !canExpress) throw AppError.badRequest('EXPRESS_NOT_AVAILABLE', EXPRESS_NOT_AVAILABLE_MESSAGE);

    let promotion: PricingPromotion | null = null;
    let promoError: PromoError | null = null;
    if (promoCode) {
      const now = this.clock.now();
      const p = await this.prisma.promotion.findUnique({ where: { code: promoCode } });
      // The system referral discount cannot be typed, and a referrer's personal reward code works only for its owner.
      if (!p || p.kind === PromotionKind.REFERRAL_FRIEND || (p.ownerId !== null && p.ownerId !== customerId)) promoError = 'PROMO_NOT_FOUND';
      else if (!p.isActive || now < p.validFrom || now >= p.validTo) promoError = 'PROMO_EXPIRED';
      else if (p.perCustomerLimit != null) {
        const used = await this.prisma.order.count({
          where: { customerId, promotionId: p.id, status: { not: OrderStatus.CANCELLED } },
        });
        if (used >= p.perCustomerLimit) promoError = 'PROMO_LIMIT_REACHED';
      }
      if (p && !promoError && p.maxRedemptions != null) {
        // A capped offer ("first 200 homes") that has run out reads to the customer like one that has ended.
        const usedByAll = await this.prisma.order.count({ where: { promotionId: p.id, status: { not: OrderStatus.CANCELLED } } });
        if (usedByAll >= p.maxRedemptions) promoError = 'PROMO_EXPIRED';
      }
      if (p && !promoError) promotion = p;
    }

    const useReferral = !promoCode && referralPromotion ? referralPromotion : null;
    const quote = computeQuote(lines, settings, promotion ?? useReferral, opts.express ? expressRuleOf(settings) : null);
    if (promotion && !quote.appliedPromotion) promoError = 'PROMO_MIN_ORDER';
    const referralApplied = useReferral !== null && quote.appliedPromotion?.id === useReferral.id;
    return { quote, promoError, referralApplied, expressAvailable: canExpress };
  }

  /**
   * Pay after delivery: a customer who still owes money on a delivered order cannot book another until it is paid (or
   * staff waive it). 409 DUES_OUTSTANDING with the oldest such order. Returns it when it exists and `allow` is set (staff).
   */
  async assertNoDues(customerId: string, allow = false): Promise<DuesInfo | null> {
    const oldest = (await this.dues?.oldestInDues(customerId)) ?? null;
    if (!oldest) return null;
    if (allow) return oldest;
    throw AppError.conflict(
      'DUES_OUTSTANDING',
      `Please pay ${rupees(oldest.duePaise)} for order ${oldest.orderNumber} before booking a new pickup.`,
      { ...oldest },
    );
  }

  private async activeCustomer(customerId: string): Promise<User> {
    const customer = await this.prisma.user.findUnique({ where: { id: customerId } });
    if (!customer || customer.role !== Role.CUSTOMER || customer.deletedAt) throw AppError.notFound('Customer');
    if (!customer.isActive) throw AppError.forbidden('CUSTOMER_INACTIVE', 'This customer account is deactivated');
    return customer;
  }

  // ───────────── Placing orders ─────────────

  /**
   * Places an order. With an idempotency key, a retry of the same request returns the order the
   * first attempt created (`replayed: true`) instead of placing a second one.
   */
  async place(
    customerId: string,
    dto: PlaceOrderDto,
    source: OrderSource,
    createdBy: User,
    idempotencyKey?: string,
    overrides: PlaceOverrides = {},
  ): Promise<{ order: OrderWithRelations; replayed: boolean; ignoredDues?: DuesInfo }> {
    const idempotency = idempotencyKey ? { key: idempotencyKey, hash: placeRequestHash(dto) } : null;
    if (idempotency) {
      const prior = await this.priorAttempt(customerId, idempotency);
      if (prior) return { order: prior, replayed: true };
    }

    const customer = await this.activeCustomer(customerId);
    // A customer who signed in with Google has no number until they add one; the pickup partner needs it.
    if (!customerPhone(customer)) {
      throw AppError.badRequest('PHONE_REQUIRED', 'Add your mobile number to place an order');
    }
    // Pay after delivery: unpaid delivered orders block a new booking. Staff booking by phone must say they know (ignoreDues).
    const ignoredDues = (await this.assertNoDues(customerId, source === OrderSource.ADMIN && overrides.ignoreDues === true)) ?? undefined;
    const careNote = careNoteOf(dto);
    const carePhotoIds = await this.ownCarePhotos(customerId, source, dto.carePhotoUrls ?? []);

    const settings = await this.settings.get();
    const express = dto.express === true;
    const categories = await categoriesForItems(this.prisma, dto.items.map((i) => i.catalogItemId));
    // Express only when it is switched on and every service in the basket allows it (never dry cleaning or home items).
    if (express && !expressAvailable(settings, categories)) throw AppError.badRequest('EXPRESS_NOT_AVAILABLE', EXPRESS_NOT_AVAILABLE_MESSAGE);
    // Delivery follows the slowest service in the basket (ironing 24 h, laundry 48 h, dry cleaning 96 h, as staff set them),
    // or the Express hours on an Express order.
    const turnaroundHours = express ? settings.expressTurnaroundHours : orderTurnaround(categories, settings.minTurnaroundHours);
    const scheduleError =
      checkPickup(dto.pickupDate, dto.pickupSlot, this.clock.now(), settings) ??
      checkDelivery(dto.pickupDate, dto.pickupSlot, dto.deliveryDate, dto.deliverySlot, settings, turnaroundHours);
    if (scheduleError) throw AppError.badRequest(scheduleError, SCHEDULE_ERROR_MESSAGES[scheduleError]);

    const pickup = await this.addresses.get(customerId, dto.pickupAddressId);
    const delivery = dto.deliveryAddressId ? await this.addresses.get(customerId, dto.deliveryAddressId) : pickup;
    // A customer's address must be inside the area. Staff placing a phone order need a map pin or a served PIN code, and may
    // serve an address outside the area only with a typed reason, which stays on the order.
    let areaOverrideReason: string | null = null;
    if (source === OrderSource.CUSTOMER_APP) {
      for (const address of new Set([pickup, delivery])) {
        const area = checkServiceArea(address, settings);
        if (!area.serviceable) {
          throw AppError.badRequest('ADDRESS_NOT_SERVICEABLE', 'We do not serve this address yet', {
            addressId: address.id,
            reason: area.reason,
          });
        }
      }
    } else {
      areaOverrideReason = staffAreaOverrideReason([pickup, delivery], settings, overrides.outsideAreaReason);
    }
    // Only staff can book into a full window, and only with a reason.
    const capacityOverrideReason = source === OrderSource.ADMIN ? overrides.capacityOverrideReason?.trim() || null : null;

    // A usable friend's code gives the first-order discount (unless a typed promo code replaces it) and is recorded either way.
    // An unusable one is simply dropped: it never blocks the order.
    const referral = await this.checkReferral(customer, dto.referralCode);
    const { quote, promoError } = await this.buildQuote(customerId, dto.items, dto.promoCode, settings, referral.match?.promotion, { express, categories });
    if (dto.promoCode && promoError) {
      throw AppError.badRequest('PROMO_INVALID', 'This promo code cannot be applied', { promoError });
    }
    if (quote.minOrderShortfallPaise !== null) {
      throw AppError.badRequest('BELOW_MIN_ORDER', 'Order total is below the minimum', {
        minOrderPaise: settings.minOrderPaise,
        shortfallPaise: quote.minOrderShortfallPaise,
      });
    }

    // An app order paid online is placed only once the payment is captured (or the customer switches to pay after delivery):
    // until then it is hidden from staff and lists, and nobody is told about it. See `placeAwaitingOrder`.
    const awaitingPayment =
      source === OrderSource.CUSTOMER_APP && dto.holdUntilPaid === true && dto.paymentMethod === PaymentMethod.ONLINE && quote.totalPaise > 0;

    // The transaction holds the pickup window's lock, so it does only what must be atomic with taking the place: the count,
    // the referral re-check, the order row and its photos. The full order (with its relations) is read after the commit.
    const create = () => this.prisma.$transaction(async (tx): Promise<string> => {
      // The place in the pickup window is taken first, under the window's lock, so two bookings cannot share the last one
      // (and a refused booking does not use up an order number).
      const place = await reservePickupWindow(tx, dto.pickupDate, dto.pickupSlot, settings.pickupCapacityPerSlot, {
        allowFull: capacityOverrideReason !== null,
      });
      // The referral is checked again inside the transaction, before this order exists: another first order (or another
      // account on the same number) may have used a code since the quote. When the discount depended on it, the order is
      // refused (rolled back) so the customer sees the new total; recordInTx's unique rows settle two exact races.
      const referralDiscounted = referral.match !== null && quote.appliedPromotion?.id === referral.match.promotion.id;
      let stillReferred: ReferralMatch | null = null;
      let stillError: ReferralError | null = null;
      if (referral.match && this.referrals) {
        const again = await this.referrals.check(customer, referral.match.code, tx);
        stillReferred = again.match;
        stillError = again.error;
        if (!stillReferred && referralDiscounted) throw referralChanged(stillError);
      }
      const [{ nextval }] = await tx.$queryRaw<{ nextval: bigint }[]>`SELECT nextval('order_number_seq')`;
      const orderNumber = `${this.env.ORDER_NUMBER_PREFIX}${String(nextval).padStart(6, '0')}`;
      const created = await tx.order.create({
        data: {
          orderNumber,
          customerId,
          source,
          createdById: createdBy.id,
          status: OrderStatus.PENDING,
          pickupDate: toDbDate(dto.pickupDate),
          pickupSlot: dto.pickupSlot,
          deliveryDate: toDbDate(dto.deliveryDate),
          deliverySlot: dto.deliverySlot,
          pickupAddressId: pickup.id,
          deliveryAddressId: delivery.id,
          pickupAddress: addressSnapshot(pickup, customer),
          deliveryAddress: addressSnapshot(delivery, customer),
          pickupLatitude: pickup.latitude,
          pickupLongitude: pickup.longitude,
          deliveryLatitude: delivery.latitude,
          deliveryLongitude: delivery.longitude,
          instructions: dto.instructions?.trim() || null,
          careNote,
          turnaroundHours,
          referralCode: referral.match?.code ?? null,
          subtotalPaise: quote.subtotalPaise,
          discountPaise: quote.discountPaise,
          deliveryFeePaise: quote.deliveryFeePaise,
          isExpress: express,
          expressFeePaise: quote.expressFeePaise,
          // The rule this order was booked under: later settings changes never alter it, and item edits re-check against it.
          travelChargePaiseRule: settings.deliveryFeePaise,
          travelFreeFromPaiseRule: settings.freeDeliveryAbovePaise,
          totalPaise: quote.totalPaise,
          paymentStatus: paymentStatusFor(quote.totalPaise, 0),
          promotionId: quote.appliedPromotion?.id ?? null,
          promoCode: quote.appliedPromotion?.code ?? null,
          paymentMethod: dto.paymentMethod,
          deliveryCode: newDeliveryCode(),
          areaOverrideReason,
          capacityOverrideReason: place.overrode ? capacityOverrideReason : null,
          idempotencyKey: idempotency?.key ?? null,
          idempotencyHash: idempotency?.hash ?? null,
          awaitingPayment,
          items: {
            create: quote.lines.map((l) => ({
              catalogItemId: l.catalogItemId,
              name: l.name,
              unit: l.unit,
              unitPricePaise: l.unitPricePaise,
              quantity: l.quantity,
              lineTotalPaise: l.lineTotalPaise,
            })),
          },
          events: {
            create: {
              toStatus: OrderStatus.PENDING,
              actorId: createdBy.id,
              actorRole: createdBy.role,
              note: source === OrderSource.ADMIN ? 'Placed by admin' : null,
            },
          },
        },
        select: { id: true },
      });
      if (referral.match && this.referrals) {
        const recorded = stillReferred !== null && (await this.referrals.recordInTx(tx, customerId, created.id, stillReferred));
        if (!recorded && referralDiscounted) throw referralChanged(stillError);
        if (!recorded) {
          // Only the attribution is lost (a typed promo code paid for this order); the order stands without it.
          await tx.order.update({ where: { id: created.id }, data: { referralCode: null } });
        }
      }
      if (!carePhotoIds.length) return created.id;
      // Each photo goes to one order: the guard fails when another order of this customer took it after it was checked above.
      const { count } = await tx.orderCarePhoto.updateMany({
        where: { id: { in: carePhotoIds }, userId: customerId, orderId: null },
        data: { orderId: created.id },
      });
      if (count !== carePhotoIds.length) throw AppError.badRequest('INVALID_PHOTO', CARE_PHOTO_REFUSED);
      return created.id;
    });

    let orderId: string;
    try {
      orderId = await create();
    } catch (err) {
      // Two attempts with the same key raced; the other one created the order. (When it took the last place in the window,
      // this one finds the window full, but it is a retry, not a second booking.)
      const raced =
        (err instanceof Prisma.PrismaClientKnownRequestError && err.code === 'P2002') || (err instanceof AppError && err.code === 'SLOT_FULL');
      if (idempotency && raced) {
        const prior = await this.priorAttempt(customerId, idempotency);
        if (prior) return { order: prior, replayed: true };
      }
      throw err;
    }

    const order = await this.prisma.order.findUniqueOrThrow({ where: { id: orderId }, include: ORDER_INCLUDE });
    if (!order.awaitingPayment) this.events.emit(Events.OrderCreated, { ...orderRef(order), status: order.status } satisfies OrderCreatedEvent);
    return { order, replayed: false, ...(ignoredDues ? { ignoredDues } : {}) };
  }

  private async priorAttempt(customerId: string, idem: { key: string; hash: string }): Promise<OrderWithRelations | null> {
    const prior = await this.prisma.order.findUnique({
      where: { customerId_idempotencyKey: { customerId, idempotencyKey: idem.key } },
      include: ORDER_INCLUDE,
    });
    if (prior && prior.idempotencyHash !== idem.hash) {
      throw AppError.conflict('IDEMPOTENCY_KEY_REUSED', 'This Idempotency-Key was already used for a different order');
    }
    return prior;
  }

  /**
   * The ids of the customer's own care photos behind these URLs, each used once and not yet on an order. Staff placing a
   * phone order cannot add photos, so they cannot arrive with one.
   */
  private async ownCarePhotos(customerId: string, source: OrderSource, urls: string[]): Promise<string[]> {
    if (!urls.length) return [];
    if (source !== OrderSource.CUSTOMER_APP) throw AppError.badRequest('INVALID_PHOTO', 'Photos can only be added from the customer app');
    if (urls.length > CARE_PHOTOS_PER_ORDER) {
      throw AppError.badRequest('TOO_MANY_PHOTOS', `Add up to ${CARE_PHOTOS_PER_ORDER} photos`);
    }
    if (new Set(urls).size !== urls.length) throw AppError.badRequest('INVALID_PHOTO', 'Use each photo once.');
    const keys: string[] = [];
    for (const url of urls) {
      const key = carePhotoKey(customerId, url);
      if (!key) throw AppError.badRequest('INVALID_PHOTO', CARE_PHOTO_REFUSED);
      keys.push(key);
    }
    const rows = await this.prisma.orderCarePhoto.findMany({ where: { userId: customerId, key: { in: keys }, orderId: null } });
    // The URLs are distinct, so the keys are too: every one must be a photo of this customer that is still free.
    if (rows.length !== keys.length) throw AppError.badRequest('INVALID_PHOTO', CARE_PHOTO_REFUSED);
    return keys.map((key) => rows.find((row) => row.key === key)!.id);
  }

  // ───────────── Reading ─────────────

  async listForCustomer(customerId: string, page: number, requestedPageSize: number, scope?: OrderScope): Promise<Page<OrderWithRelations>> {
    const pageSize = Math.min(requestedPageSize, ORDER_PAGE_MAX);
    const where: Prisma.OrderWhereInput = {
      customerId,
      awaitingPayment: false,
      ...(scope === 'active' && { status: { notIn: [...FINAL_STATUSES] } }),
      ...(scope === 'past' && { status: { in: [...FINAL_STATUSES] } }),
    };
    const [items, total] = await Promise.all([
      this.prisma.order.findMany({
        where,
        include: CUSTOMER_ORDER_LIST_INCLUDE,
        orderBy: { createdAt: 'desc' },
        ...pageArgs({ page, pageSize }),
      }),
      this.prisma.order.count({ where }),
    ]);
    return { items, page, pageSize, total };
  }

  async getForCustomer(customerId: string, id: string): Promise<OrderWithRelations> {
    const order = await this.prisma.order.findFirst({
      where: { id, customerId },
      include: { ...ORDER_INCLUDE, events: { orderBy: { createdAt: 'asc' } } },
    });
    if (!order) throw AppError.notFound('Order');
    if (order.adjustments.some((a) => a.status === 'PENDING_CUSTOMER' && a.expiresAt <= this.clock.now())) {
      return this.getById(id);
    }
    return order;
  }

  /**
   * Switches an online order that has not been paid to cash on delivery: what a customer does after a
   * failed or abandoned online payment. The partner then collects the amount at delivery.
   */
  async switchToCashOnDelivery(customer: User, orderId: string): Promise<OrderWithRelations> {
    const order = await this.getForCustomer(customer.id, orderId);
    if (order.paymentMethod === PaymentMethod.COD) return order;
    if (order.status === OrderStatus.CANCELLED) throw AppError.conflict('ORDER_CANCELLED', 'This order was cancelled');
    if (order.status === OrderStatus.DELIVERED) {
      throw AppError.conflict('ORDER_DELIVERED', 'This order was already delivered. Pay the amount due online instead.');
    }
    if (order.paidPaise > 0) throw AppError.conflict('ALREADY_PAID', 'Part of this order is already paid online');

    await this.prisma.$transaction(async (tx) => {
      const res = await tx.order.updateMany({
        where: { id: orderId, paymentMethod: PaymentMethod.ONLINE, paidPaise: 0, status: order.status },
        // Choosing to pay after delivery places an order that was waiting for its online payment.
        data: { paymentMethod: PaymentMethod.COD, awaitingPayment: false },
      });
      if (res.count === 0) throw AppError.conflict('ORDER_CHANGED', 'The order was just updated. Refresh and try again.');
      await tx.orderEvent.create({
        data: {
          orderId,
          fromStatus: order.status,
          toStatus: order.status,
          actorId: customer.id,
          actorRole: customer.role,
          note: 'Customer chose to pay cash on delivery',
        },
      });
    });
    const placed = await this.getForCustomer(customer.id, orderId);
    if (order.awaitingPayment) this.events.emit(Events.OrderCreated, { ...orderRef(placed), status: placed.status } satisfies OrderCreatedEvent);
    return placed;
  }

  /**
   * The customer left the payment of an order that was never placed (they went back to the basket): it is dropped quietly.
   * It frees its pickup place, its photos and any first-order referral, nobody is told, and it never shows in a list.
   * An order that is placed (or has money on it) is not touched: 409 ORDER_PLACED.
   */
  async abandonUnpaid(customer: User, orderId: string): Promise<void> {
    const order = await this.getForCustomer(customer.id, orderId);
    if (order.status === OrderStatus.CANCELLED && order.awaitingPayment) return;
    if (!order.awaitingPayment) throw AppError.conflict('ORDER_PLACED', 'This order is already placed');
    const dropped = await this.dropUnpaid(orderId, customer.id, customer.role, 'Payment not completed');
    if (!dropped) throw AppError.conflict('ORDER_PLACED', 'This order is already placed');
  }

  /** Drops orders left waiting for their online payment for longer than UNPAID_HOLD_MS (the app was closed, say). */
  async dropStaleUnpaid(): Promise<number> {
    const stale = await this.prisma.order.findMany({
      where: { awaitingPayment: true, status: OrderStatus.PENDING, paidPaise: 0, createdAt: { lt: new Date(this.clock.now().getTime() - UNPAID_HOLD_MS) } },
      select: { id: true },
      take: 200,
    });
    let dropped = 0;
    for (const { id } of stale) {
      if (await this.dropUnpaid(id, null, null, 'Payment not completed in time')) dropped++;
    }
    if (dropped) this.logger.log(`Dropped ${dropped} order(s) left unpaid`);
    return dropped;
  }

  /** True when this call dropped the order; false when it was placed or paid meanwhile. Emits no event on purpose. */
  private async dropUnpaid(orderId: string, actorId: string | null, actorRole: Role | null, note: string): Promise<boolean> {
    const now = this.clock.now();
    return this.prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM orders WHERE id = ${orderId}::uuid FOR UPDATE`;
      const res = await tx.order.updateMany({
        where: { id: orderId, awaitingPayment: true, status: OrderStatus.PENDING, paidPaise: 0 },
        data: { status: OrderStatus.CANCELLED, cancelledAt: now, cancelReason: note },
      });
      if (res.count === 0) return false;
      await tx.referral.deleteMany({ where: { firstOrderId: orderId, status: ReferralStatus.PENDING } });
      // The photos go back to the customer, so the same care note can go on the order they place next.
      await tx.orderCarePhoto.updateMany({ where: { orderId }, data: { orderId: null } });
      await tx.orderEvent.create({
        data: { orderId, fromStatus: OrderStatus.PENDING, toStatus: OrderStatus.CANCELLED, actorId, actorRole, note },
      });
      return true;
    });
  }

  // ───────────── Rescheduling ─────────────

  /**
   * The customer moves the pickup and/or delivery time of an order that has not been picked up, at most
   * MAX_RESCHEDULES times. Prices do not change. When the pickup moves and a partner had accepted it, the partner is
   * released and the order goes back to PENDING so dispatch offers the new window; offers still open for the old
   * window are cancelled. The new dates, the count, the history line and the release commit together, and dispatch
   * hears about it only after the commit, so it always reads the new dates. A retry with the same Idempotency-Key
   * and the same times returns the order as it is now (`replayed: true`) and counts nothing.
   */
  async reschedule(customer: User, orderId: string, dto: RescheduleOrderDto, idempotencyKey?: string): Promise<RescheduleResult> {
    const next: OrderWindows = {
      pickupDate: dto.pickupDate,
      pickupSlot: dto.pickupSlot,
      deliveryDate: dto.deliveryDate,
      deliverySlot: dto.deliverySlot,
    };
    const hash = rescheduleRequestHash(orderId, next);
    const settings = await this.settings.get();
    const now = this.clock.now();

    const done = await this.prisma.$transaction(async (tx) => {
      // Lock the customer's own order: a partner accepting or a pickup being recorded at this moment waits for this
      // move to commit, then re-checks the status it expected.
      await tx.$queryRaw`SELECT id FROM orders WHERE id = ${orderId}::uuid AND customer_id = ${customer.id}::uuid FOR UPDATE`;
      const order = await tx.order.findFirst({
        where: { id: orderId, customerId: customer.id },
        include: { ...ORDER_INCLUDE, events: { orderBy: { createdAt: 'asc' } } },
      });
      if (!order) throw AppError.notFound('Order');

      const previous = windowsOf(order);
      if (idempotencyKey && order.rescheduleKey === idempotencyKey) {
        if (order.rescheduleHash !== hash) {
          throw AppError.conflict('IDEMPOTENCY_KEY_REUSED', 'This Idempotency-Key was already used for a different change');
        }
        return { order, replayed: true as const, previous, next };
      }

      const failure = rescheduleError(order, previous, next, now, settings, order.turnaroundHours ?? settings.minTurnaroundHours);
      if (failure) throw rescheduleFailure(failure);

      const movesPickup = pickupChanged(previous, next);
      // A new pickup window needs a place in it, taken under the window's lock. Keeping the same pickup window (only the
      // delivery moves) needs nothing, and the order's own place in its old window is never counted against the new one.
      if (movesPickup) {
        await reservePickupWindow(tx, next.pickupDate, next.pickupSlot, settings.pickupCapacityPerSlot, { excludeOrderId: orderId });
      }
      const releasesPartner = movesPickup && order.status === OrderStatus.PICKUP_ASSIGNED;
      const to = releasesPartner ? OrderStatus.PENDING : order.status;
      await tx.order.update({
        where: { id: orderId },
        data: {
          pickupDate: toDbDate(next.pickupDate),
          pickupSlot: next.pickupSlot,
          deliveryDate: toDbDate(next.deliveryDate),
          deliverySlot: next.deliverySlot,
          rescheduleCount: { increment: 1 },
          rescheduleKey: idempotencyKey ?? null,
          rescheduleHash: idempotencyKey ? hash : null,
          // A new pickup window gets a fresh dispatch attempt, so an earlier "no partner found" no longer applies.
          ...(movesPickup ? { dispatchFailedAt: null, pickupRescheduledAt: now } : {}),
          ...(releasesPartner ? { status: OrderStatus.PENDING, pickupDriverId: null } : {}),
        },
      });
      await tx.orderEvent.create({
        data: {
          orderId,
          fromStatus: order.status,
          toStatus: to,
          actorId: customer.id,
          actorRole: customer.role,
          note: rescheduleNote(previous, next),
        },
      });

      // Any historical open offers for the old pickup window are cancelled.
      if (movesPickup) {
        await tx.dispatchOffer.updateMany({ where: { orderId, status: OfferStatus.PENDING }, data: { status: OfferStatus.CANCELLED, respondedAt: now } });
      }
      const updated = await tx.order.findUniqueOrThrow({
        where: { id: orderId },
        include: { ...ORDER_INCLUDE, events: { orderBy: { createdAt: 'asc' } } },
      });
      return { order: updated, replayed: false as const, previous, next, before: order, to, movesPickup };
    });

    if (done.replayed) return { order: done.order, replayed: true, previous: done.previous, next: done.next };

    this.events.emit(Events.OrderRescheduled, {
      ...orderRef(done.order),
      from: done.before.status,
      to: done.to,
      previous: done.previous,
      next: done.next,
      pickupChanged: done.movesPickup,
      deliveryChanged: deliveryChanged(done.previous, done.next),
      removedDriverId: done.to === OrderStatus.PENDING && done.before.status === OrderStatus.PICKUP_ASSIGNED ? done.before.pickupDriverId : null,
    } satisfies OrderRescheduledEvent);
    return { order: done.order, replayed: false, previous: done.previous, next: done.next };
  }

  /** Delivery windows for moving one of the customer's orders: they follow the new pickup by the order's own turnaround. */
  async deliverySlotsForOrder(customerId: string, orderId: string, pickupDate: string, pickupSlot: TimeSlot, days: number): Promise<SlotOption[]> {
    const order = await this.prisma.order.findFirst({ where: { id: orderId, customerId }, select: { turnaroundHours: true } });
    if (!order) throw AppError.notFound('Order');
    const settings = await this.settings.get();
    return deliveryOptions(pickupDate, pickupSlot, settings, days, order.turnaroundHours ?? settings.minTurnaroundHours);
  }

  async getById(id: string): Promise<OrderWithRelations> {
    await this.expireOrderAdjustments(id);
    const order = await this.prisma.order.findUnique({
      where: { id },
      include: { ...ORDER_INCLUDE, events: { orderBy: { createdAt: 'asc' } } },
    });
    if (!order) throw AppError.notFound('Order');
    return order;
  }

  async adminList(q: AdminOrdersQuery): Promise<Page<OrderWithRelations>> {
    const pageSize = Math.min(q.pageSize, ORDER_PAGE_MAX);
    const search = q.search?.trim();
    const refundDueIds = q.refundDue ? await refundDueOrderIds(this.prisma) : null;
    const where: Prisma.OrderWhereInput = {
      awaitingPayment: false,
      ...(refundDueIds ? { id: { in: refundDueIds } } : {}),
      ...(q.excludeCancelled ? { NOT: { status: OrderStatus.CANCELLED } } : {}),
      ...(q.approvalPending ? { adjustments: { some: { status: 'PENDING_CUSTOMER', expiresAt: { gt: this.clock.now() } } } } : {}),
      ...(q.unpaid ? { paidPaise: { lt: this.prisma.order.fields.totalPaise } } : {}),
      ...(q.createdFrom || q.createdTo ? { createdAt: {
        ...(q.createdFrom ? { gte: istInstant(q.createdFrom, 0) } : {}),
        ...(q.createdTo ? { lt: istInstant(addDays(q.createdTo, 1), 0) } : {}),
      } } : {}),
      ...(q.deliveryFrom || q.deliveryTo ? { deliveryDate: {
        ...(q.deliveryFrom ? { gte: toDbDate(q.deliveryFrom) } : {}), ...(q.deliveryTo ? { lte: toDbDate(q.deliveryTo) } : {}),
      } } : {}),
      ...(q.status?.length ? { status: { in: q.status } } : {}),
      ...(q.customerId ? { customerId: q.customerId } : {}),
      ...(q.express ? { isExpress: true } : {}),
      ...(q.pickupFrom || q.pickupTo
        ? {
            pickupDate: {
              ...(q.pickupFrom ? { gte: toDbDate(q.pickupFrom) } : {}),
              ...(q.pickupTo ? { lte: toDbDate(q.pickupTo) } : {}),
            },
          }
        : {}),
      ...(search
        ? {
            AND: [
              {
                OR: [
                  { orderNumber: { contains: search, mode: 'insensitive' } },
                  { customer: { phone: { contains: search.replace(/\s/g, '') } } },
                  { customer: { contactPhone: { contains: search.replace(/\s/g, '') } } },
                  { customer: { name: { contains: search, mode: 'insensitive' } } },
                ],
              },
            ],
          }
        : {}),
    };
    if (q.overdue) {
      const now = this.clock.now(); const today = istDate(now);
      const pickup = q.overdue === 'pickup'; const dateKey = pickup ? 'pickupDate' : 'deliveryDate'; const slotKey = pickup ? 'pickupSlot' : 'deliverySlot';
      const condition: Prisma.OrderWhereInput = { status: { in: pickup ? [OrderStatus.PENDING, OrderStatus.PICKUP_ASSIGNED]
        : [OrderStatus.PICKED_UP, OrderStatus.PROCESSING, OrderStatus.READY_FOR_DELIVERY, OrderStatus.DELIVERY_ASSIGNED, OrderStatus.OUT_FOR_DELIVERY] },
        OR: [{ [dateKey]: { lt: toDbDate(today) } }, ...SLOT_ORDER.filter((slot) => slotEnd(today, slot) <= now).map((slot) => ({ [dateKey]: toDbDate(today), [slotKey]: slot }))] };
      where.AND = [...(Array.isArray(where.AND) ? where.AND : where.AND ? [where.AND] : []), condition];
    }
    const [items, total] = await Promise.all([
      this.prisma.order.findMany({ where, include: ORDER_LIST_INCLUDE, orderBy: { createdAt: 'desc' }, ...pageArgs({ page: q.page, pageSize }) }),
      this.prisma.order.count({ where }),
    ]);
    return { items, page: q.page, pageSize, total };
  }

  // ───────────── Status changes ─────────────

  /**
   * The single way an order changes status. Checks the transition table, then
   * updates only if the status is still what we read (so two people acting at
   * once cannot both succeed), records an event, and emits it after commit.
   */
  async transition(
    orderId: string,
    to: OrderStatus,
    actor: TransitionActor,
    opts: TransitionOptions = {},
  ): Promise<OrderWithRelations> {
    // An elapsed price request must not block pickup or delivery just because its expiry job has not run yet.
    await this.expireOrderAdjustments(orderId);
    const before = await this.prisma.order.findUnique({ where: { id: orderId } });
    if (!before) throw AppError.notFound('Order');
    if (!canTransition(before.status, to, actor.kind)) {
      throw AppError.conflict('INVALID_TRANSITION', `Cannot move an order from ${before.status} to ${to}`, {
        from: before.status,
        to,
      });
    }
    if (opts.expectDriverId) {
      const field = ASSIGNED_TO_DRIVER[before.status];
      if (!field || before[field] !== opts.expectDriverId) {
        throw AppError.forbidden('NOT_YOUR_ORDER', 'This order is not assigned to you');
      }
    }

    const now = this.clock.now();
    const data: Prisma.OrderUncheckedUpdateManyInput = { status: to };
    const where: Prisma.OrderWhereInput = { id: orderId, status: before.status };
    switch (to) {
      case OrderStatus.PICKUP_ASSIGNED:
      case OrderStatus.DELIVERY_ASSIGNED: {
        if (!opts.driverId) throw new Error(`driverId is required to move to ${to}`);
        const field = to === OrderStatus.PICKUP_ASSIGNED ? 'pickupDriverId' : 'deliveryDriverId';
        data[field] = opts.driverId;
        data.dispatchFailedAt = null;
        break;
      }
      case OrderStatus.PENDING:
        data.pickupDriverId = null;
        break;
      case OrderStatus.READY_FOR_DELIVERY:
        data.deliveryDriverId = null;
        break;
      case OrderStatus.PICKED_UP:
        data.pickedUpAt = now;
        data.dispatchFailedAt = null;
        break;
      case OrderStatus.OUT_FOR_DELIVERY:
        data.dispatchFailedAt = null;
        break;
      case OrderStatus.DELIVERED:
        data.deliveredAt = now;
        if (opts.deliveredWithoutCodeReason) data.deliveredWithoutCodeReason = opts.deliveredWithoutCodeReason.trim();
        break;
      case OrderStatus.CANCELLED:
        data.cancelledAt = now;
        data.cancelReason = opts.cancelReason?.trim() || null;
        if (opts.keepTravelCharge) {
          if (before.deliveryFeePaise <= 0) throw AppError.badRequest('NO_TRAVEL_CHARGE', 'This order has no travel charge to keep');
          data.travelChargeKept = true;
        }
        break;
    }

    const order = await this.prisma.$transaction(async (tx) => {
      const res = await tx.order.updateMany({ where, data });
      if (res.count === 0) {
        throw AppError.conflict('ORDER_CHANGED', 'The order was just updated by someone else. Refresh and try again.');
      }
      if (['PICKED_UP', 'READY_FOR_DELIVERY', 'OUT_FOR_DELIVERY', 'DELIVERED'].includes(to) &&
        await tx.orderAdjustment.findFirst({ where: { orderId, status: 'PENDING_CUSTOMER' } })) {
        throw AppError.conflict('APPROVAL_PENDING', 'The customer must decide the proposed total before this step.');
      }
      // A cancelled first order frees the friend to use a code on a later first order.
      if (to === OrderStatus.CANCELLED) await tx.referral.deleteMany({ where: { firstOrderId: orderId, status: ReferralStatus.PENDING } });
      if (to === OrderStatus.CANCELLED) await tx.orderAdjustment.updateMany({ where: { orderId, status: 'PENDING_CUSTOMER' }, data: { status: 'EXPIRED', decidedAt: now } });
      await tx.orderEvent.create({
        data: {
          orderId,
          fromStatus: before.status,
          toStatus: to,
          actorId: actor.id,
          actorRole: actor.role,
          note: [opts.note?.trim() || opts.cancelReason?.trim(), data.travelChargeKept ? TRAVEL_KEPT_NOTE : null].filter(Boolean).join('. ') || null,
        },
      });
      if (opts.inTx) await opts.inTx(tx, before);

      // Cancel any historical pending dispatch offers once the leg is handled or the order is cancelled.
      if (
        to === OrderStatus.PICKUP_ASSIGNED ||
        to === OrderStatus.PICKED_UP ||
        to === OrderStatus.DELIVERY_ASSIGNED ||
        to === OrderStatus.OUT_FOR_DELIVERY ||
        to === OrderStatus.CANCELLED
      ) {
        await tx.dispatchOffer.updateMany({
          where: { orderId, status: OfferStatus.PENDING },
          data: { status: OfferStatus.CANCELLED, respondedAt: now },
        });
      }
      return tx.order.findUniqueOrThrow({ where: { id: orderId }, include: ORDER_INCLUDE });
    });

    this.events.emit(Events.OrderStatusChanged, {
      ...orderRef(order),
      from: before.status,
      to,
      actorId: actor.id,
      actorRole: actor.role,
      removedDriverId:
        to === OrderStatus.PENDING
          ? before.pickupDriverId
          : to === OrderStatus.READY_FOR_DELIVERY
            ? before.deliveryDriverId
            : null,
      paidPaise: order.paidPaise,
      refundedPaise: order.refundedPaise,
      keptPaise: keptTravelPaise(order),
    } satisfies OrderStatusChangedEvent);
    return order;
  }

  /**
   * Claims the uploader's fresh, unused handover photos for an order inside the delivery transaction.
   * Returns the number of distinct photos attached. 400 INVALID_PHOTO if any key is missing, another user's,
   * already on an order, or older than DELIVERY_PHOTO_MAX_AGE_MS.
   */
  async claimDeliveryPhotosInTx(tx: Tx, orderId: string, uploaderId: string, photoKeys: readonly string[]): Promise<number> {
    const keys = [...new Set(photoKeys)];
    if (keys.length === 0) return 0;
    const uploads = await tx.orderDeliveryPhoto.findMany({
      where: { key: { in: keys } },
      select: { key: true, uploadedById: true, orderId: true, createdAt: true },
    });
    const freshFrom = new Date(this.clock.now().getTime() - DELIVERY_PHOTO_MAX_AGE_MS);
    if (unusableDeliveryPhotos(keys, uploads, uploaderId, freshFrom).length > 0) {
      throw AppError.badRequest('INVALID_PHOTO', 'Take the handover photo again: use a photo you took for this delivery.');
    }
    const claimed = await tx.orderDeliveryPhoto.updateMany({
      where: { key: { in: keys }, uploadedById: uploaderId, orderId: null },
      data: { orderId },
    });
    if (claimed.count !== keys.length) {
      throw AppError.badRequest('INVALID_PHOTO', 'Take the handover photo again: use a photo you took for this delivery.');
    }
    return keys.length;
  }

  // ───────────── Pay after delivery: staff overrides ─────────────

  /**
   * Staff let go of what a delivered order still owes: it is no longer in dues and stops blocking the customer. Writes an
   * order history line (same status) with the reason; the caller writes the audit log. 409 NOT_IN_DUES otherwise.
   */
  async waiveDues(orderId: string, reason: string, actor: User): Promise<{ order: OrderWithRelations; waivedPaise: number }> {
    const now = this.clock.now();
    const waivedPaise = await this.prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM orders WHERE id = ${orderId}::uuid FOR UPDATE`;
      const order = await tx.order.findUnique({ where: { id: orderId } });
      if (!order) throw AppError.notFound('Order');
      if (!isInDues(order)) {
        throw AppError.conflict('NOT_IN_DUES', 'Only a delivered order with money still due, not already waived, can be waived', {
          status: order.status,
          duePaise: duePaise(order),
          waived: order.duesWaivedAt !== null,
        });
      }
      const due = duePaise(order);
      await tx.order.update({
        where: { id: orderId },
        data: { duesWaivedAt: now, duesWaivedById: actor.id, duesWaivedReason: reason },
      });
      await tx.orderEvent.create({
        data: {
          orderId,
          fromStatus: OrderStatus.DELIVERED,
          toStatus: OrderStatus.DELIVERED,
          actorId: actor.id,
          actorRole: actor.role,
          note: `Dues of ${rupees(due)} waived: ${reason}`,
        },
      });
      return due;
    });
    const order = await this.getById(orderId);
    this.events.emit(Events.OrderUpdated, { ...orderRef(order), reason: 'payment_changed', actorRole: actor.role } satisfies OrderUpdatedEvent);
    return { order, waivedPaise };
  }

  /**
   * Staff mark an order delivered while money is still due (the customer will pay later), with a reason. The delivery
   * code rules stay as for any delivery by staff: the customer's code, or a typed reason for going without it. Handover
   * photos are attached in the same transaction, with the same rules as the ordinary delivery. The order becomes in dues.
   * 409 NOTHING_DUE when nothing is due (use the ordinary status change).
   */
  async deliverWithDues(
    orderId: string,
    dto: DeliverWithDuesDto,
    actor: User,
  ): Promise<{ order: OrderWithRelations; duePaise: number; deliveryPhotos: number }> {
    const withoutCodeReason = dto.code === undefined ? (dto.withoutCodeReason?.trim() ?? '') : null;
    const reason = dto.reason.trim();
    const pre = await this.prisma.order.findUnique({ where: { id: orderId }, select: { totalPaise: true, paidPaise: true } });
    if (!pre) throw AppError.notFound('Order');
    let due = 0;
    let deliveryPhotos = 0;
    const order = await this.transition(orderId, OrderStatus.DELIVERED, actorFor(actor, 'ADMIN'), {
      note: [
        `Delivered with ${rupees(duePaise(pre))} still due: ${reason}`,
        withoutCodeReason ? `Delivered without code: ${withoutCodeReason}` : null,
      ]
        .filter(Boolean)
        .join('. '),
      deliveredWithoutCodeReason: withoutCodeReason ?? undefined,
      inTx: async (tx, before) => {
        if (withoutCodeReason !== null && withoutCodeReason.length < 3) {
          throw AppError.badRequest('REASON_REQUIRED', "Enter the customer's delivery code, or say why it is delivered without it");
        }
        // A wrong code from staff is refused but not counted, as in the ordinary status change.
        if (dto.code !== undefined && before.deliveryCode !== dto.code) {
          throw AppError.unprocessable('DELIVERY_CODE_WRONG', 'That code is not right. Check it with the customer, or deliver without it and give a reason.', {
            attemptsLeft: attemptsLeft(before.deliveryCodeAttempts),
          });
        }
        // The status change above holds the order row, so this is the amount the delivery commits with.
        due = duePaise(await tx.order.findUniqueOrThrow({ where: { id: orderId } }));
        if (due <= 0) throw AppError.conflict('NOTHING_DUE', 'Nothing is due on this order: mark it delivered the usual way');
        if (dto.photoKeys) deliveryPhotos = await this.claimDeliveryPhotosInTx(tx, orderId, actor.id, dto.photoKeys);
      },
    });
    return { order, duePaise: due, deliveryPhotos };
  }

  // ───────────── Intake receipt ─────────────

  /**
   * What staff counted at pickup: pieces, a note and up to 5 photos uploaded with POST /v1/admin/uploads/intake-photos.
   * Allowed from PICKUP_ASSIGNED to PROCESSING. Saving again replaces the count, note and photos (removed photos are
   * dropped). A count that differs from the booked items is not a price change: that stays the item-edit flow.
   */
  async recordIntake(orderId: string, dto: RecordIntakeDto, actor: User): Promise<OrderWithRelations> {
    const keys = [...new Set(dto.photoKeys)];
    const note = dto.note?.trim() || null;
    const now = this.clock.now();
    const { order, first } = await this.prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM orders WHERE id = ${orderId}::uuid FOR UPDATE`;
      const before = await tx.order.findUnique({ where: { id: orderId } });
      if (!before) throw AppError.notFound('Order');
      if (!INTAKE_STATUSES.includes(before.status)) {
        throw AppError.conflict('INTAKE_NOT_ALLOWED', 'The pickup count can be recorded from booking until processing');
      }
      // Each photo must be an intake upload that is free or already on this order.
      const photos = await tx.orderIntakePhoto.findMany({
        where: { key: { in: keys }, OR: [{ orderId: null }, { orderId }] },
        select: { id: true },
      });
      if (photos.length !== keys.length) {
        throw AppError.badRequest('INVALID_PHOTO', 'Use photos uploaded for the pickup count that are not on another order.');
      }
      await tx.orderIntakePhoto.deleteMany({ where: { orderId, key: { notIn: keys } } });
      if (keys.length) await tx.orderIntakePhoto.updateMany({ where: { key: { in: keys } }, data: { orderId } });
      await tx.order.update({
        where: { id: orderId },
        data: { intakeCount: dto.count, intakeNote: note, intakeAt: now, intakeById: actor.id },
      });
      const pieces = `${dto.count} piece${dto.count === 1 ? '' : 's'}`;
      const photoText = keys.length ? `, ${keys.length} photo${keys.length === 1 ? '' : 's'}` : '';
      await tx.orderEvent.create({
        data: {
          orderId,
          fromStatus: before.status,
          toStatus: before.status,
          actorId: actor.id,
          actorRole: actor.role,
          note: `${before.intakeAt ? 'Pickup count corrected' : 'Counted at pickup'}: ${pieces}${photoText}${note ? `. ${note}` : ''}`,
        },
      });
      const order = await tx.order.findUniqueOrThrow({ where: { id: orderId }, include: { ...ORDER_INCLUDE, events: { orderBy: { createdAt: 'asc' } } } });
      return { order, first: before.intakeAt === null };
    });
    this.events.emit(Events.IntakeRecorded, { ...orderRef(order), count: dto.count, photoCount: keys.length, first } satisfies IntakeRecordedEvent);
    this.events.emit(Events.OrderUpdated, { ...orderRef(order), reason: 'details_changed' } satisfies OrderUpdatedEvent);
    return order;
  }

  // ───────────── Item changes and customer consent ─────────────

  private async editQuote(orderId: string, lines: OrderLineInput[], expectedRevision?: number) {
    await this.expireOrderAdjustments(orderId);
    const order = await this.prisma.order.findUnique({ where: { id: orderId }, include: { ...ORDER_INCLUDE, promotion: true } });
    if (!order) throw AppError.notFound('Order');
    if (!ITEMS_EDITABLE.includes(order.status)) throw AppError.conflict('ITEMS_LOCKED', 'Items can no longer be changed for this order');
    if (expectedRevision !== undefined && expectedRevision !== order.revision) throw AppError.conflict('ORDER_CHANGED', 'This bill changed. Refresh and compare your draft before saving.');
    const quantities = new Map<string, number>();
    for (const line of lines) {
      const quantity = (quantities.get(line.catalogItemId) ?? 0) + line.quantity;
      if (quantity > 500) throw AppError.badRequest('QUANTITY_LIMIT', 'Use no more than 500 of one item');
      quantities.set(line.catalogItemId, quantity);
    }
    const existing = new Map(order.items.filter((i) => i.catalogItemId).map((i) => [i.catalogItemId!, i]));
    const added = await this.pricingLines([...quantities].filter(([id]) => !existing.has(id)).map(([catalogItemId, quantity]) => ({ catalogItemId, quantity })));
    const current = new Map(added.map((i) => [i.catalogItemId, i]));
    // The travel charge is re-checked on the new items total under the rule the order was booked with, in both directions:
    // reaching the free-from amount removes it, falling under adds it. Orders booked before the rule keep their stored fee.
    const rule = orderTravelRule(order);
    // An Express order stays Express and its charge follows the new subtotal under today's Express settings. That holds even
    // when the new items include a service that is not Express-allowed (e.g. dry cleaning handed over at pickup): the order
    // was booked with the Express promise, so changing the items never silently drops it. Staff can cancel and rebook instead.
    const express = order.isExpress ? expressRuleOf(await this.settings.get()) : null;
    const priced = computeQuote([...quantities].map(([id, quantity]) => {
      const item = existing.get(id) ?? current.get(id)!;
      return { catalogItemId: id, name: item.name, unit: item.unit, unitPricePaise: item.unitPricePaise, quantity };
    }), { minOrderPaise: 0, deliveryFeePaise: rule.chargePaise, freeDeliveryAbovePaise: rule.freeFromPaise }, order.promotion, express);
    return { order, priced };
  }

  async previewItems(orderId: string, lines: OrderLineInput[], expectedRevision?: number) {
    const { order, priced } = await this.editQuote(orderId, lines, expectedRevision);
    return { revision: order.revision, oldTotalPaise: order.totalPaise, newTotalPaise: priced.totalPaise,
      subtotalPaise: priced.subtotalPaise, discountPaise: priced.discountPaise, deliveryFeePaise: priced.deliveryFeePaise,
      oldDeliveryFeePaise: order.deliveryFeePaise,
      expressFeePaise: priced.expressFeePaise, oldExpressFeePaise: order.expressFeePaise,
      lines: priced.lines, requiresApproval: priced.totalPaise > order.totalPaise };
  }

  private async writeItemLines(tx: Tx, order: Pick<Order, 'id' | 'status' | 'turnaroundHours' | 'isExpress'>, lines: PricingLine[], actor: TransitionActor, note: string) {
    await tx.orderItem.deleteMany({ where: { orderId: order.id } });
    await tx.orderItem.createMany({ data: lines.map((l) => ({ orderId: order.id, ...l, lineTotalPaise: l.unitPricePaise * l.quantity })) });
    // The turnaround follows the new items. Orders booked before 2.2 keep the global rule, and an Express order keeps its
    // Express hours (it stays Express). The booked delivery is not moved: if it is now too soon, staff see deliveryTooSoon
    // on the order and move it themselves.
    if (order.turnaroundHours != null && !order.isExpress) {
      const settings = await this.settings.get();
      const turnaroundHours = await turnaroundForItems(tx, lines.map((l) => l.catalogItemId), settings.minTurnaroundHours);
      if (turnaroundHours !== order.turnaroundHours) await tx.order.update({ where: { id: order.id }, data: { turnaroundHours } });
    }
    await tx.orderEvent.create({ data: { orderId: order.id, fromStatus: order.status, toStatus: order.status, actorId: actor.id, actorRole: actor.role, note } });
  }

  async updateItems(orderId: string, lines: OrderLineInput[], actor: TransitionActor, note?: string, expectedRevision?: number): Promise<OrderWithRelations> {
    const { order, priced } = await this.editQuote(orderId, lines, expectedRevision);
    const increase = priced.totalPaise > order.totalPaise;
    if (increase && !actor.id) throw AppError.badRequest('ACTOR_REQUIRED', 'A staff member or assigned partner must request the change');
    const settings = increase ? await this.settings.get() : null;
    const now = this.clock.now();
    const result = await this.prisma.$transaction(async (tx) => {
      // Updating the revision locks the row. A second editor cannot replace the same accepted revision.
      const changed = await tx.order.updateMany({ where: { id: orderId, revision: order.revision, status: order.status,
        paidPaise: order.paidPaise, refundedPaise: order.refundedPaise }, data: { revision: { increment: 1 },
        ...(!increase ? { subtotalPaise: priced.subtotalPaise, discountPaise: priced.discountPaise, deliveryFeePaise: priced.deliveryFeePaise,
          expressFeePaise: priced.expressFeePaise, totalPaise: priced.totalPaise,
          paymentStatus: paymentStatusFor(priced.totalPaise, order.paidPaise, order.refundedPaise) } : {}) } });
      if (changed.count !== 1) throw AppError.conflict('ORDER_CHANGED', 'This order changed. Refresh and compare your draft before saving.');
      if (await tx.orderAdjustment.findFirst({ where: { orderId, status: 'PENDING_CUSTOMER' } })) {
        throw AppError.conflict('APPROVAL_PENDING', 'Wait for the customer to decide the existing price request.');
      }
      let adjustmentId: string | undefined;
      if (increase) {
        const adjustment = await tx.orderAdjustment.create({ data: { orderId, requestedById: actor.id!,
          reason: note?.trim() || 'Item count updated after collection', oldTotalPaise: order.totalPaise, newTotalPaise: priced.totalPaise,
          subtotalPaise: priced.subtotalPaise, discountPaise: priced.discountPaise, deliveryFeePaise: priced.deliveryFeePaise,
          baseRevision: order.revision + 1, itemsBefore: order.items as unknown as Prisma.InputJsonValue,
          itemsAfter: priced.lines as unknown as Prisma.InputJsonValue,
          expiresAt: new Date(now.getTime() + (settings?.adjustmentExpiryHours ?? 12) * 3_600_000) } });
        adjustmentId = adjustment.id;
        await tx.orderEvent.create({ data: { orderId, fromStatus: order.status, toStatus: order.status,
          actorId: actor.id, actorRole: actor.role, note: `Customer approval requested: ${adjustment.reason}` } });
      } else {
        await this.writeItemLines(tx, order, priced.lines, actor, note?.trim() || 'Item count updated; quoted rates preserved');
      }
      return { updated: await tx.order.findUniqueOrThrow({ where: { id: orderId }, include: ORDER_INCLUDE }), adjustmentId };
    });
    if (result.adjustmentId) {
      const adjustment = result.updated.adjustments.find((a) => a.id === result.adjustmentId)!;
      this.events.emit(Events.AdjustmentChanged, { ...orderRef(result.updated), adjustmentId: adjustment.id, status: 'PENDING_CUSTOMER', newTotalPaise: adjustment.newTotalPaise });
      await this.jobs?.schedule('adjustments-expire', { adjustmentId: adjustment.id }, { startAfter: adjustment.expiresAt, jobId: adjustment.id }).catch((err) => this.logger.error('Could not schedule adjustment expiry', err));
    } else {
      this.events.emit(Events.OrderUpdated, { ...orderRef(result.updated), reason: 'items_changed', previousTotalPaise: order.totalPaise,
        totalPaise: result.updated.totalPaise, paidPaise: result.updated.paidPaise, refundedPaise: result.updated.refundedPaise, actorRole: actor.role,
        previousTravelChargePaise: order.deliveryFeePaise, travelChargePaise: result.updated.deliveryFeePaise,
        expressFeePaise: result.updated.expressFeePaise } satisfies OrderUpdatedEvent);
    }
    this.events.emit(Events.OrderUpdated, { ...orderRef(result.updated), reason: 'details_changed' } satisfies OrderUpdatedEvent);
    return result.updated;
  }

  async decideAdjustment(customer: User, orderId: string, adjustmentId: string, approve: boolean): Promise<OrderWithRelations> {
    await this.expireOrderAdjustments(orderId);
    const result = await this.prisma.$transaction(async (tx) => {
      // All bill mutations lock the order first, then inspect the request.
      await tx.$queryRaw`SELECT id FROM orders WHERE id = ${orderId}::uuid FOR UPDATE`;
      const order = await tx.order.findFirst({ where: { id: orderId, customerId: customer.id }, include: ORDER_INCLUDE });
      if (!order) throw AppError.notFound('Order');
      const adjustment = await tx.orderAdjustment.findFirst({ where: { id: adjustmentId, orderId } });
      if (!adjustment) throw AppError.notFound('Price request');
      const status = approve ? 'APPROVED' : 'DECLINED';
      if (adjustment.status === status) return { order, changed: false };
      // expireOrderAdjustments above has already marked a request past its time EXPIRED: say it expired, not "decided".
      if (adjustment.status === 'EXPIRED' && this.clock.now() >= adjustment.expiresAt) {
        throw AppError.conflict('ADJUSTMENT_EXPIRED', 'This price request expired. The original total stands.');
      }
      if (adjustment.status !== 'PENDING_CUSTOMER') throw AppError.conflict('ADJUSTMENT_DECIDED', 'This price request is no longer waiting for a decision.');
      if (this.clock.now() >= adjustment.expiresAt) throw AppError.conflict('ADJUSTMENT_EXPIRED', 'This price request expired. The original total stands.');
      if (!ITEMS_EDITABLE.includes(order.status) || order.revision !== adjustment.baseRevision || order.totalPaise !== adjustment.oldTotalPaise) {
        throw AppError.conflict('ORDER_CHANGED', 'The order changed. Contact support before approving another total.');
      }
      const decided = await tx.orderAdjustment.updateMany({ where: { id: adjustmentId, status: 'PENDING_CUSTOMER' }, data: { status, decidedAt: this.clock.now() } });
      if (decided.count !== 1) throw AppError.conflict('ADJUSTMENT_DECIDED', 'This price request has already been decided.');
      if (approve) {
        await tx.order.update({ where: { id: orderId }, data: { subtotalPaise: adjustment.subtotalPaise, discountPaise: adjustment.discountPaise,
          deliveryFeePaise: adjustment.deliveryFeePaise, expressFeePaise: order.isExpress ? adjustmentExpressFeePaise(adjustment) : 0,
          totalPaise: adjustment.newTotalPaise, revision: { increment: 1 },
          paymentStatus: paymentStatusFor(adjustment.newTotalPaise, order.paidPaise, order.refundedPaise) } });
        await this.writeItemLines(tx, order, adjustment.itemsAfter as unknown as PricingLine[], actorFor(customer, 'CUSTOMER'), `Customer approved the new total: ${adjustment.reason}`);
      } else {
        await tx.orderEvent.create({ data: { orderId, fromStatus: order.status, toStatus: order.status, actorId: customer.id, actorRole: customer.role, note: 'Customer declined the proposed total. The original bill stands.' } });
      }
      return { order: await tx.order.findUniqueOrThrow({ where: { id: orderId }, include: ORDER_INCLUDE }), changed: true };
    });
    if (result.changed) {
      this.events.emit(Events.AdjustmentChanged, { ...orderRef(result.order), adjustmentId, status: approve ? 'APPROVED' : 'DECLINED', newTotalPaise: result.order.totalPaise });
      this.events.emit(Events.OrderUpdated, { ...orderRef(result.order), reason: 'details_changed' } satisfies OrderUpdatedEvent);
    }
    return result.order;
  }

  async expireAdjustment(adjustmentId: string): Promise<void> {
    const changed = await this.prisma.orderAdjustment.updateMany({ where: { id: adjustmentId, status: 'PENDING_CUSTOMER', expiresAt: { lte: this.clock.now() } }, data: { status: 'EXPIRED', decidedAt: this.clock.now() } });
    if (changed.count !== 1) return;
    const adjustment = await this.prisma.orderAdjustment.findUniqueOrThrow({ where: { id: adjustmentId }, include: { order: true } });
    this.events.emit(Events.AdjustmentChanged, { ...orderRef(adjustment.order), adjustmentId, status: 'EXPIRED', newTotalPaise: adjustment.newTotalPaise });
    this.events.emit(Events.OrderUpdated, { ...orderRef(adjustment.order), reason: 'details_changed' } satisfies OrderUpdatedEvent);
  }

  private async expireOrderAdjustments(orderId: string): Promise<void> {
    const due = await this.prisma.orderAdjustment.findMany({ where: { orderId, status: 'PENDING_CUSTOMER', expiresAt: { lte: this.clock.now() } }, select: { id: true } });
    for (const request of due) await this.expireAdjustment(request.id);
  }

}

/** The friend's code stopped being usable between the quote and placing; the app quotes again and shows the new total. */
function referralChanged(error: ReferralError | null): AppError {
  return AppError.conflict('REFERRAL_CHANGED', "Your friend's code can no longer be used on this order. Check the new total and try again.", {
    referralError: error ?? 'REFERRAL_NOT_FIRST_ORDER',
  });
}

/** Rules about the order's state are conflicts (409); a time that is not allowed is a bad request, as when booking. */
function rescheduleFailure(code: RescheduleError): AppError {
  const message = RESCHEDULE_ERROR_MESSAGES[code];
  return code === 'RESCHEDULE_NOT_ALLOWED' || code === 'RESCHEDULE_LIMIT' ? AppError.conflict(code, message) : AppError.badRequest(code, message);
}

function addressSnapshot(a: Address, customer: User): Prisma.InputJsonObject {
  return {
    label: a.label,
    formatted: formatAddress(a),
    houseNo: a.houseNo,
    building: a.building,
    street: a.street,
    area: a.area,
    landmark: a.landmark,
    city: a.city,
    state: a.state,
    pincode: a.pincode,
    latitude: a.latitude,
    longitude: a.longitude,
    contactName: customer.name,
    contactPhone: customerPhone(customer),
  };
}

/** Fingerprint of a place-order request, so a reused idempotency key with a different basket is refused. */
export function placeRequestHash(dto: PlaceOrderDto): string {
  const canonical = {
    items: dto.items.map((i) => `${i.catalogItemId}:${i.quantity}`).sort(),
    promoCode: dto.promoCode ?? null,
    pickup: [dto.pickupDate, dto.pickupSlot, dto.pickupAddressId],
    delivery: [dto.deliveryDate, dto.deliverySlot, dto.deliveryAddressId ?? null],
    paymentMethod: dto.paymentMethod,
    instructions: dto.instructions?.trim() || null,
    // Only present when used, so the fingerprint of a request without a care note is the same as before care notes existed.
    ...(careNoteOf(dto) ? { careNote: careNoteOf(dto) } : {}),
    ...(dto.carePhotoUrls?.length ? { carePhotoUrls: dto.carePhotoUrls } : {}),
    ...(dto.referralCode ? { referralCode: dto.referralCode } : {}),
    ...(dto.express ? { express: true } : {}),
  };
  return createHash('sha256').update(JSON.stringify(canonical)).digest('hex');
}
