import { HttpStatus, Injectable, Logger } from '@nestjs/common';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { Clock } from '../common/clock.js';
import { AppError } from '../common/errors.js';
import { rupees } from '../common/money.js';
import { customerPhone } from '../common/phone.js';
import { Events, type PaymentCapturedEvent } from '../events.js';
import type { Payment, Prisma, User } from '../generated/prisma/client.js';
import { OrderStatus, PaymentProvider, PaymentRecordStatus } from '../generated/prisma/enums.js';
import { orderRef } from '../orders/orders.service.js';
import { keptTravelPaise } from '../orders/refund-due.js';
import { paymentStatusFor } from '../orders/pricing.js';
import { PrismaService, type Tx } from '../prisma/prisma.service.js';
import { RazorpayGateway } from './razorpay.gateway.js';
import { verifyPaymentSignature, verifyWebhookSignature } from './razorpay-signature.js';
import { RefundsService, type RazorpayRefundEntity } from './refunds.service.js';

export interface CheckoutParams {
  keyId: string;
  razorpayOrderId: string;
  amountPaise: number;
  currency: 'INR';
  orderNumber: string;
  prefill: { name: string | null; contact: string | null; email: string | null };
}

interface RazorpayWebhook {
  event: string;
  payload?: {
    payment?: { entity?: { id: string; order_id: string; amount: number; status: string } };
    refund?: { entity?: RazorpayRefundEntity };
  };
}

@Injectable()
export class PaymentsService {
  private readonly logger = new Logger(PaymentsService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly razorpay: RazorpayGateway,
    private readonly events: EventEmitter2,
    private readonly refunds: RefundsService,
    private readonly clock: Clock,
  ) {}

  private requireRazorpay(): void {
    if (!this.razorpay.isConfigured()) {
      throw new AppError(HttpStatus.SERVICE_UNAVAILABLE, 'PAYMENTS_UNAVAILABLE', 'Online payment is not available right now');
    }
  }

  /**
   * Starts an online payment for whatever is still due on the order. A Razorpay order already made for this order and the
   * same amount, and not yet paid or failed, is handed out again: retrying checkout must not leave several open Razorpay
   * orders that could each be paid.
   */
  async createRazorpayOrder(customer: User, orderId: string): Promise<CheckoutParams> {
    this.requireRazorpay();
    const { order, due, razorpayOrderId } = await this.prisma.$transaction(
      async (tx) => {
        // One checkout at a time per order, so two taps cannot make two Razorpay orders.
        await tx.$queryRaw`SELECT id FROM orders WHERE id = ${orderId}::uuid AND customer_id = ${customer.id}::uuid FOR UPDATE`;
        const order = await tx.order.findFirst({ where: { id: orderId, customerId: customer.id } });
        if (!order) throw AppError.notFound('Order');
        await this.requireNoPendingAdjustment(orderId, tx);
        if (order.status === OrderStatus.CANCELLED) throw AppError.conflict('ORDER_CANCELLED', 'This order was cancelled');
        const due = order.totalPaise - order.paidPaise;
        if (due <= 0) throw AppError.conflict('NOTHING_DUE', 'This order is already paid');

        const open = await tx.payment.findFirst({
          where: { orderId, provider: PaymentProvider.RAZORPAY, status: PaymentRecordStatus.CREATED, amountPaise: due, razorpayOrderId: { not: null } },
          orderBy: { createdAt: 'desc' },
        });
        if (open?.razorpayOrderId) return { order, due, razorpayOrderId: open.razorpayOrderId };

        const rp = await this.razorpay.createOrder(due, order.orderNumber, { orderId: order.id });
        await tx.payment.create({
          data: {
            orderId: order.id,
            provider: PaymentProvider.RAZORPAY,
            status: PaymentRecordStatus.CREATED,
            amountPaise: due,
            razorpayOrderId: rp.id,
          },
        });
        return { order, due, razorpayOrderId: rp.id };
      },
      { timeout: 20_000 },
    );
    return {
      keyId: this.razorpay.keyId,
      razorpayOrderId,
      amountPaise: due,
      currency: 'INR',
      orderNumber: order.orderNumber,
      prefill: { name: customer.name, contact: customerPhone(customer), email: customer.email },
    };
  }

