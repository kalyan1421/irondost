import { Injectable, Logger } from '@nestjs/common';
import { OnEvent } from '@nestjs/event-emitter';
import {
  Events,
  type OrderCreatedEvent,
  type OrderStatusChangedEvent,
  type OrderUpdatedEvent,
  type PaymentCapturedEvent,
  type RefundCreatedEvent,
  type RefundFailedEvent,
  type RefundProcessedEvent,
  type OrderRescheduledEvent,
  type IntakeRecordedEvent,
  type ReferralRewardedEvent,
  type DuesReminderEvent,
} from '../events.js';
import { rupees } from '../common/money.js';
import { ClientApp, OrderStatus, Role } from '../generated/prisma/enums.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { staffRescheduleCopy } from '../orders/reschedule-copy.js';
import { duesReminderCopy, paymentReceivedCopy } from './dues-copy.js';
import { itemsChangedCopy } from './items-changed-copy.js';
import { orderStatusCopy } from './order-status-copy.js';
import { intakeCopy, referralRewardCopy } from './release-2-2-copy.js';
import { PushService } from './push.service.js';
import { refundCopy, type RefundStage } from './refund-copy.js';

/**
 * Turns domain events into in-app notifications (inbox rows) and pushes.
 * Runs after the database commit; failures are logged, never thrown back.
 */
@Injectable()
export class NotificationsListener {
  private readonly logger = new Logger(NotificationsListener.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly push: PushService,
  ) {}

  private async inboxAndPush(
    userIds: string[],
    type: string,
    title: string,
    body: string,
    data: Record<string, string>,
    app: ClientApp,
  ): Promise<void> {
    if (userIds.length === 0) return;
    // The rows' ids go to the push service so each person's delivery can be written down against their notification.
    const rows = await this.prisma.notification.createManyAndReturn({
      data: userIds.map((userId) => ({ userId, type, title, body, data })),
      select: { id: true, userId: true },
    });
    await this.push.send(userIds, { title, body, data: { type, ...data } }, app, {
      type,
      orderId: data.orderId ?? null,
      notificationIds: new Map(rows.map((r) => [r.userId, r.id])),
    });
  }

  private async adminIds(): Promise<string[]> {
    const admins = await this.prisma.user.findMany({
      where: { role: { in: [Role.ADMIN, Role.SUPER_ADMIN] }, isActive: true, deletedAt: null },
      select: { id: true },
    });
    return admins.map((a) => a.id);
  }

  @OnEvent(Events.AdjustmentChanged, { async: true, suppressErrors: true })
  async adjustmentChanged(e: { orderId: string; orderNumber: string; customerId: string; adjustmentId: string; status: string; newTotalPaise: number }): Promise<void> {
    const pending = e.status === 'PENDING_CUSTOMER';
    const text = pending ? `Review the proposed ${rupees(e.newTotalPaise)} total for order ${e.orderNumber}. Your accepted bill stays unchanged until you approve.`
      : `Price request for order ${e.orderNumber}: ${e.status.toLowerCase()}. ${e.status === 'APPROVED' ? 'The approved total now applies.' : 'The original bill stands.'}`;
    const data = { orderId: e.orderId, adjustmentId: e.adjustmentId };
    await this.inboxAndPush([e.customerId], 'price_approval', pending ? 'Your total needs your OK' : 'Price request updated', text, data, ClientApp.CUSTOMER);
    if (!pending) await this.inboxAndPush(await this.adminIds(), 'price_approval', 'Price request updated', text, data, ClientApp.ADMIN);
  }

  /**
   * A customer moved a pickup or delivery time. Staff see the board change; the customer is not told because they just did
   * it and the app shows the result.
   */
  @OnEvent(Events.OrderRescheduled, { async: true, suppressErrors: true })
  async orderRescheduled(e: OrderRescheduledEvent): Promise<void> {
    const data = { orderId: e.orderId, orderNumber: e.orderNumber };
    const staff = staffRescheduleCopy({
      orderNumber: e.orderNumber,
      previous: e.previous,
      next: e.next,
      partnerReleased: e.removedDriverId !== null,
    });
    await this.inboxAndPush(await this.adminIds(), 'order_rescheduled', staff.title, staff.body, data, ClientApp.ADMIN);
  }

