import { Injectable, Logger, type OnModuleInit } from '@nestjs/common';
import { OnEvent } from '@nestjs/event-emitter';
import { AuditService } from '../audit/audit.service.js';
import { Clock } from '../common/clock.js';
import { AppError } from '../common/errors.js';
import { Events, type OrderStatusChangedEvent } from '../events.js';
import { Prisma, type Campaign, type User } from '../generated/prisma/client.js';
import { CampaignStatus, ClientApp, OrderStatus, Role } from '../generated/prisma/enums.js';
import { JobScheduler } from '../jobs/job-scheduler.js';
import { PushService, type PushMessage } from '../notifications/push.service.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { audienceWhere, reachableWhere, type AudienceSpec } from './audience.js';
import type { AudienceCountDto, CreateCampaignDto, TestCampaignDto, TestResultDto } from './campaigns.dto.js';

const SEND_QUEUE = 'campaigns-send';
/** How often the re-order reminder queue is checked (campaign sends use JOBS_POLL_SECONDS). */
export const REORDER_POLL_SECONDS = 300;
/** How far in the past a requested send time may be before it is refused as a mistake. */
const SCHEDULE_SLACK_MS = 60_000;

const isUniqueViolation = (err: unknown): boolean => err instanceof Prisma.PrismaClientKnownRequestError && err.code === 'P2002';
const REORDER_QUEUE = 'reorder-nudge';
/** Customers are written to and pushed in batches this big, so a large audience never sits in memory at once. */
const BATCH = 500;
/** A campaign still SENDING this long after it started was interrupted (the API restarted mid-send). */
/** The "time for another pickup?" reminder goes out this long after a delivery, unless they have ordered since. */
export const REORDER_AFTER_MS = 7 * 24 * 60 * 60 * 1000;

interface SendJob {
  campaignId: string;
}

interface ReorderJob {
  orderId: string;
  customerId: string;
  deliveredAt: string;
}

/** What the app gets with every campaign push and inbox row: string values only (FCM requirement). */
function campaignData(c: Pick<Campaign, 'id' | 'link' | 'imageUrl'>): Record<string, string> {
  return {
    campaignId: c.id,
    ...(c.link ? { link: c.link } : {}),
    ...(c.imageUrl ? { imageUrl: c.imageUrl } : {}),
  };
}

/** Indian mobile numbers are stored in E.164; staff usually type the 10 digits. */
export function toE164(phone: string): string {
  const digits = phone.replace(/\D/g, '');
  if (digits.length === 10) return `+91${digits}`;
  return `+${digits}`;
}

/**
 * Admin push campaigns: who they reach, a test to one phone, sending (now or later, through the job queue) in
 * batches, and the automatic re-order reminder after a delivery.
 */
@Injectable()
export class CampaignsService implements OnModuleInit {
  private readonly logger = new Logger(CampaignsService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly push: PushService,
    private readonly jobs: JobScheduler,
    private readonly clock: Clock,
    private readonly audit: AuditService,
  ) {}

  async onModuleInit(): Promise<void> {
    this.jobs.register<SendJob>(SEND_QUEUE, (data) => this.send(data.campaignId));
    // A reminder due a week after delivery can wait a few minutes; polling less often saves database work on the free tier.
    this.jobs.register<ReorderJob>(REORDER_QUEUE, (data) => this.reorderNudge(data), { pollSeconds: REORDER_POLL_SECONDS });
    // The API runs as one instance, so a campaign still SENDING at boot was cut off by the restart. It must not send
    // twice: mark it failed and let staff decide.
    await this.prisma.campaign.updateMany({
      where: { status: CampaignStatus.SENDING },
      data: { status: CampaignStatus.FAILED, error: 'Sending was interrupted by a restart. Check the counts before sending again.' },
    });
    this.jobs.whenReady('campaign send recovery', () => this.requeueScheduled());
  }

  /** Boot recovery, once jobs can be queued. Jobs with the same id are ignored, so re-queuing every scheduled campaign cannot double-send. */
  async requeueScheduled(): Promise<void> {
    const scheduled = await this.prisma.campaign.findMany({ where: { status: CampaignStatus.SCHEDULED }, select: { id: true, scheduledAt: true } });
    for (const c of scheduled) await this.jobs.schedule<SendJob>(SEND_QUEUE, { campaignId: c.id }, { startAfter: c.scheduledAt, jobId: c.id });
  }

  async list(): Promise<(Campaign & { createdBy: Pick<User, 'name'> })[]> {
    return this.prisma.campaign.findMany({ orderBy: { createdAt: 'desc' }, take: 100, include: { createdBy: { select: { name: true } } } });
  }