  /**
   * Checkout success callback from the app. The signature proves the app saw a payment for this Razorpay order; when
   * Razorpay can be reached, the payment is also looked up and recorded only once Razorpay says it is captured, for the
   * amount it captured. The webhook confirms the same payment independently and stays the source of truth.
   */
  async verifyCheckout(
    customer: User,
    razorpayOrderId: string,
    razorpayPaymentId: string,
    signature: string,
  ): Promise<{ paymentStatus: string }> {
    this.requireRazorpay();
    const payment = await this.prisma.payment.findUnique({
      where: { razorpayOrderId },
      include: { order: true },
    });
    if (!payment || payment.order.customerId !== customer.id) throw AppError.notFound('Payment');
    if (!verifyPaymentSignature(razorpayOrderId, razorpayPaymentId, signature, this.razorpay.keySecret)) {
      throw AppError.badRequest('INVALID_SIGNATURE', 'Payment could not be verified');
    }
    let amountPaise = payment.amountPaise;
    let confirmed;
    try {
      confirmed = await this.razorpay.fetchPayment(razorpayPaymentId);
    } catch (err) {
      // Razorpay is unreachable: the signature is still proof the payment went through, as before.
      this.logger.warn(`Could not look up Razorpay payment ${razorpayPaymentId}, recording it on the checkout signature: ${String(err)}`);
    }
    if (confirmed) {
      if (confirmed.orderId !== razorpayOrderId) throw AppError.badRequest('INVALID_SIGNATURE', 'Payment could not be verified');
      if (confirmed.status !== 'captured') {
        // Authorized but not captured yet (or failed): nothing is recorded now. The payment.captured webhook records it.
        this.logger.log(`Razorpay payment ${razorpayPaymentId} is ${confirmed.status}; waiting for the webhook`);
        return { paymentStatus: payment.order.paymentStatus };
      }
      amountPaise = confirmed.amountPaise;
    }
    const order = await this.capture(payment, razorpayPaymentId, amountPaise, { source: 'checkout' });
    return { paymentStatus: order.paymentStatus };
  }

  /** Razorpay webhook. Returns true when the signature is valid (the event may still be ignored). */
  async handleWebhook(rawBody: Buffer | undefined, signature: string | undefined): Promise<boolean> {
    if (!rawBody || !signature || !this.razorpay.webhookSecret) return false;
    if (!verifyWebhookSignature(rawBody, signature, this.razorpay.webhookSecret)) return false;

    const body = JSON.parse(rawBody.toString('utf8')) as RazorpayWebhook;
    // Refund events also carry the payment; they are about the refund.
    if (body.event.startsWith('refund.')) {
      const refund = body.payload?.refund?.entity;
      if (refund) await this.refunds.handleWebhook(body.event, refund);
      return true;
    }
    const entity = body.payload?.payment?.entity;
    if (!entity) return true;
    const payment = await this.prisma.payment.findUnique({ where: { razorpayOrderId: entity.order_id } });
    if (!payment) {
      this.logger.warn(`Webhook ${body.event} for unknown Razorpay order ${entity.order_id}`);
      return true;
    }
    if (body.event === 'payment.captured') {
      await this.capture(payment, entity.id, entity.amount, body as unknown as Prisma.InputJsonValue);
    } else if (body.event === 'payment.failed') {
      await this.prisma.payment.updateMany({
        where: { id: payment.id, status: PaymentRecordStatus.CREATED },
        data: { status: PaymentRecordStatus.FAILED, razorpayPaymentId: entity.id, raw: body as unknown as Prisma.InputJsonValue },
      });
    }
    return true;
  }

  /** Idempotent: capturing an already-captured payment changes nothing. */
  private async capture(payment: Payment, razorpayPaymentId: string, amountPaise: number, raw: Prisma.InputJsonValue) {
    const result = await this.prisma.$transaction(async (tx) => {
      const res = await tx.payment.updateMany({
        where: { id: payment.id, status: { in: [PaymentRecordStatus.CREATED, PaymentRecordStatus.FAILED] } },
        data: { status: PaymentRecordStatus.CAPTURED, razorpayPaymentId, amountPaise, raw, capturedAt: this.clock.now() },
      });
      if (res.count === 0) {
        return { order: await tx.order.findUniqueOrThrow({ where: { id: payment.orderId } }), captured: false };
      }
      return { order: await this.addPaid(tx, payment.orderId, amountPaise), captured: true };
    });
    if (result.captured) {
      this.events.emit(Events.PaymentCaptured, {
        ...orderRef(result.order),
        amountPaise,
        provider: 'RAZORPAY',
        paymentId: payment.id,
      } satisfies PaymentCapturedEvent);
    }
    return result.order;
  }