  @OnEvent(Events.IssueChanged, { async: true, suppressErrors: true })
  async issueChanged(e: { issueId: string; orderId: string; orderNumber: string; customerId: string; status: string; kind: string; fromStaff: boolean }): Promise<void> {
    const data = { issueId: e.issueId, orderId: e.orderId };
    if (e.kind === 'created' || e.kind === 'overdue' || !e.fromStaff) {
      await this.inboxAndPush(await this.adminIds(), 'issue_update', e.kind === 'overdue' ? 'Report needs a response' : 'Customer report updated',
        `Report for order ${e.orderNumber}. Open the report to review it.`, data, ClientApp.ADMIN);
    }
    if (e.fromStaff) await this.inboxAndPush([e.customerId], 'issue_update', 'Your report has an update',
      `Our team updated your report for order ${e.orderNumber}. Open it for the reply and status.`, data, ClientApp.CUSTOMER);
  }

  /** The first pickup count tells the customer what was counted; corrections are silent (the order page shows them). */
  @OnEvent(Events.IntakeRecorded, { async: true, suppressErrors: true })
  async intakeRecorded(e: IntakeRecordedEvent): Promise<void> {
    if (!e.first) return;
    const copy = intakeCopy(e.orderNumber, e.count, e.photoCount);
    await this.inboxAndPush([e.customerId], 'intake_recorded', copy.title, copy.body,
      { orderId: e.orderId, orderNumber: e.orderNumber, link: `/orders/${e.orderId}` }, ClientApp.CUSTOMER);
  }

  /** The referrer's ₹50 code. Sent whatever their offers setting: it is theirs, not marketing. */
  @OnEvent(Events.ReferralRewarded, { async: true, suppressErrors: true })
  async referralRewarded(e: ReferralRewardedEvent): Promise<void> {
    const copy = referralRewardCopy(e.rewardCode, e.rewardPaise);
    await this.inboxAndPush([e.referrerId], 'referral_reward', copy.title, copy.body,
      { referralId: e.referralId, code: e.rewardCode, link: '/offers' }, ClientApp.CUSTOMER);
  }

  @OnEvent(Events.OrderCreated, { async: true, suppressErrors: true })
  async orderCreated(e: OrderCreatedEvent): Promise<void> {
    try {
      const data = { orderId: e.orderId, orderNumber: e.orderNumber };
      await this.inboxAndPush([e.customerId], 'order_placed', 'Order placed', `Order ${e.orderNumber} is confirmed. Our team will collect it in your pickup slot.`, data, ClientApp.CUSTOMER);
      await this.inboxAndPush(await this.adminIds(), 'new_order', 'New order', `Order ${e.orderNumber} was just placed.`, data, ClientApp.ADMIN);
    } catch (err) {
      this.logger.error(err);
    }
  }

  @OnEvent(Events.OrderStatusChanged, { async: true, suppressErrors: true })
  async statusChanged(e: OrderStatusChangedEvent): Promise<void> {
    try {
      // An unassignment back to READY_FOR_DELIVERY is internal; don't repeat "ready" to the customer.
      const internal = e.to === OrderStatus.READY_FOR_DELIVERY && e.from !== OrderStatus.PROCESSING;
      if (!internal && e.actorRole !== Role.CUSTOMER) {
        // "Out for delivery" carries the customer's delivery code so even app versions without the code card can hand it over.
        const deliveryCode =
          e.to === OrderStatus.OUT_FOR_DELIVERY
            ? ((await this.prisma.order.findUnique({ where: { id: e.orderId }, select: { deliveryCode: true } }))?.deliveryCode ?? null)
            : null;
        const copy = orderStatusCopy(e.to, e.orderNumber, {
          hasPickupPartner: e.pickupDriverId !== null,
          hasDeliveryPartner: e.deliveryDriverId !== null,
          deliveryCode,
        });
        if (copy) {
          // The delivered push opens the order with the rating card in view.
          const link: Record<string, string> = e.to === OrderStatus.DELIVERED ? { link: `/orders/${e.orderId}?rate=1` } : {};
          await this.inboxAndPush([e.customerId], 'order_status', copy.title, copy.body, { orderId: e.orderId, status: e.to, ...link }, ClientApp.CUSTOMER);
        }
      }
      // The lock screen follows every customer-facing change, the customer's own cancel included.
      const live = internal ? null : orderStatusCopy(e.to, e.orderNumber, { hasPickupPartner: e.pickupDriverId !== null, hasDeliveryPartner: e.deliveryDriverId !== null });
      if (live) await this.push.updateLiveActivities(e.orderId, e.to, live);
      // Cancelling does not move money by itself: staff refund from the order page, so tell them it is owed.
      const owed = e.paidPaise - e.refundedPaise - (e.keptPaise ?? 0);
      if (e.to === OrderStatus.CANCELLED && owed > 0) {
        await this.inboxAndPush(
          await this.adminIds(),
          'refund_needed',
          'Refund needed',
          `Order ${e.orderNumber} was cancelled after ${rupees(owed)} was paid. Refund it from the order page.`,
          { orderId: e.orderId },
          ClientApp.ADMIN,
        );
      }
    } catch (err) {
      this.logger.error(err);
    }
  }

