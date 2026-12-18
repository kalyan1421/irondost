import { Injectable, Logger } from '@nestjs/common';
import { FirebaseService } from '../auth/firebase.service.js';
import type { PushDelivery } from '../generated/prisma/client.js';
import { ClientApp, DevicePlatform, OrderStatus } from '../generated/prisma/enums.js';
import { isFinalStatus, LIVE_STEPS, liveProgressStep } from './live-progress.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { deriveDelivery, thrownErrorCode, type DeliveryOutcome, type DeviceResult } from './push-delivery.js';

/**
 * How a phone groups an order's status pushes: each newer status for the same order replaces the last one on the lock
 * screen (Android notification tag, iOS apns-collapse-id) instead of stacking. Only order_status pushes: a price to
 * approve, a reply to a report or a staff alert must never be replaced by a later status.
 */
export function orderThread(data: Record<string, string> | undefined): { tag?: string; collapseId?: string } {
  if (data?.type !== 'order_status') return {};
  const id = data.orderId?.trim();
  // apns-collapse-id allows 64 bytes; an order id is a 36-character UUID.
  if (!id || Buffer.byteLength(id, 'utf8') > 64) return {};
  return { tag: id, collapseId: id };
}

/** Whether [device] draws this push itself: an order status on an Android phone whose app can show order progress. */
export function drawsProgress(
  device: { platform: DevicePlatform; liveProgress: boolean },
  data: Record<string, string> | undefined,
): boolean {
  return device.liveProgress && device.platform === DevicePlatform.ANDROID && data?.type === 'order_status';
}

/** The data a phone needs to draw an order's progress: the push's own fields plus its words and the step. */
export function progressData(message: PushMessage): Record<string, string> {
  const status = message.data?.status as OrderStatus | undefined;
  const step = status ? liveProgressStep(status) : null;
  return {
    ...message.data,
    title: message.title,
    body: message.body,
    ...(step ? { step: String(step), steps: String(LIVE_STEPS) } : {}),
  };
}

export interface PushMessage {
  title: string;
  body: string;
  /** String values only (FCM requirement). */
  data?: Record<string, string>;
  /** Public https image shown in the notification (big picture on Android, attachment on iOS). */
  imageUrl?: string;
}

/** How a broadcast went, counted per person. */
export interface BroadcastResult {
  /** At least one of their devices accepted it. */
  delivered: number;
  /** They have devices, but every one refused it. */
  failed: number;
  /** No registered device for the app. */
  noDevice: number;
}

/** FCM accepts at most 500 tokens per multicast call. */
const FCM_BATCH = 500;

/**
 * Asks the push service to write down how each person's push went, so staff can follow up on the ones that did not
 * arrive. Only pushes that have an inbox row (and so can be retried) are recorded: offers are not.
 */
export interface PushRecord {
  type: string;
  orderId: string | null;
  /** The inbox row each recipient got. People missing from here are not recorded. */
  notificationIds: ReadonlyMap<string, string>;
}

const DEAD_TOKEN_CODES = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
  'messaging/invalid-argument',
]);

/** The inbox row fields a retry needs to push the same alert again. */
export interface ResendableNotification {
  id: string;
  userId: string;
  type: string;
  title: string;
  body: string;
  data: unknown;
}

/** Only string values can travel in an FCM data payload. */
function stringData(data: unknown): Record<string, string> {
  if (typeof data !== 'object' || data === null || Array.isArray(data)) return {};
  return Object.fromEntries(Object.entries(data).filter((e): e is [string, string] => typeof e[1] === 'string'));
}

/** Sends FCM pushes to a user's registered devices, prunes dead tokens and records how each person's push went. */
@Injectable()
export class PushService {
  private readonly logger = new Logger(PushService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly firebase: FirebaseService,
  ) {}

  /** False in local development and tests (no Firebase service account): nothing is sent or recorded. */
  get configured(): boolean {
    return this.firebase.messaging !== null;
  }

