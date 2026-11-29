import { Injectable } from '@nestjs/common';
import { Clock } from '../common/clock.js';
import { AppError } from '../common/errors.js';
import { addDays, daysBetween, isIsoDate, istInstant, SLOT_HOURS } from '../common/time.js';
import { Prisma } from '../generated/prisma/client.js';
import { PrismaService } from '../prisma/prisma.service.js';
import {
  INSIGHTS_MAX_RANGE_DAYS,
  type InsightsDto,
  type InsightsQuery,
  type LapsedCustomerPageDto,
  type LapsedQuery,
  type OnTimeRateDto,
  type PartnerOnTimeDto,
} from './insights.dto.js';

const DAY_MS = 86_400_000;
const LOCALITY_LIMIT = 50;
const LOW_RATINGS = 20;

/**
 * The end of a booked window as a UTC timestamp, like the stored *_at columns (timestamp without time zone, UTC).
 * IST is a fixed +05:30, so the window's IST end hour minus 5h30 is exact.
 */
function slotEndSql(dateCol: string, slotCol: string): Prisma.Sql {
  const hours = Prisma.raw(
    `CASE ${slotCol}::text ${Object.entries(SLOT_HOURS)
      .map(([slot, [, end]]) => `WHEN '${slot}' THEN ${end}`)
      .join(' ')} END`,
  );
  return Prisma.sql`(${Prisma.raw(dateCol)} + make_interval(hours => ${hours}) - interval '5 hours 30 minutes')`;
}

const n = (v: bigint | number | null | undefined): number => Number(v ?? 0);
const rate = (onTime: number, total: number): number | null => (total ? Math.round((onTime / total) * 1000) / 1000 : null);
const onTimeOf = (total: number, onTime: number): OnTimeRateDto => ({ total, onTime, rate: rate(onTime, total) });

/**
 * Admin Insights, computed on request from orders, users, addresses and ratings (no event counters). Test accounts
 * (users.is_test) and cancelled orders are left out. Ranges are IST dates, at most 180 days, so every query is bounded by
 * an indexed date column; the lapsed counts look at each customer's last order and are cheap at this size.
 */
