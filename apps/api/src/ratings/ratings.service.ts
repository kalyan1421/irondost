import { Injectable } from '@nestjs/common';
import { EventEmitter2 } from '@nestjs/event-emitter';
import { Clock } from '../common/clock.js';
import { AppError } from '../common/errors.js';
import { pageArgs } from '../common/pagination.js';
import { addDays, istInstant } from '../common/time.js';
import { Events, type OrderUpdatedEvent } from '../events.js';
import type { Prisma, User } from '../generated/prisma/client.js';
import { OrderStatus } from '../generated/prisma/enums.js';
import type { OrderRatingDto } from '../orders/order.dto.js';
import { orderRef } from '../orders/orders.service.js';
import { PrismaService } from '../prisma/prisma.service.js';
import type { AdminRatingDto, AdminRatingPageDto, AdminRatingsQuery, RateOrderDto } from './rating.dto.js';
import { canRate, RATING_WINDOW_DAYS, ratingTags, ratingTagsForStars } from './rating-rules.js';

const party = (u: { id: string; name: string | null } | null) => (u ? { id: u.id, name: u.name } : null);

@Injectable()
export class RatingsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: Clock,
    private readonly events: EventEmitter2,
  ) {}

  /** Saves or replaces the customer's rating of their own delivered order (within the rating window). */
  async rate(user: User, orderId: string, dto: RateOrderDto): Promise<OrderRatingDto> {
    const order = await this.prisma.order.findFirst({ where: { id: orderId, customerId: user.id } });
    if (!order) throw AppError.notFound('Order');
    if (order.status !== OrderStatus.DELIVERED) {
      throw AppError.conflict('ORDER_NOT_DELIVERED', 'You can rate an order once it has been delivered');
    }
    if (!canRate(order.status, order.deliveredAt, this.clock.now())) {
      throw AppError.conflict('RATING_CLOSED', `Orders can be rated for ${RATING_WINDOW_DAYS} days after delivery`);
    }
    const fields = { stars: dto.stars, comment: dto.comment?.trim() || null, tags: (dto.tags ?? []).filter((t) => ratingTagsForStars(dto.stars).includes(t)) };
    const rating = await this.prisma.orderRating.upsert({
      where: { orderId },
      create: {
        orderId,
        customerId: user.id,
        ...fields,
        // Who picked up and delivered at the time, so per-partner averages survive later reassignment.
        pickupDriverId: order.pickupDriverId,
        deliveryDriverId: order.deliveryDriverId,
      },
      update: fields,
    });
    this.events.emit(Events.OrderUpdated, { ...orderRef(order), reason: 'details_changed' } satisfies OrderUpdatedEvent);
    return { stars: rating.stars, comment: rating.comment, tags: ratingTags(rating.tags), createdAt: rating.createdAt, updatedAt: rating.updatedAt };
  }

  async list(q: AdminRatingsQuery): Promise<AdminRatingPageDto> {
    const where: Prisma.OrderRatingWhereInput = {
      ...(q.from || q.to
        ? {
            createdAt: {
              ...(q.from ? { gte: istInstant(q.from, 0) } : {}),
              ...(q.to ? { lt: istInstant(addDays(q.to, 1), 0) } : {}),
            },
          }
        : {}),
      ...(q.maxStars ? { stars: { lte: q.maxStars } } : {}),
      ...(q.driverId ? { OR: [{ pickupDriverId: q.driverId }, { deliveryDriverId: q.driverId }] } : {}),
    };
    const [rows, total, avg] = await Promise.all([
      this.prisma.orderRating.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        ...pageArgs(q),
        include: {
          order: { select: { orderNumber: true } },
          customer: { select: { id: true, name: true } },
          pickupDriver: { select: { id: true, name: true } },
          deliveryDriver: { select: { id: true, name: true } },
        },
      }),
      this.prisma.orderRating.count({ where }),
      this.prisma.orderRating.aggregate({ where, _avg: { stars: true } }),
    ]);
    const items: AdminRatingDto[] = rows.map((r) => ({
      id: r.id,
      orderId: r.orderId,
      orderNumber: r.order.orderNumber,
      stars: r.stars,
      comment: r.comment,
      tags: ratingTags(r.tags),
      customer: party(r.customer)!,
      pickupDriver: party(r.pickupDriver),
      deliveryDriver: party(r.deliveryDriver),
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
    }));
    const average = avg._avg.stars;
    return { items, page: q.page, pageSize: q.pageSize, total, averageStars: average === null ? null : Math.round(average * 100) / 100 };
  }
}