  /** Staff changed the items (usually after counting the clothes): the customer is told what the total is now. */
  @OnEvent(Events.OrderUpdated, { async: true, suppressErrors: true })
  async orderUpdated(e: OrderUpdatedEvent): Promise<void> {
    try {
      if (
        e.reason !== 'items_changed' ||
        e.actorRole === Role.CUSTOMER ||
        e.previousTotalPaise === undefined ||
        e.totalPaise === undefined ||
        e.paidPaise === undefined
      ) {
        return;
      }
      const copy = itemsChangedCopy({
        orderNumber: e.orderNumber,
        previousTotalPaise: e.previousTotalPaise,
        totalPaise: e.totalPaise,
        paidPaise: e.paidPaise,
        refundedPaise: e.refundedPaise ?? 0,
        previousTravelChargePaise: e.previousTravelChargePaise,
        travelChargePaise: e.travelChargePaise,
        expressFeePaise: e.expressFeePaise,
      });
      if (!copy) return;
      const data = { orderId: e.orderId, orderNumber: e.orderNumber };
      await this.inboxAndPush([e.customerId], 'order_updated', copy.title, copy.body, data, ClientApp.CUSTOMER);
      if (copy.refundOwedPaise > 0) {
        await this.inboxAndPush(
          await this.adminIds(),
          'refund_needed',
          'Refund needed',
          `Order ${e.orderNumber} was reduced to ${rupees(e.totalPaise)} after ${rupees(e.paidPaise)} was paid. Refund the extra ${rupees(copy.refundOwedPaise)} from the order page.`,
          { orderId: e.orderId },
          ClientApp.ADMIN,
        );
      }
    } catch (err) {
      this.logger.error(err);
    }
  }

  private async refundToCustomer(stage: RefundStage, e: RefundCreatedEvent | RefundProcessedEvent | RefundFailedEvent): Promise<void> {
    const { type, title, body } = refundCopy({ stage, method: e.method, amountPaise: e.amountPaise, orderNumber: e.orderNumber, note: e.note });
    await this.inboxAndPush([e.customerId], type, title, body, { orderId: e.orderId, orderNumber: e.orderNumber }, ClientApp.CUSTOMER);
  }

  @OnEvent(Events.RefundCreated, { async: true, suppressErrors: true })
  async refundCreated(e: RefundCreatedEvent): Promise<void> {
    await this.refundToCustomer('created', e).catch((err) => this.logger.error(err));
  }

  @OnEvent(Events.RefundProcessed, { async: true, suppressErrors: true })
  async refundProcessed(e: RefundProcessedEvent): Promise<void> {
    await this.refundToCustomer('processed', e).catch((err) => this.logger.error(err));
  }

  @OnEvent(Events.RefundFailed, { async: true, suppressErrors: true })
  async refundFailed(e: RefundFailedEvent): Promise<void> {
    try {
      await this.refundToCustomer('failed', e);
      // Staff need to return the money some other way.
      await this.inboxAndPush(
        await this.adminIds(),
        'refund_failed',
        'Refund failed',
        `Refund of ${rupees(e.amountPaise)} for order ${e.orderNumber} failed: ${e.failureReason}. Return it another way.`,
        { orderId: e.orderId },
        ClientApp.ADMIN,
      );
    } catch (err) {
      this.logger.error(err);
    }
  }

  @OnEvent(Events.PaymentCaptured, { async: true, suppressErrors: true })
  async paymentCaptured(e: PaymentCapturedEvent): Promise<void> {
    try {
      // One event per confirmed payment (a webhook retry of a captured payment emits nothing), so one receipt each.
      const { type, title, body } = paymentReceivedCopy(e.amountPaise, e.orderNumber);
      await this.inboxAndPush([e.customerId], type, title, body, { orderId: e.orderId, orderNumber: e.orderNumber }, ClientApp.CUSTOMER);
    } catch (err) {
      this.logger.error(err);
    }
  }

  /** 24 h and 72 h after delivery, an unpaid order: the dues job claims each stage before it emits this, so once per stage. */
  @OnEvent(Events.DuesReminder, { async: true, suppressErrors: true })
  async duesReminder(e: DuesReminderEvent): Promise<void> {
    try {
      const { type, title, body } = duesReminderCopy(e.amountPaise, e.orderNumber, e.stage);
      await this.inboxAndPush([e.customerId], type, title, body, { orderId: e.orderId, orderNumber: e.orderNumber }, ClientApp.CUSTOMER);
    } catch (err) {
      this.logger.error(err);
    }
  }
}
