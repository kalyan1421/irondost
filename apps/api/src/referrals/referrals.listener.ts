import { Injectable } from '@nestjs/common';
import { OnEvent } from '@nestjs/event-emitter';
import { Events, type OrderStatusChangedEvent } from '../events.js';
import { OrderStatus } from '../generated/prisma/enums.js';
import { ReferralsService } from './referrals.service.js';

/** Rewards the referrer when a referred friend's first order is delivered. Replays of the same delivery are harmless. */
@Injectable()
export class ReferralsListener {
  constructor(private readonly referrals: ReferralsService) {}

  @OnEvent(Events.OrderStatusChanged, { async: true, suppressErrors: true })
  async statusChanged(e: OrderStatusChangedEvent): Promise<void> {
    if (e.to !== OrderStatus.DELIVERED) return;
    try {
      await this.referrals.rewardForDeliveredOrder(e.orderId);
    } catch (err) {
      this.referrals.logError(err, `Referral reward for order ${e.orderNumber}`);
    }
  }
}