  /**
   * Records cash for whatever is still due, inside the caller's transaction
   * (used when a driver marks an order delivered). Returns the amount recorded and the payment's id.
   */
  async recordCashInTx(tx: Tx, orderId: string, collectedById: string): Promise<{ amountPaise: number; paymentId: string | null }> {
    await tx.$queryRaw`SELECT id FROM orders WHERE id = ${orderId}::uuid FOR UPDATE`;
    await this.requireNoPendingAdjustment(orderId, tx);
    const order = await tx.order.findUniqueOrThrow({ where: { id: orderId } });
    const due = order.totalPaise - order.paidPaise;
    if (due <= 0) return { amountPaise: 0, paymentId: null };
    const payment = await tx.payment.create({
      data: {
        orderId,
        provider: PaymentProvider.CASH,
        status: PaymentRecordStatus.CAPTURED,
        amountPaise: due,
        collectedById,
        capturedAt: this.clock.now(),
      },
    });
    await this.addPaid(tx, orderId, due);
    return { amountPaise: due, paymentId: payment.id };
  }

  /** Admin records a cash payment taken outside the delivery flow. */
  async recordCash(orderId: string, amountPaise: number, collectedBy: User): Promise<void> {
    const { order, paymentId } = await this.prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM orders WHERE id = ${orderId}::uuid FOR UPDATE`;
      const current = await tx.order.findUnique({ where: { id: orderId } });
      if (!current) throw AppError.notFound('Order');
      await this.requireNoPendingAdjustment(orderId, tx);
      if (amountPaise > current.totalPaise - current.paidPaise) {
        throw AppError.badRequest('OVERPAYMENT', 'Amount is more than what is due');
      }
      const payment = await tx.payment.create({
        data: {
          orderId,
          provider: PaymentProvider.CASH,
          status: PaymentRecordStatus.CAPTURED,
          amountPaise,
          collectedById: collectedBy.id,
          capturedAt: this.clock.now(),
        },
      });
      return { order: await this.addPaid(tx, orderId, amountPaise), paymentId: payment.id };
    });
    this.events.emit(Events.PaymentCaptured, {
      ...orderRef(order),
      amountPaise,
      provider: 'CASH',
      paymentId,
    } satisfies PaymentCapturedEvent);
  }

  // ───────────── UPI to the shop's own QR ─────────────

  /**
   * Records a captured UPI_SHOP payment for whatever is still due, inside the caller's transaction
   * (used when staff mark an order delivered with collectedUpi, and by standalone admin UPI collection).
   * 409 NOTHING_DUE when nothing is due.
   */
  async recordUpiInTx(
    tx: Tx,
    orderId: string,
    collectedById: string,
    reference?: string,
  ): Promise<{ amountPaise: number; paymentId: string }> {
    await tx.$queryRaw`SELECT id FROM orders WHERE id = ${orderId}::uuid FOR UPDATE`;
    const order = await tx.order.findUnique({ where: { id: orderId } });
    if (!order) throw AppError.notFound('Order');
    if (order.status === OrderStatus.CANCELLED) throw AppError.conflict('ORDER_CANCELLED', 'This order was cancelled');
    if (order.duesWaivedAt) throw AppError.conflict('DUES_WAIVED', 'The shop waived what was due on this order');
    await this.requireNoPendingAdjustment(orderId, tx);
    const due = order.totalPaise - order.paidPaise;
    if (due <= 0) throw AppError.conflict('NOTHING_DUE', 'This order is already paid');
    const pending = await tx.payment.aggregate({
      where: { orderId, provider: PaymentProvider.UPI_SHOP, status: PaymentRecordStatus.CREATED },
      _sum: { amountPaise: true },
    });
    const pendingPaise = pending._sum.amountPaise ?? 0;
    if (pendingPaise > 0) {
      throw AppError.conflict('UPI_ALREADY_PENDING', 'A shop-QR payment is already waiting for the shop to confirm', {
        pendingPaise,
        duePaise: due,
      });
    }
    const payment = await tx.payment.create({
      data: {
        orderId,
        provider: PaymentProvider.UPI_SHOP,
        status: PaymentRecordStatus.CAPTURED,
        amountPaise: due,
        collectedById,
        capturedAt: this.clock.now(),
        ...(reference ? { raw: { reference } } : {}),
      },
    });
    await this.addPaid(tx, orderId, due);
    return { amountPaise: due, paymentId: payment.id };
  }

  /** Admin records a UPI payment received outside the delivery flow, immediately captured for the full amount due. */
  async recordAdminUpi(orderId: string, collectedBy: User, reference?: string): Promise<Payment> {
    const { payment, order } = await this.prisma.$transaction(async (tx) => {
      const { paymentId } = await this.recordUpiInTx(tx, orderId, collectedBy.id, reference);
      return {
        payment: await tx.payment.findUniqueOrThrow({ where: { id: paymentId } }),
        order: await tx.order.findUniqueOrThrow({ where: { id: orderId } }),
      };
    });
    this.events.emit(Events.PaymentCaptured, {
      ...orderRef(order),
      amountPaise: payment.amountPaise,
      provider: 'UPI_SHOP',
      paymentId: payment.id,
    } satisfies PaymentCapturedEvent);
    return payment;
  }

  /**
   * The delivery partner says the customer paid by UPI to the shop's QR. A pending (CREATED) UPI_SHOP payment is recorded;
   * the order's paid amount does not change until staff confirm it (confirmUpiShop). When it covers everything due, the
   * partner can finish the delivery on it. Only the order's delivery partner, while it is out for delivery or delivered.
   */
  async recordUpiShop(driver: User, orderId: string, amountPaise: number, reference?: string): Promise<Payment> {
    return this.prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM orders WHERE id = ${orderId}::uuid FOR UPDATE`;
      const order = await tx.order.findFirst({ where: { id: orderId, deliveryDriverId: driver.id } });
      if (!order) throw AppError.notFound('Order');
      if (order.status !== OrderStatus.OUT_FOR_DELIVERY && order.status !== OrderStatus.DELIVERED) {
        throw AppError.conflict('UPI_NOT_ALLOWED', 'A shop-QR payment can be recorded while the order is out for delivery or after it is delivered');
      }
      if (order.duesWaivedAt) throw AppError.conflict('DUES_WAIVED', 'The shop waived what was due on this order');
      await this.requireNoPendingAdjustment(orderId, tx);
      const due = order.totalPaise - order.paidPaise;
      if (due <= 0) throw AppError.conflict('NOTHING_DUE', 'This order is already paid');
      const pending = await tx.payment.aggregate({
        where: { orderId, provider: PaymentProvider.UPI_SHOP, status: PaymentRecordStatus.CREATED },
        _sum: { amountPaise: true },
      });
      const pendingPaise = pending._sum.amountPaise ?? 0;
      if (amountPaise + pendingPaise > due) {
        throw pendingPaise > 0
          ? AppError.conflict('UPI_ALREADY_PENDING', 'A shop-QR payment is already waiting for the shop to confirm', { pendingPaise, duePaise: due })
          : AppError.badRequest('OVERPAYMENT', 'Amount is more than what is due', { duePaise: due });
      }
      return tx.payment.create({
        data: {
          orderId,
          provider: PaymentProvider.UPI_SHOP,
          status: PaymentRecordStatus.CREATED,
          amountPaise,
          collectedById: driver.id,
          ...(reference ? { raw: { reference } } : {}),
        },
      });
    });
  }

  /**
   * Staff saw the money arrive in the shop's UPI: the payment is captured, the order's paid amount and status move, and the
   * customer gets the receipt. Once only (409 ALREADY_DECIDED).
   */
  async confirmUpiShop(paymentId: string, actor: User): Promise<Payment> {
    const { payment, order } = await this.prisma.$transaction(async (tx) => {
      const found = await this.upiShopPayment(tx, paymentId);
      await tx.$queryRaw`SELECT id FROM orders WHERE id = ${found.orderId}::uuid FOR UPDATE`;
      const res = await tx.payment.updateMany({
        where: { id: paymentId, status: PaymentRecordStatus.CREATED },
        data: { status: PaymentRecordStatus.CAPTURED, capturedAt: this.clock.now() },
      });
      if (res.count === 0) throw this.upiAlreadyDecided(paymentId);
      const order = await this.addPaid(tx, found.orderId, found.amountPaise);
      await tx.orderEvent.create({
        data: {
          orderId: order.id,
          fromStatus: order.status,
          toStatus: order.status,
          actorId: actor.id,
          actorRole: actor.role,
          note: `Shop-QR UPI payment of ${rupees(found.amountPaise)} confirmed`,
        },
      });
      return { payment: await tx.payment.findUniqueOrThrow({ where: { id: paymentId } }), order };
    });
    this.events.emit(Events.PaymentCaptured, {
      ...orderRef(order),
      amountPaise: payment.amountPaise,
      provider: 'UPI_SHOP',
      paymentId: payment.id,
    } satisfies PaymentCapturedEvent);
    return payment;
  }

  /** Staff did not see the money: the pending payment is marked failed with a reason, and the order stays in dues. Once only. */
  async rejectUpiShop(paymentId: string, reason: string, actor: User): Promise<Payment> {
    return this.prisma.$transaction(async (tx) => {
      const found = await this.upiShopPayment(tx, paymentId);
      await tx.$queryRaw`SELECT id FROM orders WHERE id = ${found.orderId}::uuid FOR UPDATE`;
      const raw = { ...(typeof found.raw === 'object' && found.raw !== null && !Array.isArray(found.raw) ? found.raw : {}), rejectedReason: reason, rejectedById: actor.id };
      const res = await tx.payment.updateMany({
        where: { id: paymentId, status: PaymentRecordStatus.CREATED },
        data: { status: PaymentRecordStatus.FAILED, raw },
      });
      if (res.count === 0) throw this.upiAlreadyDecided(paymentId);
      const order = await tx.order.findUniqueOrThrow({ where: { id: found.orderId } });
      await tx.orderEvent.create({
        data: {
          orderId: order.id,
          fromStatus: order.status,
          toStatus: order.status,
          actorId: actor.id,
          actorRole: actor.role,
          note: `Shop-QR UPI payment of ${rupees(found.amountPaise)} rejected: ${reason}`,
        },
      });
      return tx.payment.findUniqueOrThrow({ where: { id: paymentId } });
    });
  }

  private async upiShopPayment(tx: Tx, paymentId: string): Promise<Payment> {
    const payment = await tx.payment.findUnique({ where: { id: paymentId } });
    if (!payment) throw AppError.notFound('Payment');
    if (payment.provider !== PaymentProvider.UPI_SHOP) throw AppError.badRequest('NOT_UPI_SHOP', 'This is not a shop-QR UPI payment');
    return payment;
  }

  private upiAlreadyDecided(paymentId: string): AppError {
    return AppError.conflict('ALREADY_DECIDED', 'This UPI payment was already confirmed or rejected', { paymentId });
  }

  listForOrder(orderId: string): Promise<Payment[]> {
    return this.prisma.payment.findMany({ where: { orderId }, orderBy: { createdAt: 'asc' } });
  }

  private async requireNoPendingAdjustment(orderId: string, db: Pick<Tx, 'orderAdjustment'> = this.prisma): Promise<void> {
    if (await db.orderAdjustment.findFirst({ where: { orderId, status: 'PENDING_CUSTOMER', expiresAt: { gt: this.clock.now() } } })) {
      throw AppError.conflict('APPROVAL_PENDING', 'Decide the proposed total before making a payment.');
    }
  }

  /**
   * Adds money received to the order. Money Razorpay captured is real and is always recorded, even when it is more than the
   * order's total (two checkouts paid, or the total lowered meanwhile): refusing it would lose track of the customer's money.
   * The excess stays in paidPaise, which puts the order on the refund-due list (paid − refunded > total), and is flagged in
   * the audit log and the logs for staff to refund. paidPaise is never capped: refunds can only return what it holds.
   */
  private async addPaid(tx: Tx, orderId: string, amountPaise: number) {
    await tx.$queryRaw`SELECT id FROM orders WHERE id = ${orderId}::uuid FOR UPDATE`;
    const before = await tx.order.findUniqueOrThrow({ where: { id: orderId } });
    const held = before.paidPaise - before.refundedPaise;
    const owed = before.status === OrderStatus.CANCELLED ? 0 : before.totalPaise;
    // Only what this payment adds above the total: an order already overpaid was flagged when that happened.
    const excess = Math.min(amountPaise, Math.max(0, held + amountPaise - owed) - Math.max(0, held - owed));
    if (excess > 0) {
      this.logger.warn(`Order ${before.orderNumber} received ${excess} paise more than it owes: refund due`);
      await tx.auditLog.create({
        data: {
          actorId: null,
          action: 'payment.overpaid',
          entity: 'order',
          entityId: orderId,
          data: { amountPaise, excessPaise: excess, totalPaise: before.totalPaise, paidPaiseBefore: before.paidPaise },
        },
      });
    }
    const updated = await tx.order.update({
      where: { id: orderId },
      data: { paidPaise: { increment: amountPaise } },
    });
    return tx.order.update({
      where: { id: orderId },
      data: { paymentStatus: paymentStatusFor(updated.totalPaise, updated.paidPaise, updated.refundedPaise, keptTravelPaise(updated)) },
    });
  }
}