@Injectable()
export class InsightsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: Clock,
  ) {}

  async insights(q: InsightsQuery): Promise<InsightsDto> {
    if (!isIsoDate(q.from) || !isIsoDate(q.to)) throw AppError.badRequest('INVALID_DATE', 'Dates must be real dates, written YYYY-MM-DD');
    const span = daysBetween(q.from, q.to);
    if (span < 0) throw AppError.badRequest('INVALID_RANGE', '"from" must not be after "to"');
    if (span >= INSIGHTS_MAX_RANGE_DAYS) {
      throw AppError.badRequest('RANGE_TOO_LONG', `Choose at most ${INSIGHTS_MAX_RANGE_DAYS} days`);
    }
    const start = istInstant(q.from, 0);
    const end = istInstant(addDays(q.to, 1), 0);
    const now = this.clock.now();

    // Three groups one after another, at most 4 queries at a time: the free database pool has 5 connections and the rest of
    // the API needs some while Insights loads.
    const [customers, lapsed, median] = await Promise.all([
      this.prisma.$queryRaw<{ new_customers: bigint; active: bigint; repeat: bigint }[]>`
        WITH active AS (
          SELECT DISTINCT o.customer_id FROM orders o JOIN users u ON u.id = o.customer_id
          WHERE o.created_at >= ${start} AND o.created_at < ${end} AND o.status <> 'CANCELLED' AND NOT u.is_test
        )
        SELECT
          (SELECT count(*) FROM users WHERE role = 'CUSTOMER' AND NOT is_test AND created_at >= ${start} AND created_at < ${end}) AS new_customers,
          (SELECT count(*) FROM active) AS active,
          (SELECT count(*) FROM active a
             WHERE (SELECT count(*) FROM orders o WHERE o.customer_id = a.customer_id AND o.status <> 'CANCELLED') >= 2) AS repeat`,
      this.prisma.$queryRaw<{ d30: bigint; d60: bigint; d90: bigint }[]>`
        WITH last AS (
          SELECT o.customer_id, max(o.created_at) AS last_at FROM orders o JOIN users u ON u.id = o.customer_id
          WHERE o.status <> 'CANCELLED' AND NOT u.is_test AND u.deleted_at IS NULL AND u.is_active
          GROUP BY o.customer_id
        )
        SELECT
          count(*) FILTER (WHERE last_at <= ${daysAgo(now, 30)} AND last_at > ${daysAgo(now, 60)}) AS d30,
          count(*) FILTER (WHERE last_at <= ${daysAgo(now, 60)} AND last_at > ${daysAgo(now, 90)}) AS d60,
          count(*) FILTER (WHERE last_at <= ${daysAgo(now, 90)}) AS d90
        FROM last`,
      this.prisma.$queryRaw<{ median: number | null }[]>`
        WITH seq AS (
          SELECT o.created_at,
                 o.created_at - lag(o.created_at) OVER (PARTITION BY o.customer_id ORDER BY o.created_at) AS gap
          FROM orders o JOIN users u ON u.id = o.customer_id
          WHERE o.status <> 'CANCELLED' AND NOT u.is_test AND o.created_at < ${end}
            AND o.customer_id IN (SELECT customer_id FROM orders WHERE created_at >= ${start} AND created_at < ${end})
        )
        SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY extract(epoch FROM gap) / 86400.0) AS median
        FROM seq WHERE gap IS NOT NULL AND created_at >= ${start}`,
    ]);
    const [onTime, partners, localities, funnel] = await Promise.all([
      this.prisma.$queryRaw<{ p_total: bigint; p_on: bigint; d_total: bigint; d_on: bigint }[]>`
        SELECT
          count(*) FILTER (WHERE o.picked_up_at >= ${start} AND o.picked_up_at < ${end}) AS p_total,
          count(*) FILTER (WHERE o.picked_up_at >= ${start} AND o.picked_up_at < ${end}
                             AND o.picked_up_at <= ${slotEndSql('o.pickup_date', 'o.pickup_slot')}) AS p_on,
          count(*) FILTER (WHERE o.delivered_at >= ${start} AND o.delivered_at < ${end}) AS d_total,
          count(*) FILTER (WHERE o.delivered_at >= ${start} AND o.delivered_at < ${end}
                             AND o.delivered_at <= ${slotEndSql('o.delivery_date', 'o.delivery_slot')}) AS d_on
        FROM orders o JOIN users u ON u.id = o.customer_id
        WHERE o.status <> 'CANCELLED' AND NOT u.is_test
          AND ((o.picked_up_at >= ${start} AND o.picked_up_at < ${end}) OR (o.delivered_at >= ${start} AND o.delivered_at < ${end}))`,
      this.prisma.$queryRaw<{ driver_id: string; name: string | null; leg: 'P' | 'D'; total: bigint; on_time: bigint }[]>`
        SELECT x.driver_id, d.name, x.leg, count(*) AS total, count(*) FILTER (WHERE x.on_time) AS on_time
        FROM (
          SELECT o.pickup_driver_id AS driver_id, 'P' AS leg, o.picked_up_at <= ${slotEndSql('o.pickup_date', 'o.pickup_slot')} AS on_time
          FROM orders o JOIN users u ON u.id = o.customer_id
          WHERE o.status <> 'CANCELLED' AND NOT u.is_test AND o.pickup_driver_id IS NOT NULL
            AND o.picked_up_at >= ${start} AND o.picked_up_at < ${end}
          UNION ALL
          SELECT o.delivery_driver_id, 'D', o.delivered_at <= ${slotEndSql('o.delivery_date', 'o.delivery_slot')}
          FROM orders o JOIN users u ON u.id = o.customer_id
          WHERE o.status = 'DELIVERED' AND NOT u.is_test AND o.delivery_driver_id IS NOT NULL
            AND o.delivered_at >= ${start} AND o.delivered_at < ${end}
        ) x JOIN users d ON d.id = x.driver_id
        GROUP BY x.driver_id, d.name, x.leg`,
      this.prisma.$queryRaw<{ pincode: string; area: string | null; orders: bigint; revenue: bigint }[]>`
        SELECT o.pickup_address->>'pincode' AS pincode,
               mode() WITHIN GROUP (ORDER BY o.pickup_address->>'area') AS area,
               count(*) AS orders, sum(o.total_paise) AS revenue
        FROM orders o JOIN users u ON u.id = o.customer_id
        WHERE o.created_at >= ${start} AND o.created_at < ${end} AND o.status <> 'CANCELLED' AND NOT u.is_test
        GROUP BY 1 ORDER BY count(*) DESC, 1 LIMIT ${LOCALITY_LIMIT}`,
      this.prisma.$queryRaw<{ signed_up: bigint; saved_address: bigint; placed: bigint; delivered: bigint; second: bigint }[]>`
        WITH cohort AS (
          SELECT id FROM users WHERE role = 'CUSTOMER' AND NOT is_test AND created_at >= ${start} AND created_at < ${end}
        )
        SELECT
          count(*) AS signed_up,
          count(*) FILTER (WHERE EXISTS (SELECT 1 FROM addresses a WHERE a.user_id = c.id)) AS saved_address,
          count(*) FILTER (WHERE EXISTS (SELECT 1 FROM orders o WHERE o.customer_id = c.id)) AS placed,
          count(*) FILTER (WHERE EXISTS (SELECT 1 FROM orders o WHERE o.customer_id = c.id AND o.status = 'DELIVERED')) AS delivered,
          count(*) FILTER (WHERE (SELECT count(*) FROM orders o WHERE o.customer_id = c.id AND o.status <> 'CANCELLED') >= 2) AS second
        FROM cohort c`,
    ]);
    const [ratings, ratingPartners, low] = await Promise.all([
      this.prisma.$queryRaw<{ count: bigint; avg: number | null; s1: bigint; s2: bigint; s3: bigint; s4: bigint; s5: bigint }[]>`
        SELECT count(*) AS count, avg(r.stars)::float8 AS avg,
               count(*) FILTER (WHERE r.stars = 1) AS s1, count(*) FILTER (WHERE r.stars = 2) AS s2,
               count(*) FILTER (WHERE r.stars = 3) AS s3, count(*) FILTER (WHERE r.stars = 4) AS s4,
               count(*) FILTER (WHERE r.stars = 5) AS s5
        FROM order_ratings r JOIN users u ON u.id = r.customer_id
        WHERE r.created_at >= ${start} AND r.created_at < ${end} AND NOT u.is_test`,
      this.prisma.$queryRaw<{ driver_id: string; name: string | null; count: bigint; avg: number }[]>`
        SELECT p.driver_id, d.name, count(DISTINCT p.rating_id) AS count, avg(p.stars)::float8 AS avg
        FROM (
          SELECT r.id AS rating_id, r.stars, x.driver_id
          FROM order_ratings r JOIN users u ON u.id = r.customer_id
          CROSS JOIN LATERAL (VALUES (r.pickup_driver_id), (r.delivery_driver_id)) AS x(driver_id)
          WHERE r.created_at >= ${start} AND r.created_at < ${end} AND NOT u.is_test AND x.driver_id IS NOT NULL
          GROUP BY r.id, r.stars, x.driver_id
        ) p JOIN users d ON d.id = p.driver_id
        GROUP BY p.driver_id, d.name ORDER BY avg(p.stars) ASC, count(DISTINCT p.rating_id) DESC`,
      this.prisma.$queryRaw<{ order_id: string; order_number: string; stars: number; comment: string | null; customer_name: string | null; created_at: Date }[]>`
        SELECT r.order_id, o.order_number, r.stars, r.comment, u.name AS customer_name, r.created_at
        FROM order_ratings r JOIN orders o ON o.id = r.order_id JOIN users u ON u.id = r.customer_id
        WHERE r.created_at >= ${start} AND r.created_at < ${end} AND NOT u.is_test AND r.stars <= 3
        ORDER BY r.created_at DESC LIMIT ${LOW_RATINGS}`,
    ]);

    const c = customers[0];
    const active = n(c?.active);
    const repeat = n(c?.repeat);
    const o = onTime[0];

    const byPartner = new Map<string, PartnerOnTimeDto>();
    for (const row of partners) {
      const entry = byPartner.get(row.driver_id) ?? { driverId: row.driver_id, name: row.name, pickup: onTimeOf(0, 0), delivery: onTimeOf(0, 0) };
      entry[row.leg === 'P' ? 'pickup' : 'delivery'] = onTimeOf(n(row.total), n(row.on_time));
      byPartner.set(row.driver_id, entry);
    }

    const r = ratings[0];
    const ratingCount = n(r?.count);
    return {
      from: q.from,
      to: q.to,
      customers: {
        newCustomers: n(c?.new_customers),
        activeCustomers: active,
        repeatCustomers: repeat,
        repeatRate: rate(repeat, active),
        medianDaysBetweenOrders: median[0]?.median == null ? null : Math.round(Number(median[0].median) * 10) / 10,
        lapsed: { days30: n(lapsed[0]?.d30), days60: n(lapsed[0]?.d60), days90: n(lapsed[0]?.d90) },
      },
      onTime: {
        pickup: onTimeOf(n(o?.p_total), n(o?.p_on)),
        delivery: onTimeOf(n(o?.d_total), n(o?.d_on)),
        partners: [...byPartner.values()].sort((a, b) => (a.name ?? '').localeCompare(b.name ?? '')),
      },
      localities: localities.map((l) => ({
        pincode: l.pincode ?? 'unknown',
        area: l.area,
        orders: n(l.orders),
        revenuePaise: n(l.revenue),
        averageBasketPaise: n(l.orders) ? Math.round(n(l.revenue) / n(l.orders)) : 0,
      })),
      funnel: {
        signedUp: n(funnel[0]?.signed_up),
        savedAddress: n(funnel[0]?.saved_address),
        placedOrder: n(funnel[0]?.placed),
        delivered: n(funnel[0]?.delivered),
        secondOrder: n(funnel[0]?.second),
      },
      ratings: {
        count: ratingCount,
        averageStars: ratingCount && r?.avg != null ? Math.round(r.avg * 100) / 100 : null,
        distribution: [n(r?.s1), n(r?.s2), n(r?.s3), n(r?.s4), n(r?.s5)],
        partners: ratingPartners.map((p) => ({ driverId: p.driver_id, name: p.name, count: n(p.count), averageStars: Math.round(p.avg * 100) / 100 })),
        low: low.map((l) => ({
          orderId: l.order_id,
          orderNumber: l.order_number,
          stars: l.stars,
          comment: l.comment,
          customerName: l.customer_name,
          createdAt: l.created_at,
        })),
      },
      generatedAt: now,
    };
  }

  /** Customers whose last (non-cancelled) order was at least `days` ago, longest ago first. */
  async lapsed(q: LapsedQuery): Promise<LapsedCustomerPageDto> {
    const cutoff = daysAgo(this.clock.now(), q.days);
    const offset = (q.page - 1) * q.pageSize;
    const [rows, total] = await Promise.all([
      this.prisma.$queryRaw<
        { id: string; name: string | null; phone: string | null; contact_phone: string | null; order_count: bigint; last_at: Date; order_number: string; pincode: string | null }[]
      >`
        WITH last AS (
          SELECT DISTINCT ON (o.customer_id) o.customer_id, o.created_at AS last_at, o.order_number, o.pickup_address->>'pincode' AS pincode
          FROM orders o WHERE o.status <> 'CANCELLED'
          ORDER BY o.customer_id, o.created_at DESC
        )
        SELECT u.id, u.name, u.phone, u.contact_phone, l.last_at, l.order_number, l.pincode,
               (SELECT count(*) FROM orders o WHERE o.customer_id = u.id AND o.status <> 'CANCELLED') AS order_count
        FROM last l JOIN users u ON u.id = l.customer_id
        WHERE l.last_at <= ${cutoff} AND NOT u.is_test AND u.deleted_at IS NULL AND u.is_active
        ORDER BY l.last_at ASC, u.id
        LIMIT ${q.pageSize} OFFSET ${offset}`,
      this.prisma.$queryRaw<{ total: bigint }[]>`
        WITH last AS (
          SELECT o.customer_id, max(o.created_at) AS last_at FROM orders o WHERE o.status <> 'CANCELLED' GROUP BY o.customer_id
        )
        SELECT count(*) AS total FROM last l JOIN users u ON u.id = l.customer_id
        WHERE l.last_at <= ${cutoff} AND NOT u.is_test AND u.deleted_at IS NULL AND u.is_active`,
    ]);
    return {
      items: rows.map((r) => ({
        id: r.id,
        name: r.name,
        phone: r.phone ?? r.contact_phone,
        orderCount: n(r.order_count),
        lastOrderAt: r.last_at,
        lastOrderNumber: r.order_number,
        lastOrderPincode: r.pincode,
      })),
      page: q.page,
      pageSize: q.pageSize,
      total: n(total[0]?.total),
    };
  }
}

function daysAgo(now: Date, days: number): Date {
  return new Date(now.getTime() - days * DAY_MS);
}
