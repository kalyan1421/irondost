import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsIn, IsInt, Matches } from 'class-validator';
import { PageQueryDto } from '../common/pagination.js';

/** The longest range Insights accepts, in days (keeps the queries bounded on the free database). */
export const INSIGHTS_MAX_RANGE_DAYS = 180;
export const LAPSED_DAYS = [30, 60, 90] as const;
export type LapsedDays = (typeof LAPSED_DAYS)[number];

export class InsightsQuery {
  @ApiProperty({ example: '2026-11-01', description: 'IST date, inclusive' })
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  from!: string;

  @ApiProperty({ example: '2026-11-30', description: `IST date, inclusive; at most ${INSIGHTS_MAX_RANGE_DAYS} days after from` })
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  to!: string;
}

export class LapsedQuery extends PageQueryDto {
  @ApiProperty({ enum: LAPSED_DAYS, example: 30, description: 'Last order at least this many days ago' })
  @Type(() => Number)
  @IsInt()
  @IsIn(LAPSED_DAYS)
  days!: LapsedDays;
}

export class LapsedCountsDto {
  @ApiProperty({ description: 'Last order 30–59 days ago' }) days30!: number;
  @ApiProperty({ description: 'Last order 60–89 days ago' }) days60!: number;
  @ApiProperty({ description: 'Last order 90 or more days ago' }) days90!: number;
}

export class CustomerInsightsDto {
  /** Customers who signed up in the range. */
  @ApiProperty() newCustomers!: number;
  /** Customers with an order in the range. */
  @ApiProperty() activeCustomers!: number;
  /** Of the active customers, those with 2 or more non-cancelled orders ever. */
  @ApiProperty() repeatCustomers!: number;
  /** repeatCustomers / activeCustomers, 0–1. Null when there were no active customers. */
  @ApiProperty({ nullable: true, type: Number }) repeatRate!: number | null;
  /** Median days between consecutive orders of the same customer (orders in the range). Null with too little data. */
  @ApiProperty({ nullable: true, type: Number }) medianDaysBetweenOrders!: number | null;
  /** As of today, regardless of the range. */
  @ApiProperty({ type: LapsedCountsDto }) lapsed!: LapsedCountsDto;
}

export class OnTimeRateDto {
  /** Legs counted (picked up / delivered in the range). */
  @ApiProperty() total!: number;
  @ApiProperty() onTime!: number;
  /** onTime / total, 0–1. Null when total is 0. */
  @ApiProperty({ nullable: true, type: Number }) rate!: number | null;
}

export class PartnerOnTimeDto {
  @ApiProperty() driverId!: string;
  @ApiProperty({ nullable: true, type: String }) name!: string | null;
  @ApiProperty({ type: OnTimeRateDto }) pickup!: OnTimeRateDto;
  @ApiProperty({ type: OnTimeRateDto }) delivery!: OnTimeRateDto;
}

export class OnTimeInsightsDto {
  /** Picked up by the end of the booked pickup window. */
  @ApiProperty({ type: OnTimeRateDto }) pickup!: OnTimeRateDto;
  /** Delivered by the end of the booked delivery window. */
  @ApiProperty({ type: OnTimeRateDto }) delivery!: OnTimeRateDto;
  @ApiProperty({ type: [PartnerOnTimeDto] }) partners!: PartnerOnTimeDto[];
}

export class LocalityInsightDto {
  @ApiProperty({ example: '500081' }) pincode!: string;
  @ApiProperty({ nullable: true, type: String, example: 'Madhapur' }) area!: string | null;
  @ApiProperty() orders!: number;
  /** Sum of order totals, in paise. */
  @ApiProperty() revenuePaise!: number;
  @ApiProperty() averageBasketPaise!: number;
}

/** Customers who signed up in the range, and how far they got (as of now). */
export class FunnelInsightsDto {
  @ApiProperty() signedUp!: number;
  @ApiProperty() savedAddress!: number;
  @ApiProperty() placedOrder!: number;
  @ApiProperty() delivered!: number;
  @ApiProperty() secondOrder!: number;
}

export class PartnerRatingDto {
  @ApiProperty() driverId!: string;
  @ApiProperty({ nullable: true, type: String }) name!: string | null;
  /** Ratings of orders this partner picked up or delivered. */
  @ApiProperty() count!: number;
  @ApiProperty() averageStars!: number;
}

export class LowRatingDto {
  @ApiProperty() orderId!: string;
  @ApiProperty() orderNumber!: string;
  @ApiProperty() stars!: number;
  @ApiProperty({ nullable: true, type: String }) comment!: string | null;
  @ApiProperty({ nullable: true, type: String }) customerName!: string | null;
  @ApiProperty() createdAt!: Date;
}

export class RatingInsightsDto {
  @ApiProperty() count!: number;
  @ApiProperty({ nullable: true, type: Number }) averageStars!: number | null;
  /** Count per star, index 0 = 1★ … index 4 = 5★. */
  @ApiProperty({ type: [Number], minItems: 5, maxItems: 5 }) distribution!: number[];
  @ApiProperty({ type: [PartnerRatingDto] }) partners!: PartnerRatingDto[];
  /** The last 20 ratings of 3★ or fewer, newest first. */
  @ApiProperty({ type: [LowRatingDto] }) low!: LowRatingDto[];
}

/** Admin Insights for an IST date range. Test accounts and cancelled orders are left out. */
export class InsightsDto {
  @ApiProperty() from!: string;
  @ApiProperty() to!: string;
  @ApiProperty({ type: CustomerInsightsDto }) customers!: CustomerInsightsDto;
  @ApiProperty({ type: OnTimeInsightsDto }) onTime!: OnTimeInsightsDto;
  /** Busiest first. */
  @ApiProperty({ type: [LocalityInsightDto] }) localities!: LocalityInsightDto[];
  @ApiProperty({ type: FunnelInsightsDto }) funnel!: FunnelInsightsDto;
  @ApiProperty({ type: RatingInsightsDto }) ratings!: RatingInsightsDto;
  @ApiProperty() generatedAt!: Date;
}

export class LapsedCustomerDto {
  @ApiProperty() id!: string;
  @ApiProperty({ nullable: true, type: String }) name!: string | null;
  @ApiProperty({ nullable: true, type: String }) phone!: string | null;
  @ApiProperty() orderCount!: number;
  @ApiProperty() lastOrderAt!: Date;
  @ApiProperty() lastOrderNumber!: string;
  @ApiPropertyOptional({ nullable: true, type: String }) lastOrderPincode?: string | null;
}

export class LapsedCustomerPageDto {
  @ApiProperty({ type: [LapsedCustomerDto] }) items!: LapsedCustomerDto[];
  @ApiProperty() page!: number;
  @ApiProperty() pageSize!: number;
  @ApiProperty() total!: number;
}
