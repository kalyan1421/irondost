import { Inject, Injectable, OnApplicationBootstrap, OnApplicationShutdown } from '@nestjs/common';
import { OnEvent } from '@nestjs/event-emitter';
import { APP_ENV } from '../config/config.module.js';
import type { Env } from '../config/env.js';
import { Events, type OrderStatusChangedEvent } from '../events.js';
import { OrderStatus } from '../generated/prisma/enums.js';
import { ReferralsService } from './referrals.service.js';

const DAY_MS = 86_400_000;
/** The first sweep waits until the service has settled after a (cold) start. */
const FIRST_SWEEP_AFTER_MS = 5 * 60_000;

/**
 * Rewards the referrer when a referred friend's first order is delivered. The delivery event is the normal path; a daily
 * sweep catches any reward missed because the process stopped between the delivery and the listener (rewarding is safe
 * to run twice). The sweep is a light indexed query and does not run in tests.
 */
@Injectable()
export class ReferralsListener implements OnApplicationBootstrap, OnApplicationShutdown {
  private timers: NodeJS.Timeout[] = [];

  constructor(
    private readonly referrals: ReferralsService,
    @Inject(APP_ENV) private readonly env: Env,
  ) {}

  onApplicationBootstrap(): void {
    if (this.env.NODE_ENV === 'test') return;
    const first = setTimeout(() => void this.sweep(), FIRST_SWEEP_AFTER_MS);
    const daily = setInterval(() => void this.sweep(), DAY_MS);
    first.unref();
    daily.unref();
    this.timers = [first, daily];
  }

  onApplicationShutdown(): void {
    for (const t of this.timers) clearTimeout(t);
    this.timers = [];
  }

  @OnEvent(Events.OrderStatusChanged, { async: true, suppressErrors: true })
  async statusChanged(e: OrderStatusChangedEvent): Promise<void> {
    if (e.to !== OrderStatus.DELIVERED) return;
    try {
      await this.referrals.rewardForDeliveredOrder(e.orderId);
    } catch (err) {
      this.referrals.logError(err, `Referral reward for order ${e.orderNumber}`);
    }
  }

  async sweep(): Promise<number> {
    try {
      return await this.referrals.rewardMissed();
    } catch (err) {
      this.referrals.logError(err, 'Referral reward sweep');
      return 0;
    }
  }
}