  async count(spec: AudienceSpec): Promise<AudienceCountDto> {
    const now = this.clock.now();
    const [customers, reachable] = await Promise.all([
      this.prisma.user.count({ where: audienceWhere(spec, now) }),
      this.prisma.user.count({ where: reachableWhere(spec, now) }),
    ]);
    return { customers, reachable };
  }

  async create(actor: User, dto: CreateCampaignDto): Promise<Campaign & { createdBy: Pick<User, 'name'> }> {
    const now = this.clock.now();
    // A retry of a request that already created its campaign gets that campaign back; nothing is sent again.
    if (dto.clientRequestId) {
      const earlier = await this.byRequestId(dto.clientRequestId);
      if (earlier) return earlier;
    }
    // A time picked in the past would otherwise send at once, which is not what staff asked for. A minute of slack allows
    // for a slow request.
    if (dto.scheduledAt && dto.scheduledAt.getTime() < now.getTime() - SCHEDULE_SLACK_MS) {
      throw AppError.badRequest('SCHEDULE_IN_PAST', 'That send time has passed. Pick a later time, or leave it empty to send now.');
    }
    const scheduledAt = dto.scheduledAt && dto.scheduledAt > now ? dto.scheduledAt : now;
    let campaign: Campaign & { createdBy: Pick<User, 'name'> };
    try {
      campaign = await this.prisma.campaign.create({
        data: {
          title: dto.title,
          body: dto.body,
          imageUrl: dto.imageUrl ?? null,
          link: dto.link ?? null,
          audience: dto.audience,
          pincodes: dto.audience === 'AREA' ? [...new Set(dto.pincodes ?? [])] : [],
          inactiveDays: dto.audience === 'INACTIVE' ? (dto.inactiveDays ?? null) : null,
          scheduledAt,
          createdById: actor.id,
          clientRequestId: dto.clientRequestId ?? null,
        },
        include: { createdBy: { select: { name: true } } },
      });
    } catch (err) {
      // Two copies of the same request at once: the other one created it.
      const earlier = dto.clientRequestId && isUniqueViolation(err) ? await this.byRequestId(dto.clientRequestId) : null;
      if (earlier) return earlier;
      throw err;
    }
    this.audit.log(actor.id, 'campaign.created', 'campaign', campaign.id, { ...dto, scheduledAt });
    if (scheduledAt > now) {
      await this.jobs.schedule<SendJob>(SEND_QUEUE, { campaignId: campaign.id }, { startAfter: scheduledAt, jobId: campaign.id });
    } else {
      // "Send now" starts straight away instead of waiting for the next queue poll (up to a minute).
      void this.send(campaign.id).catch((err: unknown) => this.logger.error(`Campaign ${campaign.id} failed: ${String(err)}`));
    }
    return campaign;
  }

  private byRequestId(clientRequestId: string): Promise<(Campaign & { createdBy: Pick<User, 'name'> }) | null> {
    return this.prisma.campaign.findUnique({ where: { clientRequestId }, include: { createdBy: { select: { name: true } } } });
  }

  async cancel(actor: User, id: string): Promise<Campaign & { createdBy: Pick<User, 'name'> }> {
    const { count } = await this.prisma.campaign.updateMany({ where: { id, status: CampaignStatus.SCHEDULED }, data: { status: CampaignStatus.CANCELLED } });
    const campaign = await this.prisma.campaign.findUnique({ where: { id }, include: { createdBy: { select: { name: true } } } });
    if (!campaign) throw AppError.notFound('Campaign');
    if (count === 0) throw AppError.conflict('CAMPAIGN_NOT_SCHEDULED', 'Only a campaign that has not started sending can be cancelled');
    this.audit.log(actor.id, 'campaign.cancelled', 'campaign', id);
    return campaign;
  }

  /** Sends the message to one customer's phone, with an inbox row, so staff can see it exactly as customers will. */
  async test(actor: User, dto: TestCampaignDto): Promise<TestResultDto> {
    const phone = toE164(dto.phone);
    const user = await this.prisma.user.findFirst({
      where: { role: Role.CUSTOMER, deletedAt: null, OR: [{ phone }, { contactPhone: phone }] },
      select: { id: true },
    });
    if (!user) throw AppError.notFound('Customer with that phone number');
    const preview = { id: 'test', link: dto.link ?? null, imageUrl: dto.imageUrl ?? null };
    const data = { type: 'campaign', ...campaignData(preview) };
    await this.prisma.notification.create({ data: { userId: user.id, type: 'campaign', title: dto.title, body: dto.body, data } });
    const devices = await this.prisma.device.count({ where: { userId: user.id, app: ClientApp.CUSTOMER } });
    const result = await this.push.broadcast([user.id], this.message(dto.title, dto.body, preview), ClientApp.CUSTOMER);
    this.audit.log(actor.id, 'campaign.tested', 'user', user.id, { title: dto.title });
    return { delivered: result.delivered > 0, devices };
  }

