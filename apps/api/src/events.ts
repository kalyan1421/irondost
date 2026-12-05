import type { CashHandoverStatus, DispatchLeg, OrderStatus, RefundMethod, RefundStatus, Role, TimeSlot } from './generated/prisma/enums.js';

/**
 * In-process domain events (via @nestjs/event-emitter). Emitted after the
 * database transaction commits; listeners handle push, realtime and dispatch.
 */
export const Events = {
  IssueChanged: 'issue.changed',
  AdjustmentChanged: 'adjustment.changed',
  OrderCreated: 'order.created',
  OrderStatusChanged: 'order.status_changed',
  OrderUpdated: 'order.updated',
  OrderRescheduled: 'order.rescheduled',
  OffersCreated: 'dispatch.offers_created',
  OffersClosed: 'dispatch.offers_closed',
  DispatchFailed: 'dispatch.failed',
  PaymentCaptured: 'payment.captured',
  RefundCreated: 'refund.created',
  RefundProcessed: 'refund.processed',
  RefundFailed: 'refund.failed',
  IntakeRecorded: 'order.intake_recorded',
  ReferralRewarded: 'referral.rewarded',
  CashHandoverDecided: 'cash.handover_decided',
  DuesReminder: 'dues.reminder',
} as const;

export interface OrderRef {
  orderId: string;
  orderNumber: string;
  customerId: string;
  pickupDriverId: string | null;
  deliveryDriverId: string | null;
}

export interface OrderCreatedEvent extends OrderRef {
  status: OrderStatus;
}

export interface OrderStatusChangedEvent extends OrderRef {
  from: OrderStatus;
  to: OrderStatus;
  actorId: string | null;
  actorRole: Role | null;
  /** Driver removed from a leg by this change (unassignment), if any. */
  removedDriverId: string | null;
  /** Money in hand once the status changed: what was paid and how much of it has gone back. */
  paidPaise: number;
  refundedPaise: number;
  /** Part of what was paid that staff kept (the travel charge on an order cancelled after the partner travelled); not owed back. */
  keptPaise?: number;
}

export interface OrderUpdatedEvent extends OrderRef {
  reason: 'items_changed' | 'payment_changed' | 'details_changed';
  /** For items_changed: the total before and after, and the money in hand, so the customer can be told what it means. */
  previousTotalPaise?: number;
  totalPaise?: number;
  paidPaise?: number;
  refundedPaise?: number;
  actorRole?: Role | null;
  /** For items_changed: the travel charge before and after, since a new count can add or remove it. */
  previousTravelChargePaise?: number;
  travelChargePaise?: number;
  /** For items_changed on an Express order: the Express charge in the new total (it follows the new subtotal). */
  expressFeePaise?: number;
}

/** The booked pickup and delivery times of an order: IST calendar dates (YYYY-MM-DD) and slots. */
export interface OrderWindows {
  pickupDate: string;
  pickupSlot: TimeSlot;
  deliveryDate: string;
  deliverySlot: TimeSlot;
}

/** The customer moved the pickup and/or delivery time. Emitted once the new times are committed. */
export interface OrderRescheduledEvent extends OrderRef {
  /** PICKUP_ASSIGNED to PENDING when the pickup moved and a partner had accepted. */
  from: OrderStatus;
  to: OrderStatus;
  previous: OrderWindows;
  next: OrderWindows;
  pickupChanged: boolean;
  deliveryChanged: boolean;
  /** The pickup partner who held the order and no longer does, if any. */
  removedDriverId: string | null;
}

export interface OffersCreatedEvent {
  orderId: string;
  orderNumber: string;
  leg: DispatchLeg;
  offers: { offerId: string; driverId: string; expiresAt: Date }[];
}

export interface OffersClosedEvent {
  orderId: string;
  leg: DispatchLeg;
  driverIds: string[];
}

export interface DispatchFailedEvent {
  orderId: string;
  orderNumber: string;
  leg: DispatchLeg;
}

export interface PaymentCapturedEvent extends OrderRef {
  amountPaise: number;
  provider: 'RAZORPAY' | 'CASH' | 'UPI_SHOP';
  /** The Payment row, so the emailed receipt is sent once per payment. Absent only in old tests. */
  paymentId?: string;
}

/** A delivered order is still unpaid 24 h or 72 h after delivery. */
export interface DuesReminderEvent extends OrderRef {
  amountPaise: number;
  stage: 24 | 72;
}

interface RefundEventBase extends OrderRef {
  refundIds: string[];
  amountPaise: number;
  method: RefundMethod;
  /** Staff note shown to the customer. */
  note: string;
}

/** Staff issued a refund (one request may span several Razorpay payments). */
export interface RefundCreatedEvent extends RefundEventBase {
  /** PENDING while Razorpay is still working on any part of it. */
  status: RefundStatus;
}

/** Razorpay confirmed a pending refund (webhook). */
export type RefundProcessedEvent = RefundEventBase;

/** Razorpay could not complete a refund (webhook); its amount is no longer counted as refunded. */
export interface RefundFailedEvent extends RefundEventBase {
  failureReason: string;
}

/** Staff recorded (or corrected) what they counted at pickup. */
export interface IntakeRecordedEvent extends OrderRef {
  count: number;
  photoCount: number;
  /** Saved by the pickup partner at the door (photos only, nobody counted), not by staff counting at the workshop. */
  byPartner: boolean;
  /** The first save for this order; the customer is told only then. */
  first: boolean;
}

/** A friend's first order was delivered and the referrer got a reward code. */
export interface ReferralRewardedEvent {
  referralId: string;
  referrerId: string;
  rewardCode: string;
  rewardPaise: number;
  validTo: Date;
}

/** Staff counted a partner's cash handover: RECEIVED (the same amount) or DISPUTED. */
export interface CashHandoverDecidedEvent {
  handoverId: string;
  driverId: string;
  status: CashHandoverStatus;
  amountPaise: number;
  receivedAmountPaise: number;
  /** IST date it was handed over (YYYY-MM-DD). */
  businessDate: string;
}