  async send(userIds: string[], message: PushMessage, app?: ClientApp, record?: PushRecord): Promise<void> {
    const outcomes = await this.dispatch(userIds, message, app);
    if (!outcomes || !record || !app) return;
    // The push already went out; a failure to write it down must never look like a failure to send.
    await this.recordOutcomes(outcomes, message, app, record).catch((err: unknown) =>
      this.logger.error(`Could not record push deliveries: ${String(err)}`),
    );
  }

  /** Sends one message to many people (a campaign) and counts how it went. Nothing is recorded per person. */
  async broadcast(userIds: string[], message: PushMessage, app: ClientApp): Promise<BroadcastResult> {
    const outcomes = await this.dispatch(userIds, message, app);
    const result: BroadcastResult = { delivered: 0, failed: 0, noDevice: 0 };
    if (!outcomes) return { ...result, noDevice: new Set(userIds).size };
    for (const o of outcomes.values()) {
      if (o.deviceCount === 0) result.noDevice++;
      else if (o.failedCount === o.deviceCount) result.failed++;
      else result.delivered++;
    }
    return result;
  }

  /**
   * One more push of an inbox notification to its owner, recorded as a new delivery.
   * Returns null when push is not configured (nothing was sent).
   */
  async resend(n: ResendableNotification, app: ClientApp): Promise<PushDelivery | null> {
    const data = stringData(n.data);
    const message: PushMessage = { title: n.title, body: n.body, data: { type: n.type, ...data } };
    const outcomes = await this.dispatch([n.userId], message, app);
    const outcome = outcomes?.get(n.userId);
    if (!outcome) return null;
    return this.prisma.pushDelivery.create({
      data: {
        notificationId: n.id,
        userId: n.userId,
        app,
        type: n.type,
        title: n.title,
        orderId: data.orderId ?? null,
        ...outcome,
      },
    });
  }

  /**
   * Sends to every device of `userIds` (in `app` when given) and works out how it went for each person.
   * Null when push is not configured, which is not a failure. Prunes tokens that FCM says are dead.
   */
  private async dispatch(
    userIds: string[],
    message: PushMessage,
    app?: ClientApp,
  ): Promise<Map<string, DeliveryOutcome> | null> {
    const messaging = this.firebase.messaging;
    if (!messaging || userIds.length === 0) return null;
    const devices = await this.prisma.device.findMany({
      where: { userId: { in: userIds }, ...(app ? { app } : {}) },
      select: { userId: true, fcmToken: true, platform: true, liveProgress: true },
    });
    const results = new Map<string, DeviceResult[]>([...new Set(userIds)].map((id) => [id, []]));
    // Android phones that draw order progress themselves get status pushes as data; everyone else gets the notification.
    const drawn = devices.filter((d) => drawsProgress(d, message.data));
    const shown = devices.filter((d) => !drawsProgress(d, message.data));
    for (const [group, mode] of [[shown, 'notification'], [drawn, 'data']] as const) {
      for (let start = 0; start < group.length; start += FCM_BATCH) {
        await this.sendBatch(group.slice(start, start + FCM_BATCH), message, mode, results);
      }
    }
    return new Map([...results].map(([userId, r]) => [userId, deriveDelivery(r)]));
  }

