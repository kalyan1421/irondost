import { Injectable, Logger, type OnModuleInit } from '@nestjs/common';
import { Clock } from '../common/clock.js';
import { istDate, istInstant } from '../common/time.js';
import { CampaignAudience, ClientApp, DiscountType, OrderStatus, PromotionKind } from '../generated/prisma/enums.js';
import { JobScheduler } from '../jobs/job-scheduler.js';
import { PushService } from '../notifications/push.service.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { checkServiceArea } from '../settings/service-area.js';
import { SettingsService } from '../settings/settings.service.js';
import { audienceWhere } from './audience.js';
import { FIRST_ORDER_DAYS, firstOrderCopy, isReminderHour, joinedWindow, WELCOME_CODE, type FirstOrderDay, type WelcomeOffer } from './first-order-rules.js';

export const FIRST_ORDER_QUEUE = 'first-order-reminders';
const TYPE = 'first_order';
/** Customers are read, written to and pushed in batches this big. */
const BATCH = 500;

/**
 * Reminds customers who joined but never ordered: the day after they joined, and two days after that. Each reminder is an
 * inbox row and a push. Customers who turned off "Offers and news", or whose saved addresses are all outside the service
 * area, are left alone.
 */
@Injectable()
export class FirstOrderService implements OnModuleInit {
  private readonly logger = new Logger(FirstOrderService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly push: PushService,
    private readonly jobs: JobScheduler,
    private readonly settings: SettingsService,
    private readonly clock: Clock,
  ) {}

  onModuleInit(): void {
    // Hourly from 11:00 to 19:00 IST. The first run of the day reminds everyone; the later ones only catch what a restart
    // or a failure left out.
    this.jobs.register(FIRST_ORDER_QUEUE, async () => void (await this.sendReminders()), { cron: '30 5-13 * * *', pollSeconds: 300 });
  }

  /** Sends today's reminders to whoever has not had one today. Returns how many customers were reminded. */
  async sendReminders(): Promise<number> {
    const now = this.clock.now();
    if (!isReminderHour(now)) return 0;
    const offer = await this.welcomeOffer(now);
    let sent = 0;
    for (const day of FIRST_ORDER_DAYS) sent += await this.remind(day, offer, now);
    if (sent > 0) this.logger.log(`Reminded ${sent} customers who have not ordered yet`);
    return sent;
  }

  private async remind(day: FirstOrderDay, offer: WelcomeOffer | null, now: Date): Promise<number> {
    const { from, to } = joinedWindow(day, now);
    const { title, body } = firstOrderCopy(day, offer);
    const data = { type: TYPE, link: '/catalogue' };
    const area = await this.settings.get();
    let sent = 0;
    let after: string | undefined;
    for (;;) {
      const batch = await this.prisma.user.findMany({
        where: {
          ...audienceWhere({ audience: CampaignAudience.NEVER_ORDERED }, now),
          createdAt: { gte: from, lt: to },
          notifications: { none: { type: TYPE, createdAt: { gte: istInstant(istDate(now), 0) } } },
          ...(after ? { id: { gt: after } } : {}),
        },
        select: { id: true, addresses: { where: { deletedAt: null }, select: { pincode: true, latitude: true, longitude: true } } },
        orderBy: { id: 'asc' },
        take: BATCH,
      });
      // No address yet is fine: the app asks for it at checkout. Only addresses we cannot serve rule a customer out.
      const ids = batch
        .filter((u) => u.addresses.length === 0 || u.addresses.some((a) => checkServiceArea(a, area).serviceable))
        .map((u) => u.id);
      if (ids.length > 0) {
        // The inbox rows come first: they are what stops a second reminder if the push is cut off half-way.
        await this.prisma.notification.createMany({ data: ids.map((userId) => ({ userId, type: TYPE, title, body, data })) });
        await this.push.broadcast(ids, { title, body, data }, ClientApp.CUSTOMER);
        sent += ids.length;
      }
      if (batch.length < BATCH) return sent;
      after = batch[batch.length - 1]!.id;
    }
  }

  /** The welcome code, when a new customer could use it right now. */
  private async welcomeOffer(now: Date): Promise<WelcomeOffer | null> {
    const p = await this.prisma.promotion.findFirst({
      where: {
        code: WELCOME_CODE,
        kind: PromotionKind.PUBLIC,
        discountType: DiscountType.FLAT,
        isActive: true,
        validFrom: { lte: now },
        validTo: { gt: now },
      },
    });
    if (!p) return null;
    if (p.maxRedemptions !== null) {
      const used = await this.prisma.order.count({ where: { promotionId: p.id, status: { not: OrderStatus.CANCELLED } } });
      if (used >= p.maxRedemptions) return null;
    }
    return { code: p.code, discountPaise: p.discountValue, minOrderPaise: p.minOrderPaise };
  }
}