  /** Sends a scheduled campaign once. A campaign that was cancelled, or already picked up, is skipped. */
  async send(campaignId: string): Promise<void> {
    const startedAt = this.clock.now();
    const claimed = await this.prisma.campaign.updateMany({
      where: { id: campaignId, status: CampaignStatus.SCHEDULED },
      data: { status: CampaignStatus.SENDING, startedAt },
    });
    if (claimed.count === 0) return;
    const c = await this.prisma.campaign.findUniqueOrThrow({ where: { id: campaignId } });
    const totals = { recipientCount: 0, deliveredCount: 0, failedCount: 0, noDeviceCount: 0 };
    try {
      const where = audienceWhere(c, startedAt);
      const data = { type: 'campaign', ...campaignData(c) };
      const message = this.message(c.title, c.body, c);
      let cursor: string | undefined;
      for (;;) {
        const batch = await this.prisma.user.findMany({
          where,
          select: { id: true },
          orderBy: { id: 'asc' },
          take: BATCH,
          ...(cursor ? { cursor: { id: cursor }, skip: 1 } : {}),
        });
        if (batch.length === 0) break;
        const ids = batch.map((u) => u.id);
        await this.prisma.notification.createMany({ data: ids.map((userId) => ({ userId, type: 'campaign', title: c.title, body: c.body, data })) });
        const res = await this.push.broadcast(ids, message, ClientApp.CUSTOMER);
        totals.recipientCount += ids.length;
        totals.deliveredCount += res.delivered;
        totals.failedCount += res.failed;
        totals.noDeviceCount += res.noDevice;
        await this.prisma.campaign.update({ where: { id: c.id }, data: totals });
        cursor = ids[ids.length - 1];
        if (batch.length < BATCH) break;
      }
      await this.prisma.campaign.update({ where: { id: c.id }, data: { ...totals, status: CampaignStatus.SENT, sentAt: this.clock.now() } });
      this.logger.log(`Campaign ${c.id} sent to ${totals.recipientCount} customers (${totals.deliveredCount} pushed)`);
    } catch (err) {
      this.logger.error(`Campaign ${c.id} stopped: ${String(err)}`);
      await this.prisma.campaign.update({
        where: { id: c.id },
        data: { ...totals, status: CampaignStatus.FAILED, error: `Stopped after ${totals.recipientCount} customers: ${String(err)}`.slice(0, 500) },
      });
    }
  }

  private message(title: string, body: string, c: Pick<Campaign, 'id' | 'link' | 'imageUrl'>): PushMessage {
    return { title, body, ...(c.imageUrl ? { imageUrl: c.imageUrl } : {}), data: { type: 'campaign', ...campaignData(c) } };
  }

  /** After a delivery, queue a gentle reminder for a week later. */
  @OnEvent(Events.OrderStatusChanged, { async: true, suppressErrors: true })
  async scheduleReorderNudge(e: OrderStatusChangedEvent): Promise<void> {
    if (e.to !== OrderStatus.DELIVERED) return;
    const deliveredAt = this.clock.now();
    try {
      await this.jobs.schedule<ReorderJob>(
        REORDER_QUEUE,
        { orderId: e.orderId, customerId: e.customerId, deliveredAt: deliveredAt.toISOString() },
        { startAfter: new Date(deliveredAt.getTime() + REORDER_AFTER_MS), jobId: e.orderId },
      );
    } catch (err) {
      this.logger.error(`Could not schedule the re-order reminder for ${e.orderNumber}: ${String(err)}`);
    }
  }

  /**
   * Sends the reminder unless the customer has booked again since that delivery, has left, or has turned off offers and
   * news (it is a nudge, not an order update).
   */
  async reorderNudge(job: ReorderJob): Promise<void> {
    const customer = await this.prisma.user.findFirst({
      where: { id: job.customerId, isActive: true, deletedAt: null, offersPush: true },
      select: { id: true },
    });
    if (!customer) return;
    const since = new Date(job.deliveredAt);
    const orderedAgain = await this.prisma.order.count({ where: { customerId: job.customerId, createdAt: { gt: since } } });
    if (orderedAgain > 0) return;
    const title = 'Ironing pile growing again?';
    const body = 'Book your next pickup in a few taps. We collect, clean, iron and bring it back.';
    const data = { type: 'reorder', link: '/catalogue', orderId: job.orderId };
    await this.prisma.notification.create({ data: { userId: job.customerId, type: 'reorder', title, body, data } });
    await this.push.broadcast([job.customerId], { title, body, data }, ClientApp.CUSTOMER);
  }
}
