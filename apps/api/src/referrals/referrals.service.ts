import { Injectable, Logger } from '@nestjs/common';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { AuditService } from '../audit/audit.service.js';
import { Clock } from '../common/clock.js';
import { AppError } from '../common/errors.js';
import { pageArgs } from '../common/pagination.js';
import { customerPhone } from '../common/phone.js';
import { Events, type ReferralRewardedEvent } from '../events.js';
import { Prisma, type Promotion, type User } from '../generated/prisma/client.js';
import { DiscountType, OrderStatus, PromotionKind, ReferralStatus, Role } from '../generated/prisma/enums.js';
import { PrismaService, type Tx } from '../prisma/prisma.service.js';
import {
  newReferralCode,
  phoneHash,
  randomCodeChars,
  REFERRAL_PROMO_CODE,
  REFERRAL_REWARD_PAISE,
  REFERRAL_REWARD_PREFIX,
  REFERRAL_REWARD_VALID_DAYS,
  referralError,
  referralShareText,
  referralShareUrl,
  type ReferralError,
} from './referral-codes.js';
import type { AdminReferralDto, AdminReferralPageDto, AdminReferralsQuery, MyReferralDto } from './referral.dto.js';

const DAY_MS = 86_400_000;

/** A usable referral: who referred the friend and the discount it gives. */
export interface ReferralMatch {
  referrerId: string;
  code: string;
  phoneHash: string;
  promotion: Promotion;
}

export interface ReferralCheck {
  match: ReferralMatch | null;
  error: ReferralError | null;
}

const ADMIN_INCLUDE = {
  referrer: true,
  referred: true,
  firstOrder: { select: { id: true, orderNumber: true, status: true, totalPaise: true } },
  rewardPromotion: { select: { code: true } },
} as const satisfies Prisma.ReferralInclude;

type AdminRow = Prisma.ReferralGetPayload<{ include: typeof ADMIN_INCLUDE }>;

function toAdminDto(r: AdminRow): AdminReferralDto {
  const person = (u: User) => ({ id: u.id, name: u.name, phone: customerPhone(u) });
  return {
    id: r.id,
    code: r.code,
    status: r.status,
    referrer: person(r.referrer),
    friend: person(r.referred),
    firstOrder: r.firstOrder,
    rewardCode: r.rewardPromotion?.code ?? null,
    createdAt: r.createdAt,
    rewardedAt: r.rewardedAt,
  };
}

/** Friend referrals: the customer's invite code, the friend's first-order discount and the referrer's reward. */
@Injectable()
export class ReferralsService {
  private readonly logger = new Logger(ReferralsService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: Clock,
    private readonly events: EventEmitter2,
    private readonly audit: AuditService,
  ) {}

  /**
   * The seeded REFERRAL promotion while it is switched on and not past its end; null means referrals are off. Its start is
   * not checked: it was seeded "now" by the migration, which only marks when referrals arrived.
   */
  async friendPromotion(): Promise<Promotion | null> {
    const p = await this.prisma.promotion.findUnique({ where: { code: REFERRAL_PROMO_CODE } });
    return p && p.kind === PromotionKind.REFERRAL_FRIEND && p.isActive && this.clock.now() < p.validTo ? p : null;
  }

  // ───────────── The customer's own code ─────────────

  /** The customer's code (created on first call) and what it has earned. */
  async mine(user: User): Promise<MyReferralDto> {
    const code = user.referralCode ?? (await this.assignCode(user));
    const [promo, joined, rewarded, rewards] = await Promise.all([
      this.prisma.promotion.findUnique({ where: { code: REFERRAL_PROMO_CODE } }),
      this.prisma.referral.count({ where: { referrerId: user.id, status: { not: ReferralStatus.VOID } } }),
      this.prisma.referral.count({ where: { referrerId: user.id, status: ReferralStatus.REWARDED } }),
      this.prisma.promotion.findMany({
        where: { ownerId: user.id, kind: PromotionKind.REFERRAL_REWARD },
        orderBy: { createdAt: 'desc' },
        take: 50,
        include: {
          orders: { where: { status: { not: OrderStatus.CANCELLED } }, select: { createdAt: true }, orderBy: { createdAt: 'asc' }, take: 1 },
        },
      }),
    ]);
    const friendDiscountPaise = promo?.discountType === DiscountType.FLAT ? promo.discountValue : REFERRAL_REWARD_PAISE;
    const friendMinOrderPaise = promo?.minOrderPaise ?? 0;
    return {
      code,
      shareUrl: referralShareUrl(code),
      shareText: referralShareText(code, friendDiscountPaise, friendMinOrderPaise),
      friendDiscountPaise,
      friendMinOrderPaise,
      rewardPaise: REFERRAL_REWARD_PAISE,
      joined,
      rewarded,
      rewards: rewards.map((p) => ({
        code: p.code,
        discountPaise: p.discountValue,
        validTo: p.validTo,
        usedAt: p.orders[0]?.createdAt ?? null,
      })),
    };
  }