  /** One multicast to up to [FCM_BATCH] devices, as a notification or (for phones that draw it) as data only. */
  private async sendBatch(
    batch: { userId: string; fcmToken: string }[],
    message: PushMessage,
    mode: 'notification' | 'data',
    results: Map<string, DeviceResult[]>,
  ): Promise<void> {
    const messaging = this.firebase.messaging;
    if (!messaging) return;
    const tokens = batch.map((d) => d.fcmToken);
    const image = message.imageUrl;
    const thread = orderThread(message.data);
    try {
      const res = await messaging.sendEachForMulticast(
        mode === 'data'
          ? { tokens, data: progressData(message), android: { priority: 'high' } }
          : {
              tokens,
              notification: { title: message.title, body: message.body, ...(image ? { imageUrl: image } : {}) },
              data: message.data,
              android: {
                priority: 'high',
                notification: {
                  channelId: 'order_updates',
                  sound: 'default',
                  ...(thread.tag ? { tag: thread.tag } : {}),
                  ...(image ? { imageUrl: image } : {}),
                },
              },
              apns: {
                headers: { 'apns-priority': '10', ...(thread.collapseId ? { 'apns-collapse-id': thread.collapseId } : {}) },
                payload: {
                  aps: {
                    sound: 'default',
                    // Lets the app's notification service extension download and attach the image.
                    ...(image ? { 'mutable-content': 1 } : {}),
                  },
                },
                ...(image ? { fcmOptions: { imageUrl: image } } : {}),
              },
            },
      );
      batch.forEach((d, i) => {
        const r = res.responses[i];
        results.get(d.userId)?.push({ success: r?.success ?? false, errorCode: r?.success === false ? (r.error?.code ?? null) : null });
      });
      const dead = res.responses
        .map((r, i) => (!r.success && r.error && DEAD_TOKEN_CODES.has(r.error.code) ? tokens[i] : null))
        .filter((t): t is string => t !== null);
      if (dead.length) {
        await this.prisma.device.deleteMany({ where: { fcmToken: { in: dead } } }).catch((err: unknown) =>
          this.logger.error(`Could not remove dead push tokens: ${String(err)}`),
        );
      }
    } catch (err) {
      this.logger.error(`Push failed: ${String(err)}`);
      const code = thrownErrorCode(err);
      for (const d of batch) results.get(d.userId)?.push({ success: false, errorCode: code });
    }
  }

  /**
   * Moves an order's iOS Live Activities to [status] (title and body as the push says them), and ends them when the
   * order is delivered or cancelled. Never throws: the lock screen is a nicety next to the push itself.
   */
  async updateLiveActivities(orderId: string, status: OrderStatus, copy: { title: string; body: string }): Promise<void> {
    const messaging = this.firebase.messaging;
    if (!messaging) return;
    try {
      const final = isFinalStatus(status);
      // Only phones still signed in as the order's customer: after a sign-out, or with someone else on the phone,
      // the order no longer goes to that lock screen.
      const all = await this.prisma.orderLiveActivity.findMany({ where: { orderId }, include: { order: { select: { customerId: true } } } });
      if (all.length === 0) return;
      const owned = new Set(
        (
          await this.prisma.device.findMany({
            where: { fcmToken: { in: all.map((r) => r.fcmToken) }, userId: all[0].order.customerId },
            select: { fcmToken: true },
          })
        ).map((d) => d.fcmToken),
      );
      const rows = all.filter((r) => owned.has(r.fcmToken));
      const stale = all.filter((r) => !owned.has(r.fcmToken)).map((r) => r.fcmToken);
      if (stale.length > 0) await this.prisma.orderLiveActivity.deleteMany({ where: { orderId, fcmToken: { in: stale } } });
      const now = Math.floor(Date.now() / 1000);
      const contentState = { title: copy.title, body: copy.body, step: liveProgressStep(status) ?? 0, steps: LIVE_STEPS };
      await Promise.all(
        rows.map((r) =>
          messaging
            .send({
              token: r.fcmToken,
              apns: {
                liveActivityToken: r.activityToken,
                headers: { 'apns-priority': '10' },
                payload: {
                  aps: {
                    timestamp: now,
                    event: final ? 'end' : 'update',
                    'content-state': contentState,
                    // A finished order stays on the lock screen for an hour, then goes.
                    ...(final ? { 'dismissal-date': now + 3600 } : {}),
                  },
                },
              },
            })
            .catch((err: unknown) => this.logger.warn(`Live Activity update failed for order ${orderId}: ${String(err)}`)),
        ),
      );
      if (final) await this.prisma.orderLiveActivity.deleteMany({ where: { orderId } });
    } catch (err) {
      this.logger.error(`Live Activity update failed for order ${orderId}: ${String(err)}`);
    }
  }

  private async recordOutcomes(
    outcomes: Map<string, DeliveryOutcome>,
    message: PushMessage,
    app: ClientApp,
    record: PushRecord,
  ): Promise<void> {
    const data = [...outcomes].flatMap(([userId, outcome]) => {
      const notificationId = record.notificationIds.get(userId);
      if (!notificationId) return [];
      return [{ notificationId, userId, app, type: record.type, title: message.title, orderId: record.orderId, ...outcome }];
    });
    if (data.length) await this.prisma.pushDelivery.createMany({ data });
  }
}