  /** Gives the customer a code once; a clash with another customer's code is retried with new random characters. */
  private async assignCode(user: User): Promise<string> {
    for (let attempt = 0; attempt < 8; attempt++) {
      const code = newReferralCode(user.name);
      try {
        // Only while the customer still has none, so two first calls at once agree on one code.
        const { count } = await this.prisma.user.updateMany({ where: { id: user.id, referralCode: null }, data: { referralCode: code } });
        if (count === 1) return code;
        const current = await this.prisma.user.findUniqueOrThrow({ where: { id: user.id }, select: { referralCode: true } });
        if (current.referralCode) return current.referralCode;
      } catch (err) {
        if (!(err instanceof Prisma.PrismaClientKnownRequestError && err.code === 'P2002')) throw err;
      }
    }
    throw new Error('Could not find a free referral code');
  }

  // ───────────── Using a code (quote and place) ─────────────

  /**
   * Whether `code` can bring `friend` the first-order discount. Never throws for an unusable code: the order goes ahead
   * without it and the reason is reported. Pass the order transaction when placing, so the checks see the same data.
   */
  async check(friend: Pick<User, 'id' | 'phone' | 'contactPhone'>, code: string, db: Tx | PrismaService = this.prisma): Promise<ReferralCheck> {
    const [promotion, referrer] = await Promise.all([
      this.friendPromotion(),
      db.user.findFirst({
        where: { referralCode: code, role: Role.CUSTOMER, isActive: true, deletedAt: null },
        select: { id: true, phone: true, contactPhone: true },
      }),
    ]);
    const number = customerPhone(friend);
    const hash = number ? phoneHash(number) : null;
    const [orders, asFriend, byPhone] = await Promise.all([
      db.order.count({ where: { customerId: friend.id, status: { not: OrderStatus.CANCELLED } } }),
      db.referral.count({ where: { referredId: friend.id } }),
      hash ? db.referral.count({ where: { referredPhoneHash: hash } }) : Promise.resolve(0),
    ]);
    const error = referralError({
      friend,
      referrer: promotion ? referrer : null,
      friendHasOrder: orders > 0,
      friendAlreadyReferred: asFriend > 0,
      phoneAlreadyReferred: byPhone > 0,
    });
    if (error || !referrer || !promotion || !hash) return { match: null, error };
    return { match: { referrerId: referrer.id, code, phoneHash: hash, promotion }, error: null };
  }

  /**
   * Records the referral with the friend's first order, inside the order transaction. A row that already exists (two first
   * orders racing) is skipped rather than failing the order.
   */
  async recordInTx(tx: Tx, friendId: string, orderId: string, match: ReferralMatch): Promise<boolean> {
    const { count } = await tx.referral.createMany({
      data: [{ referrerId: match.referrerId, referredId: friendId, referredPhoneHash: match.phoneHash, code: match.code, firstOrderId: orderId }],
      skipDuplicates: true,
    });
    return count === 1;
  }

  // ───────────── The referrer's reward ─────────────

  /**
   * The friend's first order was delivered: the referrer gets a personal single-use code. Safe to call again for the same
   * order (only a PENDING referral is claimed). A referrer who has left gets nothing and the referral is voided.
   */
  async rewardForDeliveredOrder(orderId: string): Promise<void> {
    const now = this.clock.now();
    const rewarded = await this.prisma.$transaction(async (tx) => {
      const referral = await tx.referral.findUnique({ where: { firstOrderId: orderId }, include: { referrer: true } });
      if (!referral || referral.status !== ReferralStatus.PENDING) return null;
      const claimed = await tx.referral.updateMany({
        where: { id: referral.id, status: ReferralStatus.PENDING },
        data: { status: ReferralStatus.QUALIFIED },
      });
      if (claimed.count !== 1) return null;
      const r = referral.referrer;
      if (r.deletedAt || !r.isActive) {
        await tx.referral.update({ where: { id: referral.id }, data: { status: ReferralStatus.VOID } });
        return null;
      }
      const validTo = new Date(now.getTime() + REFERRAL_REWARD_VALID_DAYS * DAY_MS);
      const code = await this.freeRewardCode(tx);
      const promotion = await tx.promotion.create({
        data: {
          code,
          title: 'Thanks for referring a friend',
          description: 'Your friend’s first order was delivered. This code is only for you, once.',
          discountType: DiscountType.FLAT,
          discountValue: REFERRAL_REWARD_PAISE,
          minOrderPaise: 0,
          perCustomerLimit: 1,
          maxRedemptions: 1,
          validFrom: now,
          validTo,
          kind: PromotionKind.REFERRAL_REWARD,
          ownerId: r.id,
        },
      });
      await tx.referral.update({
        where: { id: referral.id },
        data: { status: ReferralStatus.REWARDED, rewardPromotionId: promotion.id, rewardedAt: now },
      });
      return { referralId: referral.id, referrerId: r.id, rewardCode: code, rewardPaise: REFERRAL_REWARD_PAISE, validTo } satisfies ReferralRewardedEvent;
    });
    if (rewarded) this.events.emit(Events.ReferralRewarded, rewarded);
  }

  /** Rewards PENDING referrals whose first order is already delivered (missed events). Returns how many were looked at. */
  async rewardMissed(limit = 200): Promise<number> {
    const due = await this.prisma.referral.findMany({
      where: { status: ReferralStatus.PENDING, firstOrder: { status: OrderStatus.DELIVERED } },
      select: { firstOrderId: true },
      take: limit,
    });
    for (const r of due) if (r.firstOrderId) await this.rewardForDeliveredOrder(r.firstOrderId);
    return due.length;
  }

  private async freeRewardCode(tx: Tx): Promise<string> {
    for (let attempt = 0; attempt < 10; attempt++) {
      const code = `${REFERRAL_REWARD_PREFIX}${randomCodeChars(4)}`;
      if (!(await tx.promotion.findUnique({ where: { code }, select: { id: true } }))) return code;
    }
    // 31^6 codes: a clash here is practically impossible.
    return `${REFERRAL_REWARD_PREFIX}${randomCodeChars(6)}`;
  }

  // ───────────── Admin ─────────────

  async list(q: AdminReferralsQuery): Promise<AdminReferralPageDto> {
    const where: Prisma.ReferralWhereInput = q.status ? { status: q.status } : {};
    const [rows, total] = await Promise.all([
      this.prisma.referral.findMany({ where, include: ADMIN_INCLUDE, orderBy: { createdAt: 'desc' }, ...pageArgs(q) }),
      this.prisma.referral.count({ where }),
    ]);
    return { items: rows.map(toAdminDto), page: q.page, pageSize: q.pageSize, total };
  }

  /** Staff cancel a referral (abuse): a pending one earns no reward; an issued reward code is switched off if unused. */
  async void(id: string, actor: User): Promise<AdminReferralDto> {
    const row = await this.prisma.$transaction(async (tx) => {
      const referral = await tx.referral.findUnique({ where: { id } });
      if (!referral) throw AppError.notFound('Referral');
      if (referral.status === ReferralStatus.VOID) return tx.referral.findUniqueOrThrow({ where: { id }, include: ADMIN_INCLUDE });
      if (referral.rewardPromotionId) {
        const used = await tx.order.count({ where: { promotionId: referral.rewardPromotionId, status: { not: OrderStatus.CANCELLED } } });
        if (used === 0) await tx.promotion.update({ where: { id: referral.rewardPromotionId }, data: { isActive: false } });
      }
      return tx.referral.update({ where: { id }, data: { status: ReferralStatus.VOID }, include: ADMIN_INCLUDE });
    });
    this.audit.log(actor.id, 'referral.voided', 'referral', id, { code: row.code });
    return toAdminDto(row);
  }

  /** The customer's own referrer, for the admin customer page. */
  async referredBy(customerId: string) {
    const r = await this.prisma.referral.findUnique({ where: { referredId: customerId }, include: { referrer: true } });
    if (!r) return null;
    return {
      referralId: r.id,
      referrerId: r.referrerId,
      referrerName: r.referrer.name,
      referrerPhone: customerPhone(r.referrer),
      code: r.code,
      status: r.status,
    };
  }

  /** Logs instead of throwing: used from event listeners. */
  logError(err: unknown, what: string): void {
    this.logger.error(`${what}: ${String(err)}`);
  }
}
